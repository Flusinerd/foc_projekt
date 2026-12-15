# C6 – Unterspannung an der Schwelle (Laborplan C6), 2026-12-15

**Ergebnis:**
- Das Unterspannungsbit (0x0004) **flattert**. In ≈ 2 min Pendeln um 17,5 V wurde es **37-mal** gesetzt und wieder gelöscht, oft im Abstand von 0,5 s.
- Eine Hysterese ist nicht zu erkennen:
  - gesetzt bei abgelesenen 17,09–17,50 V,
  - gelöscht bei 17,55–17,77 V.
- Im Zustand READY rastet das Bit nicht ein: Der Antrieb blieb die ganze Zeit READY, eine Quittierung war nicht nötig.

## Durchführung

- **Aufbau:** Standardfirmware, Antrieb READY, nicht freigegeben, Motor still. Multimeter (C1) noch in der PVDD-Leitung.
- **Aufzeichnung:** `focp_test watch 240`, Status alle 0,5 s mit Udc, Zustand und Fehlerbits, zusätzlich jede Änderung eines Fehlerbits. Daten: `data/10_C6_Unterspannung_watch.txt`.
- **Ablauf:** Der Mensch drehte das Netzteil von 24 V langsam auf ≈ 18 V (54–75 s). Dann pendelte er etwa 100 s zwischen ≈ 16,9 und 18,3 V (89–189 s) und drehte zurück auf 24 V (189–205 s).
- Bei 3–11 s war PVDD kurz aus (Udc bis 2,3 V, Unterspannung gesetzt). Danach war sie wieder da, das Bit verschwand von selbst.

## Auswertung (89–189 s)

| Größe | Wert |
|---|---|
| Setzen des Bits | 37 |
| Udc beim Setzen (erste Ablesung mit Bit) | 17,09–17,50 V |
| Udc beim Löschen (erste Ablesung ohne Bit) | 17,55–17,77 V |
| Rauschen der Udc-Ablesung bei 24 V (205–240 s) | 24,13–24,71 V, Std 0,12 V |

Die Ablesung alle 0,5 s ist gröber als die Bitwechsel. Viele Wechsel liegen zwischen zwei Ablesungen, „Fehler +“ und „Fehler −“ erscheinen dann zum selben Zeitstempel. Die Firmware prüft deutlich häufiger. Die Schwelle liegt nach den Ablesungen bei **≈ 17,5 V**. Setz- und Löschwerte liegen nur ≈ 0,05–0,3 V auseinander, also innerhalb des Udc-Rauschens. Eine Hysterese, die das Rauschen überdeckt, gibt es damit nicht.

## Bewertung

- Bei einer Versorgung nahe 17,5 V, etwa bei einem schwachen Netzteil oder Akku unter Last, schaltet das Bit im Takt des Messrauschens.
- **Im Lauf nicht getestet:** Ob ein Setzen während RUN zu FAULT mit Quittierpflicht führt, muss noch geprüft werden. Laut A5 und B5 rasten Fehler im Lauf ein. Unterspannung im Lauf wäre dann ein einmaliger Abbruch und kein Flattern der Endstufe. Im Stillstand wirkt sich das Flattern nur auf die Statusmeldungen aus.
- **Empfehlung:** Eine Hysterese von ≈ 0,5–1 V vorsehen, z. B. setzen bei 17,5 V und löschen erst über 18,5 V. Alternativ eine Entprellzeit. Das ist eine Änderung im Modell und noch nicht umgesetzt.
