# Wissenschaftliches Review – Projektbericht „FOC-Framework für den modularen Frequenzumrichter CarpeDiem, Teil Software“

*Arbeitsentwurf, mit KI-Unterstützung (Claude Code) erstellt. Alle Stellen und Rechnungen sind vom Autor gegenzuprüfen. Grundlage: `bericht/kapitel/*.tex` und `literatur.bib`, Stand Commit 497083b. Nur lokal verarbeitet.*

## 1. Gesamteindruck

Der Bericht ist methodisch überdurchschnittlich sauber für eine Projektarbeit. Besonders stark sind:

- **Ehrlicher Umgang mit Befunden:** Der Grenzzyklus in P1b wurde nicht durch Nachstellen „weggetunt“, sondern es wurde die Ursache gesucht (E0–E3, Vorzeichentabelle, Schaltplan-Netzliste, Gegenmessung mit 1 A). Das ist ein Musterbeispiel für Diagnose.
- **Vorab festgelegte Erwartungen** (Lauf A/B/C) und das ausdrückliche Eingeständnis, dass die Kennzahlen bestanden, die Zeitverläufe aber nicht.
- **Klar benannte Grenzen** (Kap. 7.3.4, 9.6, 11.2), offene Befunde werden nicht beschönigt (HW-Überstrompfad, UART, IPC-Ursache).
- **Reproduzierbarkeit:** Skripte mit Vorher/Nachher, Profile, Tags, Schrittberichte, Äquivalenzvergleich.

Die Nachrechnung der zentralen Zahlen ergab keine Rechenfehler (Betragsoptimum K_p = L/2σ ≈ 0,253 V/A, T_n = 1,69 ms, f_c ≈ 1,06 kHz; I_base ≈ 56,0 A; Überschwingen 13,5 % für T_n = 4/ω_c; Lauf B 0,045/0,380 = 0,118; 24 Hall-Flanken je Umdrehung → 12,5 ms bei 200 1/min; CAN-Takttoleranz ≈ SJW/(20·NBT) = 1 %; DAC 2597/1499; P_ein/ω ≈ 43,2 mNm).

Die Hauptschwächen liegen (a) bei der **Literaturbasis**, (b) bei einigen **Schlussfolgerungen, die stärker formuliert sind, als die Daten tragen**, und (c) bei der **Validierung der Reglerauslegung auf der Hardware**.

## 2. Wesentliche Punkte (Major)

### M1 Literaturbasis zu schmal, Platzhalter im Literaturverzeichnis
- **Ort:** `literatur.bib`, alle Theorieabschnitte in Kap. 5.1, 7.2.1, 8.
- **Beobachtung:** 9 Einträge, davon 5 mit Platzhaltern (`[Dokumentnummer, Revision]`, `[Variante, Stand]`, `[Release]`). `ti_f2838x_trm` wird nie zitiert, obwohl das TRM inhaltlich mehrfach herangezogen wird (Action-Qualifier-Sonderfälle, Trip-Zone, CMPSS, Eingangsqualifikation). Der Titel von `mw_c2000` („Embedded Coder Support Package…“) passt nicht zum im Text genannten „C2000 Microcontroller Blockset“.
- **Fehlende Belege für Fachaussagen:** Betragsoptimum und die Wahl T_n = 4/ω_c (Standardliteratur zur Antriebsregelung, z. B. Schröder), Ersatztotzeit 1,5·T_s, U_base = U_dc/√3 bei Raumzeigermodulation, Anti-Windup (Clamping vs. Back-Calculation), CAN-Bit-Timing-Toleranz (ISO 11898-1 bzw. Bosch-Spezifikation), Drehzahlschätzung aus Hall-Signalen, ADC-Mindestabtastfenster (Datenblatt mit Tabellennummer), DRV8300-Totzeit 200 ns (Datenblatt fehlt komplett als Quelle), ISO1050.
- **Hardwareteil:** Über 19 Verweise „siehe Hardwareteil“ ohne bibliografischen Eintrag. Der Partnerbericht sollte als eigene Quelle mit Kapitelangabe zitiert werden.
- **Maßnahme:** Platzhalter vervollständigen (Dokumentnummer + Revision + Datum), TRM und DRV8300-Datenblatt zitieren, 4–8 Standardquellen für Regelungs-/Antriebstheorie ergänzen.

### M2 Reglerauslegung auf der Hardware nicht validiert
- **Ort:** Kap. 5.5 (`sec:regler_hw`), Tab. `regler_hw_spruenge`.
- **Beobachtung:** Alle Sprünge gehen in die Stellgrößenbegrenzung (i_q an 5,6 A) bzw. laufen wegen i_q,min = 0 frei aus. Die Messungen zeigen damit Großsignalverhalten (Begrenzung, Anti-Windup, Reibung), aber nicht die ausgelegte Durchtrittsfrequenz von 5 Hz bzw. das erwartete Überschwingen von ≈ 13,5 %. Die Abweichung 3,6 % vs. 12,4 % wird plausibel diskutiert, bleibt aber ungeklärt.
- **Warum wichtig:** Der Kernbeitrag „Regler neu ausgelegt“ ist auf der Hardware bislang nur stationär belegt (Mittelwert auf 0,1 1/min).
- **Maßnahme:** Kleinsignalsprünge, die nicht in die Begrenzung laufen (z. B. 1000 → 1100 1/min), mit gemessenem Überschwingen/Anstiegszeit gegen die Erwartung aus T(s) vergleichen; analog ein kleiner i_q-Sprung für den Stromregler (Telemetrie 20 kHz, 1–2 Signale). Alternativ die Aussage in Kurzfassung/Fazit auf „stationär verifiziert“ eingrenzen.
- **Ergänzend:** Woher stammt J, und welcher Wert wurde verwendet? Er fehlt in Tab. `auslegung` und Tab. `motordaten`, ist aber für K_p des Drehzahlreglers entscheidend. Die Anlaufzeiten (44 ms bei 5,6 A) erlauben eine Plausibilitätsschätzung von J; das wäre ein schöner Abgleich.

### M3 Äquivalenznachweis: Aussagekraft und Argumentation
- **Ort:** Kap. 4.3, Tab. `aequivalenz`; Kap. 3.2.
- **Beobachtung:**
  1. Die Begründung „dass beides zutrifft, zeigt das Ergebnis selbst“ ist zirkulär. Dass eine Fixed-Step-Simulation deterministisch ist, folgt aus dem Solver, nicht aus dem Ergebnis.
  2. Es fehlt eine **Negativkontrolle**: Ein Durchlauf mit absichtlich verändertem Parameter (z. B. letzte Stelle von K_p), der eine Abweichung ≠ 0 liefert, würde zeigen, dass der Vergleich überhaupt empfindlich ist.
  3. **Abdeckung:** 0,5 s, ein Szenario, nur Variante `sim`. Input-Controller-Ausgänge 2–6 haben je 3 Werte (praktisch konstant). Hall- und ADC-Offset-Blöcke werden nicht direkt verglichen. Der Codegenerierungspfad (die eigentliche Firmware) wird nicht verglichen; dafür gibt es kein SIL/PIL und keinen Vergleich des erzeugten Codes P0 ↔ P1a.
- **Maßnahme:** Argument umformulieren, Negativkontrolle ergänzen, Abdeckung als Grenze explizit nennen. Für die Codegenerierung wäre ein Diff des erzeugten C-Codes (bis auf Pfade/Zeitstempel) zwischen Altmodell und app_speed ein einfacher, starker zusätzlicher Nachweis (analog zum bytegleichen Hex-Vergleich in 7.2.2).

### M4 Wirksamkeit der Hall-Qualifikation statistisch schwach belegt
- **Ort:** Kap. 9.2.1, Tab. `hall_lauf`; Kurzfassung; Kap. 11.
- **Beobachtung:** Die Referenz „ohne Qualifikation“ beruht auf **einem** Ereignis in 54 s. Das 95-%-Poisson-Intervall für 1 Ereignis ist 0,025–5,6 Ereignisse/54 s, hochgerechnet auf 600 s also ≈ 0,3–62. Bei der unteren Grenze wären 0 Sprünge in 10 min mit ≈ 75 % Wahrscheinlichkeit auch ohne Qualifikation zu erwarten. Die Formulierung „traten keine Drehzahlsprünge durch gestörte Hall-Signale **mehr** auf“ (Kap. 11) suggeriert eine Kausalität, die die Daten nicht tragen.
- **Maßnahme:** Vergleichslauf gleicher Dauer und Bedingungen ohne Qualifikation (A/B), oder Aussage abschwächen („im Dauerlauf traten keine Sprünge auf; ein Vergleichslauf ohne Qualifikation liegt nicht vor“). Der Bericht schreibt selbst „nur ein grober Anhalt“; das sollte auch in Kurzfassung und Fazit durchschlagen.

### M5 Post-hoc-Toleranz im MIL-Test SW_ANF_05
- **Ort:** Kap. 6.3.3 (A2), Tab. `mil_verlauf`.
- **Beobachtung:** Die Mindestdauer 0,5 s wird überzeugend aus der Auslegung (≈ 4 T_n) begründet. Die Toleranz 0,03 dagegen wurde nach Beobachtung des Rests von 0,024 gewählt („0,01 reichte nicht“). Das ist eine an das Ergebnis angepasste Grenze. Außerdem ist unklar, warum nach Einführung des Freemode-Resets überhaupt noch ein positiver Rest bei negativer Regelabweichung auftritt (laut Text ein Clamping-Effekt an i_q,min = 0) und ob 0,03 PU (≈ 1,7 A) als Toleranz bei i_q,max = 0,1 PU noch aussagekräftig ist: Das sind 30 % des zulässigen Bereichs.
- **Maßnahme:** Toleranz physikalisch begründen (z. B. aus dem Clamping-Verhalten des PID-Blocks) oder offen als empirisch gewählt kennzeichnen; Verhältnis zu i_q,max diskutieren. Alternativ die Prüfung relativ formulieren.

### M6 Zielerreichung gegenüber der Einleitung
- **Ort:** Kap. 1.1 vs. Kap. 11.1.
- **Beobachtung:** Ziele waren u. a. „Parametrierung von Motoren über austauschbare Motorprofile“ und „Ausbau der modellbasierten Tests“. Umgesetzt sind zwei Profile (legacy vs. datasheet) für **einen** Motor; ein Motorwechsel ist nicht gezeigt. Die MIL-Tests wurden übertragen, aber nicht ausgebaut (keine neuen Tests für FOC, Hall, Schutzfunktionen; Coverage nicht gemessen). Kap. 11 formuliert die Ziele dazu um („Übertragung … ergänzt um Äquivalenzvergleich und Konfigurationstest“).
- **Maßnahme:** Im Fazit eine kurze Soll/Ist-Tabelle je Ziel aus Kap. 1.1 mit Status (erreicht / teilweise / offen). Das ist ehrlicher und für Betreuende leichter zu bewerten.

### M7 Stromregler-Auslegung: Störverhalten des Betragsoptimums nicht diskutiert *(ergänzt nach Literaturprüfung)*
- **Ort:** Kap. 5.1 (Stromregler), Tab. `auslegung`.
- **Beobachtung:** Die Auslegung K_p = L/(2σ), T_n = L/R entspricht exakt dem Betragsoptimum nach Schröder/Böcker 2021, S. 49, Gl. (1.99)/(1.100). Derselbe Kasten nennt aber als Randbedingung für gutes Störverhalten T_σ < T_1 ≤ 4·T_σ (Gl. 1.101). Hier ist T_1/T_σ = 1,70 ms / 75 µs ≈ 23. Störgrößen im Stromkreis, vor allem die drehzahlabhängige Gegenspannung, werden mit der langsamen Zeitkonstante T_n ≈ 1,7 ms ausgeregelt. Für diesen Fall empfiehlt die Quelle das symmetrische Optimum in abgewandelter Form (S. 60).
- **Warum wichtig:** Ohne Gegenspannungs-Vorsteuerung kann das bei höheren Drehzahlen zu bleibenden Stromabweichungen in Übergängen führen. Die Simulation (Lauf C) zeigt das nicht, weil sie bei 0,25 PU und kleiner Last läuft.
- **Maßnahme:** Die Wahl begründen, z. B. „BO bewusst gewählt, da Führungsverhalten wichtiger; Störverhalten über Entkopplung/Vorsteuerung oder höheres K_i verbessern“. Quelle für die Entkopplung: Schröder/Böcker 2021, Abschn. 6.4 „Regelung der Synchronmaschine durch Entkopplung“, S. 873 ff. (Kopplungsterme Gl. 6.272/6.273, Abb. 6.25). Oder die Abweichung als Grenze nennen. Den Drehzahlregler als SO mit a = 4 einordnen (a² = T_n/T_σ, Schröder/Böcker S. 66, Abb. 1.48); damit ist auch die Wahl T_n = 4/ω_c belegt.

### M8 Ersatztotzeit σ = 1,5·T_s nicht belegt *(ergänzt nach Literaturprüfung)*
- **Ort:** Kap. 5.1, Gl. für G_i(s), Tab. `auslegung`.
- **Beobachtung:** Der Bericht setzt σ = 1,5·T_s an (Rechentotzeit 1·T_s plus 0,5·T_s PWM). Schröder/Böcker 2021, S. 670–673, Gl. (5.104)–(5.111), fasst Abtastung, Berechnung und PWM-Aktualisierung zu **einem** Totzeitglied zusammen. Bei symmetrischer PWM mit Abtastung zur Mitte der Trägerperiode beträgt T_d = ½·T_s, bei Abtastung zu Beginn T_d = T_s. Die Firmware tastet bei Zählerstand = TBPRD ab, also zur Mitte (Fall b). Ob T_d dann wirklich ½·T_s beträgt, hängt davon ab, wann die neuen Vergleichswerte aus dem Schattenregister übernommen werden (Zählerstand null oder TBPRD) und wie lange die ISR rechnet. Beides ist im Bericht nicht angegeben.
- **Warum wichtig:** K_p = L/(2σ) skaliert direkt mit σ. Mit σ = 0,5·T_s wäre K_p dreimal so groß (≈ 0,76 V/A statt 0,253 V/A) und f_c ≈ 3,2 kHz statt 1,06 kHz. Die gewählte Auslegung ist also konservativ, aber ihre Begründung ist ohne Quelle.
- **Geprüft im Modell (`focLib.slx`, ePWM-Blöcke):** `enCMPAshadow`/`enCMPBshadow` = „Counter equals to zero“, ADC-Start bei „Counter equals to period“. Zwischen Abtastung und Übernahme liegt damit ½·T_s. Ist die Strom-ISR in < 25 µs fertig, gilt T_d = ½·T_s (Schröder/Böcker Fall b); ist sie langsamer, gilt T_d = 1,5·T_s (Wert im Bericht).
- **Maßnahme:** ISR-Laufzeit messen (GPIO-Toggle, Oszilloskop) und σ danach mit Schröder/Böcker S. 672 und dem Ladezeitpunkt begründen. Bis dahin 1,5·T_s ausdrücklich als konservative Annahme kennzeichnen.

## 3. Weitere Punkte (Minor)

| Nr. | Ort | Beobachtung | Vorschlag |
|---|---|---|---|
| m1 | Kap. 5.3.1, Diagnose | „I_C = k·I_P mit \|k\| = 560 A/PU“: Einheit passt nicht zur Gleichung (I_C in PU, I_P in A ⇒ k in PU/A). Gleiches beim Spannungspfad (14,7 V/PU). | Als k⁻¹ angeben oder Gleichung umdrehen. |
| m2 | Kap. 5.2.2 vs. 9.1.1 | Lauf B: Restabweichung 0,118 ⇒ i_q,Last = 0,045 PU ≈ 2,5 A bei „10 % Nennmoment“ ⇒ Nennstrom ≈ 25 A. Kap. 9 nennt Nennstrom 17,6 A (identisch mit dem I_base der MA, verdächtig). | Nennmoment/-strom im Streckenmodell und im Datenblatt prüfen, Quelle für 17,6 A angeben. |
| m3 | Kap. 9.4.1 | Überstromschwelle 15 A liegt unter dem Nennstrom 17,6 A, d. h. der Antrieb kann mit dieser Konfiguration kein Nennmoment liefern. | Als bewusste Einschränkung der Inbetriebnahme kennzeichnen. |
| m4 | Gl. I_base (Kap. 5) vs. DAC (Kap. 9) | einmal 4095, einmal 4096 Stufen; einmal G = 10, gemessen 9,98. Messbereich 55 A vs. I_base 56 A. | Einheitlich wählen bzw. begründen (Differenz < 0,3 %). |
| m5 | Kap. 5.5.2 | Standardabweichung der Drehzahl „stammt aus der Drehzahlberechnung“ und „passend zur festen Winkelauflösung“: nicht gezeigt. Eine konstante *relative* Streuung passt eher zu Einbautoleranzen der Hall-Sensoren (ungleiche Sektoren) als zur Auflösung; echte Drehzahlwelligkeit (Rastmoment, blockförmige Ströme) ist nicht ausgeschlossen. | Als Vermutung formulieren; Prüfung z. B. über Mittelung je volle mechanische Umdrehung (24 Flanken) oder Spektrum (Linien bei 6× bzw. 24× Drehfrequenz). |
| m6 | Kap. 5.5.2 | P_ein/ω „drehzahlunabhängiges Verlustmoment … Hystereseverluste“: Die leicht steigende Tendenz (43,2 → 45,4 mNm) deutet auch auf drehzahlabhängige Anteile (Wirbelstrom, Lüfter). Netzteilstrom „abgelesen“: Messunsicherheit fehlt. | Unsicherheit angeben, Interpretation vorsichtiger. |
| m7 | Kap. 8.4.1 | „Heartbeat-LED blinkt ⇒ ISR nicht zu stark belastet“: schwaches Indiz. CPU-Last/ISR-Laufzeit ist für eine 20-kHz-Regelung eine Kerngröße. | GPIO-Toggle in der ISR, am Oszilloskop messen; zumindest im Fazit unter „Sicherheit und Messung“ höher priorisieren. |
| m8 | Kurzfassung, Kap. 11 | „Scope mit 20 kHz Basistakt“ / „mit 20 kHz Basistakt beobachten“: Bei 1 Mbit/s sind real nur ≈ 4 kHz für 4 Signale bzw. 2 kHz im Durchgang erreichbar. | Effektive Rate nennen. Auch: 8000 Rahmen/s entsprechen 100 % Buslast; realistische Grenze ≈ 70–80 %. |
| m9 | Kap. 9.4.3 SW-Pfad | Auslösung bei Schwelle 2 A, Telemetrie max. 0,59 A. Die Erklärung (Spitze zwischen zwei Telemetrieabtastungen) ist plausibel, aber nicht belegt. | Peak-Hold-Variable in der ISR, die den auslösenden Wert festhält. |
| m10 | Kap. 9.2.1 | „Unzulässiger Übergang“ beim Anlauf vs. „ungültige Hall-Zustände 0“: Begriffe trennen (ungültiger Zustand 000/111 vs. unzulässige Folge). Die zweite Abweichung „fällt in eine Lücke der Telemetrie“ ⇒ Telemetrie verliert Rahmen; das sollte quantifiziert werden (Verlustrate). | Begriffe definieren, Verlustrate angeben. |
| m11 | Kap. 7.1.4/7.3.4 | Ungleiche Totzeit mit möglicher Überlappung (GHA steigt, GLA noch 3–4 V): sicherheitsrelevant, steht aber nur unter „offene Punkte“ von Kap. 7 und fehlt in Kap. 11.2 „Sicherheit und Messung“. | In die Liste der offenen Sicherheitspunkte aufnehmen. |
| m12 | Kap. 9.1.1 | Gate-Pegel im Freemode (CMPA = 0 / CMPB = TBPRD auf den Umkehrpunkten) ungeklärt; der Freemode ist die zentrale Rückfallebene. | Messung oder TRM-Zitat; ebenfalls in Kap. 11.2. |
| m13 | Kap. 2.3.1 B1 | „um mindestens drei Größenordnungen“: Mit den genannten Zahlen (0,095 vs. 6,6·10⁻⁶) sind es gut vier. | Zahl angleichen oder „mehr als drei“. |
| m14 | Kap. 2.3.2 B3 | R und L „sehr wahrscheinlich Klemmenwerte“: zentrale Annahme für die ganze Auslegung, aber nicht gemessen. | Einfache Messung (R mit 4-Leiter/Netzteil, L mit LCR-Meter oder Spannungssprung) oder ausdrücklich als ungeprüfte Annahme in die Grenzen. |
| m15 | Kap. 7.3.4 | Roter Marker `\offen{…}` steht noch im Text und erscheint rot im PDF. | Vor Abgabe auflösen. |
| m16 | Kap. 10.2.2 | Plot-Benchmark: Einzelmessungen ohne Streuung/Wiederholungen; JKQtPlotter nur in einer Konfiguration. | Anzahl Frames und Streuung (oder P95) angeben; Abbruch ist begründet, gern so lassen. |
| m17 | Kap. 6, Tab. `mil_verlauf` | Zeile „Sammelkorrekturen (5. 11.)“ ohne Erläuterung, was geändert wurde. | Kurz benennen oder auf Anhang/Commit verweisen. |
| m18 | Kap. 5.5 | Keine Angaben zu Messmitteln/Unsicherheit bei Netzteilspannung und -strom, Multimeter. | Gerätetyp und Genauigkeitsklasse einmal zentral (z. B. Anhang) nennen. |

## 4. Reproduzierbarkeit und Transparenz

Positiv: Tags, Skripte, Profile, `test_config`, Schrittberichte, Batch-Aufruf, KI-Offenlegung (Kap. 3.6) vollständig und angemessen.

Ergänzen:
- Versionen von Compiler (TI CGT) und C2000Ware/Blockset festhalten (selbst als offen genannt).
- Hinweis, wo die Messdaten (CSV/Telemetrie) und Oszilloskop-Rohdaten liegen, die den Tabellen in Kap. 5.5 und 9 zugrunde liegen.
- Der Verlauf in Anhang `tab:verlauf` sollte jedem Ergebnis in Kap. 5, 6 und 9 einen Commit-Hash zuordnen; das ist teilweise schon so, aber nicht durchgängig.

## 5. Priorisierte Empfehlungen

1. **M1** Literaturverzeichnis vervollständigen und Theorie belegen (geringer Aufwand, hohe Wirkung bei der Bewertung).
2. **M4, M5, m5, m8**: Formulierungen in Kurzfassung und Fazit an die Datenlage anpassen (reine Textarbeit).
3. **M3** Äquivalenzargument umformulieren plus Negativkontrolle (ein Skriptlauf).
4. **M2** Kleinsignalsprung auf der Hardware messen und J dokumentieren (eine Messsitzung).
5. **M6** Soll/Ist-Tabelle der Ziele im Fazit.
6. **m11, m12** sicherheitsrelevante offene Punkte in Kap. 11.2 hochziehen; **m15** Marker entfernen.
