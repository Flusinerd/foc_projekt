# Sicherheitsfunktionen im Lauf: Kommunikationsausfall, SafeState (2026-12-01)

Stand: normale Firmware (Überstrom 15 A), Profil `datasheet`, Motor ohne Last, PVDD 24,4 V.

## Kommunikationsausfall (Heartbeat-Timeout)

Ablauf: `focp_test run 1000 8 speed,speed_ref,iq,iq_ref 10 ... --freigabe --hb-stop 4`. Das Programm schaltet 4 s nach ENABLE die HEARTBEAT-Rahmen ab (neue Option `--hb-stop`) und sendet sonst nichts mehr. `comm.timeout_ms` = 500.
Daten: `data/09_S_Comm.csv` (261 von 13 000 Abtastungen verloren).

| Ereignis | Zeit |
|---|---|
| Lebenszeichen abgeschaltet | 4,32 s |
| STATUS meldet **„Kommunikations-Timeout“ (0x0080)**, Zustand FAULT | 4,85 s (+0,53 s) |
| i_q fällt auf 0 (Telemetrie, 10-ms-Mittel) | ≈ 4,93 s (≈ +0,6 s) |
| gemessene Drehzahl < 50 rpm | ≈ 5,24 s (+0,31 s nach Stromabschaltung). Unter ≈ 300 rpm zeigt die Drehzahlmessung 0, der tatsächliche Auslauf dauert länger |

**Bewertung:** Die Firmware erkennt den Verbindungsausfall und schaltet in den Freilauf, ohne Moment. Die Reaktionszeit von ≈ 0,5–0,6 s ergibt sich aus Timeout (500 ms) plus Abstand der Lebenszeichen (100 ms) und STATUS-Takt (100 ms). Freigabe ist danach erst nach ACK möglich.

## SafeState

Im Aufbau gibt es **keinen SafeState-Taster mehr**. Ein Lauf von 30 s mit 1000 rpm (`data/09_S_SafeState.csv`) zeigte erwartungsgemäß keine Auslösung.

Entscheidung des Menschen (2026-12-01): Der Taster wird aus Dokumentation und Abläufen genommen. Firmware, Modell und MIL-Test `SafeState_SW_ANF_03` bleiben unverändert. Der Eingang GPIO30 ist im Aufbau inaktiv. Not-Aus ist das Abschalten des Labornetzteils (AGENTS.md, Sicherheitsrahmen).

Der Sicherheitsdialog von FOC Studio vor der ersten Freigabe fragt auf Anweisung des Menschen jetzt „Der Ausgang des Netzteils lässt sich sofort abschalten (Not-Aus)“ statt des Tasters ab (`host/studio/ControlPanel.cpp`, Übersetzung, `docs/Installation.md`). Die Fehlermeldung „SafeState-Taster betätigt“ bleibt, weil die Firmware den Eingang weiterhin auswertet.

## Unterspannung (2026-12-01)

Logik (Modell der MA, unverändert; im erzeugten Code `<S92>/Compare`): Udc wird auf ganze Volt gerundet, **Unterspannung bei ≤ 17 V**, also bei Udc < 17,5 V laut Firmware. Takt des Input Controllers 0,2 s. **Keine Hysterese.** Folge: Freemode und Fehlerbit 0x0004 im STATUS.

Ablauf: Motor steht, `focp_test watch 300` (STATUS alle 0,5 s), Protokoll `data/09_U_Unterspannung_watch.txt`. Der Mensch fährt am Netzteil 24 → 18 V (kurz halten) → 17,5 V (20 s halten) → 16,1 V (≈ 10 s halten) → 24 V.

| Abschnitt | Udc laut Firmware | Fehler |
|---|---|---|
| 18 V und 17,5 V am Netzteil (t = 30–64 s) | 17,66 … 20,84 V | keiner |
| Unterspannung gesetzt (t = 64,8 s) | 17,44 V (vorher 17,72 V) | **0x0004 „Unterspannung“** |
| 16,1 V am Netzteil (t = 64,8–86 s) | 16,18 … 17,50 V | 0x0004 durchgehend |
| Unterspannung zurückgesetzt (t = 86,3 s) | 17,83 V (vorher 17,50 V) | keiner |

**Bewertung:**
- Die Unterspannung wird bei einer gemessenen Spannung von ≈ 17,5 V gesetzt und wieder gelöscht, und zwar selbstständig, ohne ACK.
- Die Firmware misst ≈ 0,3 V zu viel (Überspannungstest). Die Schwelle liegt an den Klemmen also bei ≈ 17,2 V. Bei 17,5 V am Netzteil (gemessen ≈ 17,8 V) wurde noch keine Unterspannung erkannt. Das passt dazu.
- Obwohl es keine Hysterese gibt, hat die Meldung in diesem Versuch nicht geflattert: je ein Wechsel in jede Richtung. Bei langsam schwankender Spannung genau an der Schwelle ist Flattern aber möglich, da Udc um ±0,5 V rauscht. Eine Hysterese wie beim Überspannungsschutz (`ctrl_limits.Udc_hyst`) wäre ein möglicher Folgeschritt (Modelländerung im Input Controller).
