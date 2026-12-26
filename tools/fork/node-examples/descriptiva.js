// descriptiva.js - version 1.0.0
// Changelog:
//  - 1.0.0 (2026-12-26 America/Mazatlan): tabla descriptiva de un CSV por grupo, con valores p.
// Uso:  node descriptiva.js datos.csv [columna_de_grupo] [salida.csv]
//   Numericas: media ± DE, mediana [RIC], n. p: Welch (2 grupos) o ANOVA de una via (3 o mas).
//   Categoricas: n (%) por grupo. p: chi cuadrada de independencia (aviso si algun esperado < 5:
//   en ese caso conviene la exacta de Fisher, por ejemplo en R con fisher.test).
// Paquetes (vienen con Nyxian): papaparse, simple-statistics, jstat.
'use strict';
const fs = require('fs');
const Papa = require('papaparse');
const ss = require('simple-statistics');
const { jStat } = require('jstat');

const [file, groupCol, outFile] = process.argv.slice(2);
if (!file) {
  console.log('Uso: node descriptiva.js datos.csv [columna_de_grupo] [salida.csv]');
  process.exit(1);
}
const parsed = Papa.parse(fs.readFileSync(file, 'utf8'), { header: true, dynamicTyping: true, skipEmptyLines: true });
const rows = parsed.data;
const columns = parsed.meta.fields.filter((c) => c !== groupCol);
const empty = (v) => v === null || v === undefined || v === '';
const groups = groupCol ? [...new Set(rows.map((r) => r[groupCol]).filter((g) => !empty(g)))].sort() : ['Total'];
const inGroup = (g) => (groupCol ? rows.filter((r) => r[groupCol] === g) : rows);

const fmt = (x, d = 1) => (Number.isFinite(x) ? x.toFixed(d) : '-');
const fmtP = (p) => (!Number.isFinite(p) ? '-' : p < 0.001 ? '<0.001' : p.toFixed(3));

function welch(a, b) {
  const v1 = ss.variance(a) * a.length / (a.length - 1), v2 = ss.variance(b) * b.length / (b.length - 1);
  const se2 = v1 / a.length + v2 / b.length;
  const t = (ss.mean(a) - ss.mean(b)) / Math.sqrt(se2);
  const df = se2 * se2 / ((v1 / a.length) ** 2 / (a.length - 1) + (v2 / b.length) ** 2 / (b.length - 1));
  return 2 * (1 - jStat.studentt.cdf(Math.abs(t), df));
}

function chiSquare(table) { // table[row][col] = counts
  const rs = table.map((r) => r.reduce((a, b) => a + b, 0));
  const cs = table[0].map((_, j) => table.reduce((a, r) => a + r[j], 0));
  const n = rs.reduce((a, b) => a + b, 0);
  let chi = 0, small = false;
  table.forEach((r, i) => r.forEach((o, j) => {
    const e = rs[i] * cs[j] / n;
    if (e < 5) small = true;
    if (e > 0) chi += (o - e) ** 2 / e;
  }));
  const df = (table.length - 1) * (table[0].length - 1);
  return { p: df > 0 ? 1 - jStat.chisquare.cdf(chi, df) : NaN, small };
}

const out = [];
const header = ['Variable', ...groups.map((g) => `${g} (n=${inGroup(g).length})`), ...(groups.length > 1 ? ['p', 'Prueba'] : [])];
out.push(header);
const notes = [];

for (const col of columns) {
  const values = rows.map((r) => r[col]).filter((v) => !empty(v));
  if (!values.length) continue;
  const numeric = values.every((v) => typeof v === 'number');
  if (numeric) {
    const byG = groups.map((g) => inGroup(g).map((r) => r[col]).filter((v) => typeof v === 'number'));
    out.push([`${col}, media ± DE`, ...byG.map((a) => (a.length > 1 ? `${fmt(ss.mean(a))} ± ${fmt(ss.sampleStandardDeviation(a))}` : '-')),
      ...(groups.length === 2 ? [fmtP(welch(byG[0], byG[1])), 't de Welch'] : groups.length > 2 ? [fmtP(jStat.anovaftest(...byG)), 'ANOVA'] : [])]);
    out.push([`   mediana [RIC]`, ...byG.map((a) => (a.length ? `${fmt(ss.median(a))} [${fmt(ss.quantile(a, 0.25))}-${fmt(ss.quantile(a, 0.75))}]` : '-')),
      ...(groups.length > 1 ? ['', ''] : [])]);
    const missing = rows.length - values.length;
    if (missing) notes.push(`${col}: ${missing} dato(s) vacio(s)`);
  } else {
    const levels = [...new Set(values.map(String))].sort();
    const table = levels.map((l) => groups.map((g) => inGroup(g).filter((r) => String(r[col]) === l).length));
    const test = groups.length > 1 ? chiSquare(table) : null;
    out.push([`${col}, n (%)`, ...groups.map(() => ''), ...(test ? [fmtP(test.p), 'chi cuadrada'] : [])]);
    levels.forEach((l, i) => {
      out.push([`   ${l}`, ...groups.map((g, j) => {
        const total = inGroup(g).filter((r) => !empty(r[col])).length;
        return `${table[i][j]} (${fmt(100 * table[i][j] / (total || 1))}%)`;
      }), ...(groups.length > 1 ? ['', ''] : [])]);
    });
    if (test && test.small) notes.push(`${col}: algun esperado < 5 -> mejor la exacta de Fisher (R: fisher.test)`);
  }
}

const widths = header.map((_, j) => Math.max(...out.map((r) => String(r[j] ?? '').length)));
for (const r of out) console.log(r.map((c, j) => String(c ?? '').padEnd(widths[j])).join('  '));
if (notes.length) console.log('\nNotas:\n - ' + notes.join('\n - '));
if (outFile) {
  fs.writeFileSync(outFile, Papa.unparse(out.map((r) => r.map((c) => String(c).trim()))));
  console.log(`\nGuardada en ${outFile}`);
}
