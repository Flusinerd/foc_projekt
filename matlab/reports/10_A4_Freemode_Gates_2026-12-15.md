# A4 – Gate-Pegel im Freemode, Phase A (Laborplan A4), 2026-12-15

## Frage

Bleiben im Freemode (und im READY-Zustand) beide Gates dauerhaft aus, oder entstehen Einzelpulse an den Umkehrpunkten des PWM-Zählers?

**Umsetzung in der Firmware** (`app_speed.c`, generiert aus `app_speed`, Profil `datasheet`): Im Freemode (`RateTransition12` = 1) schreibt die ADC-ISR feste Vergleichswerte in CMPA/CMPB aller drei ePWM (Konstanten `<S170>`–`<S172>`). Laut Inbetriebnahmeplan ist CMPA = 0 (INHx low) und CMPB = Periode (INLx high → GLx aus, DRV8300**DI**). Die ePWM laufen weiter. Der Freemode nutzt weder die Trip-Zone (die nur der Überstrom-Latch setzt, `hal_trip_force`) noch Software-Force (`AQCSFRC` = 0). Aktionsqualifizierer `AQCTLA = 0x90` (CAU löschen, CAD setzen), `AQCTLB = 0x900` (CBU löschen, CBD setzen), Zähler auf/ab. Weil die Vergleichswerte genau auf den Umkehrpunkten (0 bzw. TBPRD) liegen, sind Einzelpulse dort der zu prüfende Fehlerfall.

## Aufbau

- **Firmware:** Testvariante V1 (`10_A1_ISR_Laufzeit_2026-12-15.md`; PWM-Teil identisch zur normalen Firmware). PVDD ≈ 24,4 V. Der Laborplan nennt 12 V. Gemessen wurde bei 24 V, weil bei 12 V die Unterspannung (`inv.Udc_min` 17 V) den Antrieb dauerhaft in FAULT hält und Freemode bei Drehzahl dann nicht prüfbar ist.
- **Messmittel:** Siglent SDS1202X-E, Tastköpfe 10:1, Massen an PGND. CH1 = GHA. CH2 = SHA (High-Side, Vgs_H = GHA − SHA) bzw. GLA (Low-Side, Vgs_L = GLA). Normale Abtastung: Spitzenwerterfassung lässt sich per SCPI nicht einschalten (`ACQW PEAK_DETECT`/`PEAK` werden ignoriert).
- **Auswertung:** `sds_scope.ps1 diff` (CH1 − CH2 bzw. mit `-Only2` nur CH2) zählt zusammenhängende Abschnitte über 2,0 V (≤ V_GS(th),min = 2,2 V des CSD19532Q5B). Ein Gate-Puls, der den FET auch nur teilweise öffnet, dauert wegen der Treiberflanken ≥ 100 ns und ist bei 20–40 ns Abtastabstand sicher erfasst.

## Fälle und Ergebnisse

| Fall | Ablauf | Aufzeichnung | Vgs_H | Vgs_L (GLA) |
|---|---|---|---|---|
| (a) READY, Stillstand | ohne Lauf | 20 × 14 ms (50 MSa/s) bzw. 20 × 140 ms (GLA, 7 Mpts) + 60 s Flankentrigger (GHA > 7,5 V bzw. GLA > 2 V) | max 0,4 V, 0 Abschnitte, kein Trigger | max 0,16 V, 0 Abschnitte, kein Trigger |
| (b) nach DISABLE | `focp_test run 1000 20` → Soll 0 → DISABLE; Fenster 0,07–1,5 s danach | 3 × 280 ms (25 MSa/s) | max 0,4 V, 0 Abschnitte | – |
| (c) **Freemode bei 1000 1/min** | `focp_test run 1000 8 … --hb-stop 4` → Heartbeat-Timeout nach ≈ 0,5–0,9 s → FAULT 0x0080, Freemode; danach `ack` | 3 × High-Side + 3 × Low-Side, je −20…+260 ms um den Ausfall der PWM (Dropout-Trigger GHA, 200 µs), 25 MSa/s | **0 Abschnitte nach dem Trigger** (vorher 468–533 reguläre Pulse, letzter 200–216 µs vor dem Trigger) | **0 Abschnitte nach dem Trigger** (vorher 475–494, letzter 225–240 µs vor dem Trigger) |

Zu (b): `focp_test` fährt am Laufende erst den Sollwert auf 0 (Motor nach ≈ 0,7 s still) und schaltet dann ab. (b) ist daher Freemode bei praktisch stehendem Motor. Der Fall mit Drehzahl ist (c).

Zu (c): Nach dem Trigger schwingen GHA und SHA deckungsgleich mit der abklingenden Gegenspannung des auslaufenden Motors (`img/10_A4_c_hb3.png`). Das Gate bleibt aus, während sich der Brückenzweig bewegt. Alle sechs COMM-Fehler wurden erkannt (4,84–4,92 s nach Start) und mit `focp_test ack` quittiert. Danach READY ohne Fehler.

Daten: `data/10_A4/` (`a_ready_*`, `a_ready_GLA_*`, `b_auslauf*`, `c_hb_vgs*`, `d_hb_GLA*`, Laufdaten `*_lauf*.csv`). Bilder: `img/10_A4_b_auslauf1–3.png`, `img/10_A4_c_hb1–3.png`, `img/10_A4_d_hbGLA1–3.png`.

## Bewertung

- **Die Erwartung ist erfüllt:** In READY, nach DISABLE und im Freemode bei 1000 1/min bleiben GHA−SHA und GLA dauerhaft unter 2 V. Einzelpulse an den Umkehrpunkten treten nicht auf, auch nicht über ≈ 5600 PWM-Perioden (READY) bzw. ≈ 5200 Perioden nach dem Freemode-Eintritt (6 × 260 ms).
- **Einschränkungen:**
  - nur Phase A
  - Freemode nur über Heartbeat-Timeout ausgelöst, nicht über Unterspannung, Übertemperatur oder SafeState (gleiche Logik `Freemode_Or`, gleicher Pfad zu den Vergleichswerten)
  - 24 statt 12 V
  - keine Spitzenwerterfassung (Begründung oben)
- **Hinweis zur Umsetzung:** Der Freemode hängt allein daran, dass die ISR läuft und die Konstanten schreibt. Bleibt die ISR aus (z. B. ADC-Fehler), behalten die ePWM die zuletzt geschriebenen Vergleichswerte. Eine Abschaltung über Trip-Zone (`TZFRC`) oder `AQCSFRC` wäre unabhängig von der ISR. Das ist ein Vorschlag, nicht gemessen und nicht umgesetzt.

## Nebenbefund Werkzeug

`sds_scope.ps1 diff` schrieb die Abschnitts-CSV zunächst mit deutschem Dezimalkomma. Behoben (InvariantCulture). Die drei Dateien `c_hb_vgs1–3.csv` stammen aus der fehlerhaften Version und wurden per Muster eingelesen (0 Lesefehler).
