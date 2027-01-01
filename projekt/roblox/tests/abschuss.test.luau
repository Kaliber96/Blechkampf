-- Abschuss-Gefühl (siehe abschuss.sh)
M.spieler("Ich", 901)
game:GetService("Players").LocalPlayer = game:GetService("Players"):GetPlayers()[1]
local Ton, Effekte, Leistung = holen("client/Ton"), holen("client/Effekte"), holen("client/Leistung")
-- Die Nachbildung setzt das Ziel einer Überblendung sofort; hier erst nach ihrer Dauer, damit man den Anfang sieht
M.meta.METH.Create = function(_: any, ziel: any, info: any, soll: any): any
	local aus, zu = false, { f = {} :: { any } }
	return { Completed = { Connect = function(_: any, f: any) table.insert(zu.f, f) end }, Cancel = function() aus = true end, Play = function()
		M.task.delay(info.Time, function()
			if aus then return end
			for k, v in soll do ziel[k] = v end
			for _, f in zu.f do f(M.Enum.PlaybackState.Completed) end
		end)
	end }
end
local A = holen("client/Abschussgefuehl")
local gut, schlecht = 0, 0
local function pruefe(name: string, ok: boolean, info: any?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. name .. (if info ~= nil then "  (" .. tostring(info) .. ")" else ""))
end
local toene, ringe, funken = {}, 0, 0
Ton.ton = function(name: string, tempo: number?, laut: number?) table.insert(toene, { name, tempo or 1, laut or 0.5 }) return nil end
Effekte.ring = function() ringe += 1 end
Effekte.funken = function() funken += 1 end
local rand = M.inst("Frame", "Glut")
rand.BackgroundTransparency = 1
A.rahmen(rand)
local HOCH = 1
Leistung.setze(HOCH)
local V = M.Vector3.new(0, 4, 0)
local function leer() table.clear(toene) ringe, funken = 0, 0 end

M.lauf(5)
A.los(V, false, false)
local glut = rand.BackgroundTransparency
M.lauf(0.1)
pruefe("Ein Abschuss klingt hell: zwei Töne, der zweite höher und leiser", #toene == 2 and toene[1][1] == "kling" and toene[2][2] > toene[1][2] * 1.4 and toene[2][3] < toene[1][3], #toene)
pruefe("Ring und Lichtfleck am Gegner", ringe == 1 and funken == 1)
pruefe("Die Ränder glühen, aber man sieht durch", glut >= 0.45 and glut <= 0.7, glut)
M.lauf(A.DAUER + 0.3)
pruefe("Nach einer halben Sekunde ist das Bild wieder frei", rand.BackgroundTransparency >= 0.99, rand.BackgroundTransparency)
local c = game:GetService("Lighting"):FindFirstChild("AbschussTon")
pruefe("Der Farbfilter schaltet sich wieder ab", c ~= nil and c.Enabled == false)

M.lauf(5)
leer()
for _ = 1, 9 do A.los(V, false, false) M.lauf(0.5) end
local hoch, steigt = 0, true
for i = 1, #toene, 2 do
	if i <= 11 and toene[i][2] <= hoch and i > 1 then steigt = false end
	hoch = math.max(hoch, toene[i][2])
end
pruefe("Schnell hintereinander klingt jeder höher, höchstens fünf Halbtöne", steigt and math.abs(hoch - 2 ^ (5 / 12)) < 0.001, hoch)
M.lauf(5)
leer()
A.los(V, false, false)
pruefe("Nach einer Pause geht es wieder unten los", math.abs(toene[1][2] - 1) < 1e-6)

M.lauf(5)
leer()
local auf = 0
for _ = 1, 40 do -- vierzig Zombies in zwei Sekunden
	local vor = rand.BackgroundTransparency
	A.los(V, false, true)
	if rand.BackgroundTransparency < vor - 0.05 then auf += 1 end
	M.lauf(0.05)
end
local laut = 0
for _, t in toene do laut = math.max(laut, t[3]) end
pruefe("Zombies im Dutzend: leiser, höchstens 15 Töne je Sekunde, die Ränder höchstens alle 0,7 s, kein Ring", laut <= 0.25 and #toene <= 30 and auf <= 4 and ringe == 0, string.format("%d Töne, %d-mal Glut", #toene, auf))

M.lauf(5)
Leistung.setze(HOCH + 2)
leer()
A.los(V, true, false)
pruefe("Auf „Niedrig“: Ton und Ränder ja, Filter und Lichter nein", #toene >= 1 and ringe == 0 and funken == 0 and (c == nil or not c.Enabled) and rand.BackgroundTransparency < 0.7)
print((if schlecht == 0 then "✓" else "✗") .. " abschuss: " .. (if schlecht == 0 then gut .. " Prüfungen" else "Fehler oben"))
if schlecht > 0 then error("abschuss") end
