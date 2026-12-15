# B7 – Induktivität des Motors (Laborplan B7), 2026-12-15

## Frage

Stimmt die Induktivität des Motors mit dem Datenblattwert überein, den Konfiguration und Stromreglerauslegung verwenden, und ist die Annahme Ld = Lq haltbar?

Konfiguration (`config/foc_cfg_motor_eci6360.m`, ECI 63.60): L_Klemme = 76,5 µH, Sternschaltung, `motor.Ld = motor.Lq` = 38,25 µH pro Strang (Annahme Oberflächenmagnete).

## Abweichung vom Laborplan

Der Laborplan sieht einen Spannungssprung bei blockiertem Rotor vor (Zeitkonstante des Stroms). Der Rotor ließ sich im Aufbau weder blockieren noch von Hand drehen. Stattdessen wurde mit einem RCL-Messgerät in **einer** Rotorstellung gemessen.

## Aufbau

- **Messgerät:** Philips PM 6303 RCL meter, feste Messfrequenz 1 kHz, Kelvin-Messklemmen, Anzeige Ls (Serienersatzschaltbild).
- **Motor:** Netzteil aus, die drei Motorleitungen (Lila, Braun, Gelb) vom Umrichter abgeklemmt. Gemessen wurde zwischen je zwei Leitungen, der dritte Anschluss blieb frei.
- **Nullabgleich:** Das Gerät hat keinen Abgleich für Kurzschluss (Co TRIM gleicht nur die Streukapazität bei offenen Klemmen ab). Die Restwerte der kurzgeschlossenen Klemmen, **L₀ = 0,3 µH** und **R₀ = 0,038 Ω**, wurden von Hand abgezogen.

## Messwerte

| Paar | Anzeige | L_LL (− L₀) | L pro Strang (÷ 2) |
|---|---|---|---|
| Lila–Braun | 67,9 µH | 67,6 µH | 33,8 µH |
| Lila–Gelb | 88,8 µH | 88,5 µH | 44,3 µH |
| Braun–Gelb | 69,0 µH | 68,7 µH | 34,4 µH |
| **Mittel** | | **74,9 µH** | **37,5 µH** |

Der Mittelwert liegt 2 % unter dem Datenblattwert (76,5 µH bzw. 38,25 µH pro Strang).

## Auswertung Ld/Lq aus einer Rotorstellung

Bei einem Motor mit Schenkeligkeit hängt die Leiter-Leiter-Induktivität vom doppelten elektrischen Rotorwinkel ab: L_LL,k = L_m + ΔL·cos(2θ + φ_k). Die drei Klemmenpaare sind elektrisch um 120° versetzt, im doppelten Winkel also um 240°. Sie liefern damit drei gleichmäßig verteilte Stützstellen derselben Kurve:

- L_m = Mittelwert = 74,9 µH
- Abweichungen d_k = −7,3 / +13,6 / −6,2 µH
- ΔL = √(⅔ · Σ d_k²) = 13,6 µH → L_LL zwischen 61,3 und 88,5 µH

| | pro Strang | Konfiguration |
|---|---|---|
| Ld ≈ L_LL,min / 2 | **30,7 µH** | 38,25 µH |
| Lq ≈ L_LL,max / 2 | **44,3 µH** | 38,25 µH |
| (Ld + Lq)/2 | 37,5 µH | 38,25 µH |
| Lq / Ld | 1,44 | 1 |

Das Paar Lila–Gelb liegt in dieser Stellung fast genau im Maximum (d = +13,6 µH ≈ ΔL). Das spricht für eine in sich stimmige Kurve.

**Annahme:** Die Auswertung setzt eine symmetrische Wicklung voraus. Eine ungleiche Wicklung (z. B. Übergangswiderstand, Windungszahl) erzeugt in einer einzigen Rotorstellung dasselbe Bild. Ohne eine zweite Rotorstellung lässt sich das nicht trennen. Die Werte für Ld und Lq sind deshalb eine **Schätzung**.

## Bewertung

- **Die mittlere Induktivität bestätigt das Datenblatt** (−2 %). Damit stimmt die Grundlage der Stromreglerauslegung.
- **Die Annahme Ld = Lq trifft nur grob zu.** Die Schätzung ergibt Lq/Ld ≈ 1,44. Für einen Stromregler mit Auslegung auf 38,25 µH ist die q-Achse damit etwa 15 % langsamer und die d-Achse etwa 25 % schneller als geplant. Beides ist für Stabilität und Reserve unkritisch. Für B2 (Stromregler-Sprung) erklärt es mögliche Unterschiede zwischen i_d- und i_q-Sprung.
- **Widerstand:** Rs bei 1 kHz enthält Wirbelstrom- und Eisenverluste, und der Klemmenwiderstand laut Datenblatt (45 mΩ) liegt in der Größenordnung von R₀. Die Messung mit dem RCL-Meter taugt daher nicht für `motor.Rs`. Vorschlag: Gleichstrommessung U/I bei ≈ 2 A zwischen zwei Klemmen, Spannung direkt an den Klemmen abgegriffen (nicht durchgeführt).
- **Offen:** eine zweite Rotorstellung für Lila–Gelb (zum Beispiel nach einem kurzen Lauf). Bleibt der Wert dort bei ≈ 89 µH, ist die Wicklung ungleich. Wandert er, ist der Motor schenkelpolig.

## Hinweis zum Aufbau

Nach der Messung wurden die Motorleitungen in der ursprünglichen Zuordnung wieder an den Umrichter angeschlossen (vom Menschen bestätigt). Vertauschte Leitungen würden Hall-Zuordnung und Drehrichtung verfälschen. Die Zuordnung sollte deshalb beim nächsten Lauf an der Drehrichtung und an einem ruhigen Stromverlauf geprüft werden.
