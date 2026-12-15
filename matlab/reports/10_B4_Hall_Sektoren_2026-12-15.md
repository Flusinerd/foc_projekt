# B4 – Breite der Hall-Sektoren (Laborplan B4, m5), 2026-12-15

**Ergebnis:**
- Die sechs Hall-Sektoren sind 56,1…63,5° el. breit statt 60°: Abweichung −6,4…+5,9 %, RMS 3,9 %.
- Die Drehzahlstreuung von 1,36 % erklärt das nur zum kleineren Teil. Die Drehzahl je Hall-Zustand weicht im Mittel nur um −0,7…+1,1 % ab, die Firmware glättet die Sektorzeiten also.
- Die volle elektrische Periode schwankt schon von Periode zu Periode um 0,9 % (Std). Das ist eine echte Drehzahlwelligkeit, unabhängig von der Sektorbreite.

## Durchführung

Statt der Firmwarevariante V4 (eCAP-Zeitstempel) wurden die Hall-Signale direkt am Oszilloskop gemessen. Das ist unabhängig von der Firmware und zeitlich genauer.

- **Messpunkte:** J2.13 = Hall A (GPIO24), J2.15 = Hall B (GPIO25), J2.17 = Hall C (GPIO26), Masse J1.4. Das sind die Signale, die der Mikrocontroller sieht.
- **Oszilloskop:** Tastkopf 10:1, 2 V/div, Bandbreitenbegrenzung 20 MHz. Je Aufnahme 2,8 s (200 ms/div) ≈ 186 elektrische Perioden.
- **Aufnahme A/B:** 250 kSa/s, während B5-Lauf 2 (V3, 1000 1/min). Daten `data/10_B4/AB_C1.csv`, `AB_C2.csv`.
- **Aufnahme A/C:** 25 kSa/s (Speichertiefe im AUTO-Modus nicht übernommen), Standardfirmware, Lauf 30 s bei 1000 1/min (`data/10_B4/lauf_AC.csv`). Daten `data/10_B4/AC_C1.csv`, `AC_C2.csv`.
- **Bilder:** `img/10_B4_HallAB_1000.png`, `img/10_B4_HallAC_1000.png`.
- **Auswertung:** Skript `b4_edges.ps1` (Scratchpad). Flanken mit Hysterese (1,0/2,3 V), Zeitpunkt linear interpoliert bei 1,65 V. Phase jeder Flanke relativ zur vorangehenden steigenden Flanke von A, in Grad el. der jeweiligen Periode, gemittelt über 186 Perioden. Bei 40 µs Auflösung (A/C) ist der Mittelwert dank zufälliger Phasenlage auf ≈ 0,1° genau.

## Flankenlagen (A↑ = 0°)

| Flanke | gemessen | Std je Periode | ideal |
|---|---|---|---|
| C↓ | 63,53° | 1,19° | 60° |
| B↑ | 119,67° | 2,92° | 120° |
| A↓ | 181,34° (A/B) / 181,40° (A/C) | 1,50° | 180° |
| C↑ | 241,74° | 1,73° | 240° |
| B↓ | 300,13° | 1,95° | 300° |

A↓ stimmt in beiden Aufnahmen auf 0,06° überein. Das bestätigt die Wiederholbarkeit, obwohl die Firmware unterschiedlich war (V3 bzw. Standard). Tastverhältnis von Hall A: 50,4 %.

## Sektorbreiten

| Sektor (von–bis) | A↑–C↓ | C↓–B↑ | B↑–A↓ | A↓–C↑ | C↑–B↓ | B↓–A↑ |
|---|---|---|---|---|---|---|
| Breite | 63,53° | 56,14° | 61,70° | 60,37° | 58,39° | 59,87° |
| Abweichung | +5,9 % | −6,4 % | +2,8 % | +0,6 % | −2,7 % | −0,2 % |

Die Periode beträgt 14,958 ms (≙ 1002,8 1/min). Die Std von Periode zu Periode ist 0,134 ms (0,90 %), min 14,72 ms, max 15,16 ms. Keine Störpulse < 100 µs auf A, B oder C.

## Vergleich mit der Drehzahlmessung (B5-Lauf 2, 600 s, Telemetrie je Hall-Zustand)

| Hall-Zustand | 1 | 3 | 2 | 6 | 4 | 5 |
|---|---|---|---|---|---|---|
| mittlere Drehzahl | +0,04 % | −0,73 % | −0,38 % | +0,53 % | −0,65 % | +1,05 % |
| Std | 12,4 | 13,1 | 15,5 | 8,4 | 13,2 | 7,3 1/min |

Würde die Firmware die Drehzahl aus der Dauer jedes einzelnen Sektors berechnen, müssten die Mittelwerte um bis zu ±6 % auseinanderliegen. Sie tun es nur um ≈ ±1 %.

## Bewertung (Kap. 5.5.2, m5)

- Die Sektoren sind messbar ungleich, bis ±6 %. Das passt zu Kim et al. (2011): Einbaulage der Hall-Sensoren und Magnetisierung.
- Die Drehzahlstreuung von 1,36 % hat zwei Anteile:
  - **Echte Welligkeit** der Drehzahl: Die volle elektrische Periode, die von der Sektorbreite nicht abhängt, schwankt um 0,9 %. Bei einem Motor ohne Last sind Rastmoment und Regelung plausible Ursachen.
  - **Rest aus den ungleichen Sektoren:** Er wird durch die Glättung in der Firmware auf etwa ±1 % je Zustand gedämpft.
- Aussage für den Bericht: Die Sektorfehler sind gemessen (RMS 3,9 %). Sie erklären die Streuung von 1,3–1,6 % nur zum Teil. Etwa zwei Drittel der Streuung (0,9 % von 1,36 %) sind echte Schwankungen der Periodendauer.
- Wie die Firmware die Drehzahl genau aus den eCAP-Zeiten bildet (Mittelung über wie viele Sektoren), habe ich hier nicht nachgesehen. Das ist eine Aufgabe für D am Build-Rechner.
