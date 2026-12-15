function foc_prep_idref(model, id_ref_A)
%FOC_PREP_IDREF  Testvariante (Laborplan B2): fester d-Strom-Sollwert statt Id_ref = 0.
%
%   foc_codegen('app_speed', @(m) foc_prep_idref(m, 2))             nur Code erzeugen
%   foc_flash('app_speed', 'FREIGABE', @(m) foc_prep_idref(m, 2))   nach Freigabe flashen
%
%   Nur im Speicher: Der Link von <model>/Speed Control wird deaktiviert und die Konstante
%   Speed Control/Id_ref (PU, fixdt(1,32,17)) auf id_ref_A / PU_System.I_base gesetzt.
%   Der Sollwert gilt ab dem ENABLE; der Strom beginnt bei 0 -> Sprungantwort des d-Reglers.
%   Hintergrund: Der FOCP-Parameter cur.Id_ref ist in der Firmware nicht verdrahtet (B2, 2026-12-15).
%   Danach Standardfirmware wieder flashen.

if nargin < 2 || ~isscalar(id_ref_A) || ~isfinite(id_ref_A) || abs(id_ref_A) > 5
    error('foc:idref', 'id_ref_A muss eine Zahl mit |id_ref_A| <= 5 A sein.');
end
sc = [model '/Speed Control'];
blk = [sc '/Id_ref'];
pu = evalin('base', 'PU_System');
if ~isfield(pu, 'I_base'), error('foc:idref', 'PU_System.I_base fehlt.'); end
fprintf('foc_prep_idref: %s\n  vorher:  LinkStatus=%s, Value=%s, I_base=%.6g A\n', blk, ...
    get_param(sc, 'LinkStatus'), get_param(blk, 'Value'), pu.I_base);
if ~strcmp(get_param(blk, 'BlockType'), 'Constant') || ~strcmp(get_param(blk, 'Value'), '0')
    error('foc:idref', 'Erwartet: Konstante mit Value 0 in %s.', blk);
end
set_param(sc, 'LinkStatus', 'inactive');
set_param(blk, 'Value', sprintf('%.9g', id_ref_A / pu.I_base));
fprintf('  nachher: LinkStatus=%s, Value=%s (= %.3g A)\n', get_param(sc, 'LinkStatus'), ...
    get_param(blk, 'Value'), id_ref_A);
end
