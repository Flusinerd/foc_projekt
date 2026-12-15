// Stackbedarf (Laborplan C4): ohne Reset (f28388D_nogel.ccxml) verbinden, CPU kurz anhalten.
//   FOC_STACK=fill  freien Teil des Stacks (oberhalb SP + Abstand) mit 0xA5A5 fuellen, weiterlaufen
//   FOC_STACK=read  hoechste ueberschriebene Adresse suchen (Fuellmuster-Grenze), weiterlaufen
// Aufruf: set FOC_STACK=fill & C:/ti/ccs2101/ccs/scripting/run.bat host/tools/ccs_stack.js
// Adressen aus matlab/app_speed_ert_rtw/app_speed.map (.stack 0x1B0, 0x400 Worte, waechst nach oben);
// nach jedem Build pruefen. Nur im Zustand READY verwenden (Anhalten stoppt ISR und Heartbeat).
const STACK = 0x1B0n, SIZE = 0x400, PAT = 0xA5A5, MARGIN = 16;
const env = (typeof process !== "undefined" && process.env) ? process.env : {};
const mode = env.FOC_STACK || "read";
const ds = initScripting();
ds.setScriptingTimeout(30000);
ds.configure("C:/Users/Student/Desktop/foc-framework/foc-framework/host/tools/ccs/f28388D_nogel.ccxml");
const s = ds.openSession(/C28xx_CPU1/);
s.target.connect();
if (!s.target.isHalted()) s.target.halt();
const sp = BigInt(s.registers.read("SP"));
const hex = (v) => "0x" + BigInt(v).toString(16);
console.log("SP beim Anhalten = " + hex(sp) + " (belegt " + Number(sp - STACK) + " Worte)");
if (sp < STACK || sp > STACK + BigInt(SIZE)) throw new Error("SP ausserhalb .stack - Adressen pruefen");
if (mode === "fill") {
  const from = sp + BigInt(MARGIN), n = Number(STACK + BigInt(SIZE) - from);
  for (let a = 0; a < n; a += 64) {
    const k = Math.min(64, n - a);
    s.memory.write(from + BigInt(a), new Array(k).fill(PAT), 16);
  }
  const chk = s.memory.read(from, n, 16).filter((v) => Number(v) !== PAT).length;
  console.log("gefuellt " + hex(from) + ".." + hex(STACK + BigInt(SIZE) - 1n) + " (" + n + " Worte), abweichend nach Schreiben: " + chk);
} else {
  const w = s.memory.read(STACK, SIZE, 16);
  let hi = -1, firstPat = -1;
  for (let i = SIZE - 1; i >= 0; --i) if (Number(w[i]) !== PAT) { hi = i; break; }
  for (let i = 0; i < SIZE; ++i) if (Number(w[i]) === PAT) { firstPat = i; break; }
  const intact = w.filter((v) => Number(v) === PAT).length;
  console.log("hoechste ueberschriebene Adresse " + hex(STACK + BigInt(hi)) + " -> Bedarf " + (hi + 1) + " von " + SIZE + " Worten (" + (100 * (hi + 1) / SIZE).toFixed(1) + " %)");
  console.log("erstes Muster-Wort bei Offset " + firstPat + ", Muster-Worte gesamt " + intact);
}
s.target.run(false);
s.target.disconnect();
ds.shutdown();
