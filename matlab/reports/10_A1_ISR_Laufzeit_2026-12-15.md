# A1 – Laufzeit der Strom-ISR (Laborplan A1), 2026-12-15

## Aufbau

- **Firmware:** Testvariante V1 = `app_speed` (Stand `c178fcd`, Profil `datasheet`) mit `foc_prep_isr_gpio(m, 39)`, nur im Speicher angewendet.
  Geflasht mit `foc_flash('app_speed', 'FREIGABE', @(m) foc_prep_isr_gpio(m, 39))` (Log `10_V1_flash.log`).
  `foc_prep_isr_gpio`, die Erweiterung von `foc_codegen` um `prep` und `host/tools/sds_scope.ps1` waren beim Flashen **nicht committet**, weil auf dem Laborrechner keine Git-Identität eingerichtet ist.
- **Messpunkt:** GPIO39 (MCU-Pin 86, J3) wird als erste Anweisung im `Torque Controller` (ADC-ISR `ADCB1_INT`) gesetzt (`app_speed.c:2830`) und nach den ePWM1–3- und CMPSS3-Zugriffen gelöscht (`app_speed.c:4557`).
  **Nicht im Puls enthalten:** ISR-Prolog (PIE-Maskierung, `RPT #5 NOP`, ACK, `EINT`), zwei Rate-Transition-Kopien vor dem Torque Controller, die Integrator-Updates und die Rate-Transition-Kopien danach sowie der Epilog, zusammen schätzungsweise einige 10 Takte (einige 100 ns).
  **Zusätzlich im Puls enthalten:** die Hilfsrechnung für das Löschen (Typwandlung und Minimum über 6 Werte, wenige 10 Takte).
- **Messmittel:** Siglent SDS1202X-E (FW 1.3.26, 200 MHz, 1 GSa/s), Tastköpfe 10:1, abgeglichen. CH1 = GPIO39, CH2 = GLA (Bezug PGND). Ferngesteuert über LAN mit `host/tools/sds_scope.ps1`.
- **Betrieb:** Motor ohne Last, PVDD ≈ 24,4 V, `spd.Iq_min` 0 A, `spd.Iq_max` 5,6 A. Drehzahl über `focp_test run <rpm> 150 speed,speed_ref,iq,iq_ref <Teiler> … --freigabe`. Die **FOCP-Telemetrie lief bei den Drehzahlmessungen mit** (1000 1/min: Teiler 10 = 2 kHz; 2500 1/min: Teiler 5 = 4 kHz).
- **Auswertung:** je Betriebspunkt 20 Einzelaufzeichnungen zu 14 ms (1 ms/div, 50 MSa/s, 20 ns Auflösung). Jeder Puls wird einzeln ausgewertet (`sds_scope.ps1 pulses`), Schwelle in der Mitte zwischen Minimum und Maximum.

Freigaben des Menschen in dieser Sitzung: Flashen von V1, Lauf 1000 1/min, danach erneut 1000 1/min und 2500 1/min.

## Ergebnisse

| Betriebspunkt | Pulse | min | P50 | Mittel | P99 | max | > 25 µs |
|---|---|---|---|---|---|---|---|
| Stillstand (freigegeben, keine Telemetrie) | 278 | 19,40 µs | 19,48 µs | 19,49 µs | 19,64 µs | 19,64 µs | 0 |
| 1000 1/min, Telemetrie 2 kHz | 5568 | 21,58 µs | 21,72 µs | 22,94 µs | 33,78 µs | 36,78 µs | 556 (10,0 %) |
| 2500 1/min, Telemetrie 4 kHz | 5574 | 21,58 µs | 21,72 µs | 24,15 µs | 33,82 µs | 36,86 µs | 1118 (20,1 %) |

Im Stillstand gab es zusätzlich mit einem Pulsbreiten-Trigger („> 20,5 µs“) in 60 s (≈ 1,2 Mio. Durchläufe) keinen Treffer.

Verteilung der Pulsbreiten (1-µs-Klassen):

| Klasse | 1000 1/min | 2500 1/min | Deutung |
|---|---|---|---|
| 21 µs | 4964 | 4370 | Grundlaufzeit im Betrieb |
| 24 µs | 48 | 86 | Grundlaufzeit + eCAP-ISR (Hall-Flanke während der ISR) |
| 31–33 µs | 548 | 1081 | Grundlaufzeit + FOCP-Telemetrieversand |
| 35–36 µs | 8 | 37 | Telemetrie + eCAP-ISR |

**Lange Durchläufe (> 25 µs) haben einen festen Abstand:** bei Teiler 10 genau 10 ISR-Perioden, bei Teiler 5 genau 5 (in allen 40 Aufzeichnungen ohne Ausnahme). Die rund 12 µs Mehrlaufzeit kommen damit vom **FOCP-Telemetrieversand in `focp_c28x_isr`**, nicht vom 2-kHz-Drehzahltakt. Dieser Aufruf liegt im FOC-Block und damit **vor** den ePWM-Schreibzugriffen.

Die Klasse um +3 µs tritt etwa so oft auf, wie Hall-Flanken in eine laufende ISR fallen (1000 1/min: 400 Flanken/s, davon ≈ 45 % während der ISR). Die ADC-ISR gibt im Prolog die Interrupts frei (`EINT`); maskiert sind nur INT1.2 und INT1.7 (`PIEIER1 &= ~66`), die eCAP-ISR (Gruppe 4) kann sie also unterbrechen. Umgekehrt sind die eCAP-ISR nicht unterbrechbar (`DisablePreemption = on`). Daher schwankt auch der **Startabstand der ADC-ISR zwischen 46,9 und 53,1 µs** statt fest 50 µs.

Die Grundlaufzeit steigt vom Stillstand (19,5 µs) auf 21,7 µs im Betrieb.

Bilder: `img/10_A1_ISR_Stillstand.png`, `img/10_A1_Stillstand_gt20u5.png`, `img/10_A1_ISR_1000.png`, `img/10_A1_1000_gt20u5.png`, `img/10_A1_ISR_2500.png`.
Daten: `data/10_A1_Stillstand_C1.csv`/`_C2.csv`, `data/10_A1_Stillstand_pulses.csv`, `data/10_A1_1000/` und `data/10_A1_2500/` (`capNN.csv` je Aufzeichnung, `alle.csv`), Telemetrie `data/10_A1_Lauf1000.csv`, `data/10_A1_Lauf2500.csv`.

### Ergänzung: Betrieb ohne Telemetrie (gleiche Firmware V1, gleicher Tag)

Zwei weitere Läufe zu je 150 s bei 1000 und 2500 1/min. Der Telemetrie-Teiler stand auf 20000, die Telemetrie sendet also nur einmal pro Sekunde, und nur `speed` wurde aufgezeichnet. In jeder Aufzeichnung lagen damit höchstens ein, praktisch nie ein Telemetrie-Durchlauf. Wie oben 20 Aufzeichnungen zu je 14 ms.

| Lauf | Durchläufe | Median | Mittel | P99 | max | > 25 µs |
|---|---|---|---|---|---|---|
| 1000 1/min (Aufzeichnungen 1–18) | 5022 | 21,6 µs | 21,6 µs | 21,7 µs | 24,7 µs | 0 |
| 2500 1/min | 5580 | 21,6 µs | 21,7 µs | 24,6 µs | 24,8 µs | 0 |

- **Die Grundlaufzeit im Betrieb beträgt 21,6 µs.** Bis zur Grenze von ≈ 23 µs (Abschnitt „Zeitbezug zur PWM“) bleiben damit ≈ 1,4 µs Reserve.
- **Die einzigen längeren Durchläufe liegen bei 24,6–24,8 µs (+3 µs).** Davon gab es 45 bei 1000 1/min (in 18 Aufzeichnungen) und 112 bei 2500 1/min. Das passt zur Hall-Abschätzung oben: Erwartet sind ≈ 45 bzw. ≈ 126 (400 bzw. 1000 Flanken/s, davon ≈ 45 % in der ISR, Fensterdauer 0,25 bzw. 0,28 s). Diese Durchläufe überschreiten die Grenze um ≈ 1,7 µs. Damit verschiebt sich die Schattenregister-Übernahme der PWM-Vergleichswerte um eine halbe Periode, und das betrifft nur diese Einzelfälle.
- Die Aufzeichnungen 19 und 20 bei 1000 1/min fielen schon nach DISABLE (Laufzeit 19,5 µs wie im Stillstand). Sie sind deshalb in der Tabelle nicht enthalten.

Daten: `data/10_A1_1000_ohneTel/`, `data/10_A1_2500_ohneTel/`, `data/10_A1_Lauf1000_ohneTel.csv`, `data/10_A1_Lauf2500_ohneTel.csv`. Bilder: `img/10_A1_ISR_1000_ohneTel.png`, `img/10_A1_ISR_2500_ohneTel.png`.

## Zeitbezug zur PWM

Aus dem erzeugten Code (`app_speed.c`, Start von ePWM6/7/8): `CTRMODE = 2` (auf/ab), `SOCASEL = 2` (ADC-Start bei Zähler = Periode), `SHDWAMODE = 0`, `LOADAMODE = 0` (**Vergleichswerte werden nur bei Zähler = 0 übernommen**).
Aus den Stillstandskurven: GLA ist von −14,3 µs bis +10,4 µs high, Mitte bei −2,0 µs. Die ISR-Flanke liegt also etwa **2,0 µs nach dem Zählermaximum** (Wandlung + Interrupt-Latenz + Prolog).

Damit ein neuer Vergleichswert im nächsten Halbtakt wirkt, muss er vor dem nächsten Nulldurchgang, also innerhalb von 25 µs nach dem ADC-Start, geschrieben sein. Erlaubt ist damit eine **Pulsbreite von höchstens ≈ 23,0 µs** (die ePWM-Zugriffe stehen unmittelbar vor dem Löschen des GPIO).

| Fall | Ende nach ADC-Start | rechtzeitig? |
|---|---|---|
| Stillstand | ≈ 21,5 µs | ja, 3,5 µs Reserve |
| Betrieb, Grundlaufzeit | ≈ 23,7 µs | ja, ≈ 1,3 µs Reserve |
| + eCAP-ISR | ≈ 26,8 µs | **nein** |
| + Telemetrieversand | ≈ 35,8 µs | **nein** |
| verspäteter ISR-Start (bis +3 µs) | bis ≈ 26,7 µs | **nein** |

Hinweis: Die Spalte „Ende nach ADC-Start“ setzt die 2,0 µs aus der Stillstandsmessung für alle Fälle an. Die Reserve von 1,3 µs ist kleiner als die nicht erfasste Prolog-/Epilog-Zeit und als die Unsicherheit dieses Bezugs. Sie ist daher nur ein Richtwert.

## Bewertung

- **Normalfall:** Die ISR ist kürzer als 25 µs. Der Vergleichswert wird beim nächsten Nulldurchgang übernommen. **T_d = ½·T_s** ist für den Normalfall begründet, die Annahme der Auslegung bleibt also gültig.
- **Ausnahmen:** Mit laufender Telemetrie verpasst jeder 10. (Teiler 10) bzw. jeder 5. Durchlauf (Teiler 5) den Ladezeitpunkt. Im Betrieb kommen 1–2 % hinzu, deren Laufzeit oder Start sich durch die Hall-ISR verlängert. In diesen Perioden bleibt der alte Tastgrad eine weitere halbe Periode aktiv (örtlich 1,5·T_s). Der Stromregler sieht damit ein zeitvariantes Totzeitglied. Ob das die Messungen aus Kap. 5 sichtbar beeinflusst, ist offen (B2/B8).
- **CPU-Last der Strom-ISR:** 39 % im Stillstand, 43 % im Betrieb ohne Telemetrieanteil, im Mittel 46 % (Teiler 10) bzw. 48 % (Teiler 5) mit Telemetrie.
- Die Reserve im Normalfall ist knapp (≈ 1 µs). Jede Erweiterung der ISR (z. B. Entkopplung nach B8) verschiebt den Normalfall auf 1,5·T_s.

## Vorschläge (nicht umgesetzt, Entscheidung des Menschen)

1. Telemetrieversand aus der ISR nehmen: in der ISR nur abtasten und puffern, den CAN-Versand im 2-kHz-Takt oder in der Hintergrundschleife erledigen. Das würde die Ausreißer um +12 µs beseitigen.
2. Übernahme der Vergleichswerte bei Null **und** Periode (`LOADAMODE = 2`) oder ADC-Start bei Null prüfen. Dann stimmen die Zeitbezüge anders, und T_d muss neu bestimmt werden.
3. Die eCAP-ISR kurz halten oder unterbrechbar machen und ihre Priorität gegenüber der Strom-ISR prüfen.
4. Messung ohne laufende Telemetrie wiederholen, um den Normalfall ohne Telemetrie-Anteil zu bestätigen. `focp_test run` zeichnet immer auf, dafür bräuchte es einen Lauf ohne Signale oder eine Bedienung über FOC Studio ohne Scope.

## Nebenbefunde

- `focp_test run … 5` bei 2500 1/min meldete „verloren 1163939“ bei 185038 empfangenen Abtastwerten. Mit Teiler 10 bei 1000 1/min waren es 0 bzw. 3. Das gehört zu C2 (Telemetrie-Verlustrate) und ist nicht geklärt. Möglicherweise ist der Zähler falsch (Überlauf).
- `foc_prep_isr_gpio`, erster Ansatz: Bloßes Setzen von Block-Prioritäten (−1e6/+1e6) ordnete Setzen **und** Löschen an den Anfang. Blöcke mit Priorität laufen vor allen ohne. Das Löschen ist deshalb datenabhängig vom Eingang des Blocks `Output` gemacht.
- SDS1202X-E: `Cx:TRLV` wird mit dem Tastkopf-Faktor multipliziert (Wert/10 senden), `PASTAT RESET` wirkt nicht (Aus/Ein verwenden), `WFSU NP` wird ignoriert, beim Pulsbreiten-Trigger bedeutet `PL` „größer als“.
