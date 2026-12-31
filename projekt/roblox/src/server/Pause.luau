--!strict
-- Gemeinsame Pause: Einer fragt an, und sobald alle Menschen im Match zugestimmt haben, steht alles still – Uhr, Bots, Zombies, Geschosse, Bauzeiten.
-- Weiter geht es, sobald einer weiterspielen will (mit kurzem Herunterzählen für alle) oder spätestens nach P.HOECHSTENS Sekunden.
-- Die Fristen hier laufen mit der echten Uhr (die Spieluhr steht ja). Main.server fragt alle 0,25 s P.schritt().
local RS = game:GetService("ReplicatedStorage")
local Uhr = require(RS.Shared.Uhr)
local Kampf = require(script.Parent.Kampf)

local P = {}
P.FRAGE = 20 -- so lange gilt eine Anfrage
P.WIEDER = 15 -- so lange wartet derselbe nach einer abgelehnten oder verfallenen Anfrage
P.HOECHSTENS = 300 -- längste Pause
P.LOS = 3 -- Herunterzählen vor dem Weiterspielen
-- Was während der Pause nichts bewirkt (Menü, Skins, Kisten und Laden gehen weiter)
P.GESPERRT = { perk = true, rkKauf = true, rkBenutzen = true, rkLenk = true, laden = true, mehr = true, zmOrt = true, zmHalten = true, spielerei = true } :: { [string]: boolean }
P.nichtJetzt = nil :: (() -> boolean)? -- es läuft etwas, das man nicht anhalten kann

local W: any = nil -- { spiel: () -> boolean, senden: (Player?) -> (), melden: (Player, string, boolean) -> () }
local frage: { von: Player, ja: { [Player]: boolean }, bis: number }? = nil
local pause: { bis: number, los: number?, wer: string }? = nil
local zuletzt: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
local fest: { [BasePart]: { k: any, v: Vector3 } } = {}
local gesendet = 0
local uhr = Uhr.os.echt

function P.start(welt: any) W = welt end
function P.an(): boolean return pause ~= nil end

local function leute(): { Player }
	local l = {}
	for _, k in Kampf.liste do
		if k.spieler and k.spieler.Parent then table.insert(l, k.spieler) end
	end
	return l
end
local function zaehlen(): (number, number)
	local ja, alle, f = 0, 0, frage
	for _, sp in leute() do
		alle += 1
		if f and f.ja[sp] then ja += 1 end
	end
	return ja, alle
end
-- Alle Figuren festhalten. Auch die, die erst während der Pause dazukommen (darum jedes Mal wieder)
local function festhalten()
	for _, k in Kampf.liste do
		local w: BasePart? = k.wurzel
		if w and w.Parent and not fest[w] and not w.Anchored then
			fest[w] = { k = k, v = w.AssemblyLinearVelocity }
			w.Anchored = true
		end
	end
end
local function loslassen()
	for w, e in fest do
		if not w.Parent then continue end
		w.Anchored = false
		pcall(function() w:SetNetworkOwner(e.k.spieler) end) -- wer sie vorher bewegt hat, bewegt sie wieder
		if not e.k.spieler then w.AssemblyLinearVelocity = e.v end
	end
	table.clear(fest)
end
local function beginnen(wer: string)
	frage = nil
	pause = { bis = uhr() + P.HOECHSTENS, los = nil, wer = wer }
	Uhr.halt()
	festhalten()
	W.senden()
	gesendet = uhr()
end
local function enden()
	if not pause then return end
	pause = nil
	loslassen()
	Uhr.weiter()
	W.senden()
end
-- Match vorbei oder abgebrochen: nichts bleibt stehen
function P.weg()
	frage = nil
	enden()
end

-- ja = falsch: ablehnen. Sonst: fragen, zustimmen oder – in der Pause – weiterspielen
function P.wunsch(sp: Player, ja: any)
	if not W or not W.spiel() or not Kampf.von(sp) then return end
	local jetzt = uhr()
	if pause then
		if not pause.los then
			pause.los = jetzt + P.LOS
			W.senden()
			gesendet = jetzt
		end
		return
	end
	if frage then
		if ja == false then
			zuletzt[frage.von] = jetzt
			for _, x in leute() do W.melden(x, "Keine Pause: Jemand möchte weiterspielen.", false) end
			frage = nil
			W.senden()
			return
		end
		if frage.ja[sp] then return end
		frage.ja[sp] = true
	else
		if ja == false then return end
		if jetzt - (zuletzt[sp] or -99) < P.WIEDER then
			W.melden(sp, "Warte kurz, bevor du noch einmal fragst.", false)
			return
		end
		if P.nichtJetzt and P.nichtJetzt() then
			W.melden(sp, "Gerade geht keine Pause.", false)
			return
		end
		frage = { von = sp, ja = { [sp] = true }, bis = jetzt + P.FRAGE }
	end
	P.schritt()
	if frage then W.senden() end
end

function P.schritt()
	local jetzt = uhr()
	if frage then
		local f = frage
		local ja, alle = zaehlen()
		if not W.spiel() or alle == 0 then
			frage = nil
		elseif ja >= alle then
			if P.nichtJetzt and P.nichtJetzt() then
				for _, x in leute() do W.melden(x, "Gerade geht keine Pause.", false) end
				frage = nil
			else
				beginnen(f.von.DisplayName)
			end
		elseif jetzt >= f.bis or ja == 0 then
			zuletzt[f.von] = jetzt
			frage = nil
			for _, x in leute() do W.melden(x, "Keine Pause: Nicht alle haben zugestimmt.", false) end
			W.senden()
		end
	end
	if pause then
		if not W.spiel() or #leute() == 0 or jetzt >= (pause.los or pause.bis) then
			enden()
			return
		end
		if not pause.los and jetzt >= pause.bis - P.LOS then pause.los = pause.bis end
		festhalten()
		if jetzt - gesendet >= 1 then
			gesendet = jetzt
			W.senden()
		end
	end
end

-- Für den Stand: nil, wenn nichts ansteht
function P.stand(sp: Player): any
	local jetzt = uhr()
	if pause then return { an = true, wer = pause.wer, rest = math.max(0, math.ceil(pause.bis - jetzt)), los = if pause.los then math.max(0, pause.los - jetzt) else nil } end
	if frage then
		local ja, alle = zaehlen()
		return { an = false, wer = frage.von.DisplayName, ich = frage.ja[sp] == true, dabei = Kampf.von(sp) ~= nil, ja = ja, alle = alle, rest = math.max(0, math.ceil(frage.bis - jetzt)) }
	end
	return nil
end

return P
