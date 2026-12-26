// referencias.js - version 1.0.0
// Changelog:
//  - 1.0.0 (2026-12-26 America/Mazatlan): referencias en estilo Vancouver a partir de DOIs.
// Uso:  node referencias.js dois.txt [salida.txt]
//   dois.txt: un DOI por linea (con o sin https://doi.org/). Necesita internet (doi.org).
// Paquetes (vienen con Nyxian): @citation-js/core, @citation-js/plugin-doi, @citation-js/plugin-csl.
'use strict';
const fs = require('fs');
const { Cite } = require('@citation-js/core');
require('@citation-js/plugin-doi');
require('@citation-js/plugin-csl');

async function main() {
  const [file, outFile] = process.argv.slice(2);
  if (!file) {
    console.log('Uso: node referencias.js dois.txt [salida.txt]');
    process.exit(1);
  }
  const dois = fs.readFileSync(file, 'utf8').split(/\r?\n/)
    .map((l) => l.trim().replace(/^https?:\/\/(dx\.)?doi\.org\//i, '').replace(/^doi:\s*/i, ''))
    .filter((l) => l && !l.startsWith('#'));
  const items = [];
  for (const doi of dois) {
    try {
      const found = await Cite.async(doi);
      items.push(...found.data);
      console.error(`ok   ${doi}`);
    } catch (error) {
      console.error(`FALLO ${doi}: ${error.message}`);
    }
  }
  if (!items.length) {
    console.log('No se obtuvo ninguna referencia.');
    process.exit(1);
  }
  const text = new Cite(items).format('bibliography', { format: 'text', template: 'vancouver', lang: 'en-US' });
  console.log('\n' + text);
  if (outFile) {
    fs.writeFileSync(outFile, text);
    console.log(`Guardadas en ${outFile}`);
  }
}
main();
