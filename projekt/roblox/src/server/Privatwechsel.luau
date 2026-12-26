--!strict
-- Private Runden, der Weg dorthin und zurück: Beitritts-Code, Kurzspeicher (MemoryStore), Serverwechsel. Hier steht keine Spielregel.
-- Kurzspeicher „PrivatRunden_v1“:  „c:<Code>“ → { g = Kennung }   „r:<Kennung>“ → { c = Code, w = Einstellungen, h = Gastgeber, n = gerade da, m = höchstens, v = Fassung, x = Hinausgeworfene }
-- Dazu „p:<Kennung>“ → zugesagte Plätze { [UserId] = bis } und „f:<UserId>“ → falsch getippte Codes { n, ab, bis }.
-- Beides oben hält zwei Stunden und wird alle zehn Minuten erneuert. Auf Angaben, die ein Spieler beim Wechsel mitbringt (TeleportData), verlässt sich nichts.
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Felder = require(game:GetService("ReplicatedStorage").Shared.Regelfelder)

local W = {}
W.HALTBAR = 7200
W.FASSUNG = 1
-- Buchstabe und Ziffer im Wechsel (K7M4R2): So entsteht nie ein Wort. Was man verwechselt (0 O, 1 I, B 8, S 5 …), fehlt bei den Buchstaben
local BUCHSTABEN, ZIFFERN = "CDFHJKLMNPRTVWX", "23456789"
W.LANG = 6
W.wechselt = {} :: { [Player]: number } -- wer gerade unterwegs ist (seit wann)
W.gescheitert = nil :: ((Player, string) -> ())? -- der Wechsel klappt endgültig nicht
W.dauert = nil :: ((Player) -> ())? -- nach 40 s noch unterwegs: Bescheid geben, aber nichts freigeben
W.GEDULD, W.ENDE = 40, 150 -- Sekunden bis „dauert länger“ und bis er wieder selbst wählen darf
W.VERSUCHE = 5

-- „oeffentlich“, „privat“ (mit Code eröffnet), „gemietet“ (von einem Spieler gekaufter Server) oder „studio“
function W.lage(): string
	if RunService:IsStudio() then return "studio" end
	if game.PrivateServerId == "" then return "oeffentlich" end
	return if game.PrivateServerOwnerId == 0 then "privat" else "gemietet"
end

local zufall = Random.new()
function W.wuerfeln(): string
	local t = table.create(W.LANG)
	for i = 1, W.LANG do
		local aus = if i % 2 == 1 then BUCHSTABEN else ZIFFERN
		local n = zufall:NextInteger(1, #aus)
		t[i] = string.sub(aus, n, n)
	end
	return table.concat(t)
end
-- Getippter Code → die eine gültige Schreibweise; nil = das kann keiner sein. Groß und klein, Leerzeichen und Striche sind egal
function W.lesbar(text: any): string?
	if type(text) ~= "string" or #text > 24 then return nil end
	local s = string.upper((string.gsub(text, "[%s%-]", "")))
	if #s ~= W.LANG then return nil end
	for i = 1, W.LANG do
		if not string.find(if i % 2 == 1 then BUCHSTABEN else ZIFFERN, string.sub(s, i, i), 1, true) then return nil end
	end
	return s
end

-- ---------- Kurzspeicher ----------
local karte: MemoryStoreHashMap? = nil
local function speicher(): MemoryStoreHashMap?
	if not karte then
		local ok, k = pcall(function() return MemoryStoreService:GetHashMap("PrivatRunden_v1") end)
		if ok then karte = k end
	end
	return karte
end
-- Führt eine Anfrage aus und versucht es bei einem Fehler noch zweimal. ok, Ergebnis
local function versuchen(f: (MemoryStoreHashMap) -> any, mal: number?): (boolean, any)
	local s = speicher()
	if not s then return false, nil end
	local ok, wert = false, nil :: any
	for i = 1, mal or 3 do
		ok, wert = pcall(f, s)
		if ok then return true, wert end
		if i < (mal or 3) then task.wait(i) end
	end
	warn("[Blechduell] Private Runde, Kurzspeicher:", wert)
	return false, nil
end
export type Runde = { c: string, w: any, h: number, n: number, m: number, v: number, x: { string }? }

-- Neue Runde ablegen. Gibt den Code zurück; nil = der Speicher antwortet nicht. Ist ein Code vergeben, wird neu gewürfelt
function W.anlegen(kennung: string, regeln: any, gastgeber: number): string?
	for _ = 1, 5 do
		local code = W.wuerfeln()
		local frei = false
		local ok = versuchen(function(s)
			frei = false
			return s:UpdateAsync("c:" .. code, function(alt: any)
				if type(alt) == "table" and alt.g ~= kennung then return nil end
				frei = true
				return { g = kennung }
			end, W.HALTBAR)
		end)
		if not ok then return nil end
		if frei then
			local r: Runde = { c = code, w = Felder.kurz(regeln), h = gastgeber, n = 0, m = regeln.spieler, v = W.FASSUNG }
			return if versuchen(function(s) return s:SetAsync("r:" .. kennung, r, W.HALTBAR) end) then code else nil
		end
	end
	return nil
end
-- Die Runde zu einer Kennung. ok = false: Speicher antwortet nicht
function W.lesen(kennung: string): (boolean, Runde?)
	local ok, r = versuchen(function(s) return s:GetAsync("r:" .. kennung) end)
	return ok, if ok and type(r) == "table" and type(r.c) == "string" and r.v == W.FASSUNG then r else nil
end
function W.schreiben(kennung: string, r: Runde): boolean
	local ok = versuchen(function(s) return s:SetAsync("r:" .. kennung, r, W.HALTBAR) end, 2)
	return ok
end
function W.erneuern(kennung: string, code: string)
	versuchen(function(s) return s:SetAsync("c:" .. code, { g = kennung }, W.HALTBAR) end, 2)
end
function W.loeschen(kennung: string, code: string?)
	versuchen(function(s) return s:RemoveAsync("r:" .. kennung) end, 1)
	if code then versuchen(function(s) return s:RemoveAsync("c:" .. code) end, 1) end
end
-- Wer Codes rät, wird gebremst: fünf falsche in zehn Minuten, dann zwei Minuten Pause. Gezählt wird auf dem Server und im Kurzspeicher –
-- sonst finge man nach jedem Verlassen wieder bei null an. Ein richtiger Code löscht nichts (sonst hülfe der eigene beim Raten).
W.RATEN = { fehler = 5, fenster = 600, pause = 120 }
type Rater = { n: number, ab: number, bis: number }
local rater: { [number]: Rater } = {}
local function raterVon(wer: number): Rater
	local jetzt = os.time()
	local r = rater[wer]
	if not r then
		local _, alt = versuchen(function(s) return s:GetAsync("f:" .. wer) end, 1)
		r = rater[wer] or (if type(alt) == "table" and tonumber(alt.n) and tonumber(alt.ab) and tonumber(alt.bis) then { n = alt.n, ab = alt.ab, bis = alt.bis } else { n = 0, ab = jetzt, bis = 0 })
		rater[wer] = r
	end
	if jetzt >= r.bis and (r.bis > 0 or jetzt - r.ab > W.RATEN.fenster) then r.n, r.ab, r.bis = 0, jetzt, 0 end
	return r
end
local function falsch(wer: number, r: Rater)
	r.n += 1
	if r.n >= W.RATEN.fehler then r.bis = os.time() + W.RATEN.pause end
	local wert = { n = r.n, ab = r.ab, bis = r.bis }
	task.spawn(versuchen, function(s: MemoryStoreHashMap) return s:SetAsync("f:" .. wer, wert, W.RATEN.fenster) end, 2)
end

-- Zugesagte Plätze: Wer grünes Licht bekommt, hat seinen Platz 60 s sicher. Bei der Ankunft (oder wenn der Wechsel scheitert) gibt man ihn frei.
W.PLATZ = 60
local function platzNehmen(kennung: string, wer: number, frei: number): (boolean, boolean)
	local bekommen = false
	local ok = versuchen(function(s)
		return s:UpdateAsync("p:" .. kennung, function(alt: any)
			bekommen = false
			local jetzt, l, n = os.time(), {}, 0
			for u, bis in if type(alt) == "table" then alt else {} do
				if type(bis) == "number" and bis > jetzt and u ~= tostring(wer) then
					l[u] = bis
					n += 1
				end
			end
			if n >= frei then return nil end
			bekommen = true
			l[tostring(wer)] = jetzt + W.PLATZ
			return l
		end, W.PLATZ * 2)
	end)
	return ok, bekommen
end
function W.platzFrei(kennung: string, wer: number)
	versuchen(function(s)
		return s:UpdateAsync("p:" .. kennung, function(alt: any)
			if type(alt) ~= "table" or alt[tostring(wer)] == nil then return nil end
			alt[tostring(wer)] = nil
			return alt
		end, W.PLATZ * 2)
	end, 2)
end

-- Code → Kennung und Runde. Der zweite Wert sagt, warum nicht: „speicher“, „fehlt“, „voll“, „raus“, „sperre“ (zu oft falsch getippt)
function W.finden(code: string, wer: number): (string?, string?, Runde?)
	local ra = raterVon(wer)
	if os.time() < ra.bis then return nil, "sperre", nil end
	local ok, e = versuchen(function(s) return s:GetAsync("c:" .. code) end)
	if not ok then return nil, "speicher", nil end
	if type(e) ~= "table" or type(e.g) ~= "string" then
		falsch(wer, ra)
		return nil, "fehlt", nil
	end
	local ok2, r = W.lesen(e.g)
	if not ok2 then return nil, "speicher", nil end
	if not r or r.c ~= code then
		falsch(wer, ra)
		return nil, "fehlt", nil
	end
	if type(r.x) == "table" and table.find(r.x, tostring(wer)) then return nil, "raus", r end
	if r.h ~= wer then -- der Gastgeber findet immer zurück
		local gut, platz = platzNehmen(e.g, wer, (tonumber(r.m) or Felder.PLAETZE) - (tonumber(r.n) or 0))
		if not gut then return nil, "speicher", nil end
		if not platz then return nil, "voll", r end
	end
	return e.g, nil, r
end

-- ---------- Serverwechsel ----------
function W.kennung(): string
	return HttpService:GenerateGUID(false)
end
type Fahrt = { ziel: string?, versuch: number, laeuft: boolean }
local fahrten: { [Player]: Fahrt } = {}

local function aufgeben(sp: Player, grund: string)
	local f = fahrten[sp]
	fahrten[sp], W.wechselt[sp] = nil, nil
	if f and f.ziel then task.spawn(W.platzFrei, f.ziel, sp.UserId) end
	if W.gescheitert and sp.Parent then W.gescheitert(sp, grund) end
end
local function los(sp: Player, f: Fahrt)
	if f.laeuft then return end -- TeleportAsync kann einen Fehler werfen und zugleich TeleportInitFailed melden: nie zwei Reihen von Versuchen
	f.laeuft = true
	while fahrten[sp] == f and sp.Parent do
		f.versuch += 1
		if f.versuch > W.VERSUCHE then
			f.laeuft = false
			aufgeben(sp, "wechsel")
			return
		end
		local ok, fehler = pcall(function()
			local o = Instance.new("TeleportOptions")
			if f.ziel then o.ReservedServerId = f.ziel else o.ForcePublicServer = true end
			return TeleportService:TeleportAsync(game.PlaceId, { sp }, o)
		end)
		if ok then break end -- angenommen; scheitert er danach doch noch, meldet sich TeleportInitFailed
		warn("[Blechduell] Wechsel fehlgeschlagen (Versuch " .. f.versuch .. "):", fehler)
		if f.versuch < W.VERSUCHE then task.wait(1) end
	end
	f.laeuft = false
end
-- Spieler auf den reservierten Server mit dieser Kennung bringen; ziel = nil: zurück ins öffentliche Spiel. false: Er ist schon unterwegs
function W.bringen(sp: Player, ziel: string?): boolean
	if fahrten[sp] then return false end
	local f: Fahrt = { ziel = ziel, versuch = 0, laeuft = false }
	fahrten[sp], W.wechselt[sp] = f, os.clock()
	task.spawn(los, sp, f)
	-- Meldet Roblox gar nichts, läuft der Wechsel vielleicht noch: nach 40 s nur Bescheid geben, erst nach 150 s darf er selbst neu wählen
	task.delay(W.GEDULD, function()
		if fahrten[sp] == f and W.dauert and sp.Parent then W.dauert(sp) end
	end)
	task.delay(W.ENDE, function()
		if fahrten[sp] == f then aufgeben(sp, "wechsel") end
	end)
	return true
end
function W.start()
	TeleportService.TeleportInitFailed:Connect(function(sp: Player, ergebnis: Enum.TeleportResult, meldung: string)
		local f = fahrten[sp]
		if not f or ergebnis == Enum.TeleportResult.IsTeleporting then return end -- „ist schon unterwegs“ heißt: Er läuft, nicht: Er ist gescheitert
		warn("[Blechduell] Wechsel gescheitert:", ergebnis.Name, meldung)
		local warten = if ergebnis == Enum.TeleportResult.Flooded then 15 elseif ergebnis == Enum.TeleportResult.Failure then 1 else nil
		if not warten then
			aufgeben(sp, if ergebnis == Enum.TeleportResult.GameFull then "voll" else "wechsel")
			return
		end
		task.delay(warten, function()
			if fahrten[sp] == f then los(sp, f) end
		end)
	end)
	Players.PlayerRemoving:Connect(function(sp: Player)
		fahrten[sp], W.wechselt[sp] = nil, nil
	end)
end

return W
