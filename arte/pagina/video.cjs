// Vídeo curto de divulgação (1080×1920, 30 quadros/s): os mundos e pets do jogo em 3D, com a câmera andando.
// Uso: THREE_DIR=<pasta do three> node arte/pagina/video.cjs <cenas> <Oswald-700.woff2> <saida> [--passo=N] [--cenas=a,b]
//   --passo desenha só um a cada N quadros, para conferir antes. Depois: python3 arte/pagina/video_som.py <saida> video.mp4
const fs = require("fs"), path = require("path"), http = require("http");
const { chromium } = require("playwright");
const [dir, font, out, ...rest] = process.argv.slice(2);
const option = (name, or) => (rest.find(a => a.startsWith(`--${name}=`)) || `=${or}`).split("=")[1];
const STEP = Number(option("passo", 1)), ONLY = option("cenas", ""), FPS = 30, W = 1080, H = 1920;
const INK = "#1A1C1E", CHALK = "#F2EDE3", ORANGE = "#F26B1D", GOLD = "#E8B42C";

// Cada batida da música dura meio segundo; os cortes caem sempre nela.
const SHOTS = [
	{ id: "mundo_TerraNova", from: 0, to: 2, move: "push", text: [[-1, "FIZ UM JOGO", CHALK, 176], [-1, "DE MINERAR NO ESPAÇO", GOLD, 96]] },
	{ id: "mundo_Vulkar", from: 2, to: 3.5, move: "left", text: [[0, "AÍ FIZ UM PLANETA", CHALK, 118], [0.25, "DE LAVA", ORANGE, 190]] },
	{ id: "mundo_Cryon", from: 3.5, to: 5, move: "right", text: [[0, "UM DE", CHALK, 118], [0, "GELO", "#8FD3E8", 220]] },
	{ id: "mundo_Lanchonia", from: 5, to: 6.5, move: "left", text: [[0, "UM DE", CHALK, 118], [0, "LANCHE", GOLD, 220]] },
	{ id: "mundo_Pixelonia", from: 6.5, to: 8, move: "right", text: [[0, "UM DE", CHALK, 118], [0, "VIDEOGAME", "#8CD867", 190]] },
	{ id: "mundo_Brainrot", from: 8, to: 10, move: "shake", text: [[0, "E AÍ EU PERDI", CHALK, 140], [0.5, "O CONTROLE", "#FF8FC4", 190]] },
	{ id: "fusao", from: 10, to: 13, move: "fusion", text: [[0, "5 GATOS IGUAIS", CHALK, 140, 1.5], [1.5, "VIRAM 1", CHALK, 140], [1.5, "DE OURO!", GOLD, 220]] },
	{ id: "buraco_video", from: 13, to: 15, move: "pit", text: [[0, "E UM BURACO DE", CHALK, 124], [0.5, "300 ANDARES", GOLD, 164]] },
];
const END = { from: 15, to: 18 };
module.exports = { SHOTS, END, FPS };

const css = `@font-face{font-family:Oswald;src:url(data:font/woff2;base64,${fs.readFileSync(font).toString("base64")})}
#letras{position:absolute;left:0;top:150px;width:${W}px;z-index:9;display:flex;flex-direction:column;align-items:center;gap:26px;font-family:Oswald;font-weight:700}
#letras div{white-space:nowrap;line-height:1.06;-webkit-text-stroke:24px ${INK};paint-order:stroke fill;filter:drop-shadow(8px 10px 0 rgba(20,20,24,.75))}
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
function pose(move, t, span) {
	const { T, comp } = window.cena, { groups, eye, side, look } = window.palco, u = t / span, V = (a) => a.clone();
	const beat = (t * 2) % 1, hop = Math.max(0, Math.sin(beat * Math.PI)) ** 0.8;
	const jump = (g, high, lean = 0) => { g.position.y = g.userData.base.y + hop * high; const q = 1 - 0.14 * Math.max(0, 1 - beat * 6) - 0.05 * Math.max(0, (beat - 0.85) * 6); g.scale.set(2 - q, q, 2 - q); g.rotation.set(0, lean, 0); };
	let flash = 0;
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
function letters(list, t) {
	const box = document.getElementById("letras"); box.replaceChildren();
	for (const [at, value, color, size, until] of list) { if (t < at || (until && t >= until)) continue; const a = Math.min(1, (t - at) / 0.16), z = a < 1 ? 0.5 + 0.62 * Math.sin(a * Math.PI * 0.62) : 1; const e = document.createElement("div"); e.textContent = value; e.style.cssText = `color:${color};font-size:${size}px;transform:scale(${z}) rotate(-2deg);opacity:${Math.min(1, 0.35 + a)}`; box.append(e); }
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
			await page.addStyleTag({ content: css }); await page.evaluate(() => { for (const id of ["letras", "clarao"]) { const e = document.createElement("div"); e.id = id; document.body.append(e); } }); await page.evaluate(() => document.fonts.load("700 100px Oswald"));
			await page.evaluate(setup); await page.addScriptTag({ content: `${pose}\n${letters}` });
			const first = s.from * FPS, last = s.to * FPS, began = Date.now(); let n = 0;
			for (let f = first; f < last; f += STEP) {
				const file = path.join(out, `${String(f).padStart(4, "0")}.jpg`); if (STEP === 1 && fs.existsSync(file)) continue;
				await page.evaluate(([move, t, span, text, first]) => { const flash = pose(move, t, span); letters(text, t); document.getElementById("clarao").style.opacity = Math.max(flash, t < 0.07 && first ? 0.35 : 0); }, [s.move, (f - first) / FPS, s.to - s.from, s.text, first]);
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
