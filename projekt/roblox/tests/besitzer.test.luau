-- ===== Besitzer-Menü (wird von tests/besitzer.sh über tests/spielstand.sh gestartet) =====
local F, R, D = geladen["shared/Fortschritt"], geladen["shared/Regeln"], geladen["shared/Daten"]
local Zier, MD = geladen["shared/Zier"], geladen["shared/ModellDaten"]
local Gui, Bestenliste, Besitzer = geladen["client/Gui"], geladen["server/Bestenliste"], geladen["server/Besitzer"]
local Sp = game:GetService("Players")
local Aktion = geladen["shared/Netz"].holen("Aktion")
local spiel: any = M.game
local function gehoert(nr: number, art: any?)
	spiel._p.CreatorId, spiel._p.CreatorType = nr, art or M.Enum.CreatorType.User
end
gehoert(0)
local function kommt(name: string, id: number): any
	local s = M.spieler(name, id)
	Sp.PlayerAdded:Fire(s)
	M.lauf(0.1)
	return s
end
local function geht(s: any)
	Sp.PlayerRemoving:Fire(s)
	s.Parent = nil
	M.lauf(0.1)
end
-- Genau der Weg, den auch ein Schummler nähme: die Leitung vom Spieler zum Server
local function schickt(s: any, ...)
	Aktion.OnServerEvent:Fire(s, ...)
	M.lauf(0.06)
end
-- Inhalt eines Standes als Text (Reihenfolge fest), ohne Sitzungs-Felder und ohne das, was der Server von selbst nachträgt
local function abdruck(p: any): string
	local function js(v: any): string
		if type(v) ~= "table" then return tostring(v) end
		local k = {}
		for n in v do table.insert(k, n) end
		table.sort(k, function(a, b) return tostring(a) < tostring(b) end)
		local t = {}
		for _, n in k do table.insert(t, tostring(n) .. "=" .. js(v[n])) end
		return "{" .. table.concat(t, ",") .. "}"
	end
	local q = {}
	for k, v in p do
		if k ~= "sitz" and k ~= "sn" and k ~= "bs" and k ~= "bsv" then q[k] = v end
	end
	return js(q)
end
local BEFEHLE: { { any } } = { { "coins", 1000000 }, { "juwelen", 10000 }, { "level", 100 }, { "kisten", "t" }, { "alles" }, { "neuling" }, { "zurueck" }, { "lernen", false }, { "lernenWeg" } }

-- 1) Fremde bekommen nichts, egal wem das Spiel gehört
do
	local s = kommt("Fremder", 3001)
	local p = Spielstand.von(s)
	local vor = abdruck(p)
	local durch = {}
	for _, f in { { 0 }, { 3002 }, { 3001, M.Enum.CreatorType.Group } } do
		gehoert(f[1], f[2])
		for _, b in BEFEHLE do
			schickt(s, "besitzer", b[1], b[2])
			if abdruck(p) ~= vor or p.bs or p.bsv or not Besitzer.lernen().an then table.insert(durch, tostring(f[1]) .. "/" .. b[1]) end
		end
	end
	pruefe("Fremde: Keiner der neun Befehle ändert etwas, auch nicht bei Besitzer 0 oder wenn die Nummer einer Gruppe gehört", #durch == 0, table.concat(durch, ", "))
	local profil: any = nil
	local echt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(r: any, an: any, ...)
		if r.Name == "Profil" and an == s then profil = ... end
		return echt(r, an, ...)
	end
	gehoert(3002)
	Spielstand.senden(s)
	pruefe("Fremde: Das Profil verrät nichts vom Besitzer-Menü", profil ~= nil and profil.besitzer == nil and profil.besitzerAktiv == nil)
	gehoert(3001)
	Spielstand.senden(s)
	pruefe("Besitzer: Das Profil schaltet das Menü frei", profil.besitzer == true and profil.besitzerAktiv == false)
	M.meta.METH.FireClient = echt
	geht(s)
	fehlerZeigen("Fremde")
end

-- 2) Der Besitzer: jeder Befehl wirkt, Unsinn nicht, der echte Stand kommt genau zurück
do
	gehoert(3010)
	local s = kommt("Chef", 3010)
	local p = Spielstand.von(s)
	p.coins, p.gems, p.xp, p.st.kills = 1234, 56, 3000, 77
	p.skins["4"], p.skin = true, 4
	p.ein.mu, p.sprache = 1, "de"
	schickt(s, "einstellung", "mu", 1) -- längst geschaffte „erste Schritte“ zahlt der Server bei der ersten Anfrage aus: das zuerst abwarten
	p.coins = 1234
	Spielstand.senden(s)
	local vor = abdruck(p)
	local durch = {}
	for _, x in { { "coins", 5 }, { "coins", -10000 }, { "coins", 0 / 0 }, { "coins", math.huge }, { "coins", "10000" }, { "coins", {} }, { "coins" }, { "level", 101 }, { "level", 0 }, { "kisten", "x" }, { "kisten", 1 }, { 7, 7 }, { {}, 1 }, { "HOECHSTENS" }, {}, { "zurueck" } } :: { { any } } do
		schickt(s, "besitzer", x[1], x[2])
		if abdruck(p) ~= vor or p.bs or p.bsv then table.insert(durch, tostring(x[1]) .. " " .. tostring(x[2])) end
	end
	pruefe("Unsinn vom Besitzer: krumme, negative, unendliche Beträge und Unbekanntes ändern nichts und legen nichts beiseite", #durch == 0, table.concat(durch, ", "))
	fehlerZeigen("Unsinn")
	schickt(s, "besitzer", "coins", 100000)
	schickt(s, "besitzer", "juwelen", 1000)
	schickt(s, "besitzer", "kisten", "m")
	pruefe("Coins, Juwelen, Kisten kommen genau an; der echte Stand liegt beiseite", p.coins == 101234 and p.gems == 1056 and p.boxes.m == 10 and p.bs == true and p.bsv.coins == 1234 and p.bsv.boxes.m == 0, p.coins .. " / " .. p.gems .. " / " .. p.boxes.m)
	local stufen = {}
	for _, l in Besitzer.WERTE.level do
		schickt(s, "besitzer", "level", l)
		if (R.level(p.xp)) ~= l then table.insert(stufen, l .. " → " .. (R.level(p.xp))) end
	end
	pruefe("Level 1, 25, 50 und 100 treffen genau, auf und ab", #stufen == 0 and p.xp <= R.xpMax(), table.concat(stufen, ", "))
	schickt(s, "besitzer", "alles")
	local fehlt = {}
	for i = 1, #D.SKINS do if not p.skins[tostring(i - 1)] then table.insert(fehlt, "Skin " .. i) end end
	for i in MD.HUETE do if not p.huete[tostring(i)] then table.insert(fehlt, "Hut " .. i) end end
	for i = 1, #Zier.AUREN do if not Zier.hat(p, "a", i) then table.insert(fehlt, "Aura " .. i) end end
	for i = 1, #Zier.SCHUESSE do if not Zier.hat(p, "s", i) then table.insert(fehlt, "Schuss " .. i) end end
	for _, W in D.WAFFEN do if not W.gg and not p.wf[W.id] then table.insert(fehlt, W.n) end end
	pruefe("„Alles freischalten“: jeder Skin, Hut, jede Aura, Schussfarbe und Waffe gehört dem Besitzer", #fehlt == 0 and p.bp.own == true, #fehlt .. " fehlen: " .. table.concat(fehlt, ", ", 1, math.min(5, #fehlt)))
	-- freigeschaltete Aufsätze sind wirklich anlegbar und kosten nichts
	local wi = 0
	for i, W in D.WAFFEN do if W.id == "glock" then wi = i end end
	schickt(s, "waffeNehmen", wi)
	local c = p.coins
	schickt(s, "aufsatz", 1, 2)
	schickt(s, "weste", 1)
	pruefe("Freigeschaltete Aufsätze und Westen lassen sich ohne Bezahlen anlegen", p.wp[1] == wi and p.wp[2] == 2 and p.wp[6] == 1 and p.coins == c, table.concat(p.wp, " "))
	for _ = 1, 120 do Besitzer.befehl(p, "coins", 1000000, function() return {} end, function(x) return x end) end
	pruefe("Coins haben eine Obergrenze", p.coins == Besitzer.HOECHSTENS, tostring(p.coins))
	-- Neuling, dann weggehen und wiederkommen: Der echte Stand überlebt das Speichern
	schickt(s, "besitzer", "neuling")
	pruefe("Neuling: 500 Coins, Level 1, nur der Blaster; Lautstärke und Sprache bleiben, der echte Stand bleibt beiseite", p.coins == 500 and p.xp == 0 and p.wf.glock == nil and p.skin == 0 and next(p.auren) == nil and p.ein.mu == 1 and p.sprache == "de" and p.bs and p.bsv.coins == 1234)
	fehlerZeigen("Besitzer-Befehle")
	geht(s)
	local lager = M.lager["u3010"]
	pruefe("Gespeichert: beide Stände liegen im Speicher", type(lager) == "table" and lager.coins == 500 and lager.bs == true and type(lager.bsv) == "table" and lager.bsv.coins == 1234)
	s = kommt("Chef", 3010)
	p = Spielstand.von(s)
	local nochDa = p.bs == true and p.bsv ~= nil and p.bsv.coins == 1234
	schickt(s, "besitzer", "zurueck")
	local nach = abdruck(p)
	pruefe("Zurückholen nach dem Wiederkommen: Der echte Stand ist Wort für Wort derselbe", nochDa and nach == vor and p.bs == false and p.bsv == nil and Spielstand.von(s) == p, if nach == vor then "gleich" else "\nvor  " .. vor .. "\nnach " .. nach)
	geht(s)
	pruefe("Danach liegt nur noch der echte Stand im Speicher", M.lager["u3010"].coins == 1234 and M.lager["u3010"].bsv == nil and M.lager["u3010"].bs == false)
	fehlerZeigen("Zurückholen")
end

-- 3) Bestenliste: mit Besitzer-Stand nirgends, mit echtem wieder da
do
	local s = kommt("Chef", 3010)
	local p = Spielstand.von(s)
	p.st.kills = 4000
	local function steht(id: string): boolean
		for _, z in Bestenliste.liste(id) do if z.id == 3010 then return true end end
		return false
	end
	local vorher = steht("level") and steht("kills") and steht("server")
	Bestenliste.runde()
	schickt(s, "besitzer", "level", 100)
	local n, geschrieben = Bestenliste.anfragen, false
	Bestenliste.schreiben(s, p)
	geschrieben = Bestenliste.anfragen ~= n
	local da = steht("server")
	local hoch = false
	for _, z in Bestenliste.liste("level") do if z.id == 3010 and z.wert >= R.xpMax() then hoch = true end end
	schickt(s, "besitzer", "zurueck")
	pruefe("Bestenliste: Das geschenkte Level 100 wird weder eingetragen noch gezeigt; mit dem echten Stand steht man wieder da", vorher and not geschrieben and not da and not hoch and steht("server") and steht("level"),
		string.format("vorher %s, geschrieben %s, Server-Liste %s, Level 100 zu sehen %s", tostring(vorher), tostring(geschrieben), tostring(da), tostring(hoch)))
	geht(s)
	fehlerZeigen("Bestenliste")
end

-- 4) Der Stand lädt gerade nicht: Ein leerer Ersatz darf nie als „echter“ Stand beiseite liegen
do
	M.lager["u3011"] = nil
	gehoert(3011)
	local nachAlt = Spielstand.NACHLADEN
	Spielstand.NACHLADEN = { 600 }
	M.ladenFehler = true
	local s = M.spieler("Störung", 3011)
	Sp.PlayerAdded:Fire(s)
	M.lauf(6)
	M.ladenFehler = false
	local p = Spielstand.von(s)
	schickt(s, "besitzer", "alles")
	pruefe("Lädt der Stand noch, nimmt das Menü nichts an", p ~= nil and not p.bs and p.bsv == nil and p.wf.glock == nil)
	Spielstand.NACHLADEN = nachAlt
	geht(s)
	M.warnungen = {}
end

-- 5) In Studio darf es jeder (dort gibt es noch keinen Besitzer)
do
	gehoert(0)
	M.studio = true
	local a = Besitzer.ist({ UserId = 1 })
	M.studio = false
	pruefe("Studio: Das Menü geht auch vor dem ersten Hochladen, im echten Spiel ohne Besitzer nicht", a == true and Besitzer.ist({ UserId = 1 }) == false and Besitzer.ist({ UserId = 0 }) == false)
end

-- 6) Die Seite im Menü
do
	local pg = ich:WaitForChild("PlayerGui")
	local function finde(name: string): any
		for _, d in pg:GetDescendants() do
			if d.Name == name and not rawget(d, "_weg") then return d end
		end
		return nil
	end
	local function knoepfe(o: any): { any }
		local l = {}
		for _, d in o:GetDescendants() do if d.ClassName == "TextButton" and not rawget(d, "_weg") then table.insert(l, d) end end
		return l
	end
	local function druecke(k: any)
		Gui.klickZeit = -1
		k.Activated:Fire()
		M.lauf(0.12)
	end
	gehoert(0)
	Spielstand.senden(ich)
	Gui.menu(true, "fortschritt")
	M.lauf(0.2)
	local ohne = finde("BesitzerZeile") == nil
	Gui.menu(true, "besitzer")
	M.lauf(0.1)
	ohne = ohne and finde("BesitzerKopf") == nil
	gehoert(ich.UserId)
	schickt(ich, "einstellung", "mu", 2)
	Spielstand.von(ich).coins = 777
	Spielstand.senden(ich)
	Gui.menu(true, "fortschritt")
	M.lauf(0.2)
	local zeile = finde("BesitzerZeile")
	pruefe("Menü: Der Knopf „Besitzer-Menü öffnen“ steht nur beim Besitzer im Profil; die leere Seite verrät nichts", ohne and zeile ~= nil)
	druecke(knoepfe(zeile)[1])
	local p = Spielstand.von(ich)
	local c = p.coins
	local nZurueck = finde("Besitzer_zurueck") == nil
	druecke(knoepfe(finde("Besitzer_coins"))[2])
	pruefe("Menü: Tipp auf „+100.000“ schreibt genau 100.000 gut; „Zurückholen“ erscheint erst jetzt", Gui.reiter == "besitzer" and p.coins == c + 100000 and nZurueck and finde("Besitzer_zurueck") ~= nil, p.coins - c .. " Coins")
	-- jede Taste der Seite muss beim Server etwas bewirken (gleiche Werte auf beiden Seiten)
	local tot = {}
	for _, name in { "coins", "juwelen", "level", "kisten" } do
		for i = 1, #knoepfe(finde("Besitzer_" .. name)) do
			p.xp = 12345
			local vor = abdruck(p)
			druecke(knoepfe(finde("Besitzer_" .. name))[i])
			if abdruck(p) == vor then table.insert(tot, name .. " " .. i) end
		end
	end
	pruefe("Menü: Jede der 14 Tasten für Coins, Juwelen, Level und Kisten wirkt", #tot == 0, table.concat(tot, ", "))
	c = p.coins
	druecke(knoepfe(finde("Besitzer_neuling"))[1])
	local fragt = p.coins == c and string.find(knoepfe(finde("Besitzer_neuling"))[1].Text, "Wirklich", 1, true) ~= nil
	druecke(knoepfe(finde("Besitzer_neuling"))[1])
	local neuling = p.coins == 500
	druecke(knoepfe(finde("Besitzer_zurueck"))[1])
	local fragt2 = p.coins == 500
	druecke(knoepfe(finde("Besitzer_zurueck"))[1])
	pruefe("Menü: „Neuling“ und „Zurückholen“ fragen erst nach", fragt and neuling and fragt2 and p.bs == false and p.coins == 777, tostring(fragt) .. " " .. tostring(neuling) .. " " .. tostring(fragt2) .. " " .. p.coins)
	druecke(knoepfe(finde("Besitzer_neuling"))[1])
	Gui.menu(false)
	M.lauf(0.1)
	Gui.menu(true, "besitzer")
	M.lauf(0.1)
	pruefe("Menü: Die Rückfrage gilt nur, solange die Seite offen ist", string.find(knoepfe(finde("Besitzer_neuling"))[1].Text, "Wirklich", 1, true) == nil)
	-- Lernende Bots (src/server/Lernen.luau)
	local function lernen(): any return finde("Besitzer_lernen") end
	local function steht(w: string): boolean
		for _, t in lernen():GetDescendants() do
			if (t.ClassName == "TextLabel" or t.ClassName == "TextButton") and string.find(t.Text, w, 1, true) then return true end
		end
		return false
	end
	local vorLernen = abdruck(p)
	local anfangs = steht("Gelernt aus 0 Matches, 0 Spielstile gelten") and steht("Lernen ausschalten")
	local spiel: any = M.game
	spiel._p.PrivateServerId = "privat"
	Spielstand.senden(ich)
	local privat = steht("Privater Server: Hier wird nicht gelernt")
	spiel._p.PrivateServerId = ""
	Spielstand.senden(ich)
	anfangs = anfangs and privat and not steht("Privater Server")
	druecke(knoepfe(lernen())[1])
	local aus = steht("Lernen ist aus") and steht("Lernen einschalten") and not Besitzer.lernen().an
	druecke(knoepfe(lernen())[1])
	local an = steht("Lernen ausschalten") and Besitzer.lernen().an
	local geloescht = 0
	local Lernen = geladen["server/Lernen"]
	local altWeg = Lernen.loeschen
	Lernen.loeschen = function()
		geloescht += 1
		altWeg()
	end
	druecke(knoepfe(lernen())[2])
	local fragtNach = geloescht == 0 and steht("Wirklich? Nochmal tippen")
	druecke(knoepfe(lernen())[2])
	Lernen.loeschen = altWeg
	pruefe("Menü: „Lernende Bots“ zeigt den Stand, schaltet aus und an und löscht erst nach Rückfrage; der eigene Spielstand bleibt, wie er ist", anfangs and aus and an and fragtNach and geloescht == 1 and abdruck(p) == vorLernen,
		string.format("%s %s %s %s %d", tostring(anfangs), tostring(aus), tostring(an), tostring(fragtNach), geloescht))
	Gui.menu(false)
	gehoert(0)
	Spielstand.senden(ich)
	fehlerZeigen("Besitzer-Seite")
end

print(if ok then "Alle " .. n .. " Besitzer-Prüfungen bestanden" else "FEHLER in den Besitzer-Prüfungen")
if not ok then error("Besitzer-Prüfungen fehlgeschlagen") end
