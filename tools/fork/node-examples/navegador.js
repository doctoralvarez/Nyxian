// navegador.js - ejemplo de nyxian-browser (Nyxian 2.31.0+). Datos de ejemplo, no de pacientes.
// Uso en la terminal de Nyxian:   node navegador.js
// Crea: reporte.pdf (A4, 2 paginas), reporte.png (pagina completa) y web.png (captura de un sitio).
'use strict';
const fs = require('fs');

async function grafica() {
  // grafica de barras con vega (SVG dentro del HTML)
  const vega = await import('vega');
  const spec = {
    width: 420, height: 180, padding: 8,
    data: [{ name: 't', values: [
      { mes: 'Ene', k: 46.1 }, { mes: 'Abr', k: 46.4 }, { mes: 'Jul', k: 46.9 }, { mes: 'Oct', k: 47.6 },
    ] }],
    scales: [
      { name: 'x', type: 'band', domain: { data: 't', field: 'mes' }, range: 'width', padding: 0.25 },
      { name: 'y', domain: [44, 48], range: 'height', zero: false },
    ],
    axes: [{ orient: 'bottom', scale: 'x' }, { orient: 'left', scale: 'y', title: 'Kmax (D)' }],
    marks: [{ type: 'rect', from: { data: 't' }, encode: { enter: {
      x: { scale: 'x', field: 'mes' }, width: { scale: 'x', band: 1 },
      y: { scale: 'y', field: 'k' }, y2: { scale: 'y', value: 44 }, fill: { value: '#2f6fd1' } } } }],
  };
  return new vega.View(vega.parse(spec), { renderer: 'none' }).toSVG();
}

function html(svg) {
  const filas = [['Ene 2026', 46.1, 512], ['Abr 2026', 46.4, 506], ['Jul 2026', 46.9, 499], ['Oct 2026', 47.6, 491]]
    .map((f) => `<tr><td>${f[0]}</td><td>${f[1].toFixed(1)}</td><td>${f[2]}</td></tr>`).join('');
  return `<!doctype html><html lang="es"><head><meta charset="utf-8">
<style>
  body { font: 13px -apple-system, Helvetica, sans-serif; color: #1d1d1f; margin: 0; }
  h1 { font-size: 20px; margin: 0 0 4px; } .sub { color: #666; margin-bottom: 16px; }
  table { border-collapse: collapse; width: 100%; margin: 12px 0; }
  th, td { border-bottom: 1px solid #ddd; padding: 6px 8px; text-align: left; }
  th { background: #f2f5fb; }
  .salto { page-break-before: always; }
  .nota { background: #fff7e6; border-left: 4px solid #f0a500; padding: 8px 12px; }
</style></head><body>
  <h1>Seguimiento de queratocono (ejemplo)</h1>
  <div class="sub">Ojo derecho &middot; Generado con nyxian-browser el ${new Date().toLocaleDateString('es-MX', { dateStyle: 'long' })}</div>
  ${svg}
  <table><tr><th>Fecha</th><th>Kmax (D)</th><th>Paquimetria minima (&micro;m)</th></tr>${filas}</table>
  <p class="nota">Aumento de Kmax de 1.5 D en 9 meses: datos inventados solo para mostrar el formato.</p>
  <div class="salto"></div>
  <h1>Referencias</h1>
  <ol>
    <li>Gomes JA, Tan D, Rapuano CJ, Belin MW, Ambrosio R Jr, Guell JL, et al. Global consensus on keratoconus and ectatic diseases. Cornea. 2015;34(4):359-69.</li>
    <li>Wollensak G, Spoerl E, Seiler T. Riboflavin/ultraviolet-A-induced collagen crosslinking for the treatment of keratoconus. Am J Ophthalmol. 2003;135(5):620-7.</li>
  </ol>
</body></html>`;
}

(async () => {
  const browser = await require('nyxian-browser').launch({ defaultViewport: { width: 794, height: 1123 } });
  const page = await browser.newPage();

  await page.setContent(html(await grafica()));
  const pdf = await page.pdf({ path: 'reporte.pdf', format: 'A4', margin: { top: '1.5cm', bottom: '1.5cm', left: '1.5cm', right: '1.5cm' } });
  console.log('reporte.pdf', Math.round(pdf.length / 1024), 'KB');
  await page.screenshot({ path: 'reporte.png', fullPage: true });
  console.log('reporte.png', Math.round(fs.statSync('reporte.png').size / 1024), 'KB');

  const web = await browser.newPage();
  await web.setViewport({ width: 390, height: 844 });
  await web.goto('https://example.com');
  console.log('titulo:', await web.title());
  await web.screenshot({ path: 'web.png' });
  console.log('web.png listo');

  await browser.close();
})().catch((e) => { console.error('Error:', e.message); process.exit(1); });
