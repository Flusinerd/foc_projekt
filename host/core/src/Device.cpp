#include "fochost/Device.hpp"

#include <cstdio>
#include <fstream>

namespace fochost {

// ------------------------------------------------------------------------------------------
void ScopeBuffer::reset(const std::vector<int>& sig, size_t cap)
{
    signals = sig;
    capacity = cap;
    count = 0;
    head = 0;
    t.assign(cap, 0.0);
    y.assign(sig.size(), std::vector<double>(cap, 0.0));
}

void ScopeBuffer::push(double time, const float* values)
{
    if (capacity == 0) return;
    size_t idx;
    if (count < capacity) { idx = count++; }
    else { idx = head; head = (head + 1) % capacity; }
    t[idx] = time;
    for (size_t s = 0; s < y.size(); ++s) y[s][idx] = values[s];
}

size_t ScopeBuffer::copyWindow(double tFrom, size_t maxPoints, std::vector<double>& tOut,
                               std::vector<std::vector<double>>& yOut) const
{
    tOut.clear();
    yOut.assign(y.size(), {});
    if (count == 0 || maxPoints == 0) return 0;
    const size_t off = offset();
    auto at = [&](size_t i) { return (off + i) % capacity; };
    // binary search for the first sample >= tFrom (time is monotonic in logical order)
    size_t lo = 0, hi = count;
    while (lo < hi) {
        const size_t mid = (lo + hi) / 2;
        if (t[at(mid)] < tFrom) lo = mid + 1; else hi = mid;
    }
    const size_t n = count - lo;
    const size_t stride = (n + maxPoints - 1) / maxPoints;
    const size_t m = (n + stride - 1) / stride;
    tOut.reserve(m);
    for (auto& v : yOut) v.reserve(m);
    for (size_t i = lo; i < count; i += stride) {
        const size_t k = at(i);
        tOut.push_back(t[k]);
        for (size_t s = 0; s < y.size(); ++s) yOut[s].push_back(y[s][k]);
    }
    return tOut.size();
}

double ScopeBuffer::tLast() const
{
    if (count == 0) return 0.0;
    const size_t last = (count < capacity) ? count - 1 : (head + capacity - 1) % capacity;
    return t[last];
}

// ------------------------------------------------------------------------------------------
Device::Device() : params_(FOCP_NUM_PARAMS), paramReq_(FOCP_NUM_PARAMS)
{
    for (int i = 0; i < FOCP_NUM_PARAMS; ++i) params_[i].value = focp_param_table[i].def;
}

Device::~Device() { disconnect(); }

bool Device::connect(const TransportConfig& cfg, uint16_t node, std::string& error)
{
    auto t = makeTransport(cfg);
    if (!t) { error = "Transport auf dieser Plattform nicht verfuegbar"; return false; }
    return connect(std::move(t), node, error);
}

bool Device::connect(std::unique_ptr<Transport> t, uint16_t node, std::string& error)
{
    disconnect();
    if (!t->open(error)) return false;
    tr_ = std::move(t);
    node_ = node;
    {
        std::lock_guard<std::mutex> lk(mx_);
        status_ = DriveStatus{};
        info_ = DriveInfo{};
        for (auto& p : params_) { p.valid = false; p.pending = false; }
    }
    running_ = true;
    rx_ = std::thread([this] { rxLoop(); });
    addLog(0, LogKind::Connected, node, tr_->name());
    requestInfo();
    readAllParams();
    return true;
}

void Device::disconnect()
{
    if (!running_) return;
    if (scopeRun_) runScope(false);
    running_ = false;
    if (rx_.joinable()) rx_.join();
    tr_->close();
    addLog(0, LogKind::Disconnected);
    tr_.reset();
}

std::string Device::transportName() const { return tr_ ? tr_->name() : std::string("-"); }

void Device::send(const focp_msg_t& m)
{
    if (running_ && tr_) tr_->send(m);
}

// --- commands ----------------------------------------------------------------------------
void Device::enable()         { focp_msg_t m; focp_build_cmd(&m, node_, FOCP_CMD_ENABLE); send(m); }
void Device::disable()        { focp_msg_t m; focp_build_cmd(&m, node_, FOCP_CMD_DISABLE); send(m); }
void Device::ackFault()       { focp_msg_t m; focp_build_cmd(&m, node_, FOCP_CMD_ACK_FAULT); send(m); }
void Device::saveParams()     { focp_msg_t m; focp_build_cmd(&m, node_, FOCP_CMD_SAVE_PARAMS); send(m); }
void Device::requestInfo()    { focp_msg_t m; focp_build_cmd(&m, node_, FOCP_CMD_GET_INFO); send(m); }
void Device::setReference(float v) { focp_msg_t m; focp_build_cmd_f32(&m, node_, FOCP_CMD_SET_REF, v); send(m); }

void Device::calibrate(focp_calib_t what)
{
    focp_msg_t m;
    focp_build_cmd_u8(&m, node_, FOCP_CMD_CALIBRATE, static_cast<uint16_t>(what));
    send(m);
    addLog(0, LogKind::CalibStarted, int(what));
}

void Device::loadDefaults()
{
    focp_msg_t m;
    focp_build_cmd(&m, node_, FOCP_CMD_LOAD_DEFAULTS);
    send(m);
    readAllParams();
}

// --- parameters --------------------------------------------------------------------------
void Device::readParam(int idx)
{
    if (idx < 0 || idx >= FOCP_NUM_PARAMS) return;
    { std::lock_guard<std::mutex> lk(mx_); params_[idx].pending = true; paramReq_[idx] = {std::chrono::steady_clock::now(), 0}; }
    focp_msg_t m;
    focp_build_param_req(&m, node_, FOCP_OP_READ, focp_param_table[idx].id, 0.0f);
    send(m);
}

void Device::readAllParams()
{
    for (int i = 0; i < FOCP_NUM_PARAMS; ++i) readParam(i);
}

void Device::writeParam(int idx, float value)
{
    if (idx < 0 || idx >= FOCP_NUM_PARAMS) return;
    { std::lock_guard<std::mutex> lk(mx_); params_[idx].pending = true; paramReq_[idx] = {std::chrono::steady_clock::now(), 0}; }
    focp_msg_t m;
    focp_build_param_req(&m, node_, FOCP_OP_WRITE, focp_param_table[idx].id, value);
    send(m);
}

void Device::retryParams()
{
    constexpr auto kAnswerTimeout = std::chrono::milliseconds(300);
    constexpr int kMaxRetries = 4;
    constexpr size_t kPerRound = 4;   // sent from the receive thread, which also frees the adapter slots
    const auto now = std::chrono::steady_clock::now();
    std::vector<int> again;
    {
        std::lock_guard<std::mutex> lk(mx_);
        for (int i = 0; i < FOCP_NUM_PARAMS; ++i) {
            auto& r = paramReq_[i];
            if (!params_[i].pending || r.tries >= kMaxRetries || now - r.sent < kAnswerTimeout) continue;
            if (again.size() >= kPerRound) break;
            ++r.tries;
            r.sent = now;
            again.push_back(i);
        }
    }
    for (int i : again) {   // a lost write is not repeated: reading shows the value the drive really has
        focp_msg_t m;
        focp_build_param_req(&m, node_, FOCP_OP_READ, focp_param_table[i].id, 0.0f);
        send(m);
    }
}

std::vector<ParamState> Device::params() const
{
    std::lock_guard<std::mutex> lk(mx_);
    return params_;
}

DriveStatus Device::status() const { std::lock_guard<std::mutex> lk(mx_); return status_; }
DriveInfo Device::info() const     { std::lock_guard<std::mutex> lk(mx_); return info_; }

std::vector<LogEntry> Device::log() const
{
    std::lock_guard<std::mutex> lk(mx_);
    return {log_.begin(), log_.end()};
}

std::vector<LogEntry> Device::logSince(uint64_t seq) const
{
    std::lock_guard<std::mutex> lk(mx_);
    auto it = log_.end();
    while (it != log_.begin() && std::prev(it)->seq > seq) --it;
    return {it, log_.end()};
}

void Device::addLog(int level, LogKind kind, int code, std::string detail)
{
    std::lock_guard<std::mutex> lk(mx_);
    log_.push_back({level, kind, code, std::move(detail), ++logSeq_});
    while (log_.size() > 2000) log_.pop_front();
}

// --- telemetry ---------------------------------------------------------------------------
void Device::configureScope(const std::vector<int>& signalIdx, uint16_t divider, size_t capacity)
{
    const bool wasRunning = scopeRun_;
    if (wasRunning) runScope(false);

    std::vector<int> slots(signalIdx.begin(), signalIdx.end());
    if (slots.size() > FOCP_TELEM_SLOTS) slots.resize(FOCP_TELEM_SLOTS);
    for (uint16_t s = 0; s < FOCP_TELEM_SLOTS; ++s) {
        const int sig = s < slots.size() ? slots[s] : -1;
        focp_msg_t m;
        focp_build_cmd_u8u8(&m, node_, FOCP_CMD_TELEM_SLOT, s,
                            sig >= 0 ? focp_signal_table[sig].id : 0);
        send(m);
    }
    focp_msg_t m;
    focp_build_cmd_u16(&m, node_, FOCP_CMD_TELEM_RATE, divider ? divider : 1);
    send(m);

    {
        std::lock_guard<std::mutex> lk(scopeMx_);
        scopeDiv_ = divider ? divider : 1;
        scope_.reset(slots, capacity);
        int last = 0;
        for (size_t i = 0; i < slots.size(); ++i) if (slots[i] >= 0) last = int(i) + 1;
        framesPerSample_ = (last + FOCP_TELEM_PER_FRAME - 1) / FOCP_TELEM_PER_FRAME;
        telemResetState();
        lost_ = 0;
    }
    if (wasRunning) runScope(true);
}

void Device::runScope(bool run)
{
    focp_msg_t m;
    focp_build_cmd_u8(&m, node_, FOCP_CMD_TELEM_RUN, run ? 1 : 0);
    send(m);
    scopeRun_ = run;
}

void Device::clearScope()
{
    std::lock_guard<std::mutex> lk(scopeMx_);
    scope_.reset(scope_.signals, scope_.capacity);
    telemResetState();
}

void Device::telemResetState()
{
    const size_t n = size_t(framesPerSample_) * FOCP_TELEM_PER_FRAME;
    asmVals_.assign(256, std::vector<float>(n, 0.0f));
    asmMask_.assign(256, 0u);
    ready_.clear();
    telemStarted_ = false;
    nextAbs_ = baseAbs_ = 0;
    lateRun_ = 0;
}

void Device::telemDrain(bool force, double dt)
{
    // At the start hold everything back for one window: earlier frames may still come.
    if (!force && nextAbs_ == baseAbs_ && !ready_.empty() &&
        ready_.rbegin()->first - ready_.begin()->first < kReorderWindow) return;
    while (!ready_.empty()) {
        auto it = ready_.begin();
        if (it->first != nextAbs_) {
            // a gap: wait for late frames unless the window is exhausted
            if (!force && ready_.rbegin()->first - nextAbs_ < kReorderWindow) break;
            for (uint64_t a = nextAbs_; a < it->first; ++a) asmMask_[a & 0xFF] = 0u;   // drop partial
            lost_ += it->first - nextAbs_;
            nextAbs_ = it->first;
        }
        scope_.push(double(nextAbs_ - baseAbs_) * dt, it->second.data());
        ready_.erase(it);
        ++nextAbs_;
    }
}

double Device::telemetryBaseHz() const
{
    std::lock_guard<std::mutex> lk(mx_);
    const ParamState& t = params_[FOCP_P_COMM_TELEM_F];
    return (t.valid && t.value > 0.0f) ? t.value : params_[FOCP_P_INV_F_PWM].value;
}

double Device::scopeSampleTime() const
{
    const double f = telemetryBaseHz();
    return (f > 0 ? scopeDiv_ / f : 1e-3);
}

void Device::handleTelem(const focp_msg_t& m)
{
    if (m.len < 8) return;
    const double dt = scopeSampleTime();
    std::lock_guard<std::mutex> lk(scopeMx_);
    if (framesPerSample_ == 0) return;
    const int seq = m.data[0] & 0xFF;
    const int first = m.data[1] & 0xFF;
    if (asmVals_.size() != 256 || first % FOCP_TELEM_PER_FRAME != 0 ||
        first + int(FOCP_TELEM_PER_FRAME) > int(asmVals_[0].size())) return;

    // position of this sample relative to the next one to be released
    // Absolute numbers start high so that the start can still move back (below).
    if (!telemStarted_) { telemStarted_ = true; nextAbs_ = baseAbs_ = (uint64_t(1) << 32) + uint64_t(seq); }
    uint64_t rel = uint64_t((seq - int(nextAbs_ & 0xFF)) & 0xFF);
    if (rel >= 128 && nextAbs_ == baseAbs_ && 256 - rel <= kReorderWindow) {
        // nothing released yet and the frame belongs to a slightly earlier sample: the first
        // frames came out of order, so the recording starts earlier
        nextAbs_ = baseAbs_ = nextAbs_ - (256 - rel);
        rel = 0;
    }
    if (rel >= 128) {                   // older than what was already released: too late, dropped
        if (++lateRun_ <= kReorderWindow) return;
        // ...unless it keeps happening: the stream jumped (long gap). Release what is held and
        // continue at this sequence number, with time still increasing.
        telemDrain(true, dt);
        ready_.clear();
        std::fill(asmMask_.begin(), asmMask_.end(), 0u);
        const uint64_t next = (nextAbs_ & ~uint64_t(0xFF)) + uint64_t(seq) + 256;
        lost_ += next - nextAbs_;
        nextAbs_ = next;
        rel = 0;
    }
    lateRun_ = 0;
    const uint64_t abs = nextAbs_ + rel;
    if (ready_.count(abs)) return;      // duplicate

    std::vector<float>& v = asmVals_[seq];
    for (int k = 0; k < int(FOCP_TELEM_PER_FRAME); ++k) {
        const int slot = first + k;
        const int sig = slot < int(scope_.signals.size()) ? scope_.signals[slot] : -1;
        const float scale = sig >= 0 ? focp_signal_table[sig].scale : 1.0f;
        v[slot] = focp_get_i16(&m.data[2 + 2 * k]) * scale;
    }
    asmMask_[seq] |= 1u << (first / FOCP_TELEM_PER_FRAME);
    const uint32_t full = framesPerSample_ >= 32 ? 0xFFFFFFFFu : ((1u << framesPerSample_) - 1u);
    if ((asmMask_[seq] & full) != full) return;

    asmMask_[seq] = 0u;
    ready_.emplace(abs, v);
    telemDrain(false, dt);
}

// --- receive -----------------------------------------------------------------------------
void Device::rxLoop()
{
    auto lastHb = std::chrono::steady_clock::now();
    auto lastRetry = lastHb;
    while (running_) {
        focp_msg_t m;
        if (tr_->receive(m, 20) && (m.node & 0x0F) == node_) {
            ++rxCount_;
            handle(m);
        }
        const auto now = std::chrono::steady_clock::now();
        if (heartbeat && now - lastHb > std::chrono::milliseconds(100)) {
            focp_msg_t hb;
            focp_build_cmd(&hb, node_, FOCP_CMD_HEARTBEAT);
            send(hb);
            lastHb = now;
        }
        if (now - lastRetry > std::chrono::milliseconds(100)) {
            retryParams();
            lastRetry = now;
        }
    }
}

void Device::handle(const focp_msg_t& m)
{
    switch (m.fn) {
    case FOCP_FN_TELEM:
        handleTelem(m);
        break;

    case FOCP_FN_STATUS: {
        if (m.len < 8) break;
        std::lock_guard<std::mutex> lk(mx_);
        status_.valid = true;
        status_.state = m.data[0] & 0xFF;
        status_.mode = m.data[1] & 0x0F;
        status_.sensor = (m.data[1] >> 4) & 0x0F;
        status_.faults = focp_get_u16(&m.data[2]);
        status_.udc = focp_get_u16(&m.data[4]) * 0.01f;
        status_.temp = focp_get_i16(&m.data[6]) * 0.01f;
        status_.stamp = std::chrono::steady_clock::now();
        break;
    }

    case FOCP_FN_PARAM_RSP: {
        if (m.len < 7) break;
        const uint16_t st = m.data[0] & 0xFF;
        const uint16_t id = focp_get_u16(&m.data[1]);
        const int idx = focp_param_find(id);
        if (idx < 0) { addLog(1, LogKind::UnknownParam, id); break; }
        {
            std::lock_guard<std::mutex> lk(mx_);
            auto& p = params_[idx];
            p.pending = false;
            p.status = st;
            if (st == FOCP_PS_OK) { p.value = focp_get_f32(&m.data[3]); p.valid = true; }
            else if (st != FOCP_PS_UNKNOWN_ID) { p.value = focp_get_f32(&m.data[3]); }
        }
        if (st != FOCP_PS_OK) addLog(1, LogKind::ParamRejected, st, focp_param_table[idx].name);
        break;
    }

    case FOCP_FN_EVENT: {
        if (m.len < 7) break;
        const int ev = m.data[0] & 0xFF;
        const uint16_t code = focp_get_u16(&m.data[1]);
        if (ev == FOCP_EV_STATE) addLog(0, LogKind::State, code);
        else if (ev == FOCP_EV_FAULT_SET || ev == FOCP_EV_FAULT_CLEAR) {
            for (uint16_t b = 1; b; b <<= 1)
                if (code & b)
                    addLog(ev == FOCP_EV_FAULT_SET ? 2 : 0, ev == FOCP_EV_FAULT_SET ? LogKind::FaultSet : LogKind::FaultCleared, b);
        }
        else if (ev == FOCP_EV_CALIB_DONE) { addLog(0, LogKind::CalibDone, code); readAllParams(); }
        else if (ev == FOCP_EV_CALIB_FAILED) addLog(2, LogKind::CalibFailed, code);
        else if (ev == FOCP_EV_PARAMS_SAVED) addLog(0, LogKind::ParamsSaved);
        break;
    }

    case FOCP_FN_INFO: {
        std::lock_guard<std::mutex> lk(mx_);
        info_.valid = true;
        info_.protocol = m.data[0] & 0xFF;
        info_.fwMajor = m.data[1] & 0xFF;
        info_.fwMinor = m.data[2] & 0xFF;
        info_.board = m.data[3] & 0xFF;
        info_.numParams = focp_get_u16(&m.data[4]);
        info_.numSignals = m.data[6] & 0xFF;
        break;
    }
    default:
        break;
    }
    if (m.fn == FOCP_FN_INFO) {
        const auto inf = info();
        if (inf.protocol != int(FOCP_PROTOCOL_VERSION) || inf.numParams != FOCP_NUM_PARAMS || inf.numSignals != FOCP_NUM_SIGNALS)
            addLog(1, LogKind::VersionMismatch);
    }
}

bool Device::exportCsv(const std::string& path, std::string& error)
{
    std::ofstream f(path);
    if (!f) { error = "Datei kann nicht geschrieben werden: " + path; return false; }
    const double dt = scopeSampleTime();
    std::lock_guard<std::mutex> lk(scopeMx_);
    telemDrain(true, dt);               // release samples still held in the reorder window
    f.precision(10);                    // default 6 digits: t > 10 s lost the 50 us resolution
    f << "t_s";
    for (int s : scope_.signals)
        if (s >= 0) f << ';' << focp_signal_table[s].name << '_' << focp_signal_table[s].unit;
    f << '\n';
    const size_t off = scope_.offset();
    for (size_t i = 0; i < scope_.count; ++i) {
        const size_t k = (off + i) % scope_.capacity;
        f << scope_.t[k];
        for (size_t s = 0; s < scope_.signals.size(); ++s)
            if (scope_.signals[s] >= 0) f << ';' << scope_.y[s][k];
        f << '\n';
    }
    return true;
}

} // namespace fochost
