// Telemetry assembly: frames out of order, lost frames, sequence wrap (found in the lab
// 2026-12-15: the drive sends from several CAN message objects, the controller transmits them
// by object number, so frames arrive reordered by a few positions).
#include "check.hpp"

#include <fochost/Device.hpp>

#include <algorithm>
#include <chrono>
#include <condition_variable>
#include <cstdio>
#include <deque>
#include <filesystem>
#include <fstream>
#include <functional>
#include <mutex>
#include <sstream>
#include <thread>

using namespace std::chrono_literals;

namespace {

class ScriptTransport : public fochost::Transport {
public:
    std::string name() const override { return "script"; }
    bool open(std::string&) override { open_ = true; return true; }
    void close() override { open_ = false; }
    bool isOpen() const override { return open_; }
    bool send(const focp_msg_t&) override { return true; }
    bool receive(focp_msg_t& m, int timeoutMs) override
    {
        std::unique_lock<std::mutex> lk(mx_);
        if (!cv_.wait_for(lk, std::chrono::milliseconds(timeoutMs), [&] { return !q_.empty(); })) return false;
        m = q_.front();
        q_.pop_front();
        return true;
    }
    void push(const std::vector<focp_msg_t>& v)
    {
        { std::lock_guard<std::mutex> lk(mx_); q_.insert(q_.end(), v.begin(), v.end()); }
        cv_.notify_all();
    }
    bool empty() { std::lock_guard<std::mutex> lk(mx_); return q_.empty(); }

private:
    bool open_ = false;
    std::mutex mx_;
    std::condition_variable cv_;
    std::deque<focp_msg_t> q_;
};

// value of slot s in sample n (raw int16, distinct per sample and slot)
int16_t raw(int n, int s) { return int16_t((n * 7 + s) % 30000); }

focp_msg_t frame(int n, int firstSlot)
{
    focp_msg_t m{};
    m.fn = FOCP_FN_TELEM;
    m.node = 1;
    m.len = 8;
    m.data[0] = focp_byte_t(n & 0xFF);
    m.data[1] = focp_byte_t(firstSlot);
    for (int k = 0; k < 3; ++k) focp_put_i16(&m.data[2 + 2 * k], raw(n, firstSlot + k));
    return m;
}

struct Row { double t; std::vector<double> y; };

std::vector<Row> readCsv(const std::string& path)
{
    std::vector<Row> rows;
    std::ifstream f(path);
    std::string line;
    std::getline(f, line);
    while (std::getline(f, line)) {
        std::replace(line.begin(), line.end(), ';', ' ');
        std::istringstream is(line);
        Row r;
        is >> r.t;
        double v;
        while (is >> v) r.y.push_back(v);
        rows.push_back(r);
    }
    return rows;
}

// Runs one script: nSamples samples with `signals` signals; `mangle` reorders or drops frames.
std::vector<Row> run(int signals, int nSamples, int startSeq,
                     const std::function<void(std::vector<focp_msg_t>&)>& mangle, uint64_t& lost, double& dt)
{
    auto* tr = new ScriptTransport;
    fochost::Device dev;
    std::string err;
    CHECK(dev.connect(std::unique_ptr<fochost::Transport>(tr), 1, err));
    std::vector<int> sig;
    for (int s = 0; s < signals; ++s) sig.push_back(s);
    dev.configureScope(sig, 1, 100000);

    std::vector<focp_msg_t> fr;
    const int fps = (signals + 2) / 3;
    for (int n = startSeq; n < startSeq + nSamples; ++n)
        for (int f = 0; f < fps; ++f) fr.push_back(frame(n, 3 * f));
    mangle(fr);
    tr->push(fr);
    for (int i = 0; i < 200 && !tr->empty(); ++i) std::this_thread::sleep_for(5ms);
    std::this_thread::sleep_for(20ms);

    const std::string path = (std::filesystem::temp_directory_path() / "focp_telem_order.csv").string();
    CHECK(dev.exportCsv(path, err));
    lost = dev.lostSamples();
    dt = dev.scopeSampleTime();
    dev.disconnect();
    auto rows = readCsv(path);
    std::filesystem::remove(path);
    return rows;
}

// every row must carry the values of the sample its time stamp names
int consistent(const std::vector<Row>& rows, int signals, int startSeq, double dt)
{
    int bad = 0;
    for (const auto& r : rows) {
        const int n = startSeq + int(std::lround(r.t / dt));
        for (int s = 0; s < signals && s < int(r.y.size()); ++s)
            if (std::fabs(r.y[s] - raw(n, s) * focp_signal_table[s].scale) > 1e-3 * (1 + std::fabs(r.y[s]))) {
                if (bad < 3) std::printf("    t=%g slot %d: %g, expected %g (sample %d)\n", r.t, s, r.y[s], raw(n, s) * focp_signal_table[s].scale, n);
                ++bad; break;
            }
    }
    return bad;
}

bool increasing(const std::vector<Row>& rows)
{
    for (size_t i = 1; i < rows.size(); ++i) if (!(rows[i].t > rows[i - 1].t)) return false;
    return true;
}

} // namespace

int main()
{
    double dt = 0;
    uint64_t lost = 0;

    std::puts("in order, 1 signal, 1000 samples across several sequence wraps");
    auto r = run(1, 1000, 250, [](auto&) {}, lost, dt);
    CHECK(r.size() == 1000);
    CHECK(lost == 0);
    CHECK(increasing(r));
    CHECK(consistent(r, 1, 250, dt) == 0);

    std::puts("reordered by up to 7 frames (as seen on the bench), 1 signal");
    r = run(1, 2000, 0, [](std::vector<focp_msg_t>& f) {
        for (size_t i = 0; i + 8 <= f.size(); i += 8) std::reverse(f.begin() + i, f.begin() + i + 8);
    }, lost, dt);
    CHECK(r.size() == 2000);
    CHECK(lost == 0);
    CHECK(increasing(r));
    CHECK(consistent(r, 1, 0, dt) == 0);

    std::puts("reordered, 4 signals (2 frames per sample, frames of one sample interleaved)");
    r = run(4, 1500, 100, [](std::vector<focp_msg_t>& f) {
        for (size_t i = 0; i + 6 <= f.size(); i += 6) { std::swap(f[i], f[i + 5]); std::swap(f[i + 1], f[i + 3]); }
    }, lost, dt);
    CHECK(r.size() == 1500);
    CHECK(lost == 0);
    CHECK(increasing(r));
    CHECK(consistent(r, 4, 100, dt) == 0);

    std::puts("lost frames: 3 single frames and 1 burst of 20, 4 signals");
    r = run(4, 1500, 0, [](std::vector<focp_msg_t>& f) {
        f.erase(f.begin() + 900, f.begin() + 920);   // samples 450..459
        f.erase(f.begin() + 601);                    // second frame of sample 300
        f.erase(f.begin() + 400);                    // first frame of sample 200
        f.erase(f.begin() + 11);                     // second frame of sample 5
    }, lost, dt);
    CHECK(r.size() == 1500 - 13);
    CHECK(lost == 13);
    CHECK(increasing(r));
    CHECK(consistent(r, 4, 0, dt) == 0);

    std::puts("long gap (300 samples missing) keeps time increasing");
    r = run(1, 1200, 0, [](std::vector<focp_msg_t>& f) { f.erase(f.begin() + 500, f.begin() + 800); }, lost, dt);
    CHECK(increasing(r));
    CHECK(r.size() >= 900 - 40 && r.size() <= 900);
    std::printf("  rows %zu, lost %llu\n", r.size(), static_cast<unsigned long long>(lost));

    return TEST_RESULT();
}
