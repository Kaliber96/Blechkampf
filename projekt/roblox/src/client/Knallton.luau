--!strict
-- Wie Explosionen klingen: Granaten, Minen und Zünder überall, Raketen im Raketenkrieg. Jeder Schlag besteht aus Schichten, und die Entfernung entscheidet, welche ankommen:
--   nah     trockener Riss, der Knall selbst, ein tiefer Schlag in den Bauch, kurz darauf fallen die Trümmer, draußen rollt ein Nachhall davon
--   fern    nur noch ein dumpfes, tieferes Wummern, und es kommt später an (der Schall braucht Zeit, höchstens KT.LAUFZEIT)
--   ganz nah an großen Einschlägen wird die Welt einen Augenblick dumpf, und die Ohren klingeln leise
-- Kosten: zwei Klanggruppen für alle Explosionen zusammen. Jede Schicht hat eine Sperre: Zehn Einschläge auf einmal machen zehn Knalle, aber nicht fünfzig Töne.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local RunService = game:GetService("RunService")
local Ton = require(script.Parent.Ton)
local Leistung = require(script.Parent.Leistung)

local KT = {}
KT.NAH = 55 -- bis hierher drückt es in der Brust
KT.FERN = 150 -- ab hier kommt nur noch das dumpfe Wummern an
KT.SCHALL = 450 -- Studs je Sekunde
KT.SCHALL_AB = 70 -- näher merkt niemand etwas von der Laufzeit
KT.LAUFZEIT = 1 -- später kommt kein Knall, sonst passte er nicht mehr zum Bild
KT.TAUB_SEK = 1.5 -- so lange klingt die Welt nach einem Einschlag direkt daneben dumpf
KT.TAUB_PAUSE = 4
KT.SPERRE = { riss = 0.1, druck = 0.5, truemmer = 0.35, hall = 0.45 } :: { [string]: number } -- so viele Sekunden mindestens zwischen zwei gleichen Schichten

-- Ein Schlag. laut/tempo gelten für den Knall selbst; die anderen Schichten sind Lautstärken (nil = gibt es nicht)
export type Schlag = {
	name: string, tempo: number, laut: number, weit: number,
	wucht: number, -- 0,6 Heuler · 1 Granate · 1,7 Hammer · 2,6 Koloss: größer = tiefer, weiter zu spüren, länger taub
	riss: number?, druck: number?, truemmer: number?, hall: number?, hallWeit: number?,
	krieg: boolean?, -- Raketenkrieg: benutzt die rk_-Töne, die dort ihre eigene Obergrenze haben
}

-- ---------- Klangwege ----------
local nah: SoundGroup? = nil
local fern: SoundGroup? = nil
local taub: EqualizerSoundEffect? = nil
local function regler(eltern: Instance, tief: number, mitte: number, hoch: number): EqualizerSoundEffect
	local e = Instance.new("EqualizerSoundEffect")
	e.LowGain, e.MidGain, e.HighGain = tief, mitte, hoch
	e.Parent = eltern
	return e
end
local function weg(name: string): SoundGroup
	local g = Instance.new("SoundGroup")
	g.Name = name
	g.Volume = 1
	g.Parent = Ton.kampf -- darunter gelten der Regler im Menü und der Hall der Karte weiter
	return g
end
-- Nah: ein wenig übersteuert und grell. Fern: Höhen weg, dafür weiter Hall
function KT.wegNah(): SoundGroup
	local g = nah
	if not g or not g.Parent then
		g = weg("KnallNah")
		regler(g :: SoundGroup, 3, 0, 2)
		local d = Instance.new("DistortionSoundEffect")
		d.Level = 0.12
		d.Parent = g
		nah = g
	end
	return g :: SoundGroup
end
function KT.wegFern(): SoundGroup
	local g = fern
	if not g or not g.Parent then
		g = weg("KnallFern")
		regler(g :: SoundGroup, 4, -7, -26)
		local h = Instance.new("ReverbSoundEffect")
		h.DryLevel, h.WetLevel, h.DecayTime = 0, -7, 3.4
		h.Parent = g
		fern = g
	end
	local h = (g :: SoundGroup):FindFirstChildOfClass("ReverbSoundEffect")
	if h then h.Enabled = Leistung.stufe >= 2 end -- Hall kostet Rechenzeit: auf „Niedrig“ trocken
	return g :: SoundGroup
end

-- ---------- Taub und Ohrenklingeln ----------
KT.taubheit = 0 -- 1 = gerade eben eingeschlagen, 0 = hört wieder normal
local taubAb, taubVon = -99, 0
local taubLauf: RBXScriptConnection? = nil
local function taubBild()
	local x = math.clamp((os.clock() - taubAb) / KT.TAUB_SEK, 0, 1)
	KT.taubheit = taubVon * (1 - x) ^ 2
	local e = taub
	if e then
		e.HighGain, e.MidGain, e.LowGain = -22 * KT.taubheit, -9 * KT.taubheit, 2 * KT.taubheit
		e.Enabled = KT.taubheit > 0.01
	end
	if x >= 1 and taubLauf then
		taubLauf:Disconnect()
		taubLauf = nil
	end
end
function KT.betaeuben(stark: number, klingeln: boolean): boolean
	local jetzt = os.clock()
	if stark < 0.15 or jetzt - taubAb < KT.TAUB_PAUSE then return false end
	local e = taub
	if not e or not e.Parent then
		e = regler(Ton.kampf, 0, 0, 0)
		;(e :: EqualizerSoundEffect).Name = "Taub"
		taub = e
	end
	taubAb, taubVon = jetzt, math.min(1, stark)
	if not taubLauf then taubLauf = RunService.Heartbeat:Connect(taubBild) end
	taubBild()
	if klingeln then Ton.ton("kn_klingeln", 1, 0.1 + 0.12 * taubVon, nil, nil, Ton.effekte) end -- nicht über den Kampfweg: Das Klingeln sitzt im Ohr und wird nicht mit gedämpft
	return true
end

-- ---------- Ein Schlag ----------
function KT.abstand(pos: Vector3): number
	local cam = workspace.CurrentCamera
	return if cam then (cam.CFrame.Position - pos).Magnitude else 0
end
-- So viele Sekunden nach dem Blitz kommt der Knall an
function KT.laufzeit(weit: number): number
	return math.clamp((weit - KT.SCHALL_AB) / KT.SCHALL, 0, KT.LAUFZEIT)
end
local frei: { [string]: number } = {}
local function darf(schicht: string): boolean
	local jetzt = os.clock()
	if jetzt < (frei[schicht] or 0) then return false end
	frei[schicht] = jetzt + KT.SPERRE[schicht] * (if Leistung.stufe <= 1 then 3 else 1) -- auf „Niedrig“ klingen weniger Schichten zugleich
	return true
end
local function nach(sek: number, tun: () -> ())
	if sek <= 0.01 then tun() else task.delay(sek, tun) end
end
local function etwa(): number return 0.95 + math.random() * 0.1 end

function KT.knall(s: Schlag, pos: Vector3, innen: boolean?)
	local d = KT.abstand(pos)
	local spaet = KT.laufzeit(d)
	local krieg = s.krieg == true
	local fern = d > math.min(KT.FERN, s.weit * 0.55) -- eine Granate klingt schon aus 90 Studs dumpf, eine Rakete erst ab 150
	nach(spaet, function()
		if fern then
			-- Von Weitem bleibt nur der Bass übrig: tiefer, leiser, ohne Höhen. Dafür trägt er weiter als der helle Knall
			Ton.ton(s.name, s.tempo * 0.78, s.laut * 0.75, pos, s.weit * 1.3, KT.wegFern())
			return
		end
		Ton.ton(s.name, s.tempo, s.laut, pos, s.weit, KT.wegNah())
		local naehe = math.clamp(1 - (d - 20) / (KT.FERN * 0.8 - 20), 0, 1) -- der helle Riss geht auf dem Weg als Erstes verloren
		if s.riss and naehe > 0.1 and darf("riss") then
			Ton.ton(if krieg then "rk_flak" else "kn_riss", math.clamp(1.25 - 0.2 * s.wucht, 0.7, 1.15) * etwa(), s.riss * naehe, pos, KT.FERN, KT.wegNah())
		end
		if s.druck and d < KT.NAH * math.max(1, s.wucht) and darf("druck") then
			Ton.ton(if krieg then "rk_druck" else "kn_druck", math.clamp(1.45 - 0.28 * s.wucht, 0.65, 1.35), s.druck, pos, 60 + 90 * s.wucht)
		end
		-- Direkt daneben und groß: kurz dumpf, dazu Ohrenklingeln (bei einer Granate nur dumpf)
		local knapp = 7 + 9 * s.wucht
		if d < knapp then KT.betaeuben((1 - d / knapp) * math.clamp(0.35 + 0.35 * s.wucht, 0.4, 1), s.wucht >= 1.5) end
	end)
	if s.truemmer and not fern and d < 120 and darf("truemmer") then
		-- Was hochflog, kommt wieder herunter: je größer der Einschlag, desto später
		nach(spaet + 0.22 + 0.14 * s.wucht, function()
			Ton.ton(if krieg then "rk_truemmer" elseif innen then "kn_geroell" else "kn_splitter", etwa(), s.truemmer, pos, 130)
		end)
	end
	local hall = s.hall
	if hall and not innen and darf("hall") then
		-- Nachhall: Er rollt erst los, wenn der Knall vorbei ist. Wer weit weg steht, hört fast nur ihn
		local reich = s.hallWeit or s.weit
		nach(spaet + (if fern then 0.05 else 0.16), function()
			Ton.ton(if not krieg then "kn_hall" elseif s.wucht >= 1.5 and fern then "rk_grollen" else "rk_fern", math.clamp(1.25 - 0.18 * s.wucht, 0.75, 1.2) * etwa(), if fern then hall else hall * 0.55, pos, reich, KT.wegFern())
		end)
	end
end

-- ---------- Die Arten ----------
-- Granaten, Minen, Werfer, Zünder-Zombies: überall
function KT.explosion(pos: Vector3, radius: number, innen: boolean?)
	local g = math.clamp(radius / 9, 0.6, 2)
	KT.knall({ name = "knall", tempo = (1.08 - 0.12 * g) * etwa(), laut = 0.9, weit = 160, wucht = g, riss = 0.55, druck = 0.5, truemmer = if innen then 0.5 else 0.4, hall = 0.3, hallWeit = 190 }, pos, innen)
end
-- Besondere Granaten: derselbe Druck, dazu der Klang, an dem man sie erkennt
KT.SONDER = {
	kaelte = { { "kn_eis", 1, 0.75, 90 }, { "schild", 1.35, 0.6, 90 }, { "rk_dampf", 1.5, 0.45, 70 } },
	brand = { { "rk_feuer", 0.95, 0.85, 90 } },
	magnet = { { "rk_emp", 0.8, 0.75, 90 }, { "rk_blitz", 0.85, 0.35, 70 } },
	flick = { { "rk_dampf", 1.25, 0.65, 80 }, { "medaille", 1.3, 0.4, 60 } },
	stoss = { { "rk_druck", 1.1, 0.9, 110 } },
} :: { [string]: { { any } } }
local DUMPF: { [string]: number } = { kaelte = 0.32, brand = 0.5, magnet = 0.3, flick = 0.22, stoss = 0.55 } -- so laut ist der Knall darunter
function KT.sonder(art: string, pos: Vector3, innen: boolean?)
	for i, l in KT.SONDER[art] or {} do
		nach((i - 1) * 0.05, function() Ton.ton(l[1], l[2] * etwa(), l[3], pos, l[4]) end)
	end
	KT.knall({ name = "knall", tempo = if art == "stoss" then 0.72 else 1.2, laut = DUMPF[art] or 0.3, weit = 120, wucht = if art == "stoss" then 1.2 else 0.8, riss = if art == "stoss" then 0.4 else 0.25, druck = if art == "stoss" then nil else 0.3, truemmer = if innen then 0.3 else nil }, pos, innen)
end

-- Ein großer Abschuss weit weg: dumpfes Wummern, das später ankommt
function KT.fernerAbschuss(pos: Vector3, wucht: number): boolean
	local d = KT.abstand(pos)
	if d < KT.FERN or not darf("hall") then return false end
	nach(KT.laufzeit(d), function() Ton.ton("rk_grollen", math.clamp(1.3 - 0.2 * wucht, 0.8, 1.2) * etwa(), 0.35 + 0.12 * wucht, pos, 760, KT.wegFern()) end)
	return true
end

-- Doppler: auf einen zu klingt höher, von einem weg tiefer. tempo = Studs je Sekunde, mit denen der Abstand schrumpft
function KT.doppler(tempo: number): number
	return math.clamp(520 / (520 - math.clamp(tempo, -260, 200)), 0.7, 1.55)
end

-- Match vorbei: nichts bleibt gedämpft
function KT.ruhe()
	taubAb = -99
	if taubLauf then taubLauf:Disconnect() end
	taubLauf = nil
	KT.taubheit = 0
	if taub then (taub :: EqualizerSoundEffect).Enabled = false end
	table.clear(frei)
end

return KT
