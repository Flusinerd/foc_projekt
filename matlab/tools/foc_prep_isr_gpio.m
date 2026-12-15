function foc_prep_isr_gpio(model, gpio)
%FOC_PREP_ISR_GPIO  Testvariante V1 (Laborplan A1): GPIO am Anfang der Strom-ISR setzen, am Ende loeschen.
%
%   foc_codegen('app_speed', @(m) foc_prep_isr_gpio(m))             nur Code erzeugen
%   foc_flash('app_speed', 'FREIGABE', @(m) foc_prep_isr_gpio(m))   nach Freigabe flashen
%   foc_prep_isr_gpio(model, gpio)    gpio: Nummer 0..168 (Default 39, J3, MCU-Pin 86, Labor 2026-12-15)
%
%   Nur im Speicher: Der Link von <model>/Torque Controller (Inhalt der ADC-ISR) wird deaktiviert,
%   darin zwei Digital-Output-Bloecke: Setzen (Konstante 1, Prioritaet -1e6) und Loeschen
%   (datenabhaengig vom Eingang von Output, siehe unten). Die Reihenfolge im erzeugten Code
%   (Setzen zuerst, Loeschen nach ePWM/CMPSS) nach dem Build in app_speed.c pruefen (GPIOxx).
%   Das Modell wird danach ohne Speichern geschlossen.
%   Nicht erfasst: Prolog/Epilog der ISR (Kontextsicherung, PIE-Quittung), Rate-Transition-Kopien
%   vor dem Torque Controller und die Integrator-Updates danach; zusammen einige 10 Takte.

if nargin < 2 || isempty(gpio), gpio = 39; end
if gpio < 0 || gpio > 168 || gpio ~= round(gpio), error('foc:isrgpio', 'Ungueltige GPIO-Nummer.'); end
grp = sprintf('GPIO%d~GPIO%d', 8 * floor(gpio / 8), 8 * floor(gpio / 8) + 7);
tc = [model '/Torque Controller'];
bit = mod(gpio, 8);
fprintf('foc_prep_isr_gpio: %s\n  vorher:  LinkStatus=%s, ISR-GPIO-Bloecke: %d\n', tc, ...
    get_param(tc, 'LinkStatus'), numel(find_system(tc, 'SearchDepth', 1, 'Regexp', 'on', 'Name', '^ISR_GPIO')));
% Belegung pruefen: kein anderer Digital-Output auf demselben Bit
d = find_system(model, 'LookUnderMasks', 'all', 'FollowLinks', 'on', 'MaskType', 'F2838x GPIO Digital Output');
for k = 1:numel(d)
    if strcmp(get_param(d{k}, 'GPIO_Number'), grp) && ...
       strcmp(get_param(d{k}, sprintf('GPIO_Bit%d', bit)), 'on')
        error('foc:isrgpio', 'GPIO%d ist bereits belegt: %s', gpio, d{k});
    end
end
set_param(tc, 'LinkStatus', 'inactive');
gpioArgs = {'GPIO_Number', grp, 'GPIO_Bit0', 'off', sprintf('GPIO_Bit%d', bit), 'on', ...
    sprintf('GPIO_BIT%d_Toggle', bit), 'off'};
% Setzen: Konstante 1, hoechste Prioritaet -> erste Anweisung im Torque Controller
add_block('simulink/Sources/Constant', [tc '/ISR_GPIO_Set_Val'], 'Value', '1', 'OutDataTypeStr', 'boolean', ...
    'SampleTime', '-1', 'Priority', '-1000000', 'Position', [-200, 20, -170, 50]);
add_block('c2838xlib/Digital Output', [tc '/ISR_GPIO_Set'], gpioArgs{:}, 'Priority', '-1000000', ...
    'Position', [-120, 20, -40, 50]);
add_line(tc, 'ISR_GPIO_Set_Val/1', 'ISR_GPIO_Set/1');
% Loeschen: Prioritaet allein reicht nicht (Bloecke mit Prioritaet laufen vor denen ohne,
% 10_V1-Befund). Daher datenabhaengig vom Eingang des Blocks Output (ePWM/CMPSS-Schreiben):
% min(duty) < -1e30 ist immer falsch -> GPIO wird geloescht. Output bekommt Prioritaet 999999,
% der Loeschblock 1000000 -> Loeschen nach den ePWM-Zugriffen.
out = [tc '/Output'];
pc = get_param(out, 'PortConnectivity');
src = pc(1).SrcBlock; srcPort = pc(1).SrcPort + 1;
srcName = get_param(src, 'Name');
fprintf('  Output/1 kommt von %s/%d, Output Priority vorher="%s"\n', srcName, srcPort, get_param(out, 'Priority'));
set_param(out, 'Priority', '999999');
add_block('simulink/Signal Attributes/Data Type Conversion', [tc '/ISR_GPIO_Clr_DTC'], ...
    'OutDataTypeStr', 'single', 'Priority', '1000000', 'Position', [-330, 100, -290, 130]);
add_block('simulink/Math Operations/MinMax', [tc '/ISR_GPIO_Clr_Min'], 'Function', 'min', 'Inputs', '1', ...
    'Priority', '1000000', 'Position', [-270, 100, -240, 130]);
add_block('simulink/Sources/Constant', [tc '/ISR_GPIO_Clr_Lim'], 'Value', '-1e30', 'OutDataTypeStr', 'single', ...
    'SampleTime', '-1', 'Priority', '1000000', 'Position', [-270, 150, -240, 170]);
add_block('simulink/Logic and Bit Operations/Relational Operator', [tc '/ISR_GPIO_Clr_Cmp'], 'Operator', '<', ...
    'OutDataTypeStr', 'boolean', 'Priority', '1000000', 'Position', [-200, 100, -170, 140]);
add_block('c2838xlib/Digital Output', [tc '/ISR_GPIO_Clr'], gpioArgs{:}, 'Priority', '1000000', ...
    'Position', [-120, 100, -40, 130]);
add_line(tc, sprintf('%s/%d', srcName, srcPort), 'ISR_GPIO_Clr_DTC/1', 'autorouting', 'on');
add_line(tc, 'ISR_GPIO_Clr_DTC/1', 'ISR_GPIO_Clr_Min/1');
add_line(tc, 'ISR_GPIO_Clr_Min/1', 'ISR_GPIO_Clr_Cmp/1');
add_line(tc, 'ISR_GPIO_Clr_Lim/1', 'ISR_GPIO_Clr_Cmp/2');
add_line(tc, 'ISR_GPIO_Clr_Cmp/1', 'ISR_GPIO_Clr/1');
fprintf(['  nachher: LinkStatus=%s, GPIO%d: Set (Prio -1e6, Konstante 1), Clr (Prio +1e6, ' ...
         'min(%s) < -1e30), Output Priority=%s\n'], get_param(tc, 'LinkStatus'), gpio, srcName, ...
    get_param(out, 'Priority'));
end
