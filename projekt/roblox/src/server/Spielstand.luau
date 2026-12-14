--!nolint ImplicitReturn
-- Spielstand je Spieler (Coins, XP, Waffen, Aufsätze, Skins, Zähler). Liegt bei Roblox (DataStore).
-- In Roblox Studio ohne „API-Dienste“ gibt es keinen Speicher – dann gilt der Stand nur für diese Sitzung.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local R = require(RS.Shared.Regeln)
local Netz = require(RS.Shared.Netz)

local S = {}
local NAME = "Blechduell_v1"
local lager: DataStore? = nil
do
	local ok, ds = pcall(function()
		return DataStoreService:GetDataStore(NAME)
	end)
	if ok then lager = ds else warn("[Blechduell] Kein Speicher verfügbar – Spielstand nur für diese Sitzung:", ds) end
end

local staende: { [Player]: any } = {}
local geladen: { [Player]: boolean } = {}

local function neu()
	return {
		v = 1, coins = 500, gems = 0, xp = 0,
		wf = { blaster = true }, -- gekaufte Waffen
		auf = {}, -- gekaufte Aufsätze: auf[Waffen-id][Platz] = {Stufe=true}
		wp = { 1, 0, 0, 0, 0, 0, 0 }, -- gewählt: Waffe, Visier, Lauf, Magazin, Griff, Weste, Helm
		weste = {}, helm = {}, skins = { ["0"] = true }, skin = 0,
		st = { kills = 0, wins = 0, matches = 0, hs = 0, dmg = 0, zmK = 0, zmBest = 0, bestS = 0, tode = 0 },
		ach = {}, dly = -1,
	}
end

local function flicken(p: any)
	local n: any = neu()
	if type(p) ~= "table" then return n end
	for k, v in n do
		if p[k] == nil or type(p[k]) ~= type(v) then p[k] = v end
	end
	for k, v in n.st do
		if type(p.st[k]) ~= "number" then p.st[k] = v end
	end
	p.wf.blaster = true
	p.skins["0"] = true
	p.coins = math.max(0, math.floor(p.coins))
	p.xp = math.max(0, math.floor(p.xp))
	if type(p.wp[1]) ~= "number" or not D.WAFFEN[p.wp[1]] or D.WAFFEN[p.wp[1]].gg then p.wp = n.wp end
	for i = 1, 7 do
		if type(p.wp[i]) ~= "number" then p.wp[i] = if i == 1 then 1 else 0 end
	end
	return p
end

function S.laden(sp: Player)
	local daten = nil
	if lager then
		for versuch = 1, 3 do
			local ok, erg = pcall(function()
				return (lager :: DataStore):GetAsync("u" .. sp.UserId)
			end)
			if ok then
				daten = erg
				geladen[sp] = true
				break
			end
			warn("[Blechduell] Laden fehlgeschlagen (Versuch " .. versuch .. "):", erg)
			task.wait(1.5)
		end
	end
	if not sp.Parent then return end
	staende[sp] = flicken(daten)
	S.senden(sp)
end

function S.speichern(sp: Player)
	local p = staende[sp]
	-- Nur speichern, wenn das Laden geklappt hat – sonst würde ein leerer Stand den echten überschreiben
	if not p or not lager or not geladen[sp] then return end
	local ok, f = pcall(function()
		(lager :: DataStore):SetAsync("u" .. sp.UserId, p)
	end)
	if not ok then warn("[Blechduell] Speichern fehlgeschlagen:", f) end
end

function S.von(sp: Player)
	return staende[sp]
end

function S.level(sp: Player): number
	local p = staende[sp]
	return if p then (R.level(p.xp)) else 1
end

-- Sicht des Spielers auf seinen Stand (alles, was das Menü braucht)
function S.senden(sp: Player)
	local p = staende[sp]
	if not p then return end
	local l, cur, need = R.level(p.xp)
	Netz.holen("Profil"):FireClient(sp, {
		coins = p.coins, gems = p.gems, xp = p.xp, level = l, cur = cur, need = need, rang = R.rang(l).n, rangFarbe = R.rang(l).c,
		wf = p.wf, auf = p.auf, wp = p.wp, weste = p.weste, helm = p.helm, skins = p.skins, skin = p.skin, st = p.st, ach = p.ach,
		daily = if l >= R.DAILY_LEVEL then R.dailyCode(os.time()) else nil, dailyDa = p.dly == R.tagNr(os.time()),
	})
end

local function sagen(sp: Player, text: string, gut: boolean?)
	Netz.holen("Meldung"):FireClient(sp, text, gut ~= false)
end

-- Erfolge prüfen: jeder genau einmal
function S.erfolge(sp: Player)
	local p = staende[sp]
	if not p then return end
	local l = R.level(p.xp)
	for _, a in D.ERFOLGE do
		if not p.ach[a.id] then
			local wert = if a.k == "lvl" then l else (p.st[a.k] or 0)
			if wert >= a.v then
				p.ach[a.id] = true
				p.coins += a.c
				p.gems += a.g
				sagen(sp, "Erfolg: " .. a.n .. "  (+" .. a.c .. " Coins)")
			end
		end
	end
end

-- XP gutschreiben; Level-Aufstiege geben Coins wie im Browser-Spiel
function S.xpGeben(sp: Player, xp: number): number
	local p = staende[sp]
	if not p then return 0 end
	local vor = R.level(p.xp)
	p.xp = math.min(R.xpMax(), p.xp + math.max(0, math.floor(xp)))
	local nach = R.level(p.xp)
	local extra = 0
	for l = vor + 1, nach do
		extra += R.levelCoins(l)
	end
	p.coins += extra
	if nach > vor then sagen(sp, "Level " .. nach .. " erreicht!  (+" .. extra .. " Coins)") end
	return extra
end

local AKTION = {}

function AKTION.waffeKaufen(sp: any, p: any, wi: any)
	local W = D.WAFFEN[wi]
	if not W or W.gg then return end
	if p.wf[W.id] then return sagen(sp, W.n .. " gehört dir schon.", false) end
	if S.level(sp) < W.lv then return sagen(sp, W.n .. " gibt es ab Level " .. W.lv .. ".", false) end
	if p.coins < W.p then return sagen(sp, "Zu wenig Coins (" .. W.p .. " nötig).", false) end
	p.coins -= W.p
	p.wf[W.id] = true
	p.wp = { wi, 0, 0, 0, 0, p.wp[6], p.wp[7] }
	sagen(sp, W.n .. " gekauft und ausgerüstet.")
end

function AKTION.waffeNehmen(sp: any, p: any, wi: any)
	local W = D.WAFFEN[wi]
	if not W or W.gg or not p.wf[W.id] then return end
	local a = p.wahl and p.wahl[W.id] or { 0, 0, 0, 0 }
	p.wp = { wi, a[1], a[2], a[3], a[4], p.wp[6], p.wp[7] }
end

-- Aufsatz kaufen oder anlegen: platzNr 1–4, stufe 0–3 (0 = Standard)
function AKTION.aufsatz(sp: any, p: any, platzNr: any, stufe: any)
	local platz = D.AUFSATZ_PLATZ[platzNr]
	local wi = p.wp[1]
	local W = D.WAFFEN[wi]
	if not platz or type(stufe) ~= "number" or not D.AUFSATZ[platz][stufe + 1] then return end
	if W.m == "blaster" and stufe > 0 then return sagen(sp, "Der Blaster hat keine Aufsätze.", false) end
	local a = D.AUFSATZ[platz][stufe + 1]
	p.auf[W.id] = p.auf[W.id] or {}
	p.auf[W.id][platz] = p.auf[W.id][platz] or {}
	local hat = stufe == 0 or p.auf[W.id][platz][tostring(stufe)]
	if not hat then
		local preis = R.aufsatzPreis(wi, platz, stufe)
		if S.level(sp) < (a.lv or 0) then return sagen(sp, a.n .. " gibt es ab Level " .. a.lv .. ".", false) end
		if p.coins < preis then return sagen(sp, "Zu wenig Coins (" .. preis .. " nötig).", false) end
		p.coins -= preis
		p.auf[W.id][platz][tostring(stufe)] = true
		sagen(sp, a.n .. " gekauft.")
	end
	p.wp[platzNr + 1] = stufe
	p.wahl = p.wahl or {}
	p.wahl[W.id] = { p.wp[2], p.wp[3], p.wp[4], p.wp[5] }
end

local function schutz(sp: any, p: any, liste: any, feld: any, platz: any, stufe: any, name: any)
	local v = liste[stufe + 1]
	if not v then return end
	if stufe > 0 and not p[feld][tostring(stufe)] then
		if S.level(sp) < (v.lv or 0) then return sagen(sp, v.n .. " gibt es ab Level " .. v.lv .. ".", false) end
		if p.coins < (v.p or 0) then return sagen(sp, "Zu wenig Coins (" .. v.p .. " nötig).", false) end
		p.coins -= v.p
		p[feld][tostring(stufe)] = true
		sagen(sp, v.n .. " gekauft.")
	end
	p.wp[platz] = stufe
end

function AKTION.weste(sp: any, p: any, stufe: any)
	if type(stufe) == "number" then schutz(sp, p, D.WESTE, "weste", 6, stufe, "Weste") end
end

function AKTION.helm(sp: any, p: any, stufe: any)
	if type(stufe) == "number" then schutz(sp, p, D.HELM, "helm", 7, stufe, "Helm") end
end

-- Skins: Preis steigt mit der Stelle in der Liste (200 bis 5.000 Coins). Prestige-Skins gibt es hier nicht.
function S.skinPreis(i: number): number
	return if i == 0 then 0 else math.min(5000, 200 + i * 120)
end

function AKTION.skin(sp: any, p: any, i: any)
	local s = type(i) == "number" and D.SKINS[i + 1]
	if not s or s.bp then return end
	if not p.skins[tostring(i)] then
		local preis = S.skinPreis(i)
		if p.coins < preis then return sagen(sp, "Zu wenig Coins (" .. preis .. " nötig).", false) end
		p.coins -= preis
		p.skins[tostring(i)] = true
		sagen(sp, "Skin „" .. s.n .. "“ gekauft.")
	end
	p.skin = i
end

function AKTION.code(sp: any, p: any, text: any)
	if type(text) ~= "string" or #text > 40 then return end
	local heute = R.tagNr(os.time())
	if R.codeNorm(text) ~= R.dailyCode(os.time()) then return sagen(sp, "Falscher Code", false) end
	if S.level(sp) < R.DAILY_LEVEL then return sagen(sp, "Den Daily-Code gibt es ab Level " .. R.DAILY_LEVEL .. ".", false) end
	if p.dly == heute then return sagen(sp, "Den Daily-Code hast du heute schon eingelöst.", false) end
	p.dly = heute
	p.coins += R.DAILY_COINS
	sagen(sp, "Daily-Code eingelöst: +" .. R.DAILY_COINS .. " Coins")
end

-- Anfrage eines Spielers. Alles wird hier geprüft – der Spieler kann sich nichts selbst gutschreiben.
function S.aktion(sp: Player, was: string, a: any, b: any): boolean
	local p = staende[sp]
	local f = AKTION[was]
	if not p or not f then return false end
	if type(a) == "number" then a = math.floor(a) end
	if type(b) == "number" then b = math.floor(b) end
	f(sp, p, a, b)
	S.senden(sp)
	return true
end

function S.start()
	Players.PlayerRemoving:Connect(function(sp: any)
		S.speichern(sp)
		staende[sp] = nil
		geladen[sp] = nil
	end)
	game:BindToClose(function()
		for _, sp in Players:GetPlayers() do
			S.speichern(sp)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(120)
			for _, sp in Players:GetPlayers() do
				task.spawn(S.speichern, sp)
			end
		end
	end)
end

return S
