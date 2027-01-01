--!strict
-- Alles, was es gegen Robux gibt. Nur hier stehen die Nummern, an keiner anderen Stelle.
--
-- NUMMER EINTRAGEN (Schritte in ROBLOX-SEITE.md, Abschnitt „Laden gegen Robux“):
--   1. Bei Roblox den Pass anlegen (art = "pass") oder das Produkt (art = "produkt"), dort auch den Preis eintragen.
--   2. Die Nummer hier in dieselbe Zeile schreiben, statt der 0. Dann neu hochladen.
-- 0 heißt aus: kein Knopf, kein Hinweis, keine Anfrage an Roblox. Sind alle 0, gibt es im Spiel keinen Laden.
-- Preise stehen nirgends im Spiel. Sie kommen von Roblox (je Land verschieden) und werden nur dort geändert, ohne neues Hochladen.
--
-- NICHT MEHR VERKAUFEN: angebot = false. Die Nummer bleibt stehen!
-- Wurde etwas einmal verkauft, darf dort nie wieder 0 oder eine andere Nummer stehen: Sonst verlieren alle Käufer ihre Teile, und bezahlte
-- Feuerwerke kämen nicht mehr an. Mit angebot = false sieht den Artikel nur noch, wer ihn hat.
--
-- Steht eine Nummer doppelt da oder ist sie keine ganze Zahl, bleibt jeder betroffene Artikel aus. Der Server schreibt den Grund ins Protokoll.
-- Keine Kampfvorteile, kein Zufall, keine Coins, Juwelen oder Kisten: „teile“ kennt nur feste Teile aus Kaufteile.luau.
local F: any = require(script.Parent.Fortschritt)
local Kaufteile = require(script.Parent.Kaufteile)

export type Artikel = {
	id: string, art: string, nummer: number, angebot: boolean, n: string, d: string, teile: { string },
	ware: { vorrat: string, menge: number, hoechstens: number }?, -- nur bei Produkten: so viele Stück kommen dazu; ab hoechstens − menge gibt es kein Kauffenster mehr
}
local V = {}

-- Die Reihenfolge hier ist die Reihenfolge im Laden. id nie ändern (steht im Kauf-Protokoll der Spieler).
V.ARTIKEL = {
	{ id = "fresh", art = "pass", nummer = 0, angebot = true, n = "Einsteiger-Satz „Frische Farbe“", d = "Drei Teile für den Anfang.", teile = { "skin_fresh", "hut_fresh", "schuss_fresh" } },
	{ id = "vip", art = "pass", nummer = 0, angebot = true, n = "VIP", d = "Ein Schild, eine Aura und eine Schussfarbe in Gold.", teile = { "schild_vip", "aura_vip", "schuss_vip" } },
	{ id = "night", art = "pass", nummer = 0, angebot = true, n = "Nachtschicht", d = "", teile = { "skin_night" } },
	{ id = "gear", art = "pass", nummer = 0, angebot = true, n = "Ausrüstung „Nachtschicht“", d = "Vier Teile, die zum Skin „Nachtschicht“ passen. Der Skin selbst ist nicht dabei.", teile = { "hut_lampe", "aura_warn", "schuss_amber", "effekt_aus" } },
	{ id = "amber", art = "pass", nummer = 0, angebot = true, n = "Signalbernstein", d = "", teile = { "schuss_amber" } },
	{ id = "lamp", art = "pass", nummer = 0, angebot = true, n = "Grubenlampe", d = "", teile = { "hut_lampe" } },
	{ id = "warn", art = "pass", nummer = 0, angebot = true, n = "Warnlichter", d = "", teile = { "aura_warn" } },
	{ id = "lightsout", art = "pass", nummer = 0, angebot = true, n = "Licht aus", d = "", teile = { "effekt_aus" } },
	{ id = "confetti", art = "pass", nummer = 0, angebot = true, n = "Konfettiknall", d = "", teile = { "effekt_konfetti" } },
	{ id = "feuerwerk", art = "produkt", nummer = 0, angebot = true, n = "Lobby-Feuerwerk (5 Stück)", d = "Ein Feuerwerk, das alle in der Lobby sehen.", teile = {}, ware = { vorrat = "feuerwerk", menge = 5, hoechstens = 15 } },
	-- „Pass+ für immer“ steht auf der Seite „Pass“, nicht im Laden. Er braucht zusätzlich den Schalter darunter.
	{ id = "passplus", art = "pass", nummer = 0, angebot = true, n = "Pass+ für immer", d = "", teile = {} },
} :: { Artikel }

-- SPERRE FÜR „PASS+ FÜR IMMER“: true = bleibt aus, auch wenn oben eine Nummer steht.
-- Grund: In der Pass+-Reihe liegen heute noch Coins und Kisten. Gegen Robux wäre das eine Zufallskiste auf einem Umweg, und die gibt es hier nie.
-- Erst wenn die Reihe nur noch feste Zierde enthält, darf hier false stehen. Pass+ gegen Coins oder Juwelen ist davon nicht betroffen.
V.PASS_PLUS_SPERRE = true :: boolean

-- ---------- Prüfen (einmal beim Start) ----------
local an: { [string]: boolean } = {}
local nachId: { [string]: Artikel } = {}
local nachNr: { [string]: { [number]: string } } = { pass = {}, produkt = {} }
V.fehler = {} :: { string } -- was an der Tabelle nicht stimmt; der Server schreibt es ins Protokoll, im Spiel steht davon nichts

function V.pruefen()
	table.clear(an)
	table.clear(nachId)
	table.clear(nachNr.pass)
	table.clear(nachNr.produkt)
	table.clear(V.fehler)
	local zahl: { [any]: number } = {}
	for _, a in V.ARTIKEL do
		if a.nummer ~= 0 and a.nummer == a.nummer then zahl[a.nummer] = (zahl[a.nummer] or 0) + 1 end
	end
	for _, a in V.ARTIKEL do
		local nr: any = a.nummer
		local grund: string? = nil
		if nachId[a.id] then
			grund = "die Kennung gibt es zweimal"
		elseif a.art ~= "pass" and a.art ~= "produkt" then
			grund = "art muss „pass“ oder „produkt“ sein"
		elseif type(nr) ~= "number" or nr ~= nr or nr < 0 or nr >= 2 ^ 53 or nr ~= math.floor(nr) then
			grund = "die Nummer ist keine ganze Zahl ab 1"
		elseif nr > 0 and zahl[nr] > 1 then
			grund = "die Nummer " .. string.format("%.0f", nr) .. " steht bei mehreren Artikeln"
		elseif a.art == "produkt" and not (a.ware and a.ware.menge > 0) then
			grund = "beim Produkt fehlt die Ware"
		else
			for _, t in a.teile do
				if not Kaufteile.teil(t) then grund = "das Teil „" .. t .. "“ gibt es nicht" end
			end
		end
		if not nachId[a.id] then nachId[a.id] = a end
		if grund then
			table.insert(V.fehler, "Artikel „" .. tostring(a.id) .. "“ bleibt aus: " .. grund)
		elseif nr > 0 and not (a.id == "passplus" and V.PASS_PLUS_SPERRE) then
			an[a.id] = true
			nachNr[a.art][nr] = a.id
		end
	end
	V.PASS_PLUS = if an.passplus then nachId.passplus.nummer else 0
end
V.PASS_PLUS = 0 :: number -- Nummer von „Pass+ für immer“, 0 = aus (wird aus der Tabelle gefüllt)
V.pruefen()

-- ---------- Fragen an die Tabelle ----------
-- Ist der Artikel eingeschaltet (Nummer da und gültig)? Dann zählt der Besitz. Ohne id: „Pass+ für immer“
function V.an(id: string?): boolean
	return an[id or "passplus"] == true
end
-- Darf man ihn gerade kaufen?
function V.angeboten(id: string): boolean
	return an[id] == true and nachId[id].angebot ~= false
end
function V.artikel(id: any): Artikel?
	return if type(id) == "string" then nachId[id] else nil
end
-- Kennung zu einer Nummer von Roblox; nil = unbekannt oder ausgeschaltet
function V.vonNummer(art: string, nr: any): string?
	return if type(nr) == "number" and nachNr[art] then nachNr[art][nr] else nil
end
-- Gibt es die Laden-Seite? (irgendein Artikel außer Pass+ ist eingeschaltet)
function V.laden(): boolean
	for id in an do
		if id ~= "passplus" then return true end
	end
	return false
end
-- Wird irgendetwas gegen Robux verkauft? Dann darf nirgends stehen, dass man nie mit echtem Geld bezahlt
function V.verkauft(): boolean
	return next(an) ~= nil
end

-- ---------- Pass+ für immer ----------
-- Fester Gegenwert statt einer Kiste, für Käufer, denen Roblox bezahlten Zufall nicht erlaubt: genau der Preis, den diese Kiste sonst
-- in Coins kostet. Er steht schon vorher auf der Leiste. Alles andere bleibt, wie es ist.
function V.ohneZufall(r: any): any
	local wert = if r and r.k == "box" then F.KISTEN_PREIS[r.b] else nil
	return if wert then { k = "c", v = wert * (r.n or 1) } else r
end

-- Was die Pass+-Reihe einer ganzen Saison enthält (für die Karte vor dem Kauf). ohneZufall = Fassung ohne Kisten, saison = welche (fehlt sie: heute)
export type Inhalt = { stufen: number, coins: number, juwelen: number, kisten: number, skin: number?, ersatz: number }
function V.inhalt(ohneZufall: boolean?, saison: string?): Inhalt
	local s: Inhalt = { stufen = F.D.PASS.stufen, coins = 0, juwelen = 0, kisten = 0, skin = nil, ersatz = 0 }
	for n = 1, s.stufen do
		local r = F.passLohn("p", n, nil, saison)
		if ohneZufall then r = V.ohneZufall(r) end
		if r.k == "c" then
			s.coins += r.v
		elseif r.k == "gem" then
			s.juwelen += r.v
		elseif r.k == "box" then
			s.kisten += r.n or 1
		elseif r.k == "i" then
			s.skin = r.i
			s.ersatz = if r.ersatz then r.ersatz.v else 0
		end
	end
	return s
end

return V
