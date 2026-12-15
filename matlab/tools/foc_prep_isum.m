function foc_prep_isum(model, i_sum_max)
%FOC_PREP_ISUM  Testvariante fuer die Stromsummen-Abschaltung (Laborplan A5), nur im Speicher.
%
%   foc_codegen('app_speed', @(m) foc_prep_isum(m, 0.5))
%   foc_flash('app_speed', 'FREIGABE', @(m) foc_prep_isum(m, 0.5))
%
%   Setzt ctrl_limits.I_sum_max im Base Workspace (Schwelle fuer |ia + ib + ic| ueber 1 ms,
%   firmware/focp_c28x.c, Trip TRIP_SUM). Default 3 A (config/foc_config.m). Das Modell selbst
%   wird nicht geaendert; foc_codegen/foc_flash schliessen es ohne Speichern.
%   Ausloesewerte danach mit host/tools/ccs_read_trip_diag.js (Adressen aus app_speed.map).

if nargin < 2 || isempty(i_sum_max), error('foc:isum', 'i_sum_max angeben (A).'); end
cl = evalin('base', 'ctrl_limits');
fprintf('foc_prep_isum: %s\n  vorher:  ctrl_limits.I_sum_max = %g A\n', model, cl.I_sum_max);
evalin('base', sprintf('ctrl_limits.I_sum_max = %.6g;', i_sum_max));
cl = evalin('base', 'ctrl_limits');
fprintf('  nachher: ctrl_limits.I_sum_max = %g A (nur Base Workspace, Modell unveraendert)\n', cl.I_sum_max);
end
