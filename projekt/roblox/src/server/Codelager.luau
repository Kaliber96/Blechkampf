--!strict
-- Verteilbare Codes: Der Besitzer legt sie im Besitzer-Menü an und beendet sie dort, Spieler lösen sie auf der Seite „Code“ ein.
-- Die Wörter stehen nur hier im Speicher bei Roblox, nie im Quelltext, nie im Protokoll, und kein anderer Spieler bekommt sie zu sehen.
--
-- Speicher „Blechduell_Codes_v1“:
--   „liste“   { [WORT] = { id, lohn, bis, max, von, aus } }       was es gibt
--   „z“..id   { n, max, bis, aus, o = { [UserId] = Zeit } }       Zähler dieses Codes: n Plätze sind vergeben, o = wer zuletzt einen bekam
--
-- GENAU EINMAL JE SPIELER, auch bei Absturz oder zwei Servern:
--   1. Platz nehmen: im Zähler, in einem Zug mit der Prüfung auf Ende und Höchstzahl. Wer schon in „o“ steht, nimmt keinen zweiten.
--   2. Gutschrift und Vermerk (p.cd[id]) stehen im selben Spielstand und gehen zusammen in den Speicher. Den Spielstand schreibt immer nur
--      ein Server (Sitzungssperre in Spielstand.luau). Stürzt der Server vor dem Speichern ab, fehlt beides: Der Spieler gibt den Code noch
--      einmal ein und bekommt ihn, ohne einen zweiten Platz zu verbrauchen.
local DataStoreService = game:GetService("DataStoreService")
local RS = game:GetService("ReplicatedStorage")
local Codes = require(RS.Shared.Codes)
local F: any = require(RS.Shared.Fortschritt)

local L = {}
L.NAME = "Blechduell_Codes_v1"
L.HOECHSTENS = 20 -- so viele Codes stehen höchstens in der Liste
L.NEU_LADEN = 10 -- ein unbekanntes Wort lädt die Liste neu, aber höchstens alle 10 s je Server
L.ALT = 60 -- nach so vielen Sekunden wird die Liste auch bei bekannten Wörtern neu geholt
L.GEMERKT = 100 -- so viele UserIds merkt sich ein Zähler für den Fall eines Absturzes …
L.GEMERKT_SEK = 2 * 86400 -- … und so lange
L.VERSUCHE = 5 -- nach so vielen falschen Codes kommt eine Pause
L.PAUSEN = { 60, 300, 900 } -- Sekunden, bei jeder weiteren Pause länger

-- Hier hängt sich Spielstand.luau ein
L.sagen = nil :: ((sp: Player, text: string, gut: boolean?) -> ())?
L.von = nil :: ((sp: Player) -> any)?
L.gespeichert = nil :: ((sp: Player) -> boolean)?
L.speichern = nil :: ((sp: Player) -> boolean)?
L.senden = nil :: ((sp: Player) -> ())?
L.geben = nil :: ((p: any, r: any) -> ())?

local AUSFALL = "Codes gehen gerade nicht. Versuch es gleich noch einmal."
local FALSCH = "Falscher Code"
local VORBEI = "Dieser Code gilt nicht mehr."

local lager: any = nil
do
	local ok, ds = pcall(function() return DataStoreService:GetDataStore(L.NAME) end)
	if ok then lager = ds end -- ohne Speicher (Roblox Studio ohne „API-Dienste“) gibt es keine Codes
end

export type Eintrag = { id: string, lohn: string, bis: number, max: number, von: number, aus: boolean?, n: number? }
local liste: { [string]: Eintrag }? = nil
local geholt = -1e9

-- Nur was die richtige Form hat (der Speicher könnte beschädigt sein)
local function gut(e: any): boolean
	return type(e) == "table" and type(e.id) == "string" and Codes.lohn(e.lohn) ~= nil and type(e.bis) == "number" and type(e.max) == "number"
end
local function sauber(roh: any): { [string]: Eintrag }
	local l = {}
	for wort, e in if type(roh) == "table" then roh else {} do
		if type(wort) == "string" and gut(e) then l[wort] = e end
	end
	return l
end
local function gilt(e: Eintrag): boolean
	return not e.aus and os.time() < e.bis
end
local laedt = false
-- Liste holen. false = Speicher antwortet nicht
local function holen(): boolean
	while laedt do task.wait(0.1) end
	if liste and os.clock() - geholt < L.NEU_LADEN then return true end -- eben hat sie schon jemand geholt
	laedt = true
	local ok, roh = pcall(function() return lager:GetAsync("liste") end)
	laedt = false
	if not ok then return false end
	liste, geholt = sauber(roh), os.clock()
	return true
end

-- ---------- Raten bremsen ----------
-- Je Konto, nicht je Besuch: Wer kurz geht und wiederkommt, fängt nicht von vorn an
local bremse: { [number]: { falsch: number, pausen: number, bis: number, zuletzt: number } } = {}
local function pause(uid: number): number
	local b = bremse[uid]
	return if b then math.max(0, math.ceil(b.bis - os.clock())) else 0
end
local function danebengeraten(uid: number)
	local jetzt = os.clock()
	for id, b in bremse do
		if jetzt - b.zuletzt > 3600 then bremse[id] = nil end -- nach einer Stunde Ruhe ist alles vergessen
	end
	local b = bremse[uid] or { falsch = 0, pausen = 0, bis = 0, zuletzt = 0 }
	bremse[uid] = b
	b.falsch += 1
	b.zuletzt = jetzt
	if b.falsch >= L.VERSUCHE then
		b.falsch = 0
		b.pausen += 1
		b.bis = jetzt + L.PAUSEN[math.min(b.pausen, #L.PAUSEN)]
	end
end

-- ---------- Einlösen ----------
-- Einen Platz nehmen: „ok“, „vorbei“, „voll“ oder „fehler“
local function platz(e: Eintrag, uid: number): string
	local wie = "fehler"
	local ok = pcall(function()
		lager:UpdateAsync("z" .. e.id, function(alt: any): any
			wie = "fehler"
			if type(alt) ~= "table" or type(alt.n) ~= "number" or type(alt.max) ~= "number" or type(alt.bis) ~= "number" then return nil end
			if type(alt.o) ~= "table" then alt.o = {} end
			local jetzt = os.time()
			if alt.aus or jetzt >= alt.bis then
				wie = "vorbei"
				return nil
			end
			if alt.o[tostring(uid)] then -- hat schon einen Platz, die Gutschrift kam aber nicht mehr in den Speicher
				wie = "ok"
				return nil
			end
			if alt.n >= alt.max then
				wie = "voll"
				return nil
			end
			alt.n += 1
			alt.o[tostring(uid)] = jetzt
			local zahl = 0
			local aeltester: string? = nil
			for id, t in alt.o do
				if type(t) ~= "number" or jetzt - t > L.GEMERKT_SEK then
					alt.o[id] = nil
				else
					zahl += 1
					if id ~= tostring(uid) and (not aeltester or t < alt.o[aeltester]) then aeltester = id end
				end
			end
			if zahl > L.GEMERKT and aeltester then alt.o[aeltester] = nil end
			wie = "ok"
			return alt
		end)
	end)
	return if ok then wie else "fehler"
end

local function sagen(sp: Player, text: string, gutso: boolean?)
	local f = L.sagen
	if f and sp.Parent then f(sp, text, gutso == true) end
end
local laeuft: { [Player]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function ablauf(sp: Player, p: any, text: string)
	local wort = Codes.wort(text)
	if not wort then
		danebengeraten(sp.UserId)
		return sagen(sp, FALSCH)
	end
	local e: Eintrag? = if liste then liste[wort] else nil
	if not e or os.clock() - geholt > L.ALT then
		if not holen() and not e then return sagen(sp, AUSFALL) end
		e = (liste :: any)[wort]
	end
	if not e then
		danebengeraten(sp.UserId)
		return sagen(sp, FALSCH)
	end
	-- Ist es noch dieselbe Sitzung, und wird sie gespeichert? (nach jedem Warten neu fragen)
	local function da(): boolean
		return sp.Parent ~= nil and (L.von :: any)(sp) == p and (L.gespeichert :: any)(sp)
	end
	if not da() then return end
	local schon = "Diesen Code hast du schon eingelöst."
	if p.cd and p.cd[e.id] then return sagen(sp, schon) end
	if not gilt(e) then return sagen(sp, VORBEI) end
	local wie = platz(e, sp.UserId)
	if wie == "vorbei" then
		e.aus = true
		return sagen(sp, VORBEI)
	elseif wie == "voll" then
		return sagen(sp, "Dieser Code ist schon aufgebraucht.")
	elseif wie ~= "ok" then
		return sagen(sp, AUSFALL)
	end
	if not da() then return end
	if p.cd and p.cd[e.id] then return sagen(sp, schon) end
	-- Ab hier ohne Pause: Vermerk und Gutschrift gehören zusammen
	local r = (Codes.lohn(e.lohn) :: any).r
	p.cd = p.cd or {}
	p.cd[e.id] = e.bis
	if Codes.hat(p, r) then
		local c = Codes.wert(r)
		p.coins += c
		sagen(sp, "Code eingelöst: +" .. F.punkte(c) .. " Coins, das Teil hast du schon.", true)
	else
		(L.geben :: any)(p, r)
		sagen(sp, if r.k == "c" then "Code eingelöst: +" .. F.punkte(r.v) .. " Coins" else "Code eingelöst: " .. F.lohnText(r), true)
	end
	bremse[sp.UserId] = nil;
	(L.senden :: any)(sp);
	(L.speichern :: any)(sp)
end
-- Ein Spieler hat etwas eingegeben, das nicht der Daily-Code von heute ist
function L.einloesen(sp: Player, p: any, text: string)
	if laeuft[sp] then return end
	local rest = pause(sp.UserId)
	if rest > 0 then return sagen(sp, "Zu viele falsche Codes. Weiter geht es in " .. rest .. " s") end
	if not lager then
		danebengeraten(sp.UserId)
		return sagen(sp, FALSCH)
	end
	if not (L.gespeichert :: any)(sp) then return sagen(sp, "Dein Spielstand lädt noch – versuch es gleich noch einmal.") end
	laeuft[sp] = true
	task.spawn(function()
		local ok, fehler = pcall(ablauf, sp, p, text)
		laeuft[sp] = nil
		if not ok then warn("[Blechduell] Fehler beim Einlösen eines Codes:", fehler) end
	end)
end

-- Beim Laden des Spielstands: Vermerke zu Codes, die lange vorbei sind, braucht niemand mehr
function L.flicken(p: any)
	if p.cd == nil then return end
	local neu: { [string]: number } = {}
	for id, bis in if type(p.cd) == "table" then p.cd else {} do
		if type(id) == "string" and type(bis) == "number" and bis + 2 * 86400 > os.time() then neu[id] = bis end
	end
	p.cd = if next(neu) then neu else nil
end

-- ---------- Besitzer-Menü ----------
local zahlen: { [string]: number } = {} -- id → vergebene Plätze, zuletzt gelesen
local geschaut = -1e9
local zustand = "" -- was die Seite über der Liste sagt: „laedt“, „fehler“ oder nichts
-- Liste für den Besitzer: geltende zuerst, darin nach Ende. nil = noch nie geladen
function L.uebersicht(): any
	if not lager then return { zustand = "ohne", codes = {} } end
	local aus = {}
	for wort, e in liste or {} do
		table.insert(aus, { w = wort, lohn = e.lohn, bis = e.bis, max = e.max, n = zahlen[e.id] or e.n, gilt = gilt(e), aus = e.aus == true })
	end
	table.sort(aus, function(x: any, y: any)
		if x.gilt ~= y.gilt then return x.gilt end
		return if x.bis == y.bis then x.w < y.w else x.bis < y.bis
	end)
	return { zustand = if liste then zustand else "laedt", codes = aus }
end
-- Neu laden, mit den Zählern. fertig() danach (dann geht das Profil neu hinaus)
function L.schau(fertig: () -> ())
	if not lager or os.clock() - geschaut < 15 then return end
	geschaut = os.clock()
	zustand = "laedt"
	task.spawn(function()
		geholt = -1e9
		local ok = holen()
		for _, e in table.clone(liste or {}) do
			local da, z = pcall(function() return lager:GetAsync("z" .. e.id) end)
			if da and type(z) == "table" and type(z.n) == "number" then zahlen[e.id] = z.n elseif not da then ok = false end
			if da and type(z) == "table" and not gilt(e) and type(z.o) == "table" and next(z.o) then -- vorbei: keine UserIds aufheben
				pcall(function()
					lager:UpdateAsync("z" .. e.id, function(alt: any): any
						if type(alt) ~= "table" then return nil end
						alt.o = {}
						return alt
					end)
				end)
			end
		end
		zustand = if ok then "" else "fehler"
		if not liste then geschaut = -1e9 end
		fertig()
	end)
end

local function anlegen(was: any): (string, boolean)
	local grund = Codes.grund(was.w)
	if grund then return grund, false end
	local wort = Codes.wort(was.w) :: string
	local lohn = Codes.lohn(was.lohn)
	if not lohn or not table.find(Codes.FRISTEN, was.frist) or not table.find(Codes.MENGEN, was.max) then return "Das geht so nicht.", false end
	local jetzt = os.time()
	local e: Eintrag = { id = string.format("%x%x", jetzt, math.random(1, 0xFFFFFF)), lohn = lohn.id, bis = Codes.ende(jetzt, was.frist), max = was.max, von = jetzt }
	-- Erst der Zähler, dann die Liste: So gibt es nie ein Wort ohne Zähler
	local ok = pcall(function()
		lager:UpdateAsync("z" .. e.id, function(): any return { n = 0, max = e.max, bis = e.bis, o = {} } end)
	end)
	local wie, weg, neu = "", {} :: { string }, nil :: any
	local nochmal = false -- das Wort stand schon einmal in der Liste
	if ok then
		ok = pcall(function()
			neu = lager:UpdateAsync("liste", function(roh: any): any
				wie = ""
				table.clear(weg)
				local l = sauber(roh)
				local alt = l[wort]
				if alt and alt.id == e.id then return l end -- (Antwort ging verloren, geschrieben war es schon)
				if alt and gilt(alt) then
					wie = "da"
					return nil
				end
				nochmal = alt ~= nil
				if alt then table.insert(weg, alt.id) end
				l[wort] = e
				-- Platz schaffen: Die ältesten vergangenen Codes fallen weg
				local alte, zahl = {}, 0
				for w, x in l do
					zahl += 1
					if not gilt(x) then table.insert(alte, w) end
				end
				table.sort(alte, function(x: string, y: string) return l[x].bis < l[y].bis end)
				for _, w in alte do
					if zahl <= L.HOECHSTENS then break end
					table.insert(weg, l[w].id)
					l[w] = nil
					zahl -= 1
				end
				if zahl > L.HOECHSTENS then
					wie = "voll"
					return nil
				end
				return l
			end)
		end)
	end
	if not ok or wie ~= "" then table.insert(weg, e.id) end
	if ok and wie == "" and neu then
		liste, geholt = sauber(neu), os.clock()
		zahlen[e.id] = 0
	elseif not ok then
		weg = {} -- ungewiss, ob das Wort doch in der Liste steht: Der Zähler bleibt dann besser liegen
		geholt, geschaut = -1e9, -1e9
	end
	for _, id in weg do pcall(function() lager:RemoveAsync("z" .. id) end) end
	if not ok then return "Speichern hat nicht geklappt. Schau in der Liste nach, ob der Code da ist.", false end
	if wie == "da" then return "Diesen Code gibt es schon. Beende ihn zuerst.", false end
	if wie == "voll" then return "Es laufen schon " .. L.HOECHSTENS .. " Codes. Beende zuerst einen.", false end
	return "Code angelegt. Er gilt bis zum " .. Codes.datum(e.bis) .. ", 24 Uhr Weltzeit." .. (if nochmal then " Das Wort gab es schon: Er zählt als neuer Code, auch wer es damals eingelöst hat, bekommt noch einmal etwas." else ""), true
end
local function beenden(wort: any): (string, boolean)
	local e = if type(wort) == "string" and liste then liste[wort] else nil
	if not e then return "Diesen Code gibt es nicht.", false end
	-- Erst der Zähler: Ab da löst ihn auch auf anderen Servern niemand mehr ein
	local ok = pcall(function()
		lager:UpdateAsync("z" .. e.id, function(z: any): any
			if type(z) ~= "table" then return nil end
			z.aus, z.o = true, {} -- die UserIds braucht jetzt niemand mehr
			if type(z.n) == "number" then zahlen[e.id] = z.n end
			return z
		end)
		lager:UpdateAsync("liste", function(roh: any): any
			local l = sauber(roh)
			if not l[wort] or l[wort].id ~= e.id then return nil end
			l[wort].aus = true
			l[wort].n = zahlen[e.id]
			return l
		end)
	end)
	if not ok then return "Beenden hat nicht geklappt. Versuch es gleich noch einmal.", false end
	e.aus = true
	return "Code beendet. Wer ihn schon eingelöst hat, behält alles.", true
end
-- Befehl aus dem Besitzer-Menü (wer das darf, prüft Spielstand.luau). antwort(Satz, geklappt) kommt etwas später
local besetzt = false
function L.befehl(was: string, wert: any, antwort: (string, boolean) -> ())
	if not lager then return antwort("Ohne Speicher gibt es keine Codes.", false) end
	if besetzt then return end
	besetzt = true
	task.spawn(function()
		local satz, geklappt = "Das geht so nicht.", false
		local ok, fehler = pcall(function()
			if was == "codeNeu" and type(wert) == "table" then satz, geklappt = anlegen(wert) elseif was == "codeAus" then satz, geklappt = beenden(wert) end
		end)
		besetzt = false
		if not ok then warn("[Blechduell] Fehler beim Verwalten der Codes:", fehler) end
		antwort(satz, geklappt)
	end)
end

return L
