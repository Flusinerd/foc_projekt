# Bedienung mit FOC Studio an der Hardware (2026-12-01)

Nachweis für Kriterium 3 („Alle Fehler werden in FOC Studio angezeigt“) und Kriterium 4 (Bedienung). Der Mensch hat FOC Studio bedient, Stand `build/host/studio/focstudio.exe` (b86264a, neuer Sicherheitsdialog). Firmware: normale Firmware (Überstrom 15 A), Profil `datasheet`, Motor ohne Last, PVDD 24,3 V.
Bilder: `img/09_FS_1_Verbinden.png` … `09_FS_12_Ereignisse.png`.

| Nr. | Schritt | Ergebnis | Bild |
|---|---|---|---|
| 1 | Verbinden (CANable, 1 Mbit/s, Knoten 1) | Dialog mit Schnittstelle, Adapter, Bitrate, Knoten | 09_FS_1 |
| 2 | Übersicht nach dem Verbinden | „Bereit“, 24,3 V, 18,4 °C, Regelmodus Drehzahl, Lagegeber Hall, keine Fehler | 09_FS_2 |
| 3 | Freigeben, Sicherheitsdialog | vier Punkte, Punkt 3 neu: „Der Ausgang des Netzteils lässt sich sofort abschalten (Not-Aus)“. „Freigeben“ erst nach allen vier Haken | 09_FS_3, 09_FS_4 |
| 4 | Lauf mit Sollwert 1000 min⁻¹ | „In Betrieb“, Drehzahl folgt dem Sprung. Beim Anlauf kurz i_q ≈ 7 A bei i_q,ref ≈ 5,6 A (Überschwingen des Stromreglers, wenige ms) | 09_FS_5 |
| 5 | Expertenmodus für Scope und Parameter | Warnhinweis vor Freischaltung | 09_FS_6 |
| 6 | Live-Scope ia/ib/ic | Teiler 10 → **2000 Hz bei 20 kHz Basistakt**, 1 Abtastwert verloren. Bei 50 ms sind drei um 120° versetzte Ströme mit ±1 A zu sehen, **treppenförmig durch die Hall-Rasterung** (Sprung alle ≈ 2,5 ms). Drehzahl in Stufen je Hall-Flanke | 09_FS_7, 09_FS_8 |
| 7 | Parameter zur Laufzeit | `spd.Kp` editiert (0,0064, „1 Änderung noch nicht geschrieben“), Liste mit allen Parametern und Grenzen | 09_FS_9, 09_FS_10 |
| 8 | Fehler auslösen: `inv.I_max` = 2 A, Freigeben | **Zustand „Fehler“**, unter „Aktive Fehler“ **„Überstrom“** mit Hinweistext, „Freigeben“ gesperrt, „Fehler quittieren“ aktiv | 09_FS_11 |
| 9 | `inv.I_max` = 15 A, Quittieren | wieder „Bereit“ (vom Menschen bestätigt) | – |
| 10 | Reiter „Ereignisse“ | **nur „Verbunden …“**, kein Eintrag für Fehler, Zustandswechsel oder Quittieren | 09_FS_12 |

## Bewertung

- **Kriterium 4** ist erfüllt: Installer-Programm, Verbinden, Sollwert, Freigabe mit Sicherheitsabfrage, Live-Scope der Ströme mit 20-kHz-Basistakt, Reglerparameter zur Laufzeit.
- **Kriterium 3, Fehleranzeige:** Aktive Fehler werden in der Übersicht mit Text und Hinweis angezeigt. Die übrigen Schutzfunktionen sind über die Fehlerbits im STATUS gleich angebunden und mit `focp_test` nachgewiesen (`09_S_Sicherheit_2026-12-01.md`, `09_Ueberstrom_2026-11-20.md`).
- **Befund Ereignisliste:** Die Ereignisliste von FOC Studio füllt sich aus EVENT-Meldungen des Antriebs. Die Firmware von `app_speed` (`firmware/focp_c28x.c`) sendet keine EVENTs (`focp_target_event` wird nie aufgerufen), sie meldet Zustand und Fehler nur im STATUS. Am echten Antrieb bleibt die Historie daher leer. Mit dem virtuellen Antrieb funktioniert sie. Behebung (offen): EVENT bei jeder Änderung von Zustand oder Fehlerbits in `focp_c28x_step`, oder FOC Studio leitet Ereignisse aus den STATUS-Änderungen ab.
- **Software-Überstrom** heißt in FOC Studio „Überstrom“, der Hardware-Trip „Hardware-Überstrom“ (`host/studio/FaultText.cpp`).

## Behebung Ereignisliste (2026-12-01)

`focp_c28x_step` sendet jetzt im STATUS-Takt (100 ms) bei Änderungen EVENT-Meldungen. Gesendet wird nur im FOCP-Betrieb, damit ohne Host nichts aufläuft:
- `FOCP_EV_FAULT_SET` mit den neu gesetzten Fehlerbits
- `FOCP_EV_FAULT_CLEAR` mit den gelöschten Fehlerbits
- `FOCP_EV_STATE` mit dem neuen Zustand

Nach dem ersten FOCP-Rahmen werden Zustand und bereits aktive Fehler einmal gemeldet. FOC Studio (`Device.cpp`, `FOCP_FN_EVENT`) trägt sie in die Ereignisliste ein, mit Stufe Fehler bzw. Info.

Nachweise:
- `test_protocol`: Überspannung erzeugt EVENT 0x251 FAULT_SET mit Bit 0x0008, nach dem Ende FAULT_CLEAR. Alle 5 PC-Tests bestehen.
- `foc_codegen`: 0 Warnungen. Der erste Lauf meldete wieder fälschlich „Dirty“, die Modelle waren unverändert.
- **Hardware (Stand 5e4a707, geflasht):** Ereignisliste nach Verbinden und Überstrom-Test (`inv.I_max` = 2 A, Freigeben, 15 A, Quittieren):
  - 14:04:54.255 Verbunden
  - 14:04:54.318 Zustand: Bereit
  - 14:05:20.423 **Fehler: Überstrom** (Stufe Fehler, mit Hinweistext)
  - 14:05:20.423 Zustand: Fehler
  - 14:05:37.712 Quittiert: Überstrom
  - 14:05:37.712 Zustand: Bereit

  Bilder `09_FS_13` bis `09_FS_15`. Der kurze Zustand „In Betrieb“ zwischen Freigeben und Trip erscheint nicht, weil beides innerhalb eines STATUS-Takts (100 ms) lag. **Befund behoben.**
