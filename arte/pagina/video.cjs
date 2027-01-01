// Vídeos curtos de divulgação (1080×1920, 30 quadros/s): os mundos e pets do jogo em 3D, com a câmera andando.
// Uso: THREE_DIR=<pasta do three> node arte/pagina/video.cjs <cenas> <Oswald-700.woff2> <saida> --roteiro=mundos|secretos|buraco|planetas [--passo=N] [--cenas=a,b]
//   --passo desenha só um a cada N quadros, para conferir antes. Depois: python3 arte/pagina/video_som.py <saida> <roteiro>
const fs = require("fs"), path = require("path"), http = require("http");
const { chromium } = require("playwright");
const [dir, font, out, ...rest] = process.argv.slice(2);
const option = (name, or) => (rest.find(a => a.startsWith(`--${name}=`)) || `=${or}`).split("=")[1];
const STEP = Number(option("passo", 1)), ONLY = option("cenas", ""), FPS = 30, W = 1080, H = 1920;
const INK = "#1A1C1E", CHALK = "#F2EDE3";
// Textos, cortes e música de cada vídeo ficam em roteiros.json. Cada batida dura meio segundo; os cortes caem sempre nela.
const PLAN = JSON.parse(fs.readFileSync(path.join(__dirname, "roteiros.json"), "utf8"))[option("roteiro", "mundos")];
const SHOTS = PLAN.cenas, END = { from: PLAN.fim, to: PLAN.total };

const css = `@font-face{font-family:Oswald;src:url(data:font/woff2;base64,${fs.readFileSync(font).toString("base64")})}
#letras{position:absolute;left:0;top:150px;width:${W}px;z-index:9;display:flex;flex-direction:column;align-items:center;gap:26px;font-family:Oswald;font-weight:700}
#letras div{white-space:nowrap;line-height:1.06;-webkit-text-stroke:24px ${INK};paint-order:stroke fill;filter:drop-shadow(8px 10px 0 rgba(20,20,24,.75))}
#letras .selo{-webkit-text-stroke:0;filter:none;color:${INK}!important;background:#E8B42C;border:9px solid ${INK};border-radius:20px;padding:0 .3em .09em;box-shadow:8px 10px 0 rgba(20,20,24,.75)}
#numeros div{position:absolute;transform:translate(-50%,-100%) rotate(-3deg);font:700 62px/1 Oswald;background:#E8B42C;color:${INK};border:7px solid ${INK};border-radius:12px;padding:.04em .3em .12em;z-index:7}
#clarao{position:absolute;inset:0;background:#fff;opacity:0;z-index:8}`;

// Dentro da página: junta as peças de cada bicho num grupo e move tudo pelo tempo.
function setup() {
	const { T, R, S, cam, pecas } = window.cena, groups = [];
	for (let k = 1; k <= 7; k++) {
		const mine = pecas.filter(([p]) => Math.abs((p.r || 0) - 0.0011 * k) < 1e-5);
		if (!mine.length) break;
		const box = new T.Box3(); for (const [, o] of mine) { o.updateMatrixWorld(true); box.expandByObject(o); }
		const base = new T.Vector3((box.min.x + box.max.x) / 2, box.min.y, (box.min.z + box.max.z) / 2), g = new T.Group(), back = new T.Matrix4().makeTranslation(-base.x, -base.y, -base.z);
		for (const [, o] of mine) { o.matrix.premultiply(back); g.add(o); }
		g.position.copy(base); g.userData = { base, size: box.getSize(new T.Vector3()) }; S.add(g); groups.push(g);
	}
	const eye = new T.Vector3().setFromMatrixPosition(cam.matrix), look = new T.Vector3(-cam.matrix.elements[8], -cam.matrix.elements[9], -cam.matrix.elements[10]);
	window.palco = { groups, eye, look, side: new T.Vector3().crossVectors(look, new T.Vector3(0, 1, 0)).normalize() };
	// As sombras fortes só mudam com os bichos; um mapa menor basta no vídeo.
	S.traverse(o => { if (o.isDirectionalLight) { o.shadow.mapSize.set(2048, 2048); o.shadow.map?.dispose(); o.shadow.map = null; } });
	window.olhar = (from, to) => { const m = new T.Matrix4().lookAt(from, to, new T.Vector3(0, 1, 0)); m.setPosition(from); cam.matrix.copy(m); cam.matrixWorldNeedsUpdate = true; cam.updateMatrixWorld(true); };
}
function pose(move, t, span, shot, now) {
	const { T, comp } = window.cena, { groups, eye, side, look } = window.palco, u = t / span, V = (a) => a.clone();
	const beat = (t * 2) % 1, hop = Math.max(0, Math.sin(beat * Math.PI)) ** 0.8;
	const jump = (g, high, lean = 0) => { g.position.y = g.userData.base.y + hop * high; const q = 1 - 0.14 * Math.max(0, 1 - beat * 6) - 0.05 * Math.max(0, (beat - 0.85) * 6); g.scale.set(2 - q, q, 2 - q); g.rotation.set(0, lean, 0); };
	let flash = 0;
	if (shot.dark && !window.escuro) { window.escuro = new T.MeshBasicMaterial({ color: 0x150b2e }); for (const g of groups) g.traverse(o => { if (o.isMesh) o.material = window.escuro; }); }
	if (move === "fall") return fall(t, u, hop, shot, now);
	if (move === "lineup") {
		groups.forEach((g, i) => { const b = (t * 2 + (i % 2) * 0.5) % 1; g.position.y = g.userData.base.y + Math.max(0, Math.sin(b * Math.PI)) * 0.7; g.rotation.z = Math.sin(t * Math.PI * 2 + i) * 0.06; });
		const from = V(eye).addScaledVector(look, 2.2 * u).addScaledVector(side, -1 + 2 * u); window.olhar(from, V(eye).addScaledVector(look, 22));
		if (shot.numbers) { const box = document.getElementById("numeros"), { cam } = window.cena, m = new T.Matrix4().multiplyMatrices(cam.projectionMatrix, cam.matrixWorld.clone().invert()); box.replaceChildren(); groups.forEach((g, i) => { if (t < 0.5 + i * 0.125) return; const p = V(g.position); p.y += g.userData.size.y * 1.02; p.applyMatrix4(m); const e = document.createElement("div"); e.textContent = i + 1; e.style.left = (p.x + 1) / 2 * innerWidth + "px"; e.style.top = (1 - p.y) / 2 * innerHeight + "px"; box.append(e); }); }
		comp.render(); return 0;
	}
	const main = groups[0], focus = main.userData.base.clone(); focus.y += main.userData.size.y * 0.72;
	const orbit = (a, dist, up) => { const d = V(eye).sub(focus); d.y = 0; const r = d.length() * dist; d.normalize().applyAxisAngle(new T.Vector3(0, 1, 0), a).multiplyScalar(r); const from = V(focus).add(d); from.y = eye.y + up; window.olhar(from, V(focus).add(new T.Vector3(0, 1.6, 0))); };
	if (move === "push") { jump(main, 1.1, Math.sin(t * Math.PI) * 0.25); const axe = groups[1]; if (axe) { const b = Math.min(1, beat * 1.6); axe.rotation.set(0.9 * Math.sin(b * Math.PI) ** 2, 0, 0); axe.position.copy(axe.userData.base).lerp(main.userData.base, 0.14); axe.position.y = axe.userData.base.y + 1.1 * Math.sin(b * Math.PI); } orbit(-0.22 + 0.34 * u, 1.5 - 0.35 * u, 0.6 - 0.6 * u); }
	if (move === "left") { jump(main, 1.2, 0.25 - 0.5 * u); orbit(0.34 - 0.5 * u, 1.34 - 0.16 * u, 0); }
	if (move === "right") { jump(main, 1.2, -0.25 + 0.5 * u); orbit(-0.34 + 0.5 * u, 1.34 - 0.16 * u, 0); }
	if (move === "shake") { jump(main, 1.5); main.rotation.z = Math.sin(t * Math.PI * 2) * 0.16; orbit(Math.sin(t * Math.PI * 2) * 0.12, 1.42 - 0.2 * Math.min(1, t) + 0.04 * Math.sin(t * 40) * Math.max(0, 1 - beat * 3), 0.2); }
	if (move === "fusion") {
		const cats = groups.slice(0, 5), gold = groups[5], mid = new T.Vector3(); for (const g of cats) mid.add(g.userData.base); mid.multiplyScalar(1 / 5);
		const join = 1.5, k = Math.min(1, t / join), pull = Math.max(0, (k - 0.45) / 0.55) ** 2;
		cats.forEach((g, i) => { const d = V(g.userData.base).sub(mid).applyAxisAngle(new T.Vector3(0, 1, 0), 0.5 + k * k * 7); g.position.copy(mid).add(d.multiplyScalar(1 - pull)); g.position.y += Math.abs(Math.sin(t * 2 * Math.PI + i)) * 0.9 + pull * 4; const z = (1 - pull * 0.75) * 1.55; g.scale.set(z, z, z); g.visible = t < join; const face = V(eye).sub(g.position); g.rotation.set(0, Math.atan2(-face.x, -face.z) - Math.atan2(-(eye.x - g.userData.base.x), -(eye.z - g.userData.base.z)), 0); });
		const a = t - join; gold.visible = a >= 0;
		if (a >= 0) { const z = a < 0.28 ? 1.25 * Math.sin(a / 0.28 * Math.PI / 2) : 1 + 0.25 * Math.max(0, 1 - (a - 0.28) / 0.2); const h = a > 0.5 ? hop : 0; gold.scale.set(z, z, z); gold.position.y = gold.userData.base.y + h * 1.2; gold.rotation.y = a < 0.5 ? (1 - a / 0.5) ** 2 * 9 : Math.sin(a * 4) * 0.2; flash = Math.max(0, 1 - a / 0.35); }
		const from = V(eye).addScaledVector(side, -4.5 + 3.5 * u); from.y += 1.2 - u; const near = a >= 0 ? 0.07 : 0.06 + 0.2 * k; from.lerp(new T.Vector3(mid.x, eye.y, mid.z), near); window.olhar(from, new T.Vector3(mid.x, eye.y + 2.2, mid.z));
	}
	if (move === "pit") { const boss = groups[0], me = groups[1]; boss.position.y = boss.userData.base.y + hop * 0.5; boss.rotation.z = Math.sin(t * Math.PI * 2) * 0.05; const s = 1 + 0.05 * hop; boss.scale.set(s, 2 - s, s); if (me) me.position.y = me.userData.base.y + Math.max(0, Math.sin((t * 2 + 0.5) % 1 * Math.PI)) * 0.5;
		const b = boss.userData.base, from = V(eye).addScaledVector(side, -1.5 + 0.9 * u).addScaledVector(look, -2.4 + 1.6 * u); from.y += 4.4; window.olhar(from, new T.Vector3(b.x, b.y + boss.userData.size.y * 0.5 + 1.2, b.z)); }
	comp.render();
	return flash;
}
// O elevador despenca: a parede corre para cima e dá a volta, como no jogo, e o gato quase sai do chão.
function fall(t, u, hop, shot, now) {
	const { T, S, comp, pecas } = window.cena, { groups, eye } = window.palco, cat = groups[0], span = 84;
	if (!window.queda) {
		const walls = pecas.filter(([p]) => p.n === "Parede" || p.n === "Enfeite").map(([, o]) => [o, o.matrix.elements[13]]), low = Math.min(...walls.map(w => w[1])) - 7;
		const wind = Array.from({ length: 22 }, (_, i) => { const m = new T.Mesh(new T.BoxGeometry(0.1, 6, 0.1), new T.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.55 })), a = i * 2.399, r = 9 + i % 5 * 1.4; m.position.set(cat.userData.base.x + Math.cos(a) * r, 0, cat.userData.base.z + Math.sin(a) * r); m.userData.at = i * 17; S.add(m); return m; });
		window.queda = { walls, low, wind };
	}
	const { walls, low, wind } = window.queda, run = now * 62;
	for (const [o, y] of walls) o.matrix.elements[13] = low + ((y - low + run) % span + span) % span;
	for (const m of wind) m.position.y = low + 20 + (m.userData.at + now * 120) % 60;
	cat.position.y = cat.userData.base.y + 0.8 + 0.35 * Math.sin(now * 9); cat.scale.set(0.96, 1.08, 0.96); cat.rotation.set(0, Math.sin(now * 4) * 0.35, Math.sin(now * 7) * 0.1);
	const turn = shot.turn || 0, a = turn * (1.15 - 0.5 * u), b = cat.userData.base, far = 11.2 - 1.3 * u;
	const from = new T.Vector3(b.x + Math.sin(a) * far, b.y + 5.6 + 0.12 * Math.sin(now * 31), b.z + Math.cos(a) * far); window.olhar(from, new T.Vector3(b.x + 0.1 * Math.sin(now * 23), b.y + 5.9, b.z));
	comp.render();
	return 0;
}
function letters(list, t, count, span) {
	const box = document.getElementById("letras"); box.replaceChildren();
	for (const [at, value, color, size, until] of list) { if (t < at || (until && t >= until)) continue; const a = Math.min(1, (t - at) / 0.16), z = a < 1 ? 0.5 + 0.62 * Math.sin(a * Math.PI * 0.62) : 1; const e = document.createElement("div"); if (/^\d$/.test(value)) e.className = "selo"; e.textContent = value.replace("{n}", count ? Math.min(count[1], Math.floor(count[0] + (count[1] - count[0] + 1) * t / span)) : ""); e.style.cssText = `color:${color};font-size:${size}px;transform:scale(${z}) rotate(-2deg);opacity:${Math.min(1, 0.35 + a)}`; box.append(e); }
}

async function main() {
	fs.mkdirSync(out, { recursive: true });
	const three = process.env.THREE_DIR, page3d = path.join(__dirname, "../../tools/simulador/quadro.html");
	const server = http.createServer((q, r) => {
		const u = decodeURIComponent(q.url.split("?")[0]), file = u.startsWith("/three/") ? path.join(three, u.slice(7)) : u.startsWith("/q/") ? path.join(dir, u.slice(3)) : page3d;
		if (!fs.existsSync(file)) { r.writeHead(404); return r.end(); }
		r.writeHead(200, { "content-type": file.endsWith(".js") ? "text/javascript" : file.endsWith(".json") ? "application/json" : "text/html; charset=utf-8" });
		if (!u.startsWith("/q/")) return fs.createReadStream(file).pipe(r);
		const scene = JSON.parse(fs.readFileSync(file, "utf8")); scene.gui = []; scene.semplacas = true; scene.view = [W, H];
		// Só o que aparece perto: o fundo distante continua, o resto do jogo não precisa ser desenhado.
		const c = scene.cam; scene.parts = scene.parts.filter(p => (p.f[0] - c[0]) ** 2 + (p.f[2] - c[2]) ** 2 < (Math.max(...p.s) > 25 ? 1400 : 260) ** 2);
		if (u.includes("queda")) scene.parts = scene.parts.filter(p => p.n !== "Placa"); // a placa do andar: o número vai no texto
		if (u.includes("secreto_1")) scene.parts = scene.parts.filter(p => Math.max(...p.s) > 11 || (p.f[0] - c[0]) ** 2 + (p.f[2] - c[2]) ** 2 > 110); // a Máquina de Fusão ficava em volta da câmera
		if (u.includes("fusao")) scene.parts = scene.parts.filter(p => !/^(Keel|Wing)\d_/.test(p.n)); // o avião de papel passava atrás do texto
		for (const e of scene.light.c) if (e.class === "BloomEffect") e.p.Intensity = Math.min(e.p.Intensity || 0, u.includes("buraco") ? 0.14 : 0.35);
		r.end(JSON.stringify(scene));
	}).listen(0);
	const args = ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist"];
	const jobs = SHOTS.filter(s => !ONLY || ONLY.split(",").some(o => s.id.includes(o)));
	const work = async () => {
		const browser = await chromium.launch({ args });
		for (let s = jobs.shift(); s; s = jobs.shift()) {
			const page = await browser.newPage({ viewport: { width: W, height: H } }); page.on("pageerror", e => { console.log(s.id, e.message); process.exitCode = 1; });
			await page.goto(`http://localhost:${server.address().port}/?q=${s.id}`); await page.waitForFunction("!!window.pronto", null, { timeout: 90000 });
			await page.addStyleTag({ content: css }); await page.evaluate(() => { for (const id of ["letras", "numeros", "clarao"]) { const e = document.createElement("div"); e.id = id; document.body.append(e); } }); await page.evaluate(() => document.fonts.load("700 100px Oswald"));
			await page.evaluate(setup); await page.addScriptTag({ content: `${pose}\n${fall}\n${letters}` });
			const first = s.from * FPS, last = s.to * FPS, began = Date.now(); let n = 0;
			for (let f = first; f < last; f += STEP) {
				const file = path.join(out, `${String(f).padStart(4, "0")}.jpg`); if (STEP === 1 && fs.existsSync(file)) continue;
				await page.evaluate(([shot, t, span, now, first]) => { const flash = pose(shot.move, t, span, shot, now); letters(shot.text, t, shot.count, span); document.getElementById("clarao").style.opacity = Math.max(flash, t < 0.07 && first ? 0.35 : 0); }, [s, (f - first) / FPS, s.to - s.from, f / FPS, first]);
				await page.screenshot({ path: file, type: "jpeg", quality: 94 }); n++;
			}
			console.log(s.id, n, "quadros", ((Date.now() - began) / Math.max(1, n) / 1000).toFixed(2), "s cada"); await page.close();
		}
		await browser.close();
	};
	// Cartela final: a imagem vertical chega com um salto e a faixa pulsa na batida.
	const ending = async () => {
		const browser = await chromium.launch(), page = await browser.newPage({ viewport: { width: W, height: H } });
		const image = "data:image/jpeg;base64," + fs.readFileSync(path.join(__dirname, "4-vertical.jpg")).toString("base64");
		await page.setContent(`<style>${css}body{margin:0;background:#382B6B;overflow:hidden}#fundo{position:absolute;inset:0;width:${W}px;height:${H}px}#faixa{position:absolute;left:540px;top:1555px;font:700 92px/1 Oswald;background:${CHALK};color:${INK};border:9px solid ${INK};border-radius:12px;padding:.1em .34em .16em;white-space:nowrap;box-shadow:9px 11px 0 rgba(20,20,24,.75)}</style><img id="fundo" src="${image}"><div id="faixa">JOGUE NO ROBLOX</div><div id="clarao"></div>`);
		await page.evaluate(() => Promise.all([document.fonts.load("700 92px Oswald"), document.getElementById("fundo").decode()]));
		for (let f = END.from * FPS; f < END.to * FPS; f += STEP) {
			await page.evaluate(t => {
				const beat = (t * 2) % 1, zoom = 1 + 0.16 * Math.exp(-7 * t) * Math.cos(t * 14), pulse = t > 0.5 ? 1 + 0.07 * Math.exp(-6 * beat) : 1;
				document.getElementById("fundo").style.transform = `scale(${Math.max(1, zoom)})`;
				Object.assign(document.getElementById("faixa").style, { transform: `translateX(-50%) rotate(-2deg) scale(${pulse})`, visibility: t > 0.5 ? "visible" : "hidden" });
				document.getElementById("clarao").style.opacity = t < 0.07 ? 0.35 : 0;
			}, f / FPS - END.from);
			await page.screenshot({ path: path.join(out, `${String(f).padStart(4, "0")}.jpg`), type: "jpeg", quality: 94 });
		}
		await browser.close();
	};
	if (!ONLY || ONLY.includes("final")) await ending();
	await Promise.all(Array.from({ length: Number(option("juntos", 2)) }, work));
	server.close();
}
if (require.main === module) main();
