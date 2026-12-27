// Desenha em PNG os quadros salvos por simular.py (three.js no Chromium).
// Uso: npm i three (em qualquer pasta) e depois
//   THREE_DIR=<pasta>/node_modules/three node desenhar.mjs <pasta-dos-quadros> [nome...]
// Materiais, luz e fontes são aproximações do Roblox: serve para compor cena e
// conferir layout, não para aprovar o visual final.
import { createRequire } from 'module';
import fs from 'fs'; import path from 'path'; import http from 'http'; import { fileURLToPath } from 'url';
const require = createRequire(import.meta.url);
let playwright; try { playwright = require('playwright'); } catch { playwright = require(process.env.PLAYWRIGHT || '/opt/node22/lib/node_modules/playwright'); }
const here = path.dirname(fileURLToPath(import.meta.url));
const three = process.env.THREE_DIR; if (!three) throw new Error('Defina THREE_DIR');
const [dir, ...only] = process.argv.slice(2);
const names = fs.readdirSync(dir).filter(f => f.endsWith('.json')).map(f => f.slice(0, -5)).filter(n => !only.length || only.includes(n));
const server = http.createServer((q, r) => {
  const u = decodeURIComponent(q.url.split('?')[0]);
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : u.startsWith('/q/') ? path.join(dir, u.slice(3)) : path.join(here, 'quadro.html');
  if (!fs.existsSync(f)) { r.writeHead(404); return r.end(); }
  r.writeHead(200, { 'content-type': f.endsWith('.js') ? 'text/javascript' : f.endsWith('.json') ? 'application/json' : 'text/html; charset=utf-8' });
  fs.createReadStream(f).pipe(r);
}).listen(0);
const port = server.address().port;
const browser = await playwright.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const jobs = [...names];
async function worker() {
  while (jobs.length) {
    const n = jobs.shift();
    const v = JSON.parse(fs.readFileSync(path.join(dir, n + '.json'), 'utf8')).view;
    const page = await browser.newPage({ viewport: { width: v[0], height: v[1] } });
    let falha; page.on('pageerror', e => { falha = e.message; });
    page.on('console', m => m.type() === 'error' && !/404/.test(m.text()) && console.log(n, m.text()));
    await page.goto(`http://localhost:${port}/?q=${encodeURIComponent(n)}`);
    for (let i = 0; i < 300 && !falha && !(await page.evaluate('!!window.pronto')); i++) await new Promise(r => setTimeout(r, 200));
    if (falha) { console.log(n, 'erro:', falha); process.exitCode = 1; await page.close(); continue; }
    await page.screenshot({ path: path.join(dir, n + '.png') });
    await page.close(); console.log('ok', n);
  }
}
await Promise.all([worker(), worker(), worker()]);
await browser.close(); server.close();
