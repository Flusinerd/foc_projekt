# Sprachliches Review – Projektbericht (nur Sprache)

*Arbeitsentwurf, mit KI-Unterstützung erstellt. Zeilenangaben: `Kapitelnummer:Zeile` in `bericht/kapitel/`. Zählungen per grep auf Fließtext ohne Kommentare.*

## 1. Gesamteindruck

Der Text wirkt nicht wie ungeprüfte KI-Prosa. Er ist inhaltlich dicht, voller konkreter Zahlen und ehrlich in den Einschränkungen, und an manchen Stellen ist er erzählend und menschlich (07:293, 06:170). Das KI-typische Gefühl entsteht durch vier Dinge:

1. einen sehr gleichförmigen Satzrhythmus (im Mittel 12,8 Wörter, 40 % der Sätze mit höchstens 10 Wörtern),
2. ständig wiederkehrende Folgerungswörter („deshalb“, „also“, „damit“),
3. eine Absatz-Schablone aus Befund → „also/damit“ → „wurde nicht gemessen“,
4. viele Listen mit fett gesetzten Stichwörtern.

Außerdem fehlt die Gewichtung: Nebenbefunde stehen im selben Ton und mit demselben Umfang wie die Hauptbefunde.

## 2. Häufigste Muster

| # | Muster | Häufigkeit | Belege | Strategie |
|---|---|---|---|---|
| 1 | Gleichförmige kurze Sätze | Mittel 12,8 Wörter, Standardabweichung 5,9; am stärksten in Kap. 6 (51 % kurz), Kap. 7 (48 %), Kap. 10 (45 %) | 08:332–333, 06:17–23 | Zusammengehöriges mit Nebensatz oder Semikolon verbinden; kurze Sätze für Pointen aufheben |
| 2 | Folgerungswörter | „deshalb“ 41, „daher“ 7, „also“ 29, folgerndes „damit“ ≈ 25, „dadurch“ 9 | 09:376–377, 07:132–135, 09:155–157 | Oft einfach streichen; sonst abwechseln oder als Nebensatz („weshalb“, „Weil …“) |
| 3 | Doppelpunkt als Enthüllung | ≈ 63 im Fließtext und 60 in `\textbf{…:}` | 06:86, 08:95, 08:175, 08:231, 08:365, 05:240 | Höchstens ein Drittel behalten, den Rest als normale Aussage formulieren |
| 4 | Fettdruck und Listen statt Fließtext | `\textbf` 102, `itemize` 34, `enumerate` 9, `\paragraph` 29 | 02:256–270, 02:412–419, 05:385–400, 06:321–340, 11:72–113 | Begründungslisten in Prosa umschreiben; Fettdruck nur für Begriffseinführungen |
| 5 | Fett gesetzte Merksätze | 2 | 05:295–296, 05:239 | Fettdruck entfernen |
| 6 | „nicht X, sondern Y“ und „X, nicht Y“ | 5 + 10 | 05:248–249, 05:323, 06:198, 05:461 | Nur an 2–3 Schlüsselstellen behalten |
| 7 | Bewertende Floskeln („richtiges Verhalten“, „Der Preis ist“) | 4 | 06:166, 06:173, 06:245, 06:202 | Fachlich begründen statt werten |
| 8 | Meta-Kommentar („Dieses Kapitel beschreibt …“) | „Dieses Kapitel“ 6, „beschreibt“ 16, „zeigt“ 46 | 01:29–47, 02:7–10, 07:4–10, 08:8–13, 09:6, 10:6–9 | Kapitelüberblick in Kap. 1 straffen; den Inhalt nennen statt ihn anzukündigen |
| 9 | Einschränkungsschablone | „nicht gemessen/geprüft/untersucht …“ 11, „nicht geklärt“ 3 | 08:278–280; 05:465 und 05:474 (zweimal in 10 Zeilen) | Je Abschnitt einmal gebündelt nennen |
| 10 | Passiv und Nominalstil | „wurde/wurden“ 123, „werden“ 87 | 04:16–22, 05:333–353 | Agens nennen („Das Skript …“, „Die Firmware …“) |
| 11 | Tempuswechsel im selben Absatz | systematisch in Kap. 3–6 | 04:16–22, 05:333–352 | Regel: Durchgeführtes im Präteritum, dauerhafte Eigenschaften im Präsens |
| 12 | Ankündigung mit Zahlwort („Zwei Punkte …“) | 11 | 07:106, 08:100, 08:129, 06:239 | Direkt mit dem ersten Punkt beginnen |

## 3. Vorher/Nachher-Beispiele

1. **01:29–47** – zehn Ein-Satz-Absätze zum Aufbau werden zu einem Absatz: „Kapitel 2 beschreibt den vorgefundenen Stand der Masterarbeiten und die Befunde aus der Modellanalyse, Kapitel 3 das Vorgehen und die Werkzeuge. Die Kapitel 4 bis 7 folgen der Reihenfolge der Arbeit: Überführung in eine Bibliothek, Korrektur der Regler, Übertragung der MIL-Tests sowie Codegenerierung und Flashen. Die Kapitel 8 bis 10 behandeln, was für den Betrieb am PC hinzugekommen ist, nämlich das CAN-Protokoll FOCP, die Schutzfunktionen und FOC Studio. Kapitel 11 fasst die Ergebnisse zusammen und nennt die offenen Punkte.“
2. **03:4–7** – „Weil das Modell auf der Hardware lief, kann jede Korrektur ein funktionierendes Verhalten unbemerkt verändern. Änderungen wurden deshalb einzeln vorgenommen und jeweils gegen das Altmodell geprüft; die Werkzeuge und Regeln dafür sind im Folgenden beschrieben.“
3. **02:409–419** – Die Aufzählung wird zu einem Satz: „Für eine Weiterverwendung als Framework fehlt aber dreierlei: Die Parameter sind nicht nachvollziehbar (Binärdatei, interne Auslegungsfunktion, Befunde B3 bis B6), die Regler arbeiten nicht wie ausgelegt (B1, B2), und alle Komponenten sind fest in ein einziges Anwendungsmodell eingebaut.“
4. **05:243–249** – „Im Altmodell verhinderten die Begrenzung auf [0, 1] und der verschwindend kleine Integralanteil, dass der Kreis wegläuft. Die Mitkopplung war dort also schon vorhanden; erst die korrigierten Regler haben sie sichtbar gemacht.“
5. **05:295–298** – „Ein positiver Strangstrom erzeugt am ADC-Eingang somit eine Spannung unter 1,65 V; die Strommessung ist invertierend. Eine spätere Messung am Aufbau mit 1 A Gleichstrom in Phase A ergab −30 mV/A an ISENA und bestätigt Polarität und Verstärkung.“
6. **05:465/474** – Im Text nur die Vermutungen stehen lassen, am Abschnittsende einmal: „Beide Erklärungen, der Startwert des Integralanteils beim zweiten Sprung und der Timeout der Hall-Periodenmessung unter etwa 300 min⁻¹, sind Vermutungen und wurden nicht weiter untersucht.“
7. **06:164–169** – „… bis der Integralanteil abgebaut ist; bei einem PI-Regler ist das zu erwarten. Die Prüfung ‚Regelabweichung ≤ 0 ⇒ i_q,ref ≤ 0‘ setzt dagegen einen reinen P-Regler voraus. In der MA fiel das nur deshalb nicht auf, weil der Integralanteil dort praktisch wirkungslos war (Befund B1).“
8. **06:202–203** – „Ein falsches Vorzeichen, das kürzer als 0,5 s ansteht, bleibt dadurch unerkannt; das wird bewusst in Kauf genommen.“
9. **07:131–135** – „Eingeschaltet liegt GLA bei etwa 12,5 V (GVDD) und GHA gegen PGND bei 36 bis 37 V, also rund 12 V über der Zwischenkreisspannung. Die Bootstrap-Versorgung der High-Side funktioniert demnach.“
10. **08:278–280** – „Dass die Heartbeat-LED auch mit der Abtastung in der Strom-ISR weiterblinkt, zeigt nur, dass Aufgaben niedrigerer Priorität noch zum Zug kommen. Die Laufzeit der ISR selbst wurde nicht gemessen.“
11. **08:332–333** – „Nach dem Flashen eines Stands mit drei kleineren Änderungen lief die Firmware nicht mehr an, obwohl Build und Laden fehlerfrei waren: Die Heartbeat-LED blieb dunkel, das Potentiometer wirkte nicht, und FOC Studio fand keinen Antrieb. Der vorherige Stand lief einwandfrei.“
12. **09:4–10** – „… reicht das nicht. Ergänzt wurden deshalb Begrenzungen und Rücksetzungen im Regler (…), eine störfestere Erfassung der Messgrößen (…) sowie Abschaltungen bei Grenzwertverletzung (…).“
13. **09:388–391** – „Wurde zuerst das Netzteil und dann USB eingeschaltet, meldete der Antrieb anschließend ‚Bereit‘, ohne Fehler und ohne Quittierung. In umgekehrter Reihenfolge kam zunächst kein Rahmen an, weil der Transceiver noch unversorgt und CAN deshalb im Bus-off war; seit Auto-Bus-On aktiv ist, meldet sich der Antrieb auch dann als bereit.“
14. **04:16–22** – „Im ersten Schritt wurde die Binärdatei params_f2838.mat durch das Profil legacy_f2838 ersetzt. Das Skript foc_legacy_f2838 enthält ihre Werte als lesbare Zuweisungen, eins zu eins übernommen, auch dort, wo sie offenkundig falsch sind (B3). Korrigiert wird ausschließlich im Profil datasheet, damit das Referenzprofil das Altmodell unverändert abbildet.“
15. **10:135–139** – „Bild“ statt „Frame“ und „Zeit je Bild“ in der Tabelle: „… Je Bild kommen etwa 333 Punkte pro Signal hinzu, für das Zeichnen stehen 33 ms zur Verfügung.“

## 4. Echte Fehler und Inkonsistenzen

**Grammatik und Zeichensetzung**
- 03:265 – Komma vor `P1b.1` fehlt.
- 03:248 „Sie prüft“ vs. 05:87 „indem es“ (beides bezogen auf `test_config`): einheitlich „Das Skript …“.
- 06:248 „weil der Rest bis 0,024 erreicht“ → „Werte bis 0,024 erreicht“; außerdem Tempus an „reichte“ angleichen.
- 07:236–237 „ergab sich … ein Multiplikator … und ein CPU-Takt“ → „ergaben sich“; danach Semikolon statt Komma.
- 08:228 „wenn seine letzte Nachricht“ → „ihre“.
- 09:70–71 „entspricht beim Bezugsstrom 56 A“: Objekt fehlt → „entspricht dem vollen Bezugsstrom von 56 A“.
- 05:244–245 doppeltes „bis“ → „auf über 500 A, bis …“.
- 08:240 und 09:388 „mit erst USB, dann Netzteil“: umgangssprachlich, siehe Beispiel 13.
- 08:332 „Nach dem nächsten Flashen“: am Abschnittsanfang ohne Bezug.
- 03:124–125 mehrdeutig → „wurden die in der Oberfläche ausgeführten Schritte im Bericht protokolliert“.
- 06:69–70 Ausklammerung → „… auf den gleichnamigen Blöcken der Bibliothek neu angelegt“.
- 03:6 „gemacht“ → „vorgenommen“.

**Satz und LaTeX**
- 07:344 – roter `\offen{…}`-Marker, vor der Abgabe entfernen.
- 07:56 – Bildunterschrift doppelt („nach dem ersten Build (erster Build, …)“).

**Terminologie**
- **Altmodell:** 54-mal verwendet, nie eingeführt. Daneben „Modell der Masterarbeit“ (00:14, 02:9, 02:110), „Modell der MA“ (08:79, 09:58, 09:203, 09:221). Einmal in 02:113 einführen und dann durchziehen.
- **Zeitquanten / Time Quanta:** 07:207 vs. 08:25.
- **Gatetreiber:** „Gatetreiber“ / „Gate-Treiber“ / „Gatetreiberspannung“ / „Gate-Treiber-Spannung“ / „Gate-Versorgung“.
- **Potentiometer / Poti:** Überschrift 08:197.
- **Endstufe / Leistungsstufe:** 05:520, 09:49, 09:272.
- **Integralanteil / I-Anteil / Integrator:** 02:291, 02:294, 09:31, 09:83.
- **Bild / Frame:** 10:138, 10:149, 10:168.
- **Zustandsnamen:** „den Zustand bereit“ (09:388) vs. „\enquote{Bereit}“ (Kap. 10).
- **Datumsformate:** 10:18, 07:287, 06:304 und ISO im Anhang; ein Format wählen.
- **Genitiv bei Produktnamen:** „des Motor Control Blockset“ vs. „des C2000 Blocksets“; einheitlich behandeln.
- 11:38 „des Flash“ → „des Flash-Speichers“.

**Anglizismen**
- 01:47 „adressiert“ → „angegangen“
- 10:44 „Shortcuts“ → „Tastenkürzel“
- 10:161 „(Decimation)“ streichen
- 08:218 „Parameter-Burst“ → z. B. „Parameterabfrage beim Verbinden“
- 09:361 „Arming“ streichen
- „Freemode“ ist konsistent verwendet (66-mal) und kann bleiben; einmal in 02:217 als Modellbegriff kennzeichnen.

## 5. Priorisierte Empfehlungen

1. **Pflicht vor der Abgabe:** `\offen`-Marker entfernen, Bildunterschrift 07:56 korrigieren, Grammatikfehler aus Abschnitt 4 beheben.
2. **Terminologie** per Suchen und Ersetzen vereinheitlichen, zuerst „Altmodell“.
3. **Tempusregel** festlegen und Kap. 3–6 danach durchsehen.
4. **Konnektoren ausdünnen:** etwa die Hälfte von „deshalb“, „also“ und folgerndem „damit“, beginnend in Kap. 7–9; Doppelpunkt-Enthüllungen auf etwa ein Drittel reduzieren.
5. **Begründungslisten in Prosa** umschreiben: 02:256–270, 02:412–419, 05:385–400, 06:176–187, 06:216–222, 06:321–340, 07:108–117.
6. **Meta-Kommentar kürzen:** Kap. 1 „Aufbau“ und die Kapitel-Einleitungen.
7. **Gewichtung herstellen:** Grenzzyklus und Komparator-Zuordnung hervorheben, Nebenbefunde (07:390–398) kürzen, Einschränkungen je Abschnitt bündeln.
8. **Satzrhythmus variieren,** vor allem in Kap. 6, 7 und 10.
