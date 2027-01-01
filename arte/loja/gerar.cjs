// Imagens dos passes e produtos (512×512). O Roblox corta em círculo: tudo que importa fica a até
// 215 px do centro. Estilo de docs/DIRECAO-DE-ARTE.md: cor chapada, contorno tinta, sombra sólida.
// Uso: node arte/loja/gerar.cjs <Oswald-700.woff2> [pasta]   (precisa do Playwright)
const fs = require("fs"), path = require("path");
const INK = "#1A1C1E", BONE = "#E9E1CF", CHALK = "#F2EDE3", COAL = "#1F2326", GRAPH = "#2C3236", ORANGE = "#F26B1D", GOLD = "#E8B42C",
	GOLD_D = "#C48F17", TEAL = "#2F7F86", PLUM = "#7A4E9A", MOSS = "#6BA34A", PINK = "#F9A9C4", PINK_D = "#E0719A", DUST = "#A39E92";
const W = 11; // contorno
const p = (d, fill, more = "") => `<path d="${d}" fill="${fill}" stroke="${INK}" stroke-width="${W}" stroke-linejoin="round" stroke-linecap="round" ${more}/>`;
const line = (d, color, width, more = "") => `<path d="${d}" fill="none" stroke="${color}" stroke-width="${width}" stroke-linecap="round" stroke-linejoin="round" ${more}/>`;
const c = (x, y, r, fill, stroke = W) => `<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" stroke="${INK}" stroke-width="${stroke}"/>`;
const dot = (x, y, r, fill) => `<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}"/>`;
const r = (x, y, w, h, rad, fill, stroke = W) => `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${rad}" fill="${fill}" stroke="${INK}" stroke-width="${stroke}"/>`;
const g = (t, body) => `<g transform="${t}">${body}</g>`;
// Desenho com sombra sólida deslocada, como peça física.
let shadowId = 0;
const solid = (body, dx = 10, dy = 12) => {
	const id = "s" + ++shadowId;
	return `<filter id="${id}" x="-30%" y="-30%" width="160%" height="160%"><feOffset in="SourceAlpha" dx="${dx}" dy="${dy}"/><feComponentTransfer result="o"><feFuncA type="linear" slope="0.34"/></feComponentTransfer><feMerge><feMergeNode in="o"/><feMergeNode in="SourceGraphic"/></feMerge></filter><g filter="url(#${id})">${body}</g>`;
};
const star = (x, y, R, k = 0.5, n = 5, a0 = -90) => {
	let d = "";
	for (let i = 0; i < n * 2; i++) {
		const a = (a0 + i * 180 / n) * Math.PI / 180, q = i % 2 ? R * k : R;
		d += (i ? "L" : "M") + (x + q * Math.cos(a)).toFixed(1) + " " + (y + q * Math.sin(a)).toFixed(1);
	}
	return d + "Z";
};
// Etiqueta pintada com texto, levemente torta.
const tag = (x, y, w, text, fill = ORANGE, color = INK, size = 76, angle = -4) => solid(g(`translate(${x} ${y}) rotate(${angle})`,
	r(-w / 2, -size * 0.66, w, size * 1.32, 10, fill) + `<text x="0" y="${size * 0.37}" font-family="Oswald" font-weight="700" font-size="${size}" text-anchor="middle" fill="${color}">${text}</text>`), 7, 9);
// Fundo: cor chapada com raios largos da mesma tinta e um aro parafusado.
const back = (color, ray) => {
	let out = `<rect width="512" height="512" fill="${color}"/>`;
	for (let i = 0; i < 10; i++) {
		const a = (i * 36 + 8) * Math.PI / 180, b = a + 0.3;
		out += `<path d="M256 256L${256 + 400 * Math.cos(a)} ${256 + 400 * Math.sin(a)}L${256 + 400 * Math.cos(b)} ${256 + 400 * Math.sin(b)}Z" fill="${ray}"/>`;
	}
	return out;
};
const RING = `<circle cx="256" cy="256" r="246" fill="none" stroke="${INK}" stroke-width="20"/><circle cx="256" cy="256" r="232" fill="none" stroke="${BONE}" stroke-width="8"/>`;

const cat = `${p("M-62 -28 L-66 -88 L-22 -62 Z M62 -28 L66 -88 L22 -62 Z", "#F59B42")}${p("M0 -66 C52 -66 74 -34 74 2 C74 42 44 62 0 62 C-44 62 -74 42 -74 2 C-74 -34 -52 -66 0 -66Z", "#F59B42")}
<path d="M-34 24 C-34 4 34 4 34 24 C34 46 16 54 0 54 C-16 54 -34 46 -34 24Z" fill="${CHALK}"/>${line("M-14 -60V-40M0 -62V-34M14 -60V-40", "#C2702A", 9)}
${dot(-32, -4, 13, INK)}${dot(32, -4, 13, INK)}${dot(-28, -9, 4.5, CHALK)}${dot(36, -9, 4.5, CHALK)}<path d="M-9 16H9L0 26Z" fill="${INK}"/>${line("M0 26C-2 38 -16 38 -18 32M0 26C2 38 16 38 18 32", INK, 6)}`;
const axo = `${[-1, 1].map(s => g(`scale(${s} 1)`, p("M58 -34C84 -56 100 -58 108 -50C106 -36 88 -28 72 -18C94 -24 112 -18 114 -6C104 6 86 2 70 0C88 6 98 18 94 30C80 36 66 24 56 14Z", PINK_D))).join("")}
${p("M0 -62 C54 -62 76 -32 76 2 C76 40 46 58 0 58 C-46 58 -76 40 -76 2 C-76 -32 -54 -62 0 -62Z", PINK)}${dot(-40, -6, 11, INK)}${dot(40, -6, 11, INK)}${dot(-37, -10, 4, CHALK)}${dot(43, -10, 4, CHALK)}
${dot(-52, 18, 10, PINK_D)}${dot(52, 18, 10, PINK_D)}${line("M-22 16C-12 32 12 32 22 16", INK, 7)}`;
const pod = (x, y, pet, color, angle) => g(`translate(${x} ${y}) rotate(${angle})`, solid(c(0, 0, 100, COAL) + `<circle r="100" fill="none" stroke="${color}" stroke-width="16"/>` +
	`<circle r="109" fill="none" stroke="${INK}" stroke-width="9"/><circle r="90" fill="none" stroke="${INK}" stroke-width="7"/>` + g("translate(0 8) scale(.8)", pet)));
const pick = `${g("rotate(38)", r(-15, -92, 30, 262, 9, "#A9713F") + r(-20, 96, 40, 52, 8, GRAPH) + p("M-158 -52C-112 -120 -50 -138 0 -138C50 -138 112 -120 158 -52C112 -84 62 -92 24 -90V-72H-24V-90C-62 -92 -112 -84 -158 -52Z", "#8FA3A8") +
	line("M-104 -92C-70 -112 -34 -119 0 -119", CHALK, 9) + r(-30, -144, 60, 76, 9, ORANGE))}`;
const bolt = (fill) => p("M34 -128L-62 18H-8L-36 128L70 -30H12L48 -128Z", fill);
const coin = (x, y, s, fill = GOLD) => g(`translate(${x} ${y}) scale(${s})`, c(0, 0, 92, fill) + `<circle r="68" fill="none" stroke="${GOLD_D}" stroke-width="11"/>` + p(star(0, 2, 46), CHALK, 'stroke-width="8"'));
const edge = (x, y, n) => Array.from({ length: n }, (_, i) => p(`M${x - 84} ${y - i * 30}v26c0 20 38 32 84 32s84 -12 84 -32v-26Z`, i % 2 ? GOLD_D : GOLD) +
	`<ellipse cx="${x}" cy="${y - i * 30}" rx="84" ry="31" fill="${GOLD}" stroke="${INK}" stroke-width="${W}"/>`).join("") + `<ellipse cx="${x}" cy="${y - (n - 1) * 30}" rx="54" ry="17" fill="none" stroke="${GOLD_D}" stroke-width="9"/>`;
const shard = (x, y, s, a, light, mid, dark) => g(`translate(${x} ${y}) rotate(${a}) scale(${s})`, p("M0 -84L46 -28L30 62L-26 74L-50 -18Z", mid) + `<path d="M0 -84L46 -28L6 -14Z" fill="${light}"/><path d="M6 -14L46 -28L30 62L-26 74Z" fill="${dark}"/>` +
	`<path d="M0 -84L46 -28L30 62L-26 74L-50 -18Z" fill="none" stroke="${INK}" stroke-width="${W}" stroke-linejoin="round"/>`);

const ICONS = {
	// Capacete de mineiro dourado com a estrela de Orion e a placa VIP.
	"1-vip-orion": back("#3A2A4C", "#46335B") + solid(
		p("M96 268C96 168 164 104 256 104C348 104 416 168 416 268Z", GOLD) + `<path d="M330 126C378 152 404 200 406 262H350C352 206 346 160 330 126Z" fill="${GOLD_D}"/>` +
		line("M132 226C140 184 166 152 200 138", "#F8DC86", 14) + p("M74 264H438C446 264 450 272 448 282C444 302 430 312 412 312H100C82 312 68 302 64 282C62 272 66 264 74 264Z", GOLD_D) +
		c(256, 190, 62, COAL) + p(star(256, 194, 48, 0.48), CHALK, 'stroke-width="8"')) + tag(256, 364, 196, "VIP", ORANGE, INK, 92),
	// Dois pets do jogo (Axolote e Gato), cada um no seu encaixe.
	"2-espacos-de-pet": back("#2F7F86", "#37909A") + pod(172, 206, axo, ORANGE, -5) + pod(336, 228, cat, GOLD, 5) + tag(256, 372, 150, "+2", BONE, INK, 92),
	// Mochila com um portal de estrelas dentro.
	"3-mochila-dimensional": back("#B4501A", "#C25C22") + solid(
		line("M196 132C196 66 316 66 316 132", INK, 40) + line("M196 132C196 66 316 66 316 132", "#8A5A33", 18) +
		p("M134 250H88C74 250 68 262 68 276V330C68 344 76 352 90 352H134Z M378 250H424C438 250 444 262 444 276V330C444 344 436 352 422 352H378Z", "#24636A") +
		p("M128 188C128 146 160 118 204 118H308C352 118 384 146 384 188V352C384 378 368 392 342 392H170C144 392 128 378 128 352Z", TEAL) +
		c(256, 226, 88, COAL) + `<circle cx="256" cy="226" r="70" fill="${PLUM}"/><path d="M256 156A70 70 0 0 1 326 226C326 196 300 180 272 184C236 190 224 226 244 246C262 262 286 250 284 232C294 268 256 290 226 272C190 250 196 190 256 156Z" fill="#D9A5E8"/>` +
		dot(256, 228, 11, CHALK) + `<path d="${star(214, 192, 15, 0.4, 4)}${star(304, 268, 13, 0.4, 4)}" fill="${CHALK}"/>` + line("M152 204C152 170 168 150 192 142", "#6FB3B8", 12)) + tag(256, 362, 218, "+50%", BONE, INK, 78),
	// Mineiro correndo no espaço com três faixas de nebulosa atrás.
	"4-rastro-nebuloso": back("#22304A", "#2A3A58") +
		[[PLUM, 300, 0], ["#E0719A", 268, 1], [TEAL, 236, 2]].map(([color, , i]) => { const o = i * 38, d = `M${44 + i * 8} ${392 - o}C${110} ${300 - o} ${150} ${420 - o} ${214} ${330 - o}S${280} ${262 - o * 0.6} ${330} ${232 - o * 0.3}`; return line(d, INK, 50) + line(d, color, 30); }).join("") +
		`<path d="${star(120, 190, 24, 0.36, 4)}${star(232, 128, 17, 0.36, 4)}${star(408, 356, 20, 0.36, 4)}${star(262, 418, 15, 0.36, 4)}" fill="${CHALK}"/>` +
		solid(g("translate(336 206) rotate(14)", r(-92, 6, 52, 84, 14, GRAPH) + p("M-50 60C-50 34 -30 22 0 22S52 34 52 60V98C52 112 42 120 28 120H-28C-42 120 -50 112 -50 98Z", ORANGE) + p("M-34 112L-58 156L-26 168L2 122Z M10 118L34 164L64 146L44 104Z", GRAPH) +
			p("M46 52L92 30L104 56L58 84Z", ORANGE) + c(0, -34, 72, BONE) + p("M-24 -66H42C58 -66 64 -52 64 -36S56 -2 40 -2H-22C-38 -2 -44 -16 -44 -34S-38 -66 -24 -66Z", COAL) + line("M10 -50H34", "#6FB3B8", 11))),
	// Cinco estilhaços de estrela.
	"5-pacote-de-fragmentos": back("#4A3160", "#573B70") + solid(shard(148, 210, 0.92, -24, "#FFD3E4", "#F58BB5", "#C95788") + shard(364, 210, 0.92, 26, "#FFD3E4", "#F58BB5", "#C95788") +
		shard(256, 164, 1.14, 3, "#FFF0C2", GOLD, GOLD_D) + shard(176, 304, 0.76, -62, "#CDEDEA", "#6FB3B8", TEAL) + shard(338, 306, 0.76, 68, "#CDEDEA", "#6FB3B8", TEAL)) + tag(256, 380, 144, "+5", BONE, INK, 92),
	// Picareta com raio: poder de mineração em dobro.
	"6-boost-de-mineracao": back("#7A4E9A", "#8759A8") + solid(g("translate(226 226) scale(1.04)", pick)) + solid(g("translate(350 322) rotate(6) scale(.8)", bolt(GOLD))) + tag(214, 388, 138, "x2", ORANGE, INK, 88),
	// Pilha de moedas subindo: vendas em dobro.
	"7-boost-de-creditos": back("#3E6B2C", "#487A34") + solid(edge(166, 300, 3) + edge(338, 300, 5)) + solid(coin(222, 158, 0.86)) + tag(256, 374, 138, "x2", ORANGE, INK, 88),
};

(async () => {
	const [font, out = __dirname] = process.argv.slice(2);
	const face = `@font-face{font-family:Oswald;font-weight:700;src:url(data:font/woff2;base64,${fs.readFileSync(font).toString("base64")})}`;
	const browser = await require("playwright").chromium.launch();
	const page = await browser.newPage({ viewport: { width: 512, height: 512 } });
	for (const [name, body] of Object.entries(ICONS)) {
		await page.setContent(`<style>${face}body{margin:0}svg{display:block}</style><svg width="512" height="512" viewBox="0 0 512 512">${body}${RING}</svg>`);
		await page.evaluate(() => document.fonts.load("700 20px Oswald").then(() => document.fonts.ready));
		await page.screenshot({ path: path.join(out, name + ".png") });
	}
	await browser.close();
})();
