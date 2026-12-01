// Gleichstromtest Strommessung/CMPSS3, ohne Reset (f28388D_nogel.ccxml), CPU nur kurz angehalten.
// Aufruf: C:/ti/ccs2101/ccs/scripting/run.bat host/tools/ccs_dc_test.js
//   Umgebungsvariable FOC_DACL=<0..4095>: setzt vorher DACLVALS von CMPSS3 (untere Schwelle),
//   FOC_DACH=<0..4095> entsprechend DACHVALS. Ohne Variablen wird nur gelesen.
// Liest 10x im Abstand von 50 ms die ADC-B-Ergebnisse (ePWM6-SOCA: SOC0 = ADCINB0 = I_A,
// SOC1 = ADCINB2 = I_B, SOC4 = ADCINB3 = I_C) und COMPSTS (COMPHSTS Bit 0, COMPLSTS Bit 8).
// Mittelwerte ausgegeben. ADCBRESULT_BASE 0x0B20, CMPSS3_BASE 0x5CC0 (hw_memmap.h).
const RES = 0x0B20n, CMP = 0x5CC0n, N = 10;
const env = (typeof process !== "undefined" && process.env) ? process.env : {};
const ds = initScripting();
ds.setScriptingTimeout(60000);
ds.configure("C:/Users/Student/Desktop/foc-framework/foc-framework/host/tools/ccs/f28388D_nogel.ccxml");
const s = ds.openSession(/C28xx_CPU1/);
s.target.connect();
const wait = (ms) => { const t = Date.now(); while (Date.now() - t < ms) { /* warten */ } };
if (!s.target.isHalted()) s.target.halt();
if (env.FOC_DACL) { s.memory.write(CMP + 0x12n, [Number(env.FOC_DACL)], 16); console.log("DACLVALS gesetzt: " + env.FOC_DACL); }
if (env.FOC_DACH) { s.memory.write(CMP + 0x6n, [Number(env.FOC_DACH)], 16); console.log("DACHVALS gesetzt: " + env.FOC_DACH); }
s.target.run(false);
wait(50);
const acc = [0, 0, 0]; let hs = 0, ls = 0; let dacl = 0, dach = 0;
for (let i = 0; i < N; ++i) {
  s.target.halt();
  const r = s.memory.read(RES, 5, 16).map(Number);
  const c = s.memory.read(CMP, 20, 16).map(Number);
  s.target.run(false);
  acc[0] += r[0]; acc[1] += r[1]; acc[2] += r[4];
  hs += c[2] & 1; ls += (c[2] >> 8) & 1; dach = c[7]; dacl = c[0x13];
  wait(50);
}
s.target.disconnect();
ds.shutdown();
console.log("ADC B0 (I_A) " + (acc[0] / N).toFixed(1) + "  B2 (I_B) " + (acc[1] / N).toFixed(1) + "  B3 (I_C) " + (acc[2] / N).toFixed(1));
console.log("CMPSS3 DACHVALA " + dach + "  DACLVALA " + dacl + "  COMPHSTS " + hs + "/" + N + "  COMPLSTS " + ls + "/" + N);
