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
