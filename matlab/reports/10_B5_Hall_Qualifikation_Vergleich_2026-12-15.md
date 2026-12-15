# B5 – Hall-Qualifikation: Vergleichslauf (Laborplan B5, M4), 2026-12-15

**Ergebnis:** Auch ohne Eingangsqualifikation trat in 10 min bei 1000 1/min **kein** Drehzahlsprung auf. Der Lauf ist von der Referenz mit Qualifikation (09_Hall_Qualifikation, 2026-11-10) nicht zu unterscheiden. Die Wirksamkeit der Qualifikation ist damit **nicht belegt**. Die Sprünge aus dem November (≈ 1 je 54 s vor Einführung der Qualifikation) treten im heutigen Aufbau nicht mehr auf.

## Variante V3

`matlab/tools/foc_prep_hallsync.m`: nur im Speicher GPIO24..26 von „Qualification using 6 samples“ zurück auf „Synchronize to SYSCLKOUT only“ (Stand vor HW10). Alles andere wie im Endstand, auch QualPRD = 10. Protokolle `10_V3_codegen.log`, `10_V3_flash.log`. Danach Standardfirmware zurückgeflasht (`10_Standard_flash3.log`), Antrieb READY.

## Durchführung

Gleicher Befehl wie die Referenz: `focp_test run 1000 600 speed,hall_state 10 … --freigabe` (2 kHz), PVDD 24,4 V, Motor ohne Last. Alle Läufe vom Menschen freigegeben.

- **Lauf 1** (`data/10_B5_V3_Lauf1000_10min.csv`): Nach 39,25 s HW-Überstrom (FAULT 0x0001). Zu diesem Zeitpunkt klemmte der Mensch Tastköpfe für B4 an J2 an (vom Menschen bestätigt). Bis 39,20 s lief der Antrieb sauber bei 1002 1/min: 0 Sprünge, 0 unzulässige Hall-Übergänge. Danach folgt nur gleichmäßiges Auslaufen mit sauberer Hall-Folge. Der Hall-Pfad hat den Überstrom also nicht angekündigt. Wahrscheinliche Ursache ist eine Störung durch das Anklemmen in den empfindlichen Überstrompfad (CMPSS3 an ISENB). Nicht weiter untersucht. Quittiert, Lauf wiederholt.
- **Lauf 2** (`data/10_B5_V3_Lauf1000_10min_b.csv`): 600 s, 1 203 712 Abtastungen, 0 verloren, kein Fehler. Die Tastköpfe lagen dabei die ganze Zeit an Hall A und B (J2.13/J2.15, Masse J1.4).

## Auswertung (5…595 s bzw. 3 s bis Ende − 2 s)

| | V3 ohne Qualifikation | Referenz 09 mit Qualifikation |
|---|---|---|
| Sprünge > 1,3 × Median | **0** | 0 |
| Werte < 0,7 × Median | 0 | – |
| Unzulässige Hall-Übergänge | 0 | 0 |
| Mittel / Std der Drehzahl | 1000,0 / 13,6 1/min (1,36 %) | 1000,0 / 13,6 1/min (1,36 %) |
| min / max | 965 / 1033 | 964 / 1034 |

Am Oszilloskop gab es auf Hall A und B in 2 × 2,8 s keine Pulse < 100 µs (B4).

## Bewertung für den Bericht (M4)

- Die Aussage „Mit Eingangsqualifikation traten keine Drehzahlsprünge auf“ bleibt richtig. Ein ursächlicher Nachweis ist sie nicht. Ohne Qualifikation ist das Ergebnis heute gleich.
- Mögliche Gründe:
  - Die Störquelle vom November gibt es nicht mehr (Verkabelung, Aufbau, andere Last am Netzteil).
  - Eine andere Änderung zwischen November und heute hat gewirkt.
- Die Qualifikation bleibt als Schutz sinnvoll: Die Hall-Leitungen haben weder Filter noch Schmitt-Trigger (HW10). Die Pulse bis 500 ns, die sie verwirft, kosten im Betrieb nichts.
- Vorschlag Kurzfassung/Fazit: „Ein Vergleichslauf ohne Qualifikation zeigte im heutigen Aufbau ebenfalls keine Sprünge; die Qualifikation ist als Schutzmaßnahme beibehalten, ihre Wirkung auf die früher beobachteten Sprünge ist nicht nachgewiesen.“
