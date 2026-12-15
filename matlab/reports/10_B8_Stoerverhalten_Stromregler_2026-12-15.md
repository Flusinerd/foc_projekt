# B8 – Störverhalten des Stromreglers (Laborplan B8), 2026-12-15

## Frage

Der Stromregler ist nach dem Betragsoptimum ausgelegt (K_p = 0,255 V/A, K_i = 150 V/(A·s), T_n = K_p/K_i = 1,7 ms). Wie stark weicht i_d ab, wenn beim Beschleunigen ein großes i_q fließt (Verkopplung u_d ≈ −ω·L·i_q)? Daraus folgt, ob eine Entkopplung nötig ist.

## Aufbau und Läufe

Standardfirmware, PVDD 24,4 V, Motor ohne Last, `cur.Id_ref` = 0 A, `spd.Iq_min` = 0 A (kein Bremsen). Sollwertfolge `2500:2,1500:2,2500:2`. Die Sollwertrampe wirkt nicht (B3), deshalb steht i_q bei jedem Aufwärtssprung an der Grenze von 5,6 A. Beide Läufe vom Menschen freigegeben.

| Lauf | Signale, Teiler | Ergebnis |
|---|---|---|
| 1 | id, iq, ud, speed; 2 (10 kHz = 40 000 Werte/s) | **Bus überlastet:** 220 942 Abtastungen als verloren gemeldet. `focp_test` erhielt während des ganzen Laufs **keine Statusmeldung** (Anzeige blieb bei READY stehen). Daten unbrauchbar. |
| 2 | id, iq; 4 (5 kHz = 10 000 Werte/s) | 39 510 Abtastungen. Statusmeldungen kamen an. Auswertbar nach Korrektur der Zeitachse (unten). |

### Fehler im Host: Zeitachse und Verlustzähler

In Lauf 2 meldet `focp_test` „verloren 342 784“, und die CSV-Zeitachse reicht bis 76 s, obwohl die Aufzeichnung nur ≈ 8 s dauerte. Ursache: 1339-mal springt die Zeit um genau 255 Abtastungen. Offenbar ordnet der Host einzelne Rahmen, die in falscher Reihenfolge ankommen, über die 8-Bit-Folgenummer der nächsten Runde zu. Echte Lücken gab es nur 2683 Abtastungen (6,4 %). Für die Auswertung wird jeder 255er-Sprung als Abstand 0 behandelt (Dauer danach 8,17 s, passt zum Lauf). Korrigierte Daten: `data/10_B8_Stoerung_b_zeit.csv`. Derselbe Fehler erklärt wahrscheinlich das „verloren 1 163 939“ in A1 (Teiler 5). Der Host-Code ist nicht geändert.

## Ergebnisse (Lauf 2)

| | Anlauf 0 → 2500 1/min | Sprung 1500 → 2500 1/min |
|---|---|---|
| Beschleunigungsdauer (i_q > 2 A) | 98 ms | 44 ms |
| mittleres i_q dabei | 4,58 A | 3,92 A |
| mittleres i_d, erste 2 ms | +0,02 A | **+0,18 A** |
| mittleres i_d, danach | −0,07 A | −0,14 A |
| i_d, 1 ms geglättet, min / max | −2,45 / +2,26 A | −1,40 / +1,37 A |

Zum Vergleich i_d bei kleinem i_q (< 1,5 A, konstante Drehzahl): Mittel −0,11 A, **Standardabweichung 0,80 A**.

## Abschätzung (Auslegung)

L = 38,25 µH, R_s = 22,5 mΩ (Antriebsparameter).
- **Sprung von i_q bei Drehzahl** (Ereignis 2, 1500 1/min, ω_el = 628 rad/s): Die Verkopplung springt um ω·L·Δi_q ≈ 628 · 38,25·10⁻⁶ · 5 ≈ 0,12 V. Die erste Abweichung beträgt ≈ 0,12 V / (K_p + R_s) ≈ 0,43 A, abklingend mit T_n ≈ 1,7 ms. Gemessen: Mittel der ersten 2 ms +0,18 A gegenüber −0,11 A in Ruhe, also ≈ +0,3 A. **Das passt zur Abschätzung.**
- **Beschleunigung an der Stromgrenze** (Rampenstörung): Die Störung wächst mit dω/dt · L · i_q ≈ 4 · 2932 · 38,25·10⁻⁶ · 4,6 ≈ 2,1 V/s. Der PI-Regler hält dabei eine bleibende Abweichung von ≈ 2,1 / K_i ≈ 0,014 A. **Das ist nicht messbar**, gemessen ist kein Unterschied zum Ruhewert.

## Bewertung

- **Die Verkopplung ist messbar, aber klein.** Der Sprungfall ergibt ≈ 0,3 A für ≈ 2 ms, die Beschleunigung keine erkennbare bleibende Abweichung. Beides passt zur Rechnung mit den Antriebsparametern. Der langsame Störausgleich (T_n ≈ 1,7 ms) wirkt sich bei diesem Motor kaum aus, weil ω·L klein ist (bei 2500 1/min ≈ 0,04 Ω gegenüber K_p = 0,255 Ω).
- **Eine Entkopplung bzw. Vorsteuerung ist für diesen Motor nicht nötig.** Ihr Nutzen (≈ 0,3 A für 2 ms) liegt weit unter dem Rauschen von i_d.
- **Auffällig ist das Rauschen von i_d** mit einer Standardabweichung von 0,8 A (±2,4 A im 1-ms-Mittel) schon bei kleinem i_q. Es überdeckt jede Störwirkung der Verkopplung. Die Ursache ist nicht untersucht. Wahrscheinlich ist ein Winkelfehler der Hall-Interpolation (vgl. Drehzahlwelligkeit in B1, Sektorbreiten B4), denn bei falschem Winkel erscheinen Anteile des Phasenstroms in i_d. Eine Simulation mit gleicher Drehzahl (Vergleich mit Lauf C laut Plan) ist nicht durchgeführt.
- **Telemetrie-Grenze:** Belastbar sind ≈ 8 000–10 000 Werte/s. Darüber verliert der Host nicht nur Daten, sondern auch die Statusmeldungen und damit die Fehlerüberwachung (Lauf 1). Vorschlag, nicht umgesetzt: `focp_test` sollte Signalzahl × Rate begrenzen oder warnen. Der Host sollte außerdem die Folgenummer robust auswerten.

Daten: `data/10_B8_Stoerung.csv` (Lauf 1, unbrauchbar), `data/10_B8_Stoerung_b.csv` (Lauf 2, roh), `data/10_B8_Stoerung_b_zeit.csv` (Lauf 2, Zeitachse korrigiert). Auswerteskript: Scratchpad `b8_eval.ps1`.
