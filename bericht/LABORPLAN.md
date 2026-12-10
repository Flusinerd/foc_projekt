# Laborplan für den Abschluss des Projektberichts

*Stand 10.12.2026. Zusammengestellt aus `PEER_REVIEW.md` (M/m-Nummern), den offenen Punkten in Kap. 7, 9 und 11 und der Literaturprüfung. Reihenfolge = Priorität.*

## Vorbereitung am Rechner (vor dem Labor)

Diese Firmware-Varianten vorher bauen (über `foc_flash` mit Testfunktion, ohne das Modell zu speichern), damit im Labor nur noch geflasht wird:

| Variante | Änderung | für Punkt |
|---|---|---|
| **V1 ISR-Zeit** | Ein freier GPIO wird am Anfang der Strom-ISR gesetzt und am Ende gelöscht | A1 |
| **V2 Peak-Hold** | Variable mit dem größten \|i\| seit dem letzten Quittieren, per JTAG oder FOCP lesbar | A5, C5 |
| **V3 ohne Hall-Qualifikation** | Qualifikation auf „synchron“, sonst identisch zum Endstand | B5 |
| **V4 Sektorzeiten** | eCAP-Zeitstempel je Hall-Flanke in einen Ringpuffer (oder Telemetriesignal „Sektordauer“) | B4 |

Außerdem: in `focp_test` eine Sprungfolge mit **kleinen** Sprüngen anlegen (B1) und je ein Skript für die Komparator-Register (A2) und die PLL-/Stack-Prüfung (C3, C4) per JTAG bereithalten (`ccs_read_*_noreset.js` als Vorlage).

**Im Labor ablesen und fotografieren (für das Literaturverzeichnis):**
- Typenschild des Motors: vollständige Bezeichnung (z. B. „ECI 63.60-K1-…“) und Sachnummer → passendes ebm-papst-Datenblatt für `ebmpapst_eci6360`; außerdem **Nennstrom und Nennmoment** notieren (Review m2: Bericht nennt 17,6 A, Lauf B in Kap. 5 impliziert ≈ 25 A)
- Am Build-Rechner: Version des mit dem C2000 Blockset gelieferten TI-Compilers und der C2000Ware notieren (Review §4, Kap. 7.3.4)
- **Für jede Messung** den Commit-Hash bzw. Tag der geflashten Firmware im Messprotokoll festhalten (Review §4)
- ~~MOSFET-Typ~~ erledigt: laut Stückliste SLVC817 CSD19532Q5B, V_GS(th) = 2,2–3,2 V

Messmittel notieren (Typ, Genauigkeitsklasse): Oszilloskop TDS2024B, Tastköpfe, Multimeter, Netzteil. Für A3 ein **Differenztastkopf** oder zwei Kanäle mit Math-Funktion (CH1 − CH2).

---

## A. Sicherheit und Pflicht für den Abschluss

### A1 Laufzeit der Strom-ISR (entscheidet σ, M8 und m7)
- **Ziel:** Ist die ISR (ab ADC-Interrupt bis Ende) kürzer als 25 µs? Dann gilt T_d = ½·T_s, sonst 1,5·T_s. Zugleich CPU-Last belegen.
- **Durchführung:** V1 flashen, GPIO am Oszilloskop, dazu GLA als Zeitbezug. Bei Stillstand, 1000 und 2500 1/min jeweils Pulsbreite (Mittel und Maximum, „Persistence“) ablesen.
- **Für den Bericht:** Pulsbreite, Anteil an 50 µs, Bild. Kap. 5.1: σ mit Schröder/Böcker S. 672 begründen; Kap. 8.4.1: „Laufzeit wurde nicht gemessen“ ersetzen.

### A2 Hardware-Überstrompfad: welches Signal vergleicht CMPSS3? (offener Befund Kap. 9.4)
- **Durchführung:**
  1. Eingangsauswahl von CMPSS3 und ggf. analoger Mux per JTAG auslesen (Register im TRM, Kap. 22.8 / Analog-Subsystem 19.3).
  2. ISENA und ISENB am Steckverbinder mit dem Oszilloskop messen, während 1 A Gleichstrom in Phase A bzw. B fließt (wie die frühere Polaritätsmessung).
  3. Mit abgesenkter Schwelle (≈ 3 A, Testvariante) prüfen, bei Strom in **welcher** Phase die Latch-Bits setzen.
- **Für den Bericht:** Zuordnung klar benennen; falls falsch: Kanal korrigieren oder als offenen Hardwarepunkt mit Messbeleg führen.

### A3 Totzeit und mögliche Brückenkurzschlüsse (Kap. 7.1.4, m11)
- **Durchführung:** GHA **gegen SHA** (differenziell) und GLA gegen PGND bei 24 V, 1000 1/min, beide Umschaltrichtungen mit 50–250 ns/div. Optional zusätzlich DC-Strom des Netzteils bei 0 % / 100 % Totzeit-Erhöhung vergleichen.
- **Bewertung:** Überlappen sich Gate-Spannungen oberhalb der MOSFET-Schwellspannung? Bestückt sind CSD19532Q5B mit V_GS(th) = 2,2–3,2 V; die bisherige Messung zeigt GLA bei 3–4 V, wenn GHA steigt – die Überlappung ist also wahrscheinlich.
- **Konsequenz:** Wenn ja oder unklar: zusätzliche ePWM-Totzeit 100–200 ns einstellen und erneut messen.

### A4 Gate-Pegel im Freemode (Kap. 7.3.4, m12)
- **Durchführung:** Bei kleiner Zwischenkreisspannung (z. B. 12 V) Freemode aktiv, GHA–SHA und GLA aufnehmen, Zeitbasis über mehrere PWM-Perioden.
- **Erwartung:** Beide Gates dauerhaft aus, keine Einzelpulse an den Umkehrpunkten.

### A5 Stromsummen-Abschaltung auslösen (Kap. 9.6, 11.2)
- **Durchführung:** Grenze testweise absenken (z. B. 0,5 A) oder einen Strompfad künstlich verstimmen (Offset per Parameter); Auslösung und Fehlermeldung in FOC Studio dokumentieren. Mit V2 den auslösenden Wert festhalten.

---

## B. Nachweis der Reglerauslegung und Messaussagen

### B1 Kleinsignalsprünge Drehzahl (M2)
- **Durchführung:** Sprünge 1000 → 1100 → 1000 1/min (und 2000 → 2100), so dass i_q **nicht** an 5,6 A geht. Telemetrie 2 kHz: Drehzahl, Sollwert, i_q,ref.
- **Auswertung:** Überschwingen, Anstiegszeit, Ausregelzeit gegen die Erwartung (≈ 13,5 % Überschwingen, Maximum bei t ≈ 4/ω_c ≈ 127 ms für f_c = 5 Hz).

### B2 Stromregler-Sprung (M2, M7)
- **Durchführung:** Motor festhalten oder sehr kleine Sollwerte; i_d-Sollwertsprung (z. B. 0 → 1 A) oder i_q-Sprung bei blockiertem Rotor, Telemetrie mit Teiler 1–2 (20/10 kHz), nur 2 Signale.
- **Auswertung:** Anstiegszeit gegen f_c ≈ 1,06 kHz (bzw. höher, falls σ kleiner).

### B3 Trägheitsmoment J und Reibmoment
- **Durchführung:** (a) Hochlauf an der Stromgrenze (Anstieg 0 → 1000 1/min, i_q bekannt), (b) Auslaufversuch aus 2500 1/min im Freemode.
- **Auswertung:** J aus dω/dt = (K_t·i_q − M_R)/J; M_R aus dem Auslauf. Vergleich mit dem in der Auslegung verwendeten J (Quelle im Bericht nennen).

### B4 Breite der Hall-Sektoren (m5, Kim et al. 2011)
- **Durchführung:** V4, konstante 1000 1/min, ≥ 100 elektrische Umdrehungen aufzeichnen.
- **Auswertung:** Mittlere Dauer je Sektor 1…6 relativ zu 1/6 der Periode. Erklärt die Abweichung die 1,3–1,6 % Drehzahlstreuung? Dann ist die Aussage in Kap. 5.5.2 gemessen statt vermutet.

### B5 Hall-Qualifikation: Vergleichslauf (M4)
- **Durchführung:** V3, 10 min bei 1000 1/min, gleiche Auswertung wie Tab. `hall_lauf` (Sprünge > 1,3·Median).
- **Auswertung:** Anzahl Sprünge mit / ohne Qualifikation. Nur mit diesem Vergleich ist die Wirksamkeit belegt.

### B6 Drehzahlmessung unter 300 1/min
- **Durchführung:** Langsame Rampe 500 → 0 1/min, Hall-Zustand und Drehzahl aufzeichnen. Timeout der Periodenmessung im Modell nachsehen und mit der Flankenzeit vergleichen (200 1/min ≙ 12,5 ms).

### B7 Motorparameter R und L (B3, m14)
- **Durchführung:** R zwischen zwei Klemmen (4-Leiter oder Strom-/Spannungsmessung mit Netzteil), L mit LCR-Meter oder Spannungssprung über zwei Klemmen bei blockiertem Rotor (Zeitkonstante am Oszilloskop).
- **Auswertung:** Bestätigt die Annahme „Datenblatt = Klemmenwerte, je Strang die Hälfte“?

### B8 Störverhalten des Stromreglers (M7)
- **Hintergrund:** Der Stromregler ist nach dem Betragsoptimum ausgelegt, obwohl T_1/T_σ ≈ 23 weit außerhalb der Randbedingung T_1 ≤ 4·T_σ liegt (Schröder/Böcker S. 49). Störgrößen werden dann nur mit T_n ≈ 1,7 ms ausgeregelt. Die wichtigste Störgröße ist die Verkopplung u_d ≈ −ω·L·i_q.
- **Durchführung:** Telemetrie mit Teiler 1–2, nur i_d,ref und i_d (ggf. u_d): (a) Anlauf 0 → 2500 1/min an der Stromgrenze, (b) Sollwertsprung 2500 → 1500 → 2500 1/min.
- **Auswertung:** Maximale Abweichung von i_d während der Beschleunigung und Zeit bis zum Ausregeln. Vergleich mit der Simulation (Lauf C) bei gleicher Drehzahl. Ergebnis entscheidet, ob im Bericht eine Entkopplung/Vorsteuerung empfohlen wird (Schröder/Böcker Abschn. 6.4).

---

## C. Ergänzende Messungen (wenn Zeit bleibt)

| Nr. | Messung | Zweck |
|---|---|---|
| C1 | Stromaufnahme des Netzteils bei **Stillstand, freigegeben** und **Freemode** | Grundlast der Elektronik von den Verlusten in Tab. `regler_hw_kennlinie` abziehen (m6) |
| C2 | Telemetrie-Verlustrate: 60 s mit 4 Signalen bei Teiler 5, verlorene Abtastwerte zählen | Aussage zur Busauslastung (m8) |
| C3 | PLL-Lock-Bit per JTAG lesen, optional XCLKOUT an einem GPIO messen | Systemtakt direkt belegen (Kap. 7.3.4) |
| C4 | Stack mit Muster füllen, nach 10 min Lauf per JTAG auswerten | Stackbedarf (Kap. 7.3.4) |
| C5 | Software-Überstrom mit 2 A wiederholen, mit V2 den auslösenden Wert festhalten | m9 belegen |
| C6 | Unterspannung: Spannung langsam um 17,5 V pendeln lassen | Flattern ohne Hysterese zeigen oder ausschließen |
| C7 | UART: SCI-TX-Pin und FT2232-Eingang mit Oszilloskop | Ursache für „kein Byte“ eingrenzen (Hardwareteil) |

---

## D. Am Build-Rechner (MATLAB, ohne Aufbau)

Diese Punkte aus dem Review brauchen keine Hardware, aber den Rechner mit MATLAB/Simulink. Sie lassen sich gut erledigen, während Messungen laufen.

| Nr. | Aufgabe | Review |
|---|---|---|
| D1 | **Gegenprobe zum Äquivalenznachweis:** `foc_check_equivalence` einmal mit absichtlich veränderter Bibliothek laufen lassen (z. B. letzte Stelle eines K_p im Arbeitsspeicher) – erwartet: Abweichung ≠ 0 | M3 |
| D2 | **Code-Vergleich:** Code für Altmodell und `app_speed` (Profil `legacy_f2838`) erzeugen und die `.c`-Dateien vergleichen (bis auf Pfade, Zeitstempel, Modellnamen) | M3 |
| D3 | **Plot-Benchmark wiederholen:** je Einstellung mehrere Läufe, Mittelwert und Streuung bzw. P95 der Bildzeit festhalten (Programm im Git-Verlauf ab `301f22c`) | m16 |

---

## Nach dem Labor

- Messdaten und Oszilloskopbilder unter `matlab/reports/` mit Datum ablegen und im Bericht den Ablageort nennen.
- Messmittel mit Genauigkeit einmal zentral im Anhang aufführen (m18).
- Ergebnisse von A1, A2, B1, B4, B5 fließen direkt in Kurzfassung und Fazit ein (M2, M4, M8).
