# A2 – Welches Signal vergleicht CMPSS3? (Laborplan A2), 2026-12-15

Abgeschlossen mit dem Schaltplan als Beleg, ohne Gleichstrommessung (Entscheidung des Menschen, 2026-12-15).

## 1. Eingangsauswahl des Komparators

Der F2838x hat **keinen analogen Eingangsmultiplexer** für die CMPSS. Im Analog-Subsystem (`ANALOGSUBSYS_BASE` 0x5D700, C2000Ware 4.00, `f2838x_analogsubsys.h` und `driverlib/inc/hw_asysctl.h`) gibt es nur Trim-, Temperatursensor- und Lock-Register. `CMPHPMXSEL`/`CMPLPMXSEL` existieren erst bei anderen Bausteinfamilien (z. B. F28004x). Die Vermutung „Mux auf Reset 0“ aus `09_Ueberstrom_2026-11-20.md` trifft deshalb nicht zu. CMPSS3 vergleicht fest am Pin **CMPIN3P = ADCINB2**. CMPIN3N = ADCINB3 dient nur als Gegeneingang.

## 2. Verdrahtung laut Schaltplan

Quelle: `CarPediem_Motorcontroller_schematic.pdf` (Stand 11.12.2023), Text mit `pdftotext -layout` ausgelesen. Die Verbindung bestimmen die Netznamen (Netlabels `NLADCINB0/2/3`).

| J1-Pin | Beschriftung an J1 | Netz | MCU-Pin (U4A) | Funktion |
|---|---|---|---|---|
| 14 | (ISENC) | ADCINB3 | 49 | ADCINB3, CMPIN3N |
| 16 | (ISENB) | ADCINB2 | 48 | ADCINB2, **CMPIN3P → CMPSS3** |
| 18 | (ISENA) | ADCINB0 | 46 | ADCINB0, VDAC (kein Komparator) |

**Ergebnis:** CMPSS3 vergleicht das Signal von **J1.16 (ISENB)**, also i_B. Das stimmt mit Firmware (`I_B` an ADCINB2, SOC1) und Konzept (`docs/FOC-Framework_Konzept.md`) überein.

**Hinweis Schaltplan:** Auf dem MCU-Blatt tragen dieselben Netze abweichende Kommentare: ADCINB2 „(ISENC)“, ADCINB3 „(ISENB)“, ADCINC2 (Pin 31, CMPIN6P) „(ISENA)“. Das sind nur Textkommentare ohne elektrische Wirkung. Sie deuten auf eine frühere, geänderte Belegung hin und sollten bei einer Revision bereinigt werden.

## 3. Stand der früheren Widersprüche

- **„ISENB nie über der Schwelle“** (Messung Scope1–5): entfällt. Laut Korrektur vom 2026-12-01 in `09_Ueberstrom_2026-11-20.md` lag der Tastkopf an J1.18 (ISENA), nicht an J1.16.
- **Auslöserichtung passt zu i_A statt i_B** (Versuche H3, Filt16, L, Telemetrie): **nicht erklärt**. Diese Daten betrifft die Tastkopf-Verwechslung nicht. Die Gleichstrommessung, die das klären würde, wurde nicht durchgeführt (1 A in MOTA/MOTB/MOTC, PVDD aus, DACLVALS per JTAG auf ≈ 2042 Counts, `host/tools/ccs_dc_test.js` mit `FOC_DACL`). Der Befund bleibt offen. Eine mögliche, nicht geprüfte Erklärung ist, dass die Leistungsplatine J1.16 einen anderen Phasenstrom zuführt als beschriftet. Dagegen spricht, dass die Firmware i_B aus demselben Pin liest und die Regelung mit dieser Zuordnung stabil läuft.

## Folgerung für den Bericht

Kap. 9.4, „Offener Befund“ (`bericht/kapitel/09_schutzfunktionen.tex`, ab Zeile 422): Die Eingangsauswahl ist geklärt (fest, kein Mux), die Steckerzuordnung laut Schaltplan ebenfalls (J1.16 → CMPIN3P). Offen bleibt nur die Auslöserichtung in den drei Versuchen. Der Text ist noch nicht angepasst.
