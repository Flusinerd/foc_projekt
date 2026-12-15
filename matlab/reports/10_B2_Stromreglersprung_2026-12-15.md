# B2 – Sprung des Stromreglers (Laborplan B2), 2026-12-15

**Ergebnis:**
- Mit der Standardfirmware nicht messbar: `cur.Id_ref` wirkt auf dem Antrieb nicht.
- Mit Testvariante (Id_ref fest 2 A):
  - i_d erreicht 50 % nach ≈ 0,2 ms und 90 % nach ≈ 1,2 ms, ohne Überschwingen, Endwert 2,00 A.
  - Damit langsamer als die Auslegung (≈ 330 µs für 10–90 %).
  - Effektive Streckenwerte im Stillstand: L_eff ≈ 80 µH, R_eff ≈ 0,09 Ω.

## Ansatz

i_d-Sprung im Stillstand, ohne den Rotor zu blockieren: `cur.Id_ref` vorher per FOCP auf 1 bzw. 2 A setzen (nur im RAM), dann `focp_test run 0 1 … --freigabe`. Beim ENABLE sollte i_d,ref von 0 auf den Sollwert springen. Danach wurde `cur.Id_ref` jedes Mal wieder auf 0 A gesetzt und geprüft. Alle Läufe vom Menschen freigegeben, kein Fehler.

## Befund: `cur.Id_ref` ist in der Firmware nicht verdrahtet

- Der Parameter ist im Protokoll definiert (`protocol/include/focp/focp_params.def`, 0x0312) und wird angenommen und zurückgelesen.
- Verwendet wird er nur in der Host-Simulation (`host/core/src/VirtualDrive.cpp:350`).
- Im Modell gibt Speed Control `IdqRef_PU = [0, Iq_ref]` aus. Id_ref = 0 ist fest eingetragen (`docs/Firmware-Ueberblick_CarPediem.md`, Abschnitt Regelstruktur).
- Damit ist es nach `spd.ramp` (B3) der zweite Parameter, den die Firmware annimmt, aber nicht verwendet.

**Messung, die das bestätigt** (Lauf 3, Telemetrie `id` mit 10 kHz, Host nach Behebung des Sortierfehlers, Daten `data/10_B2_v2/`):

| Sollwert `cur.Id_ref` | i_d gesperrt (0–0,25 s) | i_d freigegeben (0,5–1,4 s) |
|---|---|---|
| 1 A (5 Läufe) | 0,597…0,606 A | −0,011…+0,015 A |
| 2 A (5 Läufe) | 0,602…0,604 A | −0,012…+0,004 A |

Freigegeben regelt der Antrieb i_d auf 0, unabhängig vom Sollwert. Die 0,6 A im gesperrten Zustand sind kein Strom. Ohne PWM tastet der ADC die Shunts in einem anderen Zustand ab, der Wert ist ein Messartefakt. Der Wechsel von 0,6 A auf 0 beim ENABLE (innerhalb ≈ 0,3–1 ms, Rauschen σ ≈ 0,2 A) ist deshalb kein Sprung des Reglers und wird nicht ausgewertet.

## Frühere Versuche desselben Tages (zurückgezogen)

- **Lauf 1:** Telemetrie mit 10 kHz, Daten `data/10_B2/`. Unbrauchbar wegen des Sortierfehlers im Host. Ohnehin ohne i_d-Sprung.
- **Lauf 2:** Oszilloskop an ISENA (J1.18), 5 × „2 A“, Daten `data/10_B2_scope/`, Bild `img/10_B2_isena_2A.png`. Die gesehenen Pegeländerungen von 0,8–2,2 mV beim ENABLE sind **kein** i_d-Sprung. Sie stammen vom Einschalten der PWM. Die früher an dieser Stelle notierte Einschwingzeit von ≈ 0,3 ms ist ungültig.

## Host-Fehler behoben (gleicher Tag)

`fochost::Device::handleTelem` setzt die Abtastungen jetzt je 8-Bit-Folgenummer zusammen und gibt sie über ein Umsortierfenster von 32 Abtastungen in der richtigen Reihenfolge aus. Verlorene Abtastungen werden als Lücke mit korrekter Zeit gezählt.

- Ursache: Die Firmware sendet aus den CAN-Objekten 4…9. Der Controller sendet wartende Objekte nach ihrer Nummer, nicht nach ihrem Alter. Dadurch kommen die Rahmen vertauscht an.
- Test: `host/tests/test_telem_order.cpp`. Alle 6 Host-Tests bestanden.
- Bei 10 kHz mit einem Signal gehen weiterhin ≈ 28 % der Abtastungen verloren, meist 3–4 am Stück. Das ist die Grenze von Bus bzw. Sendepuffer.
- Eine Lücke von mehr als 256 Abtastungen lässt sich mit der 8-Bit-Folgenummer grundsätzlich nicht vollständig zählen.

## Messung mit Testvariante (Id_ref = 2 A fest)

**Variante:** `matlab/tools/foc_prep_idref.m` löst nur im Speicher den Link von Speed Control und setzt die Konstante `Speed Control/Id_ref` auf 2 A / I_base = 0,0357 PU. Im erzeugten Code steht `Id_ref_Value = 4680` (fixdt(1,32,17)), Protokolle `10_V_idref_codegen.log` und `10_V_idref_flash.log`.

Im gesperrten Zustand (Freemode) setzt der erzeugte Code die Integratoren des Stromreglers zurück und hält seine Ausgänge fest. Beim ENABLE startet der Regler deshalb bei 0. Der Sollwert ist schon vorher 2 A, also springt i_d,ref beim ENABLE von 0 auf 2 A.

**Ablauf:**
- 10 Läufe `run 0 1 id 2 … --freigabe` (Stillstand, 1 s, Telemetrie 10 kHz), alle vom Menschen freigegeben, kein Fehler.
- Danach Standardfirmware zurückgeflasht (`10_Standard_flash2.log`), Antrieb READY.
- Daten: `data/10_B2_v3/id_2A_1–10.csv`.

**Ergebnis:**
- Endwert 2,003–2,008 A (10–500 ms nach ENABLE), Rauschen σ ≈ 0,18 A.
- Vor dem ENABLE zeigt die Telemetrie ≈ 0,18 A. Wie in Lauf 3 ist das ein Messartefakt ohne PWM, hier mit einem anderen Wert.
- **Der Verlauf ist nicht erster Ordnung.** i_d steigt in ≈ 0,4 ms auf ≈ 80 %. Den Rest legt er in einem langsamen Ausläufer über ≈ 2 ms zurück. Kein Überschwingen.
- Weil die Flanke schnell ist und Telemetrie-Lücken von 3–4 Abtastungen häufig sind, fällt die 50-%-Kreuzung bei 8 von 10 Läufen in eine Lücke. Deshalb wird nicht je Lauf abgelesen, sondern angepasst.

**Anpassung:** Der Regelkreis wird als PI-Regler mit den Firmwarewerten Kp = 0,255 V/A und Ki = 150 V/(A·s) an einer R-L-Strecke mit Totzeit T_d modelliert. Gemeinsame Parameter R und L für alle Läufe, ENABLE-Zeitpunkt je Lauf frei, Fenster −3…+5 ms um die Flanke, 10 Läufe. Skript `b2_fit2.ps1` (Scratchpad).

| T_d | L_eff | R_eff | 50 % | 90 % | 95 % |
|---|---|---|---|---|---|
| 25 µs | 70 µH (60–80) | 0,08 Ω | 185 µs | 1,10 ms | 2,4 ms |
| 50 µs | 80 µH (75–90) | 0,09 Ω | 198 µs | 1,27 ms | 2,6 ms |
| 75 µs | 85 µH (75–95) | 0,09 Ω | 196 µs | 1,15 ms | 2,5 ms |
| 100 µs | 100 µH (90–110) | 0,10 Ω | 225 µs | 1,26 ms | 2,6 ms |

Die Rest-Standardabweichung ist bei allen Totzeiten 0,171 A und entspricht dem Messrauschen. Das Modell beschreibt die Daten also vollständig. Die Totzeit selbst ist aus diesen Daten nicht bestimmbar. Klammern: Bereich mit SSE-Anstieg ≤ 2,3 σ² (≈ 68 % für 2 Parameter).

## Bewertung

- **Langsamer als ausgelegt:** Die Auslegung erwartet f_c ≈ 1,06 kHz, also erster Ordnung 10–90 % in ≈ 330 µs. Gemessen: 50 % nach ≈ 0,2 ms, 90 % erst nach ≈ 1,2 ms.
- **Zwei Ursachen, beide stecken in den effektiven Werten:**
  1. **L_eff ≈ 80 µH**, das ist das 2,6-Fache des gemessenen Ld = 30,7 µH (B7). Der schnelle Teil verhält sich also so, als wäre die Verstärkung Kp/L um den Faktor ≈ 2,5 kleiner. Die effektive Durchtrittsfrequenz liegt bei ≈ 0,255 / 80 µH ≈ 3 200 s⁻¹ ≈ 0,5 kHz.
  2. **R_eff ≈ 0,09 Ω**, das ist das Vierfache des Auslegungswerts Rs = 0,0225 Ω. Die Nullstelle des PI-Reglers (Ki/Kp = 588 s⁻¹) kürzt den Streckenpol R/L dann nicht mehr. Daraus entsteht der langsame Ausläufer mit ≈ 1/588 s ≈ 1,7 ms.
- **Wahrscheinliche Erklärung (nicht getrennt nachgewiesen):** Im Stillstand braucht i_d = 2 A nur ≈ 2 A · 0,09 Ω ≈ 0,2 V.
  - Der Spannungsfehler durch die Totzeit liegt in derselben Größenordnung: ≈ Udc · t_tot · f_PWM ≈ 24 V · 250 ns · 20 kHz ≈ 0,12 V. Die Totzeit stammt aus A3 (Lücke 64–122 ns plus Schaltzeiten).
  - Hinzu kommen Zuleitungen, Rds_on und Shunts in R_eff.
  - Ein kleiner Arbeitspunkt bildet die Kleinsignal-Auslegung deshalb nicht ab. Die Anpassung kann L-Fehler und Verstärkungsfehler im Spannungspfad nicht unterscheiden.
- **Für die Regelung praktisch:** Kein Überschwingen, stationär genau (2,00 A), stabil. Für den Drehzahlregler (Durchtritt einige 10 Hz) ist ein Stromkreis mit ≈ 0,5 kHz und Ausläufer unkritisch.
- **Nächste Schritte, falls nötig:**
  - B2 mit größerem Sprung (z. B. 5 A) und bei Drehzahl wiederholen.
  - Ki/Kp auf das gemessene R_eff/L abstimmen.
  - Totzeitkompensation prüfen.
