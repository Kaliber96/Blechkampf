--!strict
-- Laden gegen Robux, Bindeglied zum Spielstand: was jemand trägt, was sein Menü sieht, was er darf. Spielstand.luau ruft nur die paar Haken hier.
--
-- Im Spielstand steht nie, dass ein Teil jemandem gehört. Dort steht nur der WUNSCH, es zu tragen (p.kw, je Art eine Nummer ab 1001; bei
-- Schildern heißt 0 „nicht zeigen“). Ob er es wirklich trägt, entscheidet jedes Mal Kauf.hat. Kommt der Kauf zurück, ist das Teil weg und
-- er trägt wieder, was er vorher anhatte: Die erspielten Sachen (p.skin, p.hut, p.aura, p.schuss) bleiben immer unberührt.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local RS = game:GetService("ReplicatedStorage")
local Verkauf = require(RS.Shared.Verkauf)
local Kaufteile = require(RS.Shared.Kaufteile)
local Zier: any = require(RS.Shared.Zier)
local Netz = require(RS.Shared.Netz)
local Kauf = require(script.Parent.Kauf)
local Kaufbeleg = require(script.Parent.Kaufbeleg)

local L = {}
L.FEUERWERK_PAUSE = 60 -- höchstens ein Feuerwerk je Minute auf diesem Server
L.FEUERWERK_BRAUCHT = 11.5 -- so lange muss die Lobby mindestens noch bleiben: Beginnt das Match, bricht es ab (F.DAUER in client/Feuerwerk.luau, dazu etwas Luft)
L.feuerwerkBis = -1e9 -- bis dahin brennt eines; Main.server.luau zieht den Matchstart so lange nicht vor

-- Hier hängt sich Main.server.luau ein
L.inLobby = nil :: ((sp: Player) -> boolean)? -- steht er gerade in der Lobby?
L.rest = nil :: (() -> number)? -- so viele Sekunden bleibt die Lobby noch stehen (unendlich, solange niemand abgestimmt hat)
-- … und hier Spielstand.luau
L.sagen = nil :: ((sp: Player, text: string, gut: boolean?) -> ())?
L.gespeichert = nil :: ((sp: Player) -> boolean)? -- ist der echte Stand da und wird gespeichert?

-- Wie die Art im Spielstand heißt (nur diese fünf gibt es auch erspielt)
local FELD: { [string]: string } = { skin = "skin", hut = "hut", aura = "aura", schuss = "schuss", effekt = "effekt" }
local BESITZ: { [string]: string } = { skin = "skins", hut = "huete", aura = "auren", schuss = "schuesse", effekt = "effekte" }

export type Kleid = { skin: number, hut: number, aura: number, schuss: number, effekt: number, schild: number }

-- ---------- Beim Laden ----------
function L.flicken(p: any)
	-- Eine Kaufteil-Nummer hat in den Feldern der erspielten Teile nichts verloren
	for art, feld in BESITZ do
		if type(p[feld]) == "table" then
			for k in p[feld] do
				local nr = tonumber(k)
				if nr and Kaufteile.ausLaden(nr) then p[feld][k] = nil end
			end
		end
		if Kaufteile.ausLaden(p[FELD[art]]) then p[FELD[art]] = 0 end
	end
	if p.kw ~= nil then
		local gut: { [string]: number } = {}
		if type(p.kw) == "table" then
			for _, art in Kaufteile.ARTEN do
				local nr = p.kw[art]
				if Kaufteile.kennung(art, nr) or (art == "schild" and nr == 0) then gut[art] = nr end
			end
		end
		p.kw = if next(gut) then gut else nil
	end
	Kaufbeleg.flicken(p)
end

-- ---------- Tragen ----------
local function kaufteil(sp: Player, p: any, art: string): number
	if not Verkauf.laden() then return 0 end
	local nr = p.kw and p.kw[art]
	if art == "schild" and nr == nil then
		-- Schilder zeigt man, sobald sie einem gehören, ohne etwas anzulegen
		for id, x in Kaufteile.TEILE do
			if x.art == "schild" and Kauf.hat(sp, id) then return x.nr end
		end
		return 0
	end
	local id = Kaufteile.kennung(art, nr)
	return if id and Kauf.hat(sp, id) then nr else 0
end
-- Was er gerade wirklich trägt (0 = nichts). Nur das hier an Figur, Mitspieler und Menü geben, nie p.skin oder p.hut
function L.kleid(sp: Player, p: any): Kleid
	local function nr(art: string): number
		local k = kaufteil(sp, p, art)
		if k > 0 then return k end
		if art == "aura" then return Zier.traegt(p, "a") elseif art == "schuss" then return Zier.traegt(p, "s") elseif art == "effekt" then return Zier.traegt(p, "e") end
		return if FELD[art] then p[FELD[art]] or 0 else 0
	end
	return { skin = nr("skin"), hut = nr("hut"), aura = nr("aura"), schuss = nr("schuss"), effekt = nr("effekt"), schild = nr("schild") }
end

local function wunsch(p: any, art: string, nr: number?)
	if nr == nil and not p.kw then return end
	p.kw = p.kw or {}
	p.kw[art] = nr
	if next(p.kw) == nil then p.kw = nil end
end
-- Effekt und Schild brauchen auch die Mitspieler: Sie stehen als Merkmal am Spieler (nur der Server kann es setzen)
-- Den Abschuss-Effekt gibt es auch erspielt, darum gilt das auch ohne Laden
function L.merkmale(sp: Player, p: any)
	local k = L.kleid(sp, p)
	for name, v in { KaufEffekt = k.effekt, KaufSchild = k.schild } :: { [string]: number } do
		local neu: number? = if v > 0 then v else nil
		if sp:GetAttribute(name) ~= neu then sp:SetAttribute(name, neu) end
	end
end

-- ---------- Profil für das Menü ----------
-- x = das fertige Paket; p bleibt unverändert, ergänzt werden Kopien
function L.profil(sp: Player, p: any, x: any)
	L.merkmale(sp, p)
	if not Verkauf.laden() then return end
	local k = L.kleid(sp, p)
	x.skin, x.hut, x.aura, x.schuss, x.effekt = k.skin, k.hut, k.aura, k.schuss, k.effekt
	local stand: { [string]: any } = {}
	for _, a in Verkauf.ARTIKEL do
		if a.id == "passplus" or not Verkauf.an(a.id) then continue end
		if a.art == "pass" then stand[a.id] = Kauf.stand(sp, a.id) else stand[a.id] = { s = "kaufen" } end
	end
	local hat: { [string]: boolean } = {}
	for id, t in Kaufteile.TEILE do
		if Kauf.hat(sp, id) then
			hat[id] = true
			local feld = BESITZ[t.art]
			if feld then
				if x[feld] == p[feld] then x[feld] = table.clone(p[feld]) end
				x[feld][tostring(t.nr)] = true
			end
		end
	end
	local vorrat: { [string]: number } = {}
	for _, a in Verkauf.ARTIKEL do
		if a.ware and Verkauf.an(a.id) then vorrat[a.ware.vorrat] = Kaufbeleg.vorrat(p, a.ware.vorrat) end
	end
	x.laden = { stand = stand, hat = hat, effekt = k.effekt, schild = k.schild, vorrat = vorrat }
end

-- ---------- Aktionen des Spielers (alles wird hier geprüft) ----------
local function sagen(sp: Player, text: string, gut: boolean?)
	local f = L.sagen
	if f then f(sp, text, gut) end
end
local function anlegen(sp: Player, p: any, id: string, an: boolean)
	local x = Kaufteile.teil(id)
	if not x or not Kauf.hat(sp, id) then return end
	if an then
		wunsch(p, x.art, x.nr)
	elseif (L.kleid(sp, p) :: any)[x.art] == x.nr then
		wunsch(p, x.art, if x.art == "schild" then 0 else nil)
	end
end
L.AKTION = {} :: { [string]: (sp: any, p: any, a: any, b: any) -> () }
-- Knopf „Kaufen“: Bezahlt wird im Fenster von Roblox, hier wird nur geprüft, ob es aufgehen darf
function L.AKTION.kaufWunsch(sp: any, p: any, id: any)
	local a = Verkauf.artikel(id)
	if not a or a.id == "passplus" or not Verkauf.an(a.id) then return end
	local ware = a.ware
	if ware then
		-- Ohne Speicher ließe sich der Kauf nicht festhalten: Dann gibt es auch kein Fenster
		local sicher = L.gespeichert
		if not sicher or not sicher(sp) then return sagen(sp, "Dein Spielstand lädt noch – versuch es gleich noch einmal.", false) end
		if Kaufbeleg.vorrat(p, ware.vorrat) + ware.menge > ware.hoechstens then return sagen(sp, "Dein Vorrat ist voll. Benutz erst welche davon.", false) end
		return Kauf.wunschProdukt(sp, a.id)
	end
	Kauf.wunsch(sp, function(text: string, gut: boolean) sagen(sp, text, gut) end, a.id)
end
-- Laden geöffnet: Vielleicht hat er etwas auf der Webseite gekauft
function L.AKTION.ladenSchau(sp: any)
	Kauf.ladenSchau(sp)
end
-- Gekauftes Teil anlegen (b = true) oder ablegen
function L.AKTION.kaufTeil(sp: any, p: any, id: any, an: any)
	if type(id) == "string" and type(an) == "boolean" then anlegen(sp, p, id, an) end
end
-- Ein Feuerwerk über der Lobby, für alle zu sehen. Bild und Ton baut der Spieler-Teil aus der Nachricht „feuerwerk“
local zuletzt = -1e9
function L.AKTION.feuerwerk(sp: any, p: any)
	if Kaufbeleg.vorrat(p, "feuerwerk") < 1 then return end
	local da = L.inLobby
	if not da or not da(sp) then return sagen(sp, "Feuerwerk gibt es nur in der Lobby.", false) end
	local rest = math.ceil(zuletzt + L.FEUERWERK_PAUSE - os.clock())
	if rest > 0 then return sagen(sp, "Gerade war schon ein Feuerwerk. Nächstes in " .. rest .. " s", false) end
	local bleibt = L.rest
	if bleibt and bleibt() < L.FEUERWERK_BRAUCHT then return sagen(sp, "Das Match beginnt gleich. Heb dir das Feuerwerk für die nächste Pause auf.", false) end
	if not Kaufbeleg.verbrauchen(p, "feuerwerk") then return end
	zuletzt = os.clock()
	L.feuerwerkBis = zuletzt + L.FEUERWERK_BRAUCHT
	Netz.holen("Effekt"):FireAllClients("feuerwerk", { u = sp.UserId })
end

-- Vor jeder Aktion von Spielstand.luau. true = hier erledigt: Skin, Hut, Aura oder Schuss mit einer Kaufteil-Nummer.
-- So eine Nummer darf nie in die Kasse für Coins geraten
local ART_ZIER: { [any]: string } = { a = "aura", s = "schuss", e = "effekt" }
function L.abfangen(sp: Player, p: any, was: string, a: any, b: any): boolean
	local art: string? = if was == "skin" or was == "hut" then was elseif was == "zier" then ART_ZIER[a] else nil
	local nr = if was == "zier" then b else a
	if not art or not Kaufteile.ausLaden(nr) then return false end
	local id = Kaufteile.kennung(art, nr)
	if id then anlegen(sp, p, id, true) end
	return true
end
-- Nach jeder Aktion: Hat er etwas Erspieltes angelegt (oder abgelegt), gilt wieder das. vor = Stand der fünf Felder davor
function L.merken(p: any): any
	return if p.kw then { skin = p.skin, hut = p.hut, aura = p.aura, schuss = p.schuss, effekt = p.effekt } else nil
end
function L.nachher(p: any, vor: any, was: string, a: any, b: any)
	if not vor or not p.kw then return end
	for art, feld in FELD do
		local gewaehlt = if was == "zier" then (if ART_ZIER[a] == art then b else nil) elseif was == art then a else nil
		if p[feld] ~= vor[art] or (gewaehlt ~= nil and p[feld] == gewaehlt) then wunsch(p, art, nil) end
	end
end

-- ---------- Neue Antwort von Roblox ----------
-- Gibt zurück, ob sich etwas am Aussehen geändert hat (dann zieht Main die Figur um)
function L.geklaert(sp: Player, p: any, neu: string?, id: string?): boolean
	local vor = L.letztes[p]
	local a = Verkauf.artikel(id)
	if a and a.id ~= "passplus" then
		if neu == "gekauft" then
			for _, t in a.teile do anlegen(sp, p, t, true) end -- frisch Gekauftes will man sehen
			sagen(sp, "Danke! Gekauft: " .. a.n .. ".")
		elseif neu == "probe" then
			sagen(sp, "Eine Gratis-Probe zählt hier nicht. Die Teile kommen, sobald sie dir gehören.", false)
		end
	end
	-- Was ihm sicher nicht (mehr) gehört, will er auch nicht mehr tragen: Kauft er es später wieder, legt er es selbst an
	for art, nr in table.clone(p.kw or {}) :: { [string]: number } do
		local t = Kaufteile.kennung(art, nr)
		if t and Kauf.sicherNicht(sp, t) then wunsch(p, art, nil) end
	end
	L.merkmale(sp, p)
	local k = L.kleid(sp, p)
	L.letztes[p] = k
	return not vor or vor.skin ~= k.skin or vor.hut ~= k.hut or vor.aura ~= k.aura or vor.schuss ~= k.schuss
end
L.letztes = setmetatable({}, { __mode = "k" }) :: any -- je Stand: das Kleid bei der letzten Antwort

return L
