// Monta o ícone (512×512) e as três imagens (1920×1080) da página do jogo no Roblox.
// As cenas saem do próprio jogo: cenas.luau e cena_buraco.luau, pelo simulador.
// Uso: THREE_DIR=<pasta do three> node arte/pagina/montar.cjs <pasta-dos-quadros> <Oswald-700.woff2> [--sem-desenhar]
const fs = require("fs"), path = require("path"), { spawnSync } = require("child_process");
const { chromium } = require("playwright");
const [dir, font, skip] = process.argv.slice(2);
const INK = "#1A1C1E", BONE = "#E9E1CF", CHALK = "#F2EDE3", ORANGE = "#F26B1D", GOLD = "#E8B42C", TEAL = "#2F7F86", PLUM = "#7A4E9A";
const worlds = [["Vulkar", "VULKAR"], ["Cryon", "CRYON"], ["Lanchonia", "LANCHÔNIA"], ["Pixelonia", "PIXELÔNIA"], ["Brainrot", "BRAINROT"]];
const read = name => JSON.parse(fs.readFileSync(path.join(dir, name + ".json"), "utf8"));
const save = (name, scene) => fs.writeFileSync(path.join(dir, name + ".json"), JSON.stringify(scene));

if (!skip) {
	// Sem interface nem placas flutuantes; o mascote vira cor + máscara para o recorte.
	const names = [...worlds.map(w => "mundo_" + w[0]), "fusao", "buraco"];
	for (const name of names) {
		const scene = read(name); scene.gui = []; scene.semplacas = true;
		if (name === "buraco") for (const c of scene.light.c) if (c.class === "BloomEffect") c.p.Intensity = 0.14;
		save(name, scene);
	}
	const cat = read("icone");
	cat.gui = []; cat.ground = []; cat.semplacas = true;
	cat.parts = cat.parts.filter(p => p.f[1] > 2900).map(({ light, bill, fx, gui, ...p }) => p);
	cat.light.c = [{ class: "Sky", p: { StarCount: 0 }, c: [] }];
	Object.assign(cat.light.p, { ClockTime: 13.2, Brightness: 2.6, OutdoorAmbient: [0.8, 0.77, 0.84], Ambient: [0.7, 0.66, 0.74], ExposureCompensation: 0.45 });
	save("icone", cat);
	cat.parts = cat.parts.map(p => ({ ...p, m: "Neon", c: [1, 1, 1], t: p.t < 0.9 ? 0 : p.t }));
	cat.light.p.ClockTime = 0;
	save("icone_mascara", cat);
	const run = spawnSync("node", [path.join(__dirname, "../../tools/simulador/desenhar.mjs"), dir, ...names, "icone", "icone_mascara"], { stdio: "inherit" });
	if (run.status) process.exit(run.status);
}

const url = name => "data:image/png;base64," + fs.readFileSync(path.join(dir, name + ".png")).toString("base64");
const css = `@font-face{font-family:Oswald;src:url(data:font/woff2;base64,${fs.readFileSync(font).toString("base64")})}
*{margin:0;box-sizing:border-box}body{width:1920px;height:1080px;overflow:hidden;background:${INK};font-family:Oswald;font-weight:700;position:relative}
.a{position:absolute}.t{color:${CHALK};-webkit-text-stroke:22px ${INK};paint-order:stroke fill;line-height:1;white-space:nowrap;filter:drop-shadow(8px 10px 0 rgba(20,20,24,.75))}
.tag{border:9px solid ${INK};border-radius:12px;color:${INK};line-height:1;white-space:nowrap;padding:.1em .34em .16em;box-shadow:9px 11px 0 rgba(20,20,24,.75)}
img{display:block}`;
const text = (x, y, size, value, more = "") => `<div class="a t" style="left:${x}px;top:${y}px;font-size:${size}px;${more}">${value}</div>`;
const tag = (x, y, size, value, fill, turn = -3, color = INK) => `<div class="a tag" style="left:${x}px;top:${y}px;font-size:${size}px;background:${fill};color:${color};transform:translateX(-50%) rotate(${turn}deg)">${value}</div>`;
const shade = `<div class="a" style="inset:0;background:linear-gradient(rgba(14,12,26,.72),rgba(14,12,26,0) 34%)"></div>`;

// 1. Cinco mundos em faixas inclinadas.
const lean = 70, step = (1920 + lean) / 5;
const strip = ([id, label], i) => {
	const l = i * step - lean, w = step + lean, box = `left:${l}px;top:0;width:${w}px;height:1080px`;
	const shape = (g) => `clip-path:polygon(${lean + g}px 0,${w - g}px 0,${w - lean - g}px 100%,${g}px 100%)`;
	return `<div class="a" style="${box};background:${BONE};${shape(0)}"></div><div class="a" style="${box};${shape(5)}"><img src="${url("mundo_" + id)}" style="position:absolute;top:0;left:${(w - 620) / 2 - (id === "Brainrot" ? 26 : 0)}px"></div>`
		+ tag(l + w / 2 - lean * 0.42, 962, 50, label, CHALK, -2);
};
const mundos = worlds.map(strip).join("") + `<div class="a" style="inset:0;background:linear-gradient(rgba(14,12,26,.55),rgba(14,12,26,0) 36%)"></div>`
	+ text(0, 34, 196, "GALAXY MINING", "width:1920px;text-align:center") + tag(700, 250, 92, "SIMULATOR", ORANGE, -2) + tag(1230, 250, 92, "11 MUNDOS", GOLD, 2);

// 2. Fusão: cinco iguais viram um nível.
const fusao = `<img class="a" src="${url("fusao")}">` + shade + text(0, 30, 150, "5 IGUAIS VIRAM 1 MELHOR", "width:1920px;text-align:center")
	+ [["NORMAL", ORANGE], ["OURO", GOLD], ["CRISTAL", "#8FD3E8"], ["GALÁXIA", "#B98BE8"]].map(([label, fill], i) => tag([287, 645, 1275, 1640][i], 966, 60, label, fill, [-3, 2, -2, 3][i])).join("");

// 3. Buraco Sem Fundo.
const buraco = `<img class="a" src="${url("buraco")}">` + shade + text(70, 52, 160, "ATÉ ONDE VOCÊ DESCE?") + tag(400, 880, 112, "300 ANDARES", GOLD, -4);

// Ícone: mascote recortado, com contorno de tinta, sobre planeta chapado. Lê bem em 150 px.
const rays = Array.from({ length: 10 }, (_, i) => { const a = (i * 36 + 10) * Math.PI / 180, b = a + 0.31, q = z => `${512 + 900 * Math.cos(z)} ${560 + 900 * Math.sin(z)}`; return `<path d="M512 560L${q(a)}L${q(b)}Z" fill="#4A3A86"/>`; }).join("");
const stars = [[110, 150, 15], [250, 70, 9], [70, 420, 9], [930, 560, 12], [600, 60, 10], [960, 820, 9], [60, 760, 12]].map(([x, y, r]) => `<path d="M${x} ${y - r * 2}L${x + r * 0.6} ${y - r * 0.6}L${x + r * 2} ${y}L${x + r * 0.6} ${y + r * 0.6}L${x} ${y + r * 2}L${x - r * 0.6} ${y + r * 0.6}L${x - r * 2} ${y}L${x - r * 0.6} ${y - r * 0.6}Z" fill="${CHALK}"/>`).join("");
const icone = `<svg class="a" width="1024" height="1024" viewBox="0 0 1024 1024"><defs>
<mask id="m" style="mask-type:luminance"><image href="${url("icone_mascara")}" width="1024" height="1024"/></mask>
<filter id="o" x="-10%" y="-10%" width="120%" height="120%"><feMorphology in="SourceAlpha" operator="dilate" radius="11" result="d"/><feGaussianBlur in="d" stdDeviation="2"/><feComponentTransfer result="e"><feFuncA type="linear" slope="6" intercept="-2.4"/></feComponentTransfer><feFlood flood-color="${INK}"/><feComposite in2="e" operator="in" result="k"/><feOffset in="e" dx="16" dy="20" result="s"/><feFlood flood-color="#15102C" flood-opacity=".7"/><feComposite in2="s" operator="in" result="z"/><feMerge><feMergeNode in="z"/><feMergeNode in="k"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
</defs><rect width="1024" height="1024" fill="#382B6B"/>${rays}${stars}
<g stroke="${INK}" stroke-width="16"><circle cx="512" cy="1210" r="520" fill="${ORANGE}"/></g>
<g fill="#C9510F"><ellipse cx="250" cy="850" rx="62" ry="26"/><ellipse cx="800" cy="900" rx="80" ry="30"/><ellipse cx="560" cy="985" rx="110" ry="30"/></g>
<g filter="url(#o)"><g transform="ICONE"><image href="${url("icone")}" width="1024" height="1024" mask="url(#m)"/></g></g></svg>`.replace("ICONE", "translate(-92 -30) scale(1.06)");

(async () => {
	const browser = await chromium.launch();
	const shots = [["1-mundos.jpg", mundos, 1920, 1080, 1], ["2-fusao.jpg", fusao, 1920, 1080, 1], ["3-buraco.jpg", buraco, 1920, 1080, 1], ["icone.png", icone, 1024, 1024, 1]];
	await Promise.all(shots.map(async ([name, body, width, height]) => {
		const page = await browser.newPage({ viewport: { width, height }, deviceScaleFactor: name === "icone.png" ? 0.5 : 1 });
		await page.setContent(`<style>${css}${name === "icone.png" ? "body{width:1024px;height:1024px}" : ""}</style>${body}`);
		await page.evaluate(() => document.fonts.ready);
		await page.screenshot({ path: path.join(__dirname, name), ...(name.endsWith("jpg") ? { type: "jpeg", quality: 93 } : {}) });
	}));
	await browser.close();
})();
