function R = foc_eval_steps(file, png)
%FOC_EVAL_STEPS  Drehzahlspruenge aus einer focp_test-CSV auswerten (speed, speed_ref, iq, iq_ref).
%
%   R = foc_eval_steps('reports/data/09_Z2_Spruenge.csv', 'reports/img/09_Z2_Spruenge.png')
%
%   Je Sollwertsprung (Aenderung von speed_ref um > 100 rpm): Anfangs-/Endwert, Anstiegszeit
%   10-90 %, Ueberschwingen bezogen auf die Sprunghoehe, Ausregelzeit in ein +-5-%-Band der
%   Sprunghoehe (dauerhaft), bleibende Abweichung (Mittel der letzten 1 s vor dem naechsten Sprung)
%   und Std der Drehzahl dort, iq-Spitzenwert. Anstieg, Ueberschwingen und Ausregelzeit auf der
%   ueber 10 ms gemittelten Drehzahl (sonst bestimmt das Messrauschen das Band).

T = readtable(file, 'Delimiter', ';', 'VariableNamingRule', 'preserve');
t = T.t_s; n = T.speed_rpm; r = T.speed_ref_rpm; iq = T.iq_A;
dt = median(diff(t)); w = max(1, round(0.010 / dt));
nf = movmean(n, w);     % 10 ms Mittelwert gegen das Messrauschen (Std ~13-27 rpm)
k = find(abs(diff(r)) > 100) + 1;
k = [k; numel(t) + 1];
R = struct('t0', {}, 'from', {}, 'to', {}, 't_rise', {}, 'overshoot', {}, 't_settle', {}, ...
           'err_mean', {}, 'n_std', {}, 'iq_peak', {});
fprintf('%s\n', file);
fprintf('%8s %7s %7s %9s %9s %9s %9s %8s %8s\n', 't0/s', 'von', 'nach', 'tr/ms', 'ueber/%', 'ts/ms', 'e/rpm', 'std', 'iq^/A');
for j = 1:numel(k) - 1
    i0 = k(j); i1 = k(j + 1) - 1;
    from = r(i0 - 1); to = r(i0); h = to - from;
    seg = i0:i1; ts = t(seg) - t(i0); ns = nf(seg);
    last = seg(t(seg) > t(i1) - 1);
    p10 = from + 0.1 * h; p90 = from + 0.9 * h;
    a = find(sign(h) * (ns - p10) >= 0, 1); b = find(sign(h) * (ns - p90) >= 0, 1);
    tr = NaN; if ~isempty(a) && ~isempty(b), tr = 1000 * (ts(b) - ts(a)); end
    os = 100 * max(0, max(sign(h) * (ns - to))) / abs(h);
    out = find(abs(ns - to) > 0.05 * abs(h), 1, 'last');
    tsl = NaN; if ~isempty(out) && out < numel(ns), tsl = 1000 * ts(out + 1); elseif isempty(out), tsl = 0; end
    R(j).t0 = t(i0); R(j).from = from; R(j).to = to; R(j).t_rise = tr; R(j).overshoot = os;
    R(j).t_settle = tsl; R(j).err_mean = mean(n(last)) - to; R(j).n_std = std(n(last));
    R(j).iq_peak = max(abs(iq(seg)));
    fprintf('%8.2f %7.0f %7.0f %9.1f %9.1f %9.1f %9.1f %8.1f %8.2f\n', R(j).t0, from, to, tr, os, tsl, ...
        R(j).err_mean, R(j).n_std, R(j).iq_peak);
end
if nargin > 1 && ~isempty(png)
    f = figure('Visible', 'off', 'Position', [0 0 900 550]);
    subplot(2, 1, 1); plot(t, r, 'k--', t, n); grid on; ylabel('rpm'); legend('Soll', 'Ist', 'Location', 'best');
    title('Drehzahlspruenge (Iq\_min = 0: Abwaertsspruenge laufen frei aus)');
    subplot(2, 1, 2); plot(t, T.iq_ref_A, 'k--', t, iq); grid on; ylabel('i_q / A'); xlabel('t / s');
    legend('i_q Soll', 'i_q Ist', 'Location', 'best');
    exportgraphics(f, png); close(f);
    fprintf('Bild: %s\n', png);
end
end
