# B6 – Drehzahlmessung unter 300 1/min (Laborplan B6), 2026-12-15

## Aufbau

Standardfirmware, PVDD 24,4 V, Motor ohne Last. Weil `spd.ramp` nicht wirkt (B3), wird die Rampe 500 → 0 1/min in Stufen angenähert. Lauf (freigegeben): `focp_test run "500:3,400:2,300:2,250:2,200:2,150:2,100:2,50:2,0:1" 17 speed,speed_ref,hall_state,iq 10`. Telemetrie 2 kHz, 39 842 Abtastungen, 0 verloren, kein Fehler.

Die tatsächliche Drehzahl wird unabhängig von der Firmware-Messung aus den Wechseln von `hall_state` bestimmt: n = 60 / (24 · Sektordauer), 4 Polpaare, 6 Sektoren. Auswertefenster sind jeweils die letzten 1,5 s einer Stufe.

## Ergebnisse

| Soll (1/min) | `speed` Mittel | Std | min / max | aus Hall-Wechseln | Sektordauer | Anteil `speed` = 0 | i_q |
|---|---|---|---|---|---|---|---|
| 500 | 499,9 | 11,2 | 475 / 523 | 501,8 | 4,0–6,0 ms | 0 % | 0,74 A |
| 400 | 400,1 | 12,7 | 370 / 428 | 401,6 | 5,5–7,5 ms | 0 % | 0,72 A |
| 300 | 300,0 | 16,1 | 267 / 332 | 301,0 | 7,0–11,0 ms | 0 % | 0,70 A |
| 250 | 249,8 | 19,1 | 216 / 287 | 250,2 | 8,0–13,5 ms | 0 % | 0,68 A |
| 200 | 200,2 | 24,9 | 147 / 240 | 197,2 | 9,0–21,0 ms | 0 % | 0,65 A |
| **150** | 143,7 | **100,9** | **0** / 350 | **106,0** | **7,0–211 ms** | **18 %** | 0,76 A |
| **100** | 131,1 | 105,8 | 0 / 347 | 80,8 | 7,0–324 ms | 26 % | 0,70 A |
| **50** | 91,0 | 108,3 | 0 / 337 | 75,7 | 7,0–601 ms | 50 % | 0,87 A |

**Wann die Messung auf 0 fällt:** `speed` springt auf 0, wenn seit dem letzten Hall-Wechsel ≈ **125 ms** vergangen sind (18 Übergänge, höchstens 125,0 ms, Mittel 97 ms). 125 ms ist genau die Sektordauer bei 20 1/min, also dem Parameter `hall.n_min` = 20 1/min. Zwischen zwei Hall-Wechseln hält die Firmware den Messwert (1695 von 1710 Wertänderungen fallen auf einen Hall-Wechsel).

Zur Konstante 375 000 im erzeugten Code (`<S324>`, Vergleich des kleinsten eCAP-Zählers `TSCTR`): Sie bestimmt **nicht** die Abschaltgrenze der Drehzahlmessung, denn die gemessene Grenze liegt bei 125 ms und nicht bei 1,9 ms. Wozu sie dient (Zweig `Refresh_Halls`), ist nicht weiter untersucht.

## Bewertung

- **Bis 200 1/min misst und regelt der Antrieb sauber.** Der Mittelwert stimmt auf ±3 1/min mit der Drehzahl aus den Hall-Wechseln überein. Die Streuung wächst von 11 auf 25 1/min. Gegenüber der Flankenzeit (200 1/min = 12,5 ms je Sektor) gibt es keine Einschränkung durch Abschaltgrenzen der Messung.
- **Unter 200 1/min läuft der Motor nicht mehr gleichmäßig.** Die Sektordauern springen zwischen 7 ms (≈ 357 1/min) und 200–600 ms. Der Motor ruckt, steht kurz still und springt wieder an. Die tatsächliche mittlere Drehzahl (106 / 81 / 76 1/min) weicht deutlich vom Sollwert (150 / 100 / 50) ab. Die Drehzahlmessung ist dabei nicht die Ursache: Sie folgt den Hall-Wechseln korrekt und fällt erst nach 125 ms ohne Wechsel auf 0. Wahrscheinliche Ursachen (nicht geprüft): die hohe Coulomb-Reibung aus B3 (0,022 Nm ≈ 0,63 A i_q) zusammen mit der groben Winkelinformation (60°-Sektoren mit Interpolation) bei langen Sektorzeiten.
- **Untere Grenze des Betriebs:** praktisch ≈ 200 1/min für gleichmäßigen Lauf mit Hall-Sensoren und diesem Regler. Darunter wären ein Beobachter bzw. eine Interpolation, die bei langen Sektoren anders arbeitet, oder eine Reibungskompensation nötig. Das ist ein Vorschlag, nichts ist geändert.

Daten: `data/10_B6_Langsam.csv`. Auswerteskript: Scratchpad `b6_eval.ps1`.
