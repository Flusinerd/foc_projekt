# C2 – Telemetrie-Verlustrate (Laborplan C2, m8), 2026-12-15

**Ergebnis:** 60 s, 4 Signale, Teiler 5 (4 kHz): **5,4 % der Abtastungen verloren** (12 910 von 240 034). Die Lücken betreffen fast immer einzelne Abtastungen.

## Durchführung

Standardfirmware, Antrieb READY, nicht freigegeben. Gemessen nach der Korrektur der Umsortierung im Host (siehe B2-Bericht).

`focp_test record speed,id,iq,hall_state 5 60 data/10_C2_Telemetrie_4sig_div5_60s.csv`

4 Signale brauchen 2 CAN-Rahmen je Abtastung. Bei 4 kHz sind das **8 000 Rahmen/s**.

## Ergebnis

| Größe | Wert |
|---|---|
| empfangen | 227 124 Abtastungen |
| verloren (Host-Zähler) | 12 910 (5,4 %) |
| Lücken, Zeitabstand 500 µs (1 Abtastung fehlt) | 12 534 |
| Lücken 750 µs / 1 ms / größte | 22 / 78 / 1,25 ms |

Vergleich mit einem Signal bei 10 kHz (B2-Nachtrag, 10 000 Rahmen/s): ≈ 28 % Verlust, Lücken meist 3–4 Abtastungen.

## Bewertung (m8)

- Die Grenze liegt zwischen 8 000 und 10 000 Rahmen/s. Ob der Engpass auf dem Bus oder im Sendepuffer der Firmware liegt, ist nicht getrennt untersucht: 6 Sendeobjekte, ein Rahmen alle 125 µs bei 8 kHz.
- Für eine verlustfreie Aufzeichnung sollte die Rahmenrate unter ≈ 7 000/s bleiben, z. B. 4 Signale bei Teiler 6 oder mehr.

## Nebenbefund: Zeitauflösung in den CSV-Dateien (behoben)

`fochost::Device::exportCsv` schrieb die Zeit mit nur 6 signifikanten Stellen (Standard von `std::ofstream`). Die Folgen:
- ab t = 10 s Auflösung 100 µs, ab 100 s nur 1 ms;
- hier deshalb scheinbare Schritte von 200/300 µs statt 250 µs.

Behoben mit `f.precision(10)`; alle 6 Host-Tests bestanden.

Betroffen sind alle CSV-Dateien von heute mit t > 10 s, z. B. B5 (Zeitachse bis 600 s). Ihre Auswertungen nutzen nur die Werte bzw. kurze Abschnitte unter 10 s und bleiben gültig. Für B5 gilt das, weil Sprünge über die Werte gezählt werden.
