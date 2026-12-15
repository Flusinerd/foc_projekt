function foc_prep_hallsync(model)
%FOC_PREP_HALLSYNC  Testvariante V3 (Laborplan B5): Hall-Eingaenge GPIO24..26 ohne Qualifikation.
%
%   foc_codegen('app_speed', @(m) foc_prep_hallsync(m))             nur Code erzeugen
%   foc_flash('app_speed', 'FREIGABE', @(m) foc_prep_hallsync(m))   nach Freigabe flashen
%
%   Nur im Speicher: GPIO24..26 von "Qualification using n samples" (foc_hall_qualification)
%   auf "Synchronize to SYSCLKOUT only" zurueck (Stand vor HW10), sonst identisch zum Endstand. QualPRD bleibt
%   (gilt auch fuer GPIO27..31). Das Modell wird ohne Speichern geschlossen.
%   Danach Standardfirmware wieder flashen.

cs = getActiveConfigSet(model);
keys = {'GPIO24_31.GPIOQualSel24', 'GPIO24_31.GPIOQualSel25', 'GPIO24_31.GPIOQualSel26'};
before = cellfun(@(k) num2str(codertarget.data.getParameterValue(cs, k)), keys, 'UniformOutput', false);
fprintf('foc_prep_hallsync: vorher  %s\n', strjoin(strcat(keys, '=', before), ', '));
for k = 1:numel(keys), codertarget.data.setParameterValue(cs, keys{k}, 'Synchronize to SYSCLKOUT only'); end
after = cellfun(@(k) num2str(codertarget.data.getParameterValue(cs, k)), keys, 'UniformOutput', false);
fprintf('foc_prep_hallsync: nachher %s\n', strjoin(strcat(keys, '=', after), ', '));
end
