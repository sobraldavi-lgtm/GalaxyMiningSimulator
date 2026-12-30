-- Trilha própria: partituras no tamanho certo, afinadas com o acorde e uma por lugar.
local Config = require("../src/shared/MiningConfig")
local Audio = require("../src/shared/AudioConfig")
local Score = require("../src/client/MusicScore")
local function check(value, text) assert(value, text) end
local count, songs = 0, {}
for name, track in pairs(Score.Tracks) do
	count += 1
	local length = Score.barLength(track)
	check(length == 16 or length == 12, name .. ": compasso de 4 ou 3 tempos")
	for _, key in ipairs({ "Bass", "Arp", "Kick", "Snare", "Hat" }) do check(#track[key] == length and not track[key]:find("[^x.]"), name .. ": " .. key) end
	check(track.Tempo >= 60 and track.Tempo <= 150, name .. ": andamento")
	local strong, tuned = 0, 0
	for _, part in ipairs({ "A", "B" }) do
		check(#track[part].Chords == 4 and #track[part].Melody == 4, name .. ": quatro compassos em " .. part)
		for bar, line in ipairs(track[part].Melody) do
			check(#line == length and not line:find("[^1-7a-g.]"), name .. " " .. part .. bar .. ": " .. line)
			for at = 1, length, length // 2 do
				local letter = line:sub(at, at)
				if letter ~= "." and length == 16 or at == 1 then
					local degree = tonumber(letter) or letter:byte() - 96
					strong += 1
					if ({ [0] = true, [2] = true, [4] = true })[(degree - track[part].Chords[bar]) % 7] then tuned += 1 end
				end
			end
		end
	end
	check(tuned / strong >= 0.85, name .. ": tempo forte afinado com o acorde " .. tuned .. "/" .. strong)
	local song = table.concat(track.A.Melody)
	check(not songs[song], name .. " repete a melodia de " .. tostring(songs[song])) songs[song] = name
	-- Toca a música inteira: sem nota fora do alcance e sem amontoar sons.
	local perSecond, second, busiest, melody = 0, 0, 0, 0
	for step = 0, Score.stepsPerLoop(track) - 1 do
		local at = math.floor(step * Score.stepSeconds(track))
		if at ~= second then busiest, perSecond, second = math.max(busiest, perSecond), 0, at end
		for _, note in ipairs(Score.at(track, step, true)) do
			perSecond += 1
			check(note.Speed >= 0.1 and note.Speed <= 3 and note.Volume > 0 and note.Volume <= 0.5, name .. ": nota " .. note.Layer .. " " .. note.Speed)
			if note.Layer == "Melody" then melody += 1 end
		end
		for _, note in ipairs(Score.at(track, step, false)) do check(note.Layer == "Melody" or note.Layer == "Arp" or note.Layer == "Bass", name .. ": sem percussão quando pedem calma") end
	end
	-- Ouvido de verdade: nas batidas, melodia e baixo formam uníssono, terça, quinta ou sexta.
	local bass, beats, sweet = nil, 0, 0
	for step = 0, Score.stepsPerLoop(track) - 1 do
		local tune
		for _, note in ipairs(Score.at(track, step, false)) do
			local tone = math.round(12 * math.log(note.Speed) / math.log(2)) % 12
			if note.Layer == "Bass" then bass = tone elseif note.Layer == "Melody" then tune = tone end
		end
		if tune and bass and step % 4 == 0 then
			beats += 1
			if ({ [0] = true, [3] = true, [4] = true, [7] = true, [8] = true, [9] = true })[(tune - bass) % 12] then sweet += 1 end
		end
	end
	check(sweet / beats >= 0.9, name .. ": melodia e acordes no mesmo tom " .. sweet .. "/" .. beats)
	check(busiest <= 32, name .. ": sons demais por segundo " .. busiest) check(melody >= 30, name .. ": melodia curta")
	check(Score.at(track, Score.stepsPerLoop(track), true)[1].Speed == Score.at(track, 0, true)[1].Speed, name .. ": volta ao começo")
	check(Audio.Music[name] and Audio.Music[name].Id == 0, name .. ": vaga vazia em AudioConfig")
end
for name in pairs(Audio.Music) do check(Score.Tracks[name], name .. " sem partitura") end
for _, planet in ipairs(Config.Planets) do check(Score.Tracks[planet.Id], "Mundo sem música: " .. planet.Id) end
for name, entry in pairs(Audio.Effects) do check(entry.Id == 0 and entry.Volume > 0, "Efeito: " .. name) end
print("music.spec: " .. count .. " faixas, tudo certo")
