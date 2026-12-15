# B1 – Kleinsignalsprünge des Drehzahlreglers (Laborplan B1), 2026-12-15

## Aufbau

Standardfirmware `app_speed` (Profil `datasheet`), PVDD 24,4 V, Motor ohne Last. Lauf vom Menschen freigegeben:

`focp_test run "1000:4,1100:2,1000:2,1100:2,1000:2,2000:4,2100:2,2000:2,2100:2,2000:2" 24 speed,speed_ref,iq_ref,iq 10 data/10_B1_Spruenge.csv`

Telemetrie mit 2 kHz (51 788 Abtastungen, 0 verloren). Reglerparameter laut Antrieb: `spd.Kp` = 0,00532 A/(1/min), `spd.Ki` = 0,0418 A/(1/min·s), `spd.Iq_max` = 5,6 A, Parameter `spd.ramp` = 5000 1/(min·s). **Die Rampe wirkt nicht:** `speed_ref` springt in der Telemetrie in einer Abtastung (0,5 ms) auf den neuen Wert, und i_q,ref springt sofort mit (Nachweis in `10_B3_J_Reibung_2026-12-15.md`). Die Sprünge sind also echte Sprünge.

Die Spitze von i_q,ref lag bei 0,62 bzw. 0,67 A, weit unter 5,6 A. Der Regler blieb also im linearen Bereich, wie gefordert.

## Auswertung

Sprungbeginn ist der Zeitpunkt, an dem `speed_ref` den alten Wert verlässt. Die Antwort wird auf den Sprung normiert, y = (n − n_vorher)/100 (n_vorher = Mittel der 0,5 s davor). Abwärtssprünge werden gespiegelt, und je Arbeitspunkt wird über 4 Sprünge gemittelt. Danach folgt eine Glättung über 10 ms (Skript: Scratchpad `b1_eval.ps1`, Mittelwerte in `data/10_B1/10_B1_mittel_1000.csv` bzw. `_2000.csv`).

**Störgröße Drehzahlwelligkeit:** Im eingeschwungenen Zustand schwankt die gemessene Drehzahl mit einer Standardabweichung von 14–15 1/min bei 1000 1/min und von 28 1/min bei 2000 1/min. Die Welligkeit wächst also proportional zur Drehzahl, was auf Fehler der Hall-Sektorbreite hindeutet (B4). Das ist 14–28 % der Sprunghöhe. Nach Mittelung und Glättung bleibt ein Rest von 3,4 % bzw. 5,4 % (Standardabweichung von y nach 600 ms). Das Maximum wird dadurch nach oben verfälscht. Es ist deshalb mit zwei Glättungen angegeben.

## Ergebnisse

| Größe | 1000 1/min | 2000 1/min | Erwartung (Auslegung) |
|---|---|---|---|
| Überschwingen (10 ms / 40 ms geglättet) | 21,5 % / 18,1 % | 24,6 % / 16,9 % | ≈ 13,5 % |
| Zeitpunkt des Maximums | 125–129 ms | 167–181 ms | ≈ 4/ω_c ≈ 127 ms |
| Anstiegszeit 10–90 % | 41 ms | 45 ms | – |
| erstes Erreichen von 100 % | 63 ms | 65 ms | – |
| Endwert | 0,995 | 1,011 | 1 (I-Anteil) |
| Ausregeln auf ±5 % | nicht bestimmbar (Restrauschen ≥ 3,4 %) | nicht bestimmbar | – |

Einzelsprünge (10 ms geglättet, durch das Rauschen nach oben verfälscht): 1000 1/min 27,6–29,4 % bei 112–139 ms. 2000 1/min 31,7–35,5 % bei 121–210 ms.

## Bewertung

- **Zeitverhalten bei 1000 1/min wie ausgelegt:** Das Maximum liegt bei 125–129 ms, erwartet sind ≈ 127 ms.
- **Überschwingen höher als ausgelegt:** 17–22 % bei 1000 1/min und 17–25 % bei 2000 1/min, gegenüber 13,5 %. Selbst die konservative Schätzung (40 ms Glättung) liegt über der Auslegung. Mögliche Ursachen, nicht geprüft: kleineres J als in der Auslegung angenommen (B3 klärt das), Totzeit der Drehzahlmessung (Hall-Periodenmessung) und das Rauschen selbst.
- **Bei 2000 1/min langsamer** (Maximum 167–181 ms): Bei einem idealen PI-Regler mit konstantem J sollte die Lage des Maximums nicht von der Drehzahl abhängen. Die Unsicherheit ist hier wegen der doppelten Welligkeit größer. Eine drehzahlabhängige Reibung (B3) ist eine mögliche Erklärung.
- **Ausregelzeit:** Mit dieser Welligkeit ist ein ±5-%-Band bei 100-1/min-Sprüngen nicht messbar. Belastbarer wären mehr Wiederholungen (Mittelung über ≥ 16 Sprünge) oder Sprünge von 200 1/min, wobei i_q,ref dann bis ≈ 1,3 A ginge und der Regler weiter linear bliebe.

## Wiederholung: 16 Sprünge zu 200 1/min je Arbeitspunkt (maßgeblich)

Lauf (freigegeben): `1000:3`, dann 8 × (`1200:2,1000:2`), `2000:3`, dann 8 × (`2200:2,2000:2`), insgesamt 70 s, Telemetrie 2 kHz (144 127 Abtastungen, 6 verloren). Die Auswertung ist dieselbe wie oben (Sprunghöhe 200 1/min, Mittel aus 16 Sprüngen). Das Restrauschen nach Mittelung beträgt nur noch **0,6 % bzw. 0,9 %** (vorher 3,4 % / 5,4 %). i_q,ref erreichte höchstens 0,96 / 0,98 A, der Regler blieb also linear.

| Größe | 1000 1/min | 2000 1/min | Erwartung (Auslegung) |
|---|---|---|---|
| **Überschwingen** (10 ms / 40 ms geglättet) | **13,5 % / 12,7 %** | **14,2 % / 12,3 %** | ≈ 13,5 % |
| **Zeitpunkt des Maximums** | **125–135 ms** | **131–136 ms** | ≈ 4/ω_c ≈ 127 ms |
| Anstiegszeit 10–90 % | 47 ms | 49 ms | – |
| erstes Erreichen von 100 % | 68 ms | 70 ms | – |
| **Ausregeln auf ±5 %** | **234 ms** | **267 ms** | – |
| Unterschwinger danach | −1,3 % bei 537 ms | −2,1 % bei 573 ms | – |
| Endwert | 1,001 | 1,001 | 1 |

Daten: `data/10_B1_Spruenge200.csv`, `data/10_B1/10_B1_mittel_1000_200.csv`, `_2000_200.csv`.

## Bewertung (ersetzt die vorläufige Bewertung oben)

- **Die Auslegung ist bestätigt.** Das Überschwingen liegt bei 12,3–14,2 % (ausgelegt ≈ 13,5 %), das Maximum bei 125–136 ms (ausgelegt ≈ 127 ms), und zwar bei 1000 und bei 2000 1/min gleich. Der Drehzahlregler verhält sich also wie in Kap. 5 berechnet. Der Sollwert springt ungerampt (siehe Aufbau), die Antwort ist also die echte Sprungantwort.
- **Der erste Lauf (100 1/min, 4 Sprünge) war vom Rauschen dominiert.** Die dort berechneten 17–25 % Überschwingen und die Drehzahlabhängigkeit des Maximums waren Messartefakte der Drehzahlwelligkeit (14–28 1/min), keine Eigenschaft des Reglers.
- **Ausregelzeit** auf ±5 %: 234 bzw. 267 ms.

Daten erster Lauf: `data/10_B1_Spruenge.csv`, `data/10_B1/10_B1_mittel_1000.csv`, `_2000.csv`.
