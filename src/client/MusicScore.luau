-- Partituras da trilha própria do jogo: uma melodia para cada mundo, uma para o Buraco, uma
-- para a casa da Vó e uma para as lutas. Só contas, sem API do Roblox (testado em
-- tests/music.spec.luau). Quem toca é Music.client.luau.
--
-- Cada faixa tem duas partes de quatro compassos (A e B), tocadas como A A B A e depois uma
-- volta só com o acompanhamento. Na melodia cada letra é um passo: 1 a 7 = grau da escala,
-- a a g = os mesmos graus uma oitava acima, "." = silêncio.
local MusicScore = {}

local MAJOR, MINOR = { 0, 2, 4, 5, 7, 9, 11 }, { 0, 2, 3, 5, 7, 8, 10 }
local LYDIAN, DORIAN, PHRYGIAN = { 0, 2, 4, 6, 7, 9, 11 }, { 0, 2, 3, 5, 7, 9, 10 }, { 0, 1, 3, 5, 7, 8, 10 }

-- Tempo em batidas por minuto; cada batida tem quatro passos. Root = tom, em semitons.
-- Bass/Arp: "x" toca. Kick, Snare e Hat são a percussão.
MusicScore.Tracks = table.freeze({
	TerraNova = { Tempo = 96, Root = 0, Scale = MAJOR, Echo = 0.3, Reverb = 0.35,
		A = { Chords = { 1, 5, 6, 4 }, Melody = { "5...3.1...3.5...", "2...5.7...5.2...", "3...6.a...6.3...", "4.6.a.6.4...2..." } },
		B = { Chords = { 4, 1, 2, 5 }, Melody = { "a...6.4.6.a.....", "5...3.1.3.5.....", "4...2.4.6...4...", "5.7.b.7.5......." } },
		Bass = "x.....x.x.......", Arp = "..x...x...x...x.", Kick = "x.......x.......", Snare = "....x.......x...", Hat = "..x...x...x...x." },
	Vulkar = { Tempo = 116, Root = -3, Scale = MINOR, Echo = 0.12, Reverb = 0.25,
		A = { Chords = { 1, 1, 6, 7 }, Melody = { "1.1.3.1.5...4.3.", "1.1.3.5.a...5...", "6.6.a.6.c...a.6.", "7.7.b.7.4...2..." } },
		B = { Chords = { 4, 1, 6, 5 }, Melody = { "4...6...a...6.4.", "5...3...1...3.5.", "6...a...c...a.6.", "5...7...b......." } },
		Bass = "x.x.x.x.x.x.x.x.", Arp = "......x.......x.", Kick = "x...x...x...x...", Snare = "....x.......x..x", Hat = "x.x.x.x.x.x.x.x." },
	Cryon = { Tempo = 78, Root = 5, Scale = LYDIAN, Echo = 0.55, Reverb = 0.7,
		A = { Chords = { 1, 2, 1, 2 }, Melody = { "5.......3.......", "6.......4.......", "5.....a.5.......", "6.....4.2......." } },
		B = { Chords = { 6, 3, 4, 5 }, Melody = { "c...a...6.......", "7...5...3.......", "4...6...a.......", "b...7...5......." } },
		Bass = "x...............", Arp = "..x..x..x..x..x.", Kick = "x...............", Snare = "................", Hat = "....x.......x..." },
	Nebulon = { Tempo = 88, Root = 2, Scale = DORIAN, Echo = 0.5, Reverb = 0.6,
		A = { Chords = { 1, 4, 1, 4 }, Melody = { "1...5...3.4.5...", "4...a...6.7.a...", "1...7...5.4.3...", "6...4...a......." } },
		B = { Chords = { 3, 7, 4, 5 }, Melody = { "7...5.3.5.......", "b...7.4.2.......", "a...6.4.6.......", "5...7...b.7.5..." } },
		Bass = "x.......x.......", Arp = "x.x.x.x.x.x.x.x.", Kick = "x.........x.....", Snare = "........x.......", Hat = "..x...x...x...x." },
	Lanchonia = { Tempo = 110, Root = 5, Scale = MAJOR, Echo = 0.1, Reverb = 0.2,
		A = { Chords = { 1, 6, 2, 5 }, Melody = { "1..3..5.3..5..1.", "6..a..c.a..6..3.", "2..4..6.4..6..2.", "5..7..b.7..5..2." } },
		B = { Chords = { 4, 4, 1, 5 }, Melody = { "a.a.6...a.a.4...", "a.6.4...6...4...", "5.5.3...5.5.1...", "7.b.5...2...5..." } },
		Bass = "x...x...x...x...", Arp = "..x...x...x...x.", Kick = "x.......x.......", Snare = "....x.......x...", Hat = "x..xx..xx..xx..x" },
	Banhonia = { Tempo = 100, Root = 7, Scale = MAJOR, Echo = 0.4, Reverb = 0.55,
		A = { Chords = { 1, 4, 1, 5 }, Melody = { "a..5..3..5..a...", "a..6..4..6..a...", "c..a..5..a..c...", "b..7..5..7..b..." } },
		B = { Chords = { 6, 4, 2, 5 }, Melody = { "6...a...c...a...", "6...a...4...6...", "4...6...b...6...", "b...7...5......." } },
		Bass = "x.......x..x....", Arp = ".x..x..x..x..x..", Kick = "x.......x.......", Snare = "......x.......x.", Hat = "x...x...x...x..." },
	Recreio = { Tempo = 120, Root = 0, Scale = MAJOR, Echo = 0.08, Reverb = 0.25,
		A = { Chords = { 1, 1, 4, 5 }, Melody = { "5...3...6.5.3...", "5...3...6.5.3...", "6...4...a.6.4...", "7...5...b.7.5..." } },
		B = { Chords = { 1, 4, 5, 1 }, Melody = { "1.2.3...5.5.5...", "6.6.6...a...6...", "7.7.5...2.2.5...", "5.3.2...1......." } },
		Bass = "x...x...x...x...", Arp = "..x...x...x...x.", Kick = "x...x...x...x...", Snare = "..............xx", Hat = "..x...x...x...x." },
	Pixelonia = { Tempo = 132, Root = 2, Scale = MINOR, Echo = 0.15, Reverb = 0.05,
		A = { Chords = { 1, 6, 3, 7 }, Melody = { "1.5.a.5.3.5.a.5.", "6.a.c.a.6.a.c.a.", "3.7.5.7.3.7.5.7.", "7.b.4.b.7.4.2..." } },
		B = { Chords = { 4, 1, 5, 5 }, Melody = { "4...a.6.4...6...", "5...a.5.3...5...", "5...b.7.5...7...", "b.7.5.7.b......." } },
		Bass = "x..x..x.x..x..x.", Arp = "................", Kick = "x...x...x...x...", Snare = "....x.......x...", Hat = "x.x.x.x.x.x.x.x." },
	Pijamia = { Tempo = 74, Root = 5, Scale = MAJOR, Echo = 0.4, Reverb = 0.6,
		A = { Chords = { 1, 4, 1, 5 }, Melody = { "3...5...3...", "4...6...4...", "3...5...a...", "7...5...2..." } },
		B = { Chords = { 4, 1, 2, 5 }, Melody = { "a...6...4...", "5...3...1...", "6...4...2...", "5..........." } },
		Bass = "x...........", Arp = "....x...x...", Kick = "x...........", Snare = "............", Hat = "....x...x..." },
	Festolandia = { Tempo = 124, Root = 3, Scale = MAJOR, Echo = 0.08, Reverb = 0.2,
		A = { Chords = { 1, 6, 2, 5 }, Melody = { "5..5..3..5.3.1..", "6..6..a..6.a.c..", "4..4..6..4.6.2..", "7..7..5..b.7.5.." } },
		B = { Chords = { 4, 5, 1, 1 }, Melody = { "a..a..6..4.6.a..", "b..b..7..5.7.b..", "c..a..5..a.5.3..", "5..3..1........." } },
		Bass = "x...x..xx...x..x", Arp = "..x..x..x.x..x..", Kick = "x..xx..xx..xx..x", Snare = "..x..x.x..x.x..x", Hat = "x.xxx.xxx.xxx.xx" },
	Brainrot = { Tempo = 134, Root = 0, Scale = MAJOR, Echo = 0.1, Reverb = 0.15,
		A = { Chords = { 4, 5, 4, 5 }, Melody = { "6.7.....6.7.....", "7.6.....7.6.5...", "6.7.6.7.6.7.a...", "b.7.6.7.5......." } },
		B = { Chords = { 1, 6, 4, 5 }, Melody = { "1.1.5.5.3.3.1...", "6.6.3.3.a.a.6...", "4.4.a.a.6.6.4...", "5.6.7.6.7......." } },
		Bass = "x..x..x...x.x...", Arp = "................", Kick = "x...x...x...x...", Snare = "....x..x....x.xx", Hat = "..x...x...x...x." },
	Pit = { Tempo = 92, Root = -5, Scale = PHRYGIAN, Echo = 0.45, Reverb = 0.65,
		A = { Chords = { 1, 2, 1, 7 }, Melody = { "1.......5.......", "2.......6.......", "1.....3.5.......", "4.......2......." } },
		B = { Chords = { 6, 2, 5, 5 }, Melody = { "6...a...c.......", "b...6...4.......", "5...7...b.......", "7...5..........." } },
		Bass = "x...x...x...x...", Arp = "..x...x...x...x.", Kick = "x.......x.......", Snare = "............x...", Hat = "x...x...x...x..." },
	Grandma = { Tempo = 86, Root = 7, Scale = MAJOR, Echo = 0.35, Reverb = 0.5,
		A = { Chords = { 1, 5, 6, 3 }, Melody = { "5.3.1.3.5...", "7.5.2.5.7...", "a.6.3.6.a...", "7.5.3.5.7..." } },
		B = { Chords = { 4, 1, 4, 5 }, Melody = { "a...6.4.6...", "5...3.1.3...", "6...a.6.4...", "5.....2....." } },
		Bass = "x...........", Arp = "....x...x...", Kick = "x...........", Snare = "............", Hat = "....x...x..." },
	Boss = { Tempo = 142, Root = -3, Scale = MINOR, Echo = 0.06, Reverb = 0.2,
		A = { Chords = { 1, 1, 6, 5 }, Melody = { "1.1.a.1.1.7.5.1.", "1.1.a.1.3.4.5.3.", "6.6.c.6.6.a.6.a.", "5.5.b.5.7.b.7.5." } },
		B = { Chords = { 4, 1, 6, 5 }, Melody = { "a...6...4...6...", "5...3...1...3...", "c...a...6...a...", "b...7...5......." } },
		Bass = "x.x.x.x.x.x.x.x.", Arp = "................", Kick = "x...x...x...x...", Snare = "....x.......x.xx", Hat = "x.x.x.x.x.x.x.x." },
})

local FORM = { "A", "A", "B", "A", "-" } -- "-" = volta só com o acompanhamento de A
local BARS = 4
-- O "ping" do Roblox é agudo: a melodia fica perto do tom dele e o resto desce em oitavas
-- inteiras (múltiplos de 12), senão melodia e acordes ficam em tons diferentes.
local MELODY, CHORD, BASS = -12, -24, -36
local VOLUME = { Melody = 0.34, Arp = 0.13, Bass = 0.3, Kick = 0.34, Snare = 0.16, Hat = 0.07 }

local DEGREES = {}
for index = 1, 7 do
	DEGREES[tostring(index)] = index
	DEGREES[string.char(96 + index)] = index + 7
end

-- Grau da escala (1 = tônica, 8 = tônica uma oitava acima) em semitons.
function MusicScore.semitones(scale, degree: number): number
	local index = degree - 1
	return scale[index % 7 + 1] + index // 7 * 12
end

local function speed(semitones: number): number return 2 ^ (semitones / 12) end

function MusicScore.barLength(track): number return #track.Bass end
function MusicScore.stepsPerLoop(track): number return MusicScore.barLength(track) * BARS * #FORM end
function MusicScore.stepSeconds(track): number return 60 / track.Tempo / 4 end

-- Compasso em que cai um passo (0, 1, 2...): parte, número do compasso e passo dentro dele.
function MusicScore.position(track, step: number)
	local length = MusicScore.barLength(track)
	local bar = step // length % (BARS * #FORM)
	return FORM[bar // BARS + 1], bar % BARS + 1, step % length + 1
end

-- Notas de um passo: { Sample, Speed, Volume, Layer }. drums = false deixa só a música calma.
function MusicScore.at(track, step: number, drums: boolean?)
	local notes = {}
	local part, bar, at = MusicScore.position(track, step)
	local section = track[part == "-" and "A" or part]
	local chord = section.Chords[bar]
	local function on(pattern) return string.sub(pattern, at, at) == "x" end
	local function add(sample, semitones, volume, layer)
		table.insert(notes, { Sample = sample, Speed = speed(semitones), Volume = volume, Layer = layer })
	end
	local letter = string.sub(section.Melody[bar], at, at)
	if letter ~= "." and part ~= "-" then
		-- A primeira nota do compasso canta um pouco mais alto.
		add("ping", MELODY + track.Root + MusicScore.semitones(track.Scale, DEGREES[letter]), VOLUME.Melody * (at == 1 and 1.15 or 1), "Melody")
	end
	if on(track.Bass) then
		local low = BASS + track.Root + MusicScore.semitones(track.Scale, chord)
		add("ping", low < -39 and low + 12 or low, VOLUME.Bass, "Bass") -- grave demais vira chiado
	end
	if on(track.Arp) then
		-- Sobe e desce pelas notas do acorde.
		local count = select(2, string.gsub(string.sub(track.Arp, 1, at), "x", ""))
		add("ping", CHORD + track.Root + MusicScore.semitones(track.Scale, chord + ({ 0, 2, 4, 2 })[(count - 1) % 4 + 1]), VOLUME.Arp, "Arp")
	end
	if drums ~= false then
		if on(track.Kick) then add("tick", -20, VOLUME.Kick, "Kick") end
		if on(track.Snare) then add("button", 4, VOLUME.Snare, "Snare") end
		if on(track.Hat) then add("tick", 16, VOLUME.Hat, "Hat") end
	end
	return notes
end

return MusicScore
