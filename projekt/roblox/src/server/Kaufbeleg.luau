--!strict
-- Mehrfach kaufbare Produkte gegen Robux (heute nur das Lobby-Feuerwerk): die eine Stelle, die Kaufbestätigungen von Roblox annimmt.
--
-- So kommt jeder Kauf genau einmal an:
--   1. Roblox meldet den Kauf mit einer Kaufnummer (PurchaseId). Dieselbe Meldung kann mehrmals kommen, auch auf einem anderen Server.
--   2. Ware (p.kv) und Kaufnummer (p.kb) kommen zusammen in den Spielstand und werden in EINEM Vorgang gespeichert. Beides oder keines.
--   3. Erst wenn das wirklich im Speicher steht, bekommt Roblox „erledigt“. Sonst „noch nicht“: Roblox meldet sich dann wieder.
--   4. Steht die Kaufnummer schon im Spielstand, gibt es nichts noch einmal, nur die Bestätigung.
-- Stürzt der Server zwischen 2 und 3 ab, ist die Ware da und die nächste Meldung wird nur bestätigt. Geht das Speichern schief, ist beides weg
-- und die nächste Meldung liefert. Bis zum Speichern lässt sich die Ware nicht benutzen (B.vorrat).
-- Kommt die Meldung, bevor der Spielstand da ist (nach einem Absturz lädt er bis zu 18 s), merkt sich der Server den Beleg und liefert, sobald er da
-- ist (B.da). Roblox fragt sonst vielleicht erst beim nächsten Besuch wieder.
-- Der Empfänger ist IMMER angemeldet, auch bei Nummer 0: Ohne Empfänger hakt Roblox einen Kauf von selbst ab, und bezahlte Ware käme nie an.
--
-- p.kb ist zugleich das Protokoll für Rückgaben: je Kaufnummer a = Artikel, n = Stück, r = bezahlte Robux, t = Zeit, s = Besuch.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Verkauf = require(RS.Shared.Verkauf)

local B = {}
B.LADEN = 5 -- so lange wird auf den Spielstand gewartet (Sekunden)
B.FRIST = 9 -- so lange auf das Speichern; Roblox erwartet die Antwort nach wenigen Sekunden
-- Alte Kaufnummern gehen erst weg, wenn alles zusammenkommt: über 200 gemerkt, älter als ein halbes Jahr und seither mindestens dreimal wieder
-- hier gewesen, ohne dass Roblox sie noch einmal gemeldet hätte (offene Käufe meldet Roblox bei jedem Besuch neu)
B.HOECHSTENS, B.ALTER, B.BESUCHE = 200, 180 * 86400, 3

-- Das bringt Spielstand.luau mit
export type Kasse = {
	von: (Player) -> any, -- laufender Stand
	gespeichert: (Player) -> boolean, -- gehört der Stand diesem Server?
	speichern: (Player) -> boolean, -- true: steht jetzt im Speicher
	geliefert: (Player, string) -> (), -- Ware ist da und gespeichert: Bescheid sagen, Profil schicken
}
local kasse: Kasse? = nil

-- Je Stand: Kaufnummern, die noch nicht im Speicher stehen
local offen: { [any]: { [string]: { sp: Player, id: string } } } = setmetatable({}, { __mode = "k" }) :: any
local wartend: { [Player]: { [string]: any } } = setmetatable({}, { __mode = "k" }) :: any -- Belege, für die der Spielstand noch fehlte
local laeuft: { [string]: boolean } = {} -- diese Kaufnummern werden gerade bearbeitet

-- ---------- Haken für Spielstand.speichern ----------
-- Welche offenen Kaufnummern gehen mit diesem Schreiben mit? (gerufen, während der Speicher den Stand übernimmt)
function B.mitgeschrieben(p: any): { string }
	local l = {}
	for nr in offen[p] or {} do table.insert(l, nr) end
	return l
end
-- … und das Schreiben hat geklappt. Hier, und nur hier, kommt der Bescheid an den Käufer: einmal je Kauf, egal welches Speichern ihn mitgenommen hat
function B.geschrieben(p: any, nummern: { string })
	local o, k = offen[p], kasse
	if not o then return end
	local da: { { sp: Player, id: string } } = {}
	for _, nr in nummern do
		if o[nr] then table.insert(da, o[nr]) end
		o[nr] = nil
	end
	if next(o) == nil then offen[p] = nil end
	for _, x in da do
		if k and x.sp.Parent and k.von(x.sp) == p then task.spawn(k.geliefert, x.sp, x.id) end
	end
end

-- ---------- Vorrat ----------
local function ganz(v: any): number
	return if type(v) == "number" and v == v and v > 0 and v < 1e12 then math.floor(v) else 0
end
-- So viel hat er wirklich: Was noch nicht gespeichert ist, zählt nicht mit
function B.vorrat(p: any, was: string): number
	local n = if type(p.kv) == "table" then ganz(p.kv[was]) else 0
	for nr in offen[p] or {} do
		local x = p.kb and p.kb[nr]
		local a = x and Verkauf.artikel(x.a)
		if a and a.ware and a.ware.vorrat == was then n -= ganz(x.n) end
	end
	return math.max(0, n)
end
function B.verbrauchen(p: any, was: string): boolean
	if B.vorrat(p, was) < 1 then return false end
	p.kv[was] -= 1
	return true
end

-- Beschädigte Felder reparieren und sehr alte Kaufnummern vergessen (beim Laden)
function B.flicken(p: any)
	if type(p.kv) ~= "table" then p.kv = nil else
		for k, v in p.kv do
			if type(k) ~= "string" then p.kv[k] = nil else p.kv[k] = ganz(v) end
		end
	end
	if type(p.kb) ~= "table" then
		p.kb = nil
		return
	end
	local zahl, alt = 0, {}
	local jetzt, besuch = os.time(), tonumber(p.sn) or 0
	for nr, x in p.kb do
		zahl += 1
		-- Ein beschädigter Eintrag bleibt als Kaufnummer stehen: Lieber eine Zeile zu viel als eine Ware doppelt
		if type(x) ~= "table" then
			p.kb[nr] = { a = "?", n = 0, r = 0, t = jetzt, s = besuch }
		elseif jetzt - ganz(x.t) > B.ALTER and besuch - ganz(x.s) >= B.BESUCHE then
			table.insert(alt, nr)
		end
	end
	table.sort(alt, function(a: any, b: any): boolean return ganz(p.kb[a].t) < ganz(p.kb[b].t) end)
	for _, nr in alt do
		if zahl <= B.HOECHSTENS then break end
		p.kb[nr] = nil
		zahl -= 1
	end
end

-- ---------- Annehmen ----------
local function warteBis(sek: number, fertig: () -> boolean): boolean
	local bis = os.clock() + sek
	while not fertig() do
		if os.clock() >= bis then return false end
		task.wait(0.1)
	end
	return true
end

-- true = Roblox darf den Kauf abhaken
local function annehmen(beleg: any): boolean
	local k = kasse
	if not k or type(beleg) ~= "table" then return false end
	local nr: any = beleg.PurchaseId
	if type(nr) ~= "string" or nr == "" then return false end
	local id = Verkauf.vonNummer("produkt", beleg.ProductId)
	local a = Verkauf.artikel(id)
	local ware = a and a.ware
	if not id or not ware then
		-- Nie bestätigen, was hier niemand kennt: Der Kauf bleibt offen, und sobald die Nummer in Verkauf.luau steht, kommt die Ware
		warn("[Blechduell] Kauf mit unbekannter Produkt-Nummer:", tostring(beleg.ProductId))
		return false
	end
	-- (auch ein Produkt, das nicht mehr angeboten wird, wird noch geliefert)
	local function spieler(): Player? return Players:GetPlayerByUserId(beleg.PlayerId) end
	if not spieler() then return false end
	if not warteBis(B.LADEN, function(): boolean
		local s = spieler()
		return s == nil or (k.von(s) ~= nil and k.gespeichert(s))
	end) then
		local s = spieler()
		if s then
			wartend[s] = wartend[s] or {}
			wartend[s][nr] = beleg
		end
		return false
	end
	local sp = spieler()
	local p = if sp then k.von(sp) else nil
	if not sp or not p or not k.gespeichert(sp) then return false end
	p.kb = p.kb or {}
	local da = p.kb[nr]
	if da and not (offen[p] and offen[p][nr]) then
		da.s = tonumber(p.sn) or 0 -- noch einmal gemeldet: Die Nummer wird länger aufgehoben
		return true
	end
	if not da then
		-- Ware und Kaufnummer: ab hier unteilbar, dazwischen wartet nichts
		p.kv = p.kv or {}
		p.kv[ware.vorrat] = ganz(p.kv[ware.vorrat]) + ware.menge
		p.kb[nr] = { a = id, n = ware.menge, r = ganz(beleg.CurrencySpent), t = os.time(), s = tonumber(p.sn) or 0 }
		offen[p] = offen[p] or {}
		offen[p][nr] = { sp = sp, id = id }
	end
	local fertig = false
	task.spawn(function()
		k.speichern(sp)
		fertig = true
	end)
	-- Nicht das Ende des Aufrufs zählt, sondern dass die Nummer wirklich im Speicher steht (vielleicht hat sie ein anderes Speichern mitgenommen)
	local function sicher(): boolean return not (offen[p] and offen[p][nr]) end
	warteBis(B.FRIST, function(): boolean return fertig or sicher() end)
	return sicher()
end
-- Kommt dieselbe Kaufnummer noch einmal, während die erste Meldung läuft, wartet die zweite nicht mit: „noch nicht“, Roblox fragt wieder
function B.annehmen(beleg: any): boolean
	local nr: any = if type(beleg) == "table" then beleg.PurchaseId else nil
	if type(nr) ~= "string" or laeuft[nr] then return false end
	laeuft[nr] = true
	local ok, erg = pcall(annehmen, beleg)
	laeuft[nr] = nil
	if not ok then warn("[Blechduell] Kaufbestätigung fehlgeschlagen:", erg) end
	return ok and erg == true
end

-- Der Spielstand dieses Spielers ist jetzt da und wird gespeichert (Spielstand.luau): die Belege nachholen, die darauf warten mussten.
-- Doppelt wird dabei nichts, die Kaufnummer steht im Stand. Meldet Roblox denselben Kauf später noch einmal, wird nur bestätigt
function B.da(sp: Player)
	local l = wartend[sp]
	if not l then return end
	wartend[sp] = nil
	for _, beleg in l do task.spawn(B.annehmen, beleg) end
end

function B.start(k: Kasse)
	kasse = k
	-- Der heutige Weg von Roblox; eine Funktion für alle Produkte. Fehlt er (älterer Client in Studio), gilt der frühere
	local ok = pcall(function()
		(MarketplaceService :: any):BindReceiptHandler((Enum :: any).ReceiptType.DeveloperProduct, function(beleg: any): any
			return if B.annehmen(beleg) then (Enum :: any).ReceiptDecision.Processed else (Enum :: any).ReceiptDecision.NotProcessedYet
		end)
	end)
	if not ok then
		(MarketplaceService :: any).ProcessReceipt = function(beleg: any): any
			return if B.annehmen(beleg) then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
		end
	end
end

return B
