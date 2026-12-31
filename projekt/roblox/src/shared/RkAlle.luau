--!strict
-- Raketenkrieg „Alle gegen alle“: acht kleine Raketenstellungen, für jeden Kämpfer eine. Hier stehen Orte, Bauplätze, Farben und Zahlen; die Regeln
-- dazu rechnet server/Raketen.luau (RK.alle), das Aussehen kommt aus client/Basenbild.luau.
-- Jeder spielt für sich: eigener Schrott, eigener Kern, eigene Türme. Fällt ein Kern, baut er sich nach A.WIEDER Sekunden neu auf; es gewinnt, wer am
-- Ende die meisten Punkte hat.
-- Die Orte liegen auf freiem Boden (geprüft in tests/rkalle.test.luau) und rechts genau gespiegelt zu links. Nachbarn sind weiter voneinander weg,
-- als ein Geschützturm schießt. Studs, Kartenmitte = 0/0.
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)

local A = {}
A.ZAHL = 8

-- Die ersten beiden Farben gehören Team Rot und Team Blau, die weiteren gibt es nur hier. Angehängt an die erzeugte Liste: So findet jede Stelle,
-- die nach der Farbe einer Seite fragt, auch die Farben 3 bis 8
A.FARBNAMEN = { "Rot", "Blau", "Gelb", "Grün", "Lila", "Orange", "Türkis", "Pink" }
local MEHR = { { "#ffc23a", "#ffd676", "#dc9f1c", "#ffe08a" }, { "#6ee26e", "#98ee98", "#48bc48", "#b4f4a0" }, { "#c77dff", "#d9a6ff", "#a354e0", "#e0b4ff" },
	{ "#ff8a1e", "#ffae62", "#d86c08", "#ffc48a" }, { "#2ee6c8", "#74f0dc", "#16b89e", "#a0f6e8" }, { "#ff6fb5", "#ff9dcd", "#dc4a92", "#ffbcdc" } }
for i, f in MEHR do
	if not D.TEAMFARBEN[i + 2] then D.TEAMFARBEN[i + 2] = f end
end

-- x, z = Kern; links schauen alle nach rechts (zur Mitte), rechts umgekehrt
local LINKS = { { -278, 0 }, { -98, -195 }, { -174, 187 }, { -274, -183 } }
export type Ort = { pos: Vector3, f: number, silo: Vector3, slots: { Vector3 }, sp: { Vector3 } }
A.ORTE = {} :: { Ort }
A.PLATZ_WEIT = 17 -- so weit stehen die vier Bauplätze vom Kern weg
A.SILO_WEIT = 16
local function dazu(x: number, z: number, vorn: number)
	local function p(a: number, b: number, h: number?): Vector3 return Vector3.new(x + a * vorn, h or 0, z + b) end
	local slots = {}
	for _, w in { -35, 35, -80, 80 } do table.insert(slots, p(math.cos(math.rad(w)) * A.PLATZ_WEIT, math.sin(math.rad(w)) * A.PLATZ_WEIT)) end
	table.insert(A.ORTE, { pos = p(0, 0), f = if vorn > 0 then 0 else math.pi, silo = p(-A.SILO_WEIT, 0, 1), slots = slots, sp = { p(12.5, 0), p(9, -8.5), p(9, 8.5), p(-6, -12.5), p(-6, 12.5) } })
end
for _, q in LINKS do
	dazu(q[1], q[2], 1)
	dazu(-q[1], q[2], -1)
end
A.BODEN = { hinten = 25.5, vorn = 19, quer = 21 } -- so weit reicht der Platz einer Stellung vom Kern aus (Bodenplatte)

-- ---------- Regeln ----------
A.KERN = 1500 -- Leben eines Kerns (im Team-Spiel 2.500): Allein muss man ihn auch schaffen können
A.WIEDER = 20 -- Sekunden, bis ein gefallener Kern neu steht
A.SCHUTZ = 8 -- so lange nimmt ein neuer Kern keinen Schaden
A.PUNKTE = { abschuss = 2 } -- dazu wie im Team-Spiel: je 100 Kernschaden 1, Kern zerstört 5, Bauwerk 2, Funkturm 2, Kiste 3
A.UEBER = 3 -- liegen die beiden Besten höchstens so weit auseinander, gibt es eine Überstunde
A.WEG = 552 -- so weit fliegt eine Rakete im Team-Spiel. Die Abwehr reicht hier im selben Verhältnis weit: Sie hat gleich viel Zeit zum Schießen

return A
