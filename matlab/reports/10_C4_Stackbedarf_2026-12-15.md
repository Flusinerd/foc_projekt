# C4 – Stackbedarf (Laborplan C4, Kap. 7.3.4), 2026-12-15

**Ergebnis:**
- Höchster gemessener Stackbedarf: **454 von 1024 Worten (44,3 %)** nach einem Lastlauf von 2 min mit voller Telemetrie.
- Reserve: 570 Worte (56 %).

## Verfahren

- **Stackbereich:** `.stack` liegt laut `matlab/app_speed_ert_rtw/app_speed.map` (Standardfirmware, gebaut 14:37) bei 0x01B0, 0x400 Worte. Er wächst nach oben (C28x).
- **Skript:** `host/tools/ccs_stack.js` verbindet über JTAG ohne Reset (`f28388D_nogel.ccxml`) und hält die CPU nur kurz an:
  - `FOC_STACK=fill`: füllt den Bereich ab SP + 16 bis zum Stackende mit 0xA5A5 und prüft danach.
  - `FOC_STACK=read`: sucht die höchste Adresse, deren Wert vom Muster abweicht.
- Füllen und Lesen nur im Zustand READY.

## Ablauf

1. **Erster Versuch:** Gefüllt ab 0x252 (SP 0x242), Grundwert nach 3 s READY: 344 Worte. Der Lastlauf startete nicht, weil der Antrieb in FAULT 0x0001 stand (HW-Überstrom, siehe unten). Dieser Zustand samt Fehlerbehandlung führte zu 424 Worten.
2. **Nach Aus- und Einschalten:** Power-up-Überstrom quittiert, neu gefüllt ab 0x1C8 (SP 0x1B8, 1000 Worte, 0 Abweichungen). Grundwert READY: 344 Worte.
3. **Lastlauf:** `focp_test run "1000:30,2500:30,1000:30,2500:30" 120 speed,id,iq,hall_state 5 … --freigabe`, vom Menschen freigegeben, kein Fehler.
   - Damit laufen Strom-ISR, Drehzahltask und eCAP-Interrupts mit Beschleunigen und Bremsen an der Stromgrenze, dazu FOCP mit Telemetrie unter Vollast.
   - Daten: `data/10_C4_Lastlauf.csv`.
   - 25 % der Abtastungen gingen verloren: 2 Rahmen je Abtastung bei 4 kHz plus Statusverkehr im Lauf, siehe C2.
4. **Lesen nach dem Lauf:** höchste überschriebene Adresse 0x375, also **454 Worte**. Das erste Musterwort liegt genau an Offset 454, darüber ist das Muster vollständig erhalten.

| Phase | Bedarf |
|---|---|
| READY (Sekunden nach dem Füllen) | 344 Worte (33,6 %) |
| READY mit Überstrom-Fehlerbehandlung | 424 Worte (41,4 %) |
| Lastlauf 2 min 1000/2500 1/min mit Telemetrie | 454 Worte (44,3 %) |

## Einschränkungen

- Gemessen ist der **beobachtete** Höchstwert in 2 min, nicht der ungünstigste mögliche Fall. Seltene Verschachtelungen von Interrupts, etwa eCAP in der Strom-ISR während eines FOCP-Parameterzugriffs, können mehr brauchen.
- Der Bereich unterhalb des Füllbeginns (0x1B0–0x1C7) wird nicht bewertet. Er liegt unter dem gemessenen Höchstwert und ändert das Ergebnis nicht.
- Die Reserve von 56 % ist groß genug, dass eine statische Stackanalyse (Call-Graph aus dem Compiler) für den Bericht nur als Ergänzung nötig wäre.

## Nebenbefund: HW-Überstrom beim Abbau, ADC-Kanäle am Anschlag

Nach dem Abklemmen der Oszilloskop-Tastköpfe an J1/J2 stand der Antrieb im Stillstand in FAULT 0x0001 und ließ sich nicht quittieren.
- CMPSS3: COMPLSTS = 1, d. h. ISENB lag dauerhaft unter der unteren Schwelle (DACL 1499 ≙ ≈ 1,2 V).
- Telemetrie: ia = ib = −32,77 A, ic = +32,77 A, konstant und ohne Rauschen. Alle drei Kanäle lagen also am Ende des Zahlenbereichs.
- Nach Prüfung der Steckverbinder durch den Menschen und Aus-/Einschalten waren die Werte wieder plausibel: ia −0,17, ib −0,42, ic +0,59 A im Mittel.
- Danach war nur noch der Latch vom Einschalten gesetzt, der bekannte Power-up-Überstrom, quittierbar.
- Die genaue Ursache ist nicht geklärt: lockerer Steckverbinder oder ein Zustand der Strommessung, der erst beim Aus-/Einschalten verschwand.
- Zusammen mit dem Abbruch in B5 (Lauf 1) zeigt das: Hantieren an J1/J2 im Betrieb kann den Überstrompfad auslösen.
