--!strict
-- Kleine Spielereien: baut sie auf jedem Rechner aus shared/Spielerei.luau auf die Bretter, die der Server hingehängt hat, und bewegt sie.
-- Auslöser: ein Schuss, der sie trifft (eigener: Waffe.nachSchuss, fremder: das Ereignis „spur“, das es ohnehin gibt – kein neuer Netzverkehr), oder NUTZEN.
-- Alles bewegt sich über Federn und weiche Kurven und kommt danach genau in der Ruhelage an. Gerechnet wird nur, solange sich etwas bewegt.
-- Alles bleibt flach an der Wand, niemand stößt daran, kein Strahl trifft es. Die Töne sind leise, reichen nicht weit und verdrängen nie einen Schuss.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local S = require(RS.Shared.Spielerei)
local Netz = require(RS.Shared.Netz)
local Leistung = require(script.Parent.Leistung)
local K = require(script.Parent.Effektkasten)
local M = {}

M.HOECHSTENS = 6 -- so viele Dinge bewegen sich zugleich
M.WEIT = 110 -- weiter weg bewegt sich nichts (man sähe es kaum)
M.LAUT, M.HOERWEITE = 0.2, 30 -- lauter und weiter klingt kein Ding
M.TOENE = 6 -- klingen schon so viele Effekte, bleibt es still (Einschläge und Geräte gehen vor)
M.WINK = 25 -- so oft wackelt ein Ding kurz, wenn man davor tritt (Sekunden)

local ich = Players.LocalPlayer
local sin, pi, min, max, abs, exp = math.sin, math.pi, math.min, math.max, math.abs, math.exp

type Feder = { p: number, v: number, ziel: number, w: number, z: number }
type Stueck = { p: BasePart, t: S.Teil, cf: CFrame, breit: number, farbe: Color3? }
type Gruppe = { n: string, an: string?, dreh: CFrame, zurueck: CFrame, fest: CFrame, l: { Stueck }, jetzt: CFrame, x: number, sicht: number, mass: number }
export type Ding = {
	nr: number, art: string, b: CFrame, form: S.Form, g: { [string]: Gruppe }, folge: { Gruppe }, licht: { Stueck }, f: { [string]: Feder }, namen: { string },
	an: boolean, t: number, schritt: number, bunt: { [string]: Color3 }, wink: number, stark: number, seite: number,
}
type Wirkung = {
	sek: number, -- so lange dauert die Vorstellung
	federn: { [string]: { number } }, -- Schwingung (je Sekunde im Bogenmaß), Dämpfung (1 = schwingt nicht nach)
	stoss: ((d: Ding, stark: number, seite: number) -> ())?, -- bei jedem Treffer
	plan: { { any } }, -- Zeitpunkt, was dann geschieht
	lage: (d: Ding, t: number) -> (), -- Lage aller Gruppen aus Federn und Zeit
}

local dinge: { Ding } = {}
local aktiv: { Ding } = {}
local ordner: Folder? = nil
local gebaut: { [Instance]: { Ding } } = {}
local lauf: RBXScriptConnection? = nil
M.dinge, M.aktiv = dinge, aktiv
M.nah = nil :: Ding?
function M.geraetDa(): boolean return false end -- Main: Steht gerade der Hinweis eines Lobby-Geräts da?
M.stand = { bilder = 0, meist = 0, teile = 0 }

-- ---------- Werkzeug ----------
local function weich(x: number): number -- 0 … 1, am Anfang und Ende ganz sanft
	local q = math.clamp(x, 0, 1)
	return q * q * q * (q * (q * 6 - 15) + 10)
end
local function begrenzt(p: number, g: number): number return g * math.tanh(p / g) end
local function p(d: Ding, n: string): number return d.f[n].p end
local function ziel(d: Ding, n: string, wert: number) d.f[n].ziel = wert end
local function stoss(d: Ding, n: string, v: number) d.f[n].v += v end
-- Eine Gruppe gegen ihre Ruhelage drehen und schieben (um ihren Drehpunkt)
local function lege(d: Ding, n: string, x: number, y: number, z: number, rz: number?, ry: number?)
	local g = d.g[n]
	if g then g.jetzt = CFrame.new(x, y, z) * CFrame.Angles(0, ry or 0, rz or 0) end
end
local function sicht(d: Ding, n: string, s: number)
	local g = d.g[n]
	if g then g.sicht = math.clamp(s, 0, 1) end
end
-- Ton am Ding: leise, kurze Reichweite; bei Dauerfeuer nicht öfter als alle 0,08 s
local function ton(d: Ding, name: string, tempo: number, laut: number)
	if K.klingt < M.TOENE and K.darf("spiel" .. d.nr .. name, 0.08) then K.ton(name, tempo, min(laut, 1) * M.LAUT, d.b.Position, M.HOERWEITE) end
end
local function ping(d: Ding, halb: number, laut: number?) ton(d, "fx_ping", 2 ^ (halb / 12), laut or 0.8) end
-- Eine kleine Melodie: Beginn, Abstand, Halbtöne (99 = Pause)
local function lied(plan: { { any } }, ab: number, takt: number, noten: { number }, laut: number?, mit: ((d: Ding, i: number) -> ())?)
	for i, n in noten do
		if n ~= 99 then
			table.insert(plan, { ab + (i - 1) * takt, function(d: Ding)
				ping(d, n, laut)
				if mit then mit(d, i) end
			end })
		end
	end
end
local function glut(d: Ding, n: string, an: number) if d.f[n] then d.f[n].ziel = an end end

-- ---------- Was die Dinge können ----------
local W: { [string]: Wirkung } = {}
M.WIRKUNG = W

W.boxsack = {
	sek = 1, federn = { kette = { 4.4, 0.07 }, sack = { 7.5, 0.09 } },
	stoss = function(d: Ding, stark: number, seite: number)
		stoss(d, "kette", seite * stark * 0.95)
		stoss(d, "sack", -seite * stark * 0.7)
		ton(d, "fx_aufErde", 0.62, 0.9)
		ton(d, "fx_blech", 1.7, 0.25)
	end,
	plan = {},
	lage = function(d: Ding)
		lege(d, "kette", 0, 0, 0, begrenzt(p(d, "kette"), 0.2))
		lege(d, "sack", 0, 0, 0, begrenzt(p(d, "sack"), 0.09))
	end,
}
W.glocke = {
	sek = 2.9, federn = { glocke = { 3.7, 0.06 }, kloeppel = { 5.2, 0.08 } },
	stoss = function(d: Ding, stark: number, seite: number)
		stoss(d, "glocke", seite * stark * 1)
		stoss(d, "kloeppel", -seite * stark * 1.2)
	end,
	plan = {},
	lage = function(d: Ding)
		lege(d, "glocke", 0, 0, 0, begrenzt(p(d, "glocke"), 0.28))
		lege(d, "kloeppel", 0, 0, 0, begrenzt(p(d, "kloeppel"), 0.2))
	end,
}
for i, l in { 1, 0.7, 0.45, 0.28 } do
	table.insert(W.glocke.plan, { (i - 1) * 0.85, function(d: Ding)
		ping(d, -9, l)
		ping(d, -2.05, l * 0.45)
		ton(d, "fx_aufMetall", 0.8, l * 0.4)
	end })
end
W.gong = {
	sek = 2.6, federn = { gong = { 9, 0.05 }, hammer = { 13, 0.55 }, glanz = { 5, 1 } },
	plan = {
		{ 0, function(d: Ding) ziel(d, "hammer", -0.16) end },
		{ 0.22, function(d: Ding) ziel(d, "hammer", 0.5) end },
		{ 0.38, function(d: Ding)
			stoss(d, "gong", 0.55)
			ziel(d, "hammer", 0)
			glut(d, "glanz", 0.9)
			ping(d, -17, 1)
			ping(d, -12.3, 0.6)
			ton(d, "fx_metallFern", 0.55, 0.7)
		end },
		{ 0.75, function(d: Ding) glut(d, "glanz", 0) end },
		{ 1.3, function(d: Ding) ping(d, -17, 0.35) end },
	},
	stoss = function(d: Ding, stark: number, seite: number) stoss(d, "gong", seite * stark * 0.3) end,
	lage = function(d: Ding)
		lege(d, "gong", 0, 0, 0, begrenzt(p(d, "gong"), 0.07))
		lege(d, "hammer", 0, 0, 0, p(d, "hammer"))
	end,
}
W.lampe = {
	sek = 2.8, federn = { arm = { 3.3, 0.07 }, schirm = { 6, 0.1 }, birne = { 9, 0.8 } },
	stoss = function(d: Ding, stark: number, seite: number)
		stoss(d, "arm", seite * stark * 0.75)
		stoss(d, "schirm", -seite * stark * 0.6)
		ton(d, "fx_aufMetall", 1.05, 0.4)
	end,
	plan = {
		{ 0, function(d: Ding) ziel(d, "birne", 1); ton(d, "fx_relais", 1.2, 0.6) end },
		{ 0.35, function(d: Ding) ziel(d, "birne", 0.25) end },
		{ 0.6, function(d: Ding) ziel(d, "birne", 1); ton(d, "fx_relais", 1.35, 0.4) end },
		{ 1, function(d: Ding) ton(d, "fx_servo", 1.7, 0.12) end },
		{ 2.4, function(d: Ding) ziel(d, "birne", 0); ton(d, "fx_relais", 0.95, 0.5) end },
	},
	lage = function(d: Ding)
		lege(d, "arm", 0, 0, 0, begrenzt(p(d, "arm"), 0.24))
		lege(d, "schirm", 0, 0, 0, begrenzt(p(d, "schirm"), 0.16))
	end,
}
W.kuckuck = {
	sek = 3.4, federn = { tuer = { 13, 0.6 }, vogel = { 12, 0.5 }, schnabel = { 22, 0.5 }, pendel = { 4.6, 0.05 } },
	stoss = function(d: Ding, stark: number, seite: number)
		stoss(d, "pendel", seite * stark * 1)
		ton(d, "fx_aufHolz", 1.3, 0.4)
	end,
	plan = {
		{ 0.05, function(d: Ding) ziel(d, "tuer", 1); ton(d, "fx_relais", 1.5, 0.5) end },
		{ 0.35, function(d: Ding) ziel(d, "vogel", 1) end },
		{ 2.55, function(d: Ding) ziel(d, "vogel", 0) end },
		{ 2.95, function(d: Ding) ziel(d, "tuer", 0); ton(d, "fx_aufHolz", 1.6, 0.4) end },
	},
	lage = function(d: Ding, t: number)
		local v = p(d, "vogel")
		lege(d, "tuer", 0, 0.7 * begrenzt(p(d, "tuer"), 1.6), 0)
		lege(d, "vogel", 0, 0, 0.225 * math.clamp(v, 0, 1), 0.12 * sin(t * 9) * math.clamp(v, 0, 1))
		lege(d, "schnabel", 0, 0, 0, p(d, "schnabel") * 0.5)
		lege(d, "pendel", 0, 0, 0, begrenzt(p(d, "pendel"), 0.22))
		local u = weich(t / 3.2)
		lege(d, "gross", 0, 0, 0, -2 * pi * u)
		lege(d, "klein", 0, 0, 0, -2 * pi * u)
	end,
}
for i = 0, 2 do
	table.insert(W.kuckuck.plan, { 0.6 + i * 0.62, function(d: Ding) ping(d, 7, 0.8); stoss(d, "schnabel", 14) end })
	table.insert(W.kuckuck.plan, { 0.84 + i * 0.62, function(d: Ding) ping(d, 3, 0.8); stoss(d, "schnabel", 10) end })
end
W.zwerg = {
	sek = 2.7, federn = { leib = { 7, 0.13 }, kopf = { 9, 0.14 }, hut = { 11, 0.3 }, arm = { 11, 0.45 } },
	stoss = function(d: Ding, stark: number, seite: number)
		stoss(d, "leib", seite * stark * 0.9)
		stoss(d, "kopf", -seite * stark * 1.4)
		stoss(d, "hut", stark * 2.6)
		ton(d, "fx_blech", 1.5, 0.4)
	end,
	plan = {
		{ 0.1, function(d: Ding) ziel(d, "arm", 0.75); ton(d, "fx_servo", 1.8, 0.25) end },
		{ 0.35, function(d: Ding) ping(d, 9, 0.5) end }, { 0.5, function(d: Ding) ping(d, 14, 0.5) end },
		{ 0.55, function(d: Ding) ziel(d, "arm", 0.2) end }, { 0.9, function(d: Ding) ziel(d, "arm", 0.75) end }, { 1.25, function(d: Ding) ziel(d, "arm", 0.2) end },
		{ 1.3, function(d: Ding) stoss(d, "hut", 2.2); ping(d, 12, 0.4) end },
		{ 1.6, function(d: Ding) ziel(d, "arm", 0.75) end }, { 2.1, function(d: Ding) ziel(d, "arm", 0) end },
	},
	lage = function(d: Ding)
		lege(d, "leib", 0, 0, 0, begrenzt(p(d, "leib"), 0.11))
		lege(d, "kopf", 0, 0, 0, begrenzt(p(d, "kopf"), 0.14))
		lege(d, "hut", 0, begrenzt(max(0, p(d, "hut")), 0.24), 0, begrenzt(p(d, "hut"), 0.2) * 0.6)
		lege(d, "arm", 0, 0, 0, p(d, "arm"))
	end,
}
W.hampel = {
	sek = 2.6, federn = { schnur = { 14, 0.55 }, arm = { 9, 0.28 }, bein = { 8, 0.3 }, kopf = { 7, 0.12 }, herz = { 10, 1 } },
	stoss = function(d: Ding, stark: number, seite: number) stoss(d, "kopf", seite * stark * 1.2) end,
	plan = {},
	lage = function(d: Ding)
		local a, b = p(d, "arm"), p(d, "bein")
		lege(d, "armL", 0, 0, 0, -a * 1.25)
		lege(d, "armR", 0, 0, 0, a * 1.25)
		lege(d, "beinL", 0, 0, 0, -b * 0.55)
		lege(d, "beinR", 0, 0, 0, b * 0.55)
		lege(d, "schnur", 0, -0.28 * p(d, "schnur"), 0)
		lege(d, "kopf", 0, 0, 0, begrenzt(p(d, "kopf"), 0.22))
	end,
}
for i = 0, 3 do
	table.insert(W.hampel.plan, { i * 0.6, function(d: Ding)
		ziel(d, "schnur", 1)
		ziel(d, "arm", 1)
		ziel(d, "bein", 1)
		glut(d, "herz", 1)
		stoss(d, "kopf", if i % 2 == 0 then 0.9 else -0.9)
		ton(d, "fx_aufHolz", 1.5 + i * 0.08, 0.6)
		ping(d, ({ 0, 4, 7, 12 })[i + 1], 0.5)
	end })
	table.insert(W.hampel.plan, { i * 0.6 + 0.3, function(d: Ding)
		ziel(d, "schnur", 0)
		ziel(d, "arm", 0)
		ziel(d, "bein", 0)
		glut(d, "herz", 0)
		ton(d, "fx_aufHolz", 1.15, 0.4)
	end })
end
W.ente = {
	sek = 4, federn = { ente1 = { 9, 0.5 }, ente2 = { 9, 0.5 }, ente3 = { 9, 0.5 }, welle = { 5, 0.5 } },
	plan = {},
	lage = function(d: Ding, t: number)
		local zug = sin(2 * pi * weich(t / 3.8)) * 0.3 -- die ganze Reihe fährt einmal hin und her
		for i = 1, 3 do
			local q = p(d, "ente" .. i)
			lege(d, "ente" .. i, zug, -0.76 * math.clamp(q, -0.15, 1.06), 0, 0.2 * begrenzt(q, 1.2) + 0.06 * sin(t * 7 + i) * sin(pi * math.clamp(t / 3.8, 0, 1)))
		end
		lege(d, "welle", -zug * 0.35, 0.05 * sin(2 * pi * 2 * weich(t / 3.8)), 0)
	end,
}
for i = 1, 3 do
	table.insert(W.ente.plan, { (i - 1) * 0.35, function(d: Ding)
		ziel(d, "ente" .. i, 1)
		ton(d, "fx_blech", 1.55 + i * 0.15, 0.7)
		ping(d, 12 + i * 2, 0.35)
	end })
	table.insert(W.ente.plan, { 2 + (i - 1) * 0.4, function(d: Ding)
		ziel(d, "ente" .. i, 0)
		ton(d, "fx_relais", 1.1 + i * 0.12, 0.5)
	end })
end
W.automat = {
	sek = 4.4, federn = { knopf = { 24, 0.5 }, schild = { 9, 0.7 }, fall = { 9, 0.75 }, raus = { 11, 0.6 }, roll = { 6, 0.7 } },
	stoss = function(d: Ding) stoss(d, "knopf", 5); ton(d, "fx_relais", 1.25, 0.6) end,
	plan = {
		{ 0, function(d: Ding) ziel(d, "schild", 1) end }, { 0.25, function(d: Ding) ziel(d, "schild", 0.2) end }, { 0.45, function(d: Ding) ziel(d, "schild", 1) end },
		{ 0.3, function(d: Ding) ton(d, "fx_servo", 1.2, 0.3) end },
		{ 0.75, function(d: Ding) ton(d, "fx_aufMetall", 0.9, 0.7) end },
		{ 0.95, function(d: Ding) ton(d, "fx_aufMetall", 1.1, 0.8); ziel(d, "raus", 1); stoss(d, "roll", 2.5) end },
		{ 1.2, function(d: Ding) ping(d, 12, 0.5) end }, { 1.32, function(d: Ding) ping(d, 16, 0.5) end },
		{ 3.4, function(d: Ding) ziel(d, "raus", 0) end }, { 3.7, function(d: Ding) ziel(d, "schild", 0) end },
	},
	lage = function(d: Ding)
		local r = math.clamp(p(d, "raus"), 0, 1)
		lege(d, "knopf", 0, 0, -0.06 * math.clamp(p(d, "knopf") * 4, 0, 1))
		lege(d, "dose", 0.7 * p(d, "roll") * r, 0.02 * sin(r * pi), 0.235 * r, -0.06 * sin(r * pi))
	end,
}
W.jukebox = {
	sek = 5.2, federn = { arm = { 7, 0.6 }, licht1 = { 9, 0.7 }, licht2 = { 9, 0.7 }, taste0 = { 12, 0.8 }, taste1 = { 12, 0.8 }, taste2 = { 12, 0.8 }, taste3 = { 12, 0.8 } },
	stoss = function(d: Ding) ton(d, "fx_relais", 1, 0.6) end,
	plan = { { 0, function(d: Ding) ziel(d, "arm", 1) end }, { 4.6, function(d: Ding) ziel(d, "arm", 0); glut(d, "licht1", 0); glut(d, "licht2", 0) end } },
	lage = function(d: Ding, t: number)
		lege(d, "platte", 0, 0, 0, -2 * pi * 5 * weich(t / 5.1))
		lege(d, "arm", 0, 0, 0, 0.32 * p(d, "arm"))
	end,
}
lied(W.jukebox.plan, 0.6, 0.19, { 0, 99, 4, 7, 9, 99, 7, 4, 5, 99, 9, 12, 7, 99, 99, 4, 2, 4, 5, 7, 12 }, 0.7, function(d: Ding, i: number)
	glut(d, "licht1", i % 2)
	glut(d, "licht2", 1 - i % 2)
	for k = 0, 3 do glut(d, "taste" .. k, if i % 4 == k then 1 else 0) end
end)
for i = 0, 5 do table.insert(W.jukebox.plan, { 0.6 + i * 0.76, function(d: Ding) ton(d, "fx_aufErde", 0.8, 0.45) end }) end
table.insert(W.jukebox.plan, { 4.65, function(d: Ding) for k = 0, 3 do glut(d, "taste" .. k, 0) end end })
W.ventilator = {
	sek = 5, federn = { rad = { 5, 0.8 } },
	stoss = function(d: Ding, stark: number) stoss(d, "rad", stark * 1.5); ton(d, "fx_aufMetall", 1.2, 0.35) end,
	plan = { { 0, function(d: Ding) ton(d, "fx_servo", 0.85, 0.35) end }, { 0.7, function(d: Ding) ton(d, "fx_rausch", 0.85, 0.35) end }, { 2.4, function(d: Ding) ton(d, "fx_rausch", 0.72, 0.25) end } },
	lage = function(d: Ding, t: number)
		-- eine Glockenkurve: fährt hoch, läuft aus; 7 ganze Umdrehungen, am Ende steht es genau wie vorher
		lege(d, "rad", 0, 0, 0, -2 * pi * 7 * weich(t / 4.9) - p(d, "rad"))
		local wind = sin(pi * math.clamp(t / 4.9, 0, 1)) ^ 2
		for i = 1, 3 do lege(d, "band" .. i, 0, 0, 0, wind * (0.35 * (i - 2) + 0.2 * sin(t * 13 + i * 1.7))) end
	end,
}
W.fernseher = {
	sek = 4.2, federn = { dreher = { 16, 0.6 }, antL = { 9, 0.12 }, antR = { 8, 0.12 }, bild1 = { 14, 0.9 }, bild2 = { 14, 0.9 }, bild3 = { 14, 0.9 }, bild4 = { 14, 0.9 }, bild5 = { 14, 0.9 } },
	stoss = function(d: Ding, stark: number, seite: number)
		stoss(d, "antL", seite * stark * 1.4)
		stoss(d, "antR", seite * stark * 1.6)
	end,
	plan = {},
	lage = function(d: Ding)
		lege(d, "dreher", 0, 0, 0, -p(d, "dreher") * pi / 2)
		lege(d, "antL", 0, 0, 0, begrenzt(p(d, "antL"), 0.2))
		lege(d, "antR", 0, 0, 0, begrenzt(p(d, "antR"), 0.2))
	end,
}
do
	local rgb = Color3.fromRGB
	local sender: { { Color3 } } = { -- Farbbalken, Sonnenuntergang, Meer
		{ rgb(230, 226, 214), rgb(228, 196, 70), rgb(80, 190, 200), rgb(86, 170, 84), rgb(200, 72, 66) },
		{ rgb(120, 60, 110), rgb(206, 92, 80), rgb(250, 190, 90), rgb(206, 92, 80), rgb(120, 60, 110) },
		{ rgb(44, 110, 170), rgb(70, 160, 200), rgb(150, 220, 226), rgb(70, 160, 200), rgb(44, 110, 170) },
	}
	for i, farben in sender do
		local ab = (i - 1) * 1.2
		table.insert(W.fernseher.plan, { ab, function(d: Ding)
			ziel(d, "dreher", i)
			for k = 1, 5 do ziel(d, "bild" .. k, 0) end
			ton(d, "fx_relais", 1.05 + i * 0.08, 0.7)
		end })
		table.insert(W.fernseher.plan, { ab + 0.3, function(d: Ding)
			for k, c in farben do
				d.bunt["bild" .. k] = c
				ziel(d, "bild" .. k, 1)
			end
			ton(d, "fx_knistern", 1.5, 0.3)
			ping(d, ({ -5, 2, 7 })[i], 0.35)
		end })
	end
	table.insert(W.fernseher.plan, { 3.7, function(d: Ding)
		ziel(d, "dreher", 4)
		for k = 1, 5 do ziel(d, "bild" .. k, 0) end
		ton(d, "fx_relais", 0.9, 0.7)
	end })
end
W.wetterhahn = {
	sek = 3, federn = { hahn = { 2.6, 0.1 }, kopf = { 12, 0.2 } },
	stoss = function(d: Ding, stark: number, seite: number)
		stoss(d, "hahn", seite * stark * 1.1)
		ton(d, "fx_servo", 1.5, 0.2)
		ton(d, "fx_aufMetall", 1.3, 0.35)
	end,
	plan = {
		{ 0.5, function(d: Ding) ping(d, 5, 0.6); stoss(d, "kopf", 2.2) end }, { 0.66, function(d: Ding) ping(d, 9, 0.6) end }, { 0.82, function(d: Ding) ping(d, 14, 0.7); stoss(d, "kopf", 2.6) end },
		{ 1.2, function(d: Ding) ping(d, 12, 0.5) end }, { 1.36, function(d: Ding) ping(d, 7, 0.4) end },
	},
	lage = function(d: Ding, t: number)
		lege(d, "hahn", 0, 0, 0, begrenzt(p(d, "hahn"), 0.3))
		lege(d, "kopf", 0, 0, 0, begrenzt(p(d, "kopf"), 0.16))
		lege(d, "nadel", 0, 0, 0, 2 * pi * 2 * weich(t / 2.9))
	end,
}
W.hydrant = {
	sek = 3.2, federn = { nadel = { 9, 0.25 } },
	stoss = function(d: Ding) stoss(d, "nadel", 6); ton(d, "fx_aufMetall", 0.95, 0.4) end,
	plan = {
		{ 0.05, function(d: Ding) ton(d, "fx_servo", 1.3, 0.2); ziel(d, "nadel", 1) end },
		{ 0.35, function(d: Ding) ton(d, "fx_dampf", 1.25, 0.45) end }, { 1.3, function(d: Ding) ton(d, "fx_rausch", 1.35, 0.2) end },
		{ 2.5, function(d: Ding) ziel(d, "nadel", 0) end }, { 2.7, function(d: Ding) ton(d, "ab_blasen", 1.1, 0.4) end },
	},
	lage = function(d: Ding, t: number)
		lege(d, "rad", 0, 0, 0, 2 * pi * (weich(t / 0.7) - weich((t - 2.3) / 0.8)))
		lege(d, "nadel", 0, 0, 0, -1.1 * begrenzt(p(d, "nadel"), 1.6))
		local druck = math.clamp((t - 0.35) * 4, 0, 1) * math.clamp((2.9 - t) * 3, 0, 1)
		for i = 1, 6 do -- sechs dünne Tropfen im Bogen; am Anfang und Ende ihrer Bahn unsichtbar
			local u = (t * 1.5 + i / 6) % 1
			lege(d, "tropf" .. i, 0.12 + 0.98 * u, 0.5 * u - 2 * u * u, 0)
			sicht(d, "tropf" .. i, druck * math.clamp(sin(pi * u) * 1.6 - 0.2, 0, 1) * 0.6)
		end
	end,
}
W.rohr = {
	sek = 3.2, federn = { deckel1 = { 9, 0.3 }, deckel2 = { 9, 0.3 }, deckel3 = { 9, 0.3 } },
	plan = {},
	lage = function(d: Ding, t: number)
		for i = 1, 3 do lege(d, "deckel" .. i, 0, 0, 0, 1.15 * math.clamp(p(d, "deckel" .. i), -0.02, 1.15)) end
		for i = 1, 9 do
			local r = (i - 1) % 3 + 1
			local u = math.clamp((t - 0.12 - (r - 1) * 0.4) / 1.9, 0, 1)
			local n = (i - 1) // 3 - 1
			-- hinauf und langsam wieder herunter, dabei taumelt der Schnipsel
			lege(d, "schnipsel" .. i, (n * 0.42 + (r - 2) * 0.12) * sin(u * pi / 2), (7.6 - abs(n) * 0.9) * u * (1 - u) * (1.25 - 0.4 * u), 0.05 * sin(u * 20 + i), u * (9 + i) * (if i % 2 == 0 then 1 else -1))
			sicht(d, "schnipsel" .. i, min(1, u * 14) * min(1, (1 - u) * 5))
		end
	end,
}
for i = 1, 3 do
	table.insert(W.rohr.plan, { (i - 1) * 0.4, function(d: Ding)
		ziel(d, "deckel" .. i, 1)
		ton(d, "ab_konfetti", 1 + i * 0.12, 0.7)
		ping(d, ({ 7, 12, 16 })[i], 0.5)
	end })
	table.insert(W.rohr.plan, { 2.1 + i * 0.15, function(d: Ding)
		ziel(d, "deckel" .. i, 0)
		ton(d, "fx_aufMetall", 1.2 + i * 0.1, 0.35)
	end })
end
W.spieluhr = {
	sek = 5, federn = { zunge1 = { 26, 0.12 }, zunge2 = { 26, 0.12 }, zunge3 = { 26, 0.12 }, zunge4 = { 26, 0.12 }, zunge5 = { 26, 0.12 }, armL = { 6, 0.6 }, armR = { 6, 0.6 } },
	stoss = function(d: Ding) ton(d, "fx_relais", 1.6, 0.35) end,
	plan = { { 0.2, function(d: Ding) ziel(d, "armL", 1) end }, { 1.4, function(d: Ding) ziel(d, "armR", 1); ziel(d, "armL", 0) end }, { 2.6, function(d: Ding) ziel(d, "armL", 1) end }, { 4, function(d: Ding) ziel(d, "armL", 0); ziel(d, "armR", 0) end } },
	lage = function(d: Ding, t: number)
		local h = sin(pi * math.clamp(t / 4.9, 0, 1)) ^ 0.5
		lege(d, "kurbel", 0, 0, 0, -2 * pi * 4 * weich(t / 4.9))
		lege(d, "figur", 0, 0.05 * h * abs(sin(t * 4)), 0, 0.07 * h * sin(t * 4), 0.45 * h * sin(t * 2.6))
		lege(d, "armL", 0, 0, 0, -0.5 * p(d, "armL"))
		lege(d, "armR", 0, 0, 0, 0.5 * p(d, "armR"))
		for i = 1, 5 do lege(d, "zunge" .. i, 0, 0.05 * begrenzt(p(d, "zunge" .. i), 1), 0) end
	end,
}
lied(W.spieluhr.plan, 0.25, 0.27, { 12, 16, 19, 16, 14, 17, 21, 99, 19, 16, 12, 14, 16, 99, 12 }, 0.5, function(d: Ding, i: number) stoss(d, "zunge" .. (i * 2 % 5 + 1), 12) end)

-- ---------- Die seltenen ----------
W.maus = {
	sek = 6, federn = { kaese = { 12, 0.3 }, schwanz = { 9, 0.2 } },
	plan = {
		{ 0.05, function(d: Ding) ping(d, 21, 0.4) end }, { 0.2, function(d: Ding) ping(d, 24, 0.4) end },
		{ 1.9, function(d: Ding) stoss(d, "kaese", 2.4); ton(d, "fx_blatt", 1.7, 0.6) end }, { 2.3, function(d: Ding) stoss(d, "kaese", -2); ton(d, "fx_blatt", 1.9, 0.6) end },
		{ 2.7, function(d: Ding) stoss(d, "kaese", 2.2); ton(d, "fx_blatt", 1.8, 0.6); ping(d, 24, 0.4) end },
		{ 3.3, function(d: Ding) ping(d, 19, 0.4) end }, { 3.42, function(d: Ding) ping(d, 24, 0.5) end }, { 3.54, function(d: Ding) ping(d, 28, 0.5) end },
	},
	lage = function(d: Ding, t: number)
		-- aus dem linken Loch, zum Käse, knabbern, ins rechte Loch
		local raus = weich((t - 0.3) / 0.5) * (1 - weich((t - 4.7) / 0.5))
		local x = 1.32 * weich((t - 0.8) / 1) + 2.28 * weich((t - 3.4) / 1.2)
		local tempo = weich((t - 0.8) / 0.2) * (1 - weich((t - 1.6) / 0.2)) + weich((t - 3.4) / 0.2) * (1 - weich((t - 4.4) / 0.2))
		local y = 0.05 * abs(sin(t * 17)) * tempo + 0.04 * abs(sin(t * 11)) * weich((t - 1.8) / 0.1) * (1 - weich((t - 3) / 0.2))
		if t >= 5.3 then x = 0 end -- unsichtbar in der Wand zurück ins erste Loch
		lege(d, "maus", x, y, 0.62 * raus, 0.05 * sin(t * 17) * tempo)
		lege(d, "schwanz", 0, 0, 0, 0.3 * sin(t * 8) * raus)
		sicht(d, "maus", raus * 3 - 0.6)
		sicht(d, "schwanz", raus * 3 - 0.6)
		lege(d, "kaese", 0.06 * begrenzt(p(d, "kaese"), 1), 0, 0, 0.12 * begrenzt(p(d, "kaese"), 1))
	end,
}
W.tresor = {
	sek = 7, federn = { tor = { 3.4, 0.9 }, schein = { 5, 0.9 }, armL = { 9, 0.4 }, armR = { 9, 0.4 } },
	plan = {
		{ 0, function(d: Ding) ton(d, "fx_relais", 0.8, 0.7) end }, { 0.18, function(d: Ding) ton(d, "fx_relais", 0.95, 0.7) end },
		{ 0.3, function(d: Ding) ziel(d, "tor", 1); ton(d, "fx_servo", 0.7, 0.45) end }, { 0.7, function(d: Ding) ziel(d, "schein", 1) end },
		{ 5.2, function(d: Ding) ziel(d, "tor", 0); ziel(d, "schein", 0); ton(d, "fx_servo", 0.65, 0.4) end }, { 6.6, function(d: Ding) ton(d, "fx_metallFern", 1.1, 0.5) end },
	},
	lage = function(d: Ding, t: number)
		-- Die runde Tür rollt zur Seite (Weg = Drehung mal Halbmesser), dahinter tanzt ein kleiner goldener Roboter
		local weg = 1.95 * math.clamp(p(d, "tor"), 0, 1.02)
		lege(d, "tor", weg, 0, 0, -weg / 0.98)
		local h = math.clamp((t - 1.2) * 2, 0, 1) * math.clamp((5.2 - t) * 2, 0, 1)
		h = weich(h)
		lege(d, "figur", 0.14 * h * sin(t * 5.5), 0.09 * h * abs(sin(t * 5.5)), 0, 0.12 * h * sin(t * 5.5))
		lege(d, "armL", 0, 0, 0, -1.6 * p(d, "armL"))
		lege(d, "armR", 0, 0, 0, 1.6 * p(d, "armR"))
	end,
}
lied(W.tresor.plan, 1.2, 0.2, { 0, 0, 7, 7, 9, 9, 7, 99, 12, 11, 9, 7, 5, 4, 2, 99, 0, 7, 12 }, 0.6, function(d: Ding, i: number)
	ziel(d, "armL", if i % 4 < 2 then 1 else 0)
	ziel(d, "armR", if i % 4 < 2 then 0 else 1)
	if i % 2 == 1 then ton(d, "fx_aufMetall", 1.3, 0.2) end
end)
table.insert(W.tresor.plan, { 5.1, function(d: Ding) ziel(d, "armL", 0); ziel(d, "armR", 0) end })
W.rakete = {
	sek = 7.4, federn = { rakete = { 16, 0.2 } },
	stoss = function(d: Ding, stark: number, seite: number) stoss(d, "rakete", seite * stark * 0.6) end,
	plan = {
		{ 0, function(d: Ding) ping(d, 0, 0.6) end }, { 0.4, function(d: Ding) ping(d, 0, 0.6) end }, { 0.8, function(d: Ding) ping(d, 0, 0.6) end },
		{ 1.15, function(d: Ding) ping(d, 12, 0.8); ton(d, "fx_dampf", 0.8, 0.8) end }, { 1.5, function(d: Ding) ton(d, "fx_rausch", 1.1, 0.35) end },
		{ 3.1, function(d: Ding) ton(d, "ab_konfetti", 0.9, 0.7) end }, { 3.3, function(d: Ding) ping(d, 16, 0.5) end }, { 3.5, function(d: Ding) ping(d, 19, 0.5) end },
		{ 6.9, function(d: Ding) ton(d, "fx_aufMetall", 0.95, 0.5) end },
	},
	lage = function(d: Ding, t: number)
		local hoch = 2.9 * weich((t - 1.1) / 1.9) * (1 - weich((t - 3.3) / 3.7))
		local schweben = weich((t - 3.1) / 0.5) * (1 - weich((t - 6.4) / 0.6))
		local zittern = weich((t - 0.8) / 0.3) * (1 - weich((t - 1.5) / 0.8))
		lege(d, "rakete", 0.02 * zittern * sin(t * 47), hoch, 0, begrenzt(p(d, "rakete"), 0.05) + 0.07 * schweben * sin(t * 2.4))
		local feuer = weich((t - 0.95) / 0.3) * (1 - weich((t - 2.2) / 0.6))
		sicht(d, "flamme", feuer * (0.85 + 0.15 * sin(t * 31)))
		lege(d, "flamme", 0, 0.05 * sin(t * 37) * feuer, 0)
		sicht(d, "schirm", schweben)
		lege(d, "schirm", 0, -0.45 * (1 - schweben), 0, -0.05 * schweben * sin(t * 2.4 + 0.6))
	end,
}
W.kapelle = {
	sek = 8, federn = { vorhang = { 4.5, 0.85 }, schlag1 = { 20, 0.35 }, schlag2 = { 10, 0.4 }, schlag3 = { 14, 0.5 }, mann1 = { 9, 0.3 }, mann2 = { 9, 0.3 }, mann3 = { 9, 0.3 } },
	plan = {
		{ 0, function(d: Ding) ziel(d, "vorhang", 1); ton(d, "fx_blatt", 0.8, 0.6) end },
		{ 6.7, function(d: Ding) ziel(d, "vorhang", 0); ton(d, "fx_blatt", 0.75, 0.6) end },
	},
	lage = function(d: Ding)
		for i = 1, 2 do
			local g = d.g["vorhang" .. i]
			if g then g.mass = 1 - 0.85 * math.clamp(p(d, "vorhang"), 0, 1.02) end
		end
		for i = 1, 3 do
			lege(d, "mann" .. i, 0, 0.07 * max(0, begrenzt(p(d, "mann" .. i), 1)), 0, 0.07 * begrenzt(p(d, "mann" .. i), 1))
			lege(d, "schlag" .. i, 0, 0, 0, 0.35 * begrenzt(p(d, "schlag" .. i), 1))
		end
	end,
}
lied(W.kapelle.plan, 1.1, 0.22, { 0, 4, 7, 4, 9, 7, 99, 4, 5, 9, 12, 9, 7, 4, 2, 99, 0, 4, 7, 12, 11, 9, 7, 5, 12 }, 0.6, function(d: Ding, i: number)
	stoss(d, "schlag" .. (i % 3 + 1), 7)
	stoss(d, "mann" .. (i % 3 + 1), if i % 2 == 0 then 5 else -5)
	if i % 4 == 1 then ton(d, "fx_aufErde", 0.75, 0.5) elseif i % 4 == 3 then ton(d, "fx_blech", 1.9, 0.2) end
end)
for _, w in W do table.sort(w.plan, function(a: { any }, b: { any }): boolean return a[1] < b[1] end) end

-- ---------- Bauen ----------
local FORM: { [string]: Enum.PartType } = { S = Enum.PartType.Cylinder, H = Enum.PartType.Cylinder, Q = Enum.PartType.Cylinder, K = Enum.PartType.Ball, W = Enum.PartType.Wedge }
local function stueck(t: S.Teil, wo: Instance): Stueck
	local q = Instance.new("Part")
	q.Name = "Spiel"
	q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch = true, false, false, false
	q.CastShadow = false
	q.TopSurface, q.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	local cf = CFrame.new(t.x, t.y, t.z) * CFrame.Angles(0, 0, math.rad(t.r or 0))
	if FORM[t.f] then q.Shape = FORM[t.f] end
	if t.f == "S" then -- Walzen liegen bei Roblox längs zur x-Achse
		q.Size = Vector3.new(t.t, t.h, t.b)
		cf *= CFrame.Angles(0, pi / 2, 0)
	elseif t.f == "H" then
		q.Size = Vector3.new(t.h, t.b, t.t)
		cf *= CFrame.Angles(0, 0, pi / 2)
	else
		q.Size = Vector3.new(t.b, t.h, t.t)
	end
	q.Color, q.Material = t.c, t.m
	if t.weg then q.Transparency = 1 end
	q.Parent = wo
	return { p = q, t = t, cf = cf, breit = t.b, farbe = nil }
end

-- Lage aller Teile aus den Gruppen
local orte: { CFrame }, bewegt: { BasePart } = {}, {}
local function setzen(d: Ding, alles: boolean?)
	for _, g in d.folge do
		local vor = if g.an then d.g[g.an] else nil
		local eigen = g.dreh * g.jetzt * g.zurueck
		g.fest = if vor then vor.fest * eigen else eigen
		local welt = d.b * g.fest
		for _, s in g.l do
			local t = s.t
			local cf = s.cf
			if g.mass ~= 1 or s.breit ~= t.b then -- zusammengeschoben wie ein Vorhang: schmaler, zum Drehpunkt hin
				local b = t.b * g.mass
				if s.breit ~= b then
					s.breit = b
					s.p.Size = Vector3.new(b, t.h, t.t)
				end
				cf = CFrame.new(g.x + (t.x - g.x) * g.mass, t.y, t.z)
			end
			table.insert(bewegt, s.p)
			table.insert(orte, welt * cf)
			if t.weg then
				local tr = 1 - g.sicht * (if t.m == Enum.Material.Glass then 0.7 else 1)
				if s.p.Transparency ~= tr then s.p.Transparency = tr end
			end
		end
	end
	for _, s in d.licht do
		local n = s.t.l :: string
		local f = d.f[n]
		local c = s.t.c:Lerp(d.bunt[n] or s.t.hell or s.t.c, math.clamp(if f then f.p else 0, 0, 1))
		if c ~= s.farbe then
			s.farbe = c
			s.p.Color = c
		end
	end
	if alles then
		for i, q in bewegt do q.CFrame = orte[i] end
		table.clear(bewegt)
		table.clear(orte)
	end
end

local function bauen(nr: number, art: string, b: CFrame, farbe: number, wo: Instance, brett: boolean): Ding?
	local A, w = S.ARTEN[art], W[art]
	if not A or not w then return nil end
	local form = S.form(art, farbe)
	local d: Ding = { nr = nr, art = art, b = b, form = form, g = {}, folge = {}, licht = {}, f = {}, namen = {}, an = false, t = 0, schritt = 1, bunt = {}, wink = -100, stark = 0, seite = 1 }
	for _, e in form.gruppen do
		local dreh = CFrame.new(e.x, e.y, e.z)
		local g: Gruppe = { n = e.n, an = e.an, dreh = dreh, zurueck = dreh:Inverse(), fest = CFrame.new(), l = {}, jetzt = CFrame.new(), x = e.x, sicht = 0, mass = 1 }
		d.g[e.n] = g
		table.insert(d.folge, g)
	end
	for n, e in w.federn do
		d.f[n] = { p = 0, v = 0, ziel = 0, w = e[1], z = e[2] }
		table.insert(d.namen, n)
	end
	table.sort(d.namen)
	local modell = Instance.new("Model")
	modell.Name = art
	if brett then
		local c, m = S.brett(art, farbe)
		stueck({ g = "", f = "B", x = 0, y = 0, z = S.BRETT / 2, b = A.b, h = A.h, t = S.BRETT, c = c, m = m }, modell).p.CFrame = b * CFrame.new(0, 0, S.BRETT / 2)
		M.stand.teile += 1
	end
	for _, t in form.teile do
		if t.fein and Leistung.stufe <= 1 then continue end
		local s = stueck(t, modell)
		if t.g == "" then s.p.CFrame = b * s.cf else table.insert(d.g[t.g].l, s) end
		if t.l then table.insert(d.licht, s) end
		M.stand.teile += 1
	end
	w.lage(d, 0)
	setzen(d, true)
	modell.Parent = wo
	return d
end

-- ---------- Bewegen ----------
local function ruhe(d: Ding)
	for _, n in d.namen do
		local f = d.f[n]
		f.p, f.v, f.ziel = 0, 0, 0
	end
	d.an, d.t = false, 0
	table.clear(d.bunt)
	for _, g in d.folge do g.sicht = 0 end
	W[d.art].lage(d, 0)
	setzen(d)
end
local STILL, SCHRITT = 0.0015, 1 / 90
-- Ein Schritt aller Federn (genau gerechnet genug: höchstens 1/90 Sekunde am Stück). true = alle sind in Ruhe
local function federn(d: Ding, dt: number): boolean
	local n = math.ceil(dt / SCHRITT)
	local h = dt / n
	local still = true
	for _, name in d.namen do
		local f = d.f[name]
		for _ = 1, n do
			f.v += (-(f.p - f.ziel) * f.w * f.w - 2 * f.z * f.w * f.v) * h
			f.p += f.v * h
		end
		if abs(f.v) > STILL * f.w * 2 or abs(f.p - f.ziel) > STILL * 2 then still = false end
	end
	return still
end
local function bild(dt0: number)
	local dt = min(dt0, 0.1)
	M.stand.bilder += 1
	for i = #aktiv, 1, -1 do
		local d = aktiv[i]
		local w = W[d.art]
		d.t += dt
		while d.schritt <= #w.plan and d.t >= w.plan[d.schritt][1] do
			local e = w.plan[d.schritt]
			d.schritt += 1
			e[2](d)
		end
		-- Die Vorstellung ist vorbei, es schwingt nur noch aus: etwas stärker dämpfen, damit es zur Ruhe kommt
		if d.t > w.sek then
			for _, n in d.namen do
				local f = d.f[n]
				f.v *= exp(-dt * 1.2)
			end
		end
		local still = federn(d, dt)
		if d.t > w.sek and still then
			table.remove(aktiv, i)
			ruhe(d)
		else
			w.lage(d, d.t)
			setzen(d)
		end
	end
	if #bewegt > 0 then workspace:BulkMoveTo(bewegt, orte, Enum.BulkMoveMode.FireCFrameChanged) end
	table.clear(bewegt)
	table.clear(orte)
	if #aktiv == 0 and lauf then
		lauf:Disconnect()
		lauf = nil
	end
end
function M.laeuft(): boolean return lauf ~= nil end

local function wecken(d: Ding): boolean
	if d.an then return true end
	local cam = workspace.CurrentCamera
	if #aktiv >= M.HOECHSTENS or (cam and (cam.CFrame.Position - d.b.Position).Magnitude > M.WEIT) then return false end
	d.an, d.t, d.schritt = true, 0, 1
	table.insert(aktiv, d)
	M.stand.meist = max(M.stand.meist, #aktiv)
	if not lauf then lauf = RunService.Heartbeat:Connect(bild) end
	return true
end
-- Etwas in Gang setzen. seite: −1 von rechts, 1 von links
function M.ausloesen(d: Ding, stark: number?, seite: number?): boolean
	local neu = not d.an
	if not wecken(d) then return false end
	local w = W[d.art]
	if not neu and d.t > w.sek then d.t, d.schritt = 0, 1 end -- schwingt nur noch aus: von vorn
	if w.stoss and (neu or K.darf("spielstoss" .. d.nr, 0.16)) then w.stoss(d, stark or 1, seite or 1) end
	return true
end

-- ---------- Schüsse ----------
-- Ein Schuss von „von“ endet bei „nach“. Die Dinge halten ihn nicht auf: Er endet an der Wand dahinter. Lag kurz davor ein Ding, ist es getroffen
function M.schuss(von: any, nach: any)
	if typeof(von) ~= "Vector3" or typeof(nach) ~= "Vector3" then return end
	for _, d in dinge do
		if (d.b.Position - nach).Magnitude > 7 then continue end
		local A = S.ARTEN[d.art]
		local e = d.b:PointToObjectSpace(nach)
		if e.Z > 0.9 or e.Z < -0.5 then continue end
		local a = d.b:PointToObjectSpace(von)
		local r = e - a
		if r.Z > -0.01 then continue end -- von hinten oder an der Wand entlang
		local wo = a + r * math.clamp((a.Z - 0.3) / -r.Z, 0, 1) -- dort ging er durch das Ding
		if abs(wo.X) > A.b / 2 + 0.1 or abs(wo.Y) > A.h / 2 + 0.1 or (wo - e).Magnitude > 3 then continue end
		M.ausloesen(d, 1, if abs(r.X) > 0.15 * abs(r.Z) then math.sign(r.X) elseif wo.X > 0 then -1 else 1)
		return
	end
end
function M.spur(e: any)
	if type(e) ~= "table" or type(e.nach) ~= "table" or #dinge == 0 then return end
	for i = 1, min(#e.nach, 12) do M.schuss(e.von, e.nach[i]) end
end

-- ---------- Benutzen ----------
local function von(nr: any): Ding?
	for _, d in dinge do if d.nr == nr then return d end end
	return nil
end
-- Der Server meldet: Jemand hat Ding e.nr benutzt (das eigene läuft schon)
function M.gemeldet(e: any)
	if type(e) ~= "table" or e.u == ich.UserId then return end
	local d = von(e.nr)
	if d then M.ausloesen(d, 1, 1) end
end
local function wurzel(): BasePart?
	local f = ich.Character
	local hum = f and f:FindFirstChildOfClass("Humanoid")
	return if f and hum and hum.Health > 0 then f.PrimaryPart else nil
end
M.wurzel = wurzel
local function naechstes(): Ding?
	local w = wurzel()
	if not w then return nil end
	local best, weit = nil, S.NAH
	for _, d in dinge do
		local q = d.b:PointToObjectSpace(w.Position)
		if q.Z > 0 and abs(q.Y) < 6 then
			local n = Vector3.new(max(0, abs(q.X) - S.ARTEN[d.art].b / 2), 0, q.Z).Magnitude
			if n < weit then best, weit = d, n end
		end
	end
	return best
end
local druckAb = 0
-- Taste oder Knopf NUTZEN, wenn es sonst nichts zu benutzen gibt. true = es stand etwas da
function M.druck(dies: Ding?): boolean
	local d = dies or naechstes()
	if not d then return false end
	if os.clock() < druckAb then return true end
	druckAb = os.clock() + S.TAKT_DING
	M.ausloesen(d, 1, 1)
	Netz.holen("Aktion"):FireServer("spielerei", d.nr)
	return true
end
-- In der Lobby (dort gibt es am Handy keinen Knopf NUTZEN): einfach darauf tippen oder klicken, wenn man in der Nähe steht
function M.tippen(punkt: Vector3): boolean
	local w, cam = wurzel(), workspace.CurrentCamera
	if not w or not cam or not punkt or M.geraetDa() then return false end
	local strahl: Ray? = nil
	for _, d in dinge do
		if d.nr <= 100 or (d.b.Position - w.Position).Magnitude > S.NAH_SERVER - 0.5 then continue end
		local s: Ray = strahl or cam:ScreenPointToRay(punkt.X, punkt.Y)
		strahl = s
		local a, r = d.b:PointToObjectSpace(s.Origin), d.b:VectorToObjectSpace(s.Direction)
		if r.Z > -0.01 or a.Z < 0.3 then continue end
		local q = a + r * ((a.Z - 0.3) / -r.Z)
		local A = S.ARTEN[d.art]
		if abs(q.X) < A.b / 2 + 0.4 and abs(q.Y) < A.h / 2 + 0.4 then return M.druck(d) end
	end
	return false
end
local function nahSehen()
	local d = naechstes()
	if d ~= M.nah then
		M.nah = d
		if d and not d.an and os.clock() > d.wink + M.WINK then -- es rührt sich ganz leicht: „Probier mich aus“
			d.wink = os.clock()
			local w = W[d.art]
			if w.stoss and wecken(d) then
				d.t, d.schritt = w.sek, #w.plan + 1
				local n = d.namen[1]
				d.f[n].v += 0.12 * d.f[n].w
			end
		end
	end
end

-- ---------- Auf- und Abbau ----------
local function weg(quelle: Instance)
	local l = gebaut[quelle]
	gebaut[quelle] = nil
	for _, d in l or {} do
		local i = table.find(dinge, d)
		if i then table.remove(dinge, i) end
		local j = table.find(aktiv, d)
		if j then table.remove(aktiv, j) end
	end
	if M.nah and table.find(l or {}, M.nah :: Ding) then
		M.nah = nil
	end
	local o = ordner and ordner:FindFirstChild(quelle:GetAttribute("Ab") == 0 and "Karte" or "Lobby")
	if o then o:Destroy() end
end
local stufe = 0
function M.schauen()
	if not ordner or not ordner.Parent then
		local o = Instance.new("Folder")
		o.Name = "Spielereien"
		o.Parent = workspace
		ordner = o
	end
	if stufe ~= Leistung.stufe then -- andere Grafikstufe: neu bauen
		stufe = Leistung.stufe
		M.stand.teile = 0
		for q in table.clone(gebaut) do weg(q) end
	end
	for q in table.clone(gebaut) do if not q:IsDescendantOf(workspace) then weg(q) end end
	for _, name in { "Karte", "Lobby" } do
		local m = workspace:FindFirstChild(name)
		local q = m and m:FindFirstChild("Spielereien")
		local zahl = q and q:GetAttribute("Zahl")
		if not q or gebaut[q] or type(zahl) ~= "number" then continue end
		local alt = (ordner :: Folder):FindFirstChild(name)
		if alt then alt:Destroy() end
		local wo = Instance.new("Folder")
		wo.Name = name
		wo.Parent = ordner
		local l: { Ding } = {}
		gebaut[q] = l
		local ab = tonumber(q:GetAttribute("Ab")) or 0
		for i = 1, zahl do
			local art, b, farbe = q:GetAttribute("Art" .. i), q:GetAttribute("Ort" .. i), q:GetAttribute("Farbe" .. i)
			-- Lobby auf „Niedrig“: nur drei und das seltene
			local zuViel = ab > 0 and Leistung.stufe <= 1 and i > 3 and i < zahl
			if type(art) == "string" and typeof(b) == "CFrame" and not zuViel then
				local d = bauen(ab + i, art, b :: CFrame, tonumber(farbe) or 0, wo, ab > 0)
				if d then
					table.insert(l, d)
					table.insert(dinge, d)
				end
			end
			if i % 2 == 0 then -- in Häppchen: je Bild höchstens zwei
				task.wait()
				if gebaut[q] ~= l then break end
			end
		end
	end
end

local los = false
function M.start()
	if los then return end
	los = true
	task.spawn(function()
		local n = 0
		while true do
			n += 1
			if n % 5 == 1 then M.schauen() end
			if #dinge > 0 then nahSehen() end
			task.wait(0.2)
		end
	end)
end

return M
