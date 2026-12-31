-- ===== Handy und PC: Liegt in Raketenkrieg, Klassik, Team-Deathmatch und Zombies etwas übereinander? =====
-- Ganzer Server und ganzer Spieler-Teil; dann werden die engen Augenblicke gestellt (Meldung + Ansage + Tafeln + Knöpfe zugleich) und an jeder Bildgröße
-- alle sichtbaren Texte, Knöpfe und Meldungen gegeneinander gehalten (tests/anzeige.luau).
-- MODUS = "rk" | "kl" | "tdm" | "zm", FINGER = true | false stellt das .sh voran. MALEN(name) gibt es nur beim Zeichnen von Bildern.
M.studio = true
do local u = game:GetService("UserInputService") u._p.TouchEnabled, u._p.MouseEnabled, u._p.KeyboardEnabled = FINGER, not FINGER, not FINGER end
local GROESSEN = if FINGER then { { 568, 320 }, { 667, 375 }, { 844, 390 } } else { { 1280, 720 } }
local kamera = M.workspace.CurrentCamera
kamera.ViewportSize = M.Vector2.new(GROESSEN[1][1], GROESSEN[1][2])
workspace:SetAttribute("TestModus", MODUS)
workspace:SetAttribute("TestKarte", 2)
workspace:SetAttribute("PauseStart", 4)
local stand: any = nil
local standSeit = -9
local aendern: ((any) -> any)? = nil -- Zombies: So sähe der Stand in einer engen Lage aus
do
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, ...)
		if self.Name == "Stand" and sp.UserId == 1001 then
			if aendern then a = aendern(a) end
			stand = a
			standSeit = M.jetzt()
		end
		return alt(self, sp, a, ...)
	end
end
skript("server/Main", sv)
local ich = M.spieler("Tester", 1001, true)
game:GetService("Players").PlayerAdded:Fire(ich)
M.lauf(1)
local Kampf, Karten = geladen["server/Kampf"], geladen["server/Karten"]
M.karte = function() return Karten.ordner end
for _, s in geladen["shared/Fortschritt"].SCHRITTE do geladen["server/Spielstand"].von(ich).ew[s.id] = true end
skript("client/Main", cl)
geladen["client/Leistung"].setze(1) -- die Nachbildung läuft mit 20 bis 33 Bildern: Die Automatik schaltete sonst mitten in der Prüfung herunter und baute alles um
if FINGER then -- der Sprungknopf von Roblox
	local tg = M.inst("ScreenGui", "TouchGui")
	local j = M.inst("ImageButton", "JumpButton")
	j.Size, j.Position = M.UDim2.fromOffset(70, 70), M.UDim2.new(1, -95, 1, -90)
	j._p.AbsoluteSize = M.Vector2.new(70, 70)
	tg.Parent = ich.PlayerGui
	j.Parent = tg
end
local Gui, Hud, Ansage = geladen["client/Gui"], geladen["client/Hud"], geladen["client/Ansage"]
local ROT, GELB = M.Color3.new(1, 0.2, 0.2), M.Color3.new(1, 0.8, 0.2)
Anzeige.meldungen = Hud.teile.meldungen

local function lauf(sek: number, je: (() -> ())?)
	local bis = M.jetzt() + sek
	repeat
		for _, k in Kampf.liste do
			if k.bot or k.zombie then k.stunBis = 1e9 end
			if k.spieler then
				k.stillSek = 0
				if k.lebt then k.hp, k.schutzBis = k.maxHp, os.clock() + 1 end
			end
		end
		if je then je() end
		M.lauf(0.05)
	until M.jetzt() >= bis
end
local function warten(f: () -> boolean, hoechstens: number): boolean
	local bis = M.jetzt() + hoechstens
	while not f() and M.jetzt() < bis do lauf(0.1) end
	return f()
end
local function leeren() -- keine alten Meldungen und Ansagen
	for _, x in Hud.teile.meldungen:GetChildren() do if x:IsA("TextLabel") then x:Destroy() end end
	warten(function() return not Ansage.slot.Visible and not Ansage.karte.Visible end, 12)
end
local function woerter() -- Beschriftungen der Knöpfe: Neulinge sehen sie, und dann ist es am engsten
	geladen["client/Glas"].woerter(true)
end
local gemeldet = false
-- eine Lage an jeder Bildgröße stellen und messen; stellen() läuft einmal, halten() in jedem Bild
local function lage(name: string, stellen: () -> (), halten: (() -> ())?, sek: number?, weg: ((any) -> boolean)?)
	local alle, wieviel, stumm, klein = {}, 0, {}, 99
	for _, g in GROESSEN do
		kamera.ViewportSize = M.Vector2.new(g[1], g[2])
		Gui.anordnen()
		leeren()
		woerter()
		lauf(0.3, halten)
		gemeldet = false
		stellen()
		local gesehen = not gemeldet
		-- mehrmals hinsehen: Ansagen und Meldungen kommen und gehen
		for i = 1, 4 do
			lauf((sek or 1.2) / 4, halten)
			while M.jetzt() - standSeit < 0.2 do lauf(0.05, halten) end -- kam eben ein echter Stand vom Server, wird die gestellte Lage gerade neu gelegt
			woerter()
			-- nichts darf dadurch frei sein, dass die Meldung gar nicht zu sehen oder winzig ist
			local da = Hud.teile.meldungen
			if da.Visible then
				for _, x in da:GetChildren() do
					if x:IsA("TextLabel") then
						gesehen = true
						M.genau = true
						klein = math.min(klein, (Anzeige.schrift(x, x.AbsoluteSize.X - 12, x.AbsoluteSize.Y, 1)))
						M.genau = false
					end
				end
			end
			for _, x in Anzeige.maengel(ich.PlayerGui, weg) do
				if not alle[g[1] .. x] then
					alle[g[1] .. x] = true
					wieviel += 1
					table.insert(alle, g[1] .. ": " .. x)
				end
			end
			if i == 4 and MALEN then MALEN(string.format("%s-%s-%d", MODUS, name, g[1])) end
		end
		if not gesehen then table.insert(stumm, g[1]) end
	end
	if #stumm > 0 or klein < 99 then pruefe((if FINGER then "Handy" else "PC") .. ", " .. name .. ": die Meldung ist zu sehen und lesbar", #stumm == 0 and klein >= 9, (if #stumm > 0 then "fehlt bei " .. table.concat(stumm, ", ") .. ", " else "") .. (if klein < 99 then string.format("kleinste Schrift %.1f", klein) else "")) end
	pruefe((if FINGER then "Handy" else "PC") .. ", " .. name .. ": kein Text auf einem anderen, keine Meldung auf einem Knopf", wieviel == 0, if wieviel == 0 then nil else wieviel .. " Stellen\n      " .. table.concat(alle, "\n      ", 1, math.min(#alle, MANGELZAHL or 12)))
end
do
	local alt = Gui.meldung
	Gui.meldung = function(...)
		gemeldet = true
		return alt(...)
	end
end
local function treffer()
	Gui.treffer({ dmg = 128, kopf = true })
	Gui.abschuss({ von = "Tester", vonUid = 1001, opfer = "Bolzen", taeterId = 1001, opferId = -3, waffe = "Blaster", kopf = true }, 1001)
end

pruefe("Das Match läuft (" .. MODUS .. ")", warten(function() return stand ~= nil and stand.phase == "spiel" and stand.modus == MODUS end, 60))
if MODUS == "zm" then lauf(9) end -- Die erste Ansage („WELLE 1“) wartet im Spiel auf das Ende der Startkarte; hier wird die Karte ein zweites Mal gezeigt und soll nicht in sie hineinplatzen
lage("Startkarte", function() Ansage.start(stand, 1001, true) end, nil, 1.6)

if MODUS == "rk" then
	local Bild, Menue = geladen["client/Rkmehrbild"], geladen["client/Basismenue"]
	local function mehr(): any
		local s = table.clone(stand)
		s.mehr = table.clone(s.mehr)
		s.mehr.kom = { nr = 1, laden = 0 }
		s.mehr.wetter, s.mehr.kiste, s.mehr.ueber = { art = "regen", rest = 20 }, { zustand = "da", rest = 44 }, nil
		return s
	end
	local function halten() if stand.phase == "spiel" then Bild.stand(nil, mehr()) end end
	lauf(9, halten)
	lage("Tafeln und Meldungen", function()
		Gui.meldung("Versorgungskiste: Bleib 4 Sekunden im Kreis stehen", true)
		Gui.meldung("ALARM! Spatz im Anflug!", false)
		treffer()
	end, halten)
	lage("Ansage und Erklärung", function()
		Gui.meldung("Sprungdüse bereit: Tippe auf DÜSE und spring weit nach vorn", true)
		Ansage.sagen("SANDSTURM", "Kaum Sicht – Türme und Abwehr treffen schlechter", GELB)
		Gui.meldung("Euer Funkturm zeigt Gegner durch die Wände und macht Raketen 10 % billiger", true)
	end, halten)
	lage("Basis-Menü offen", function()
		Menue.zeigen(false)
		Menue.zeigen(true, 1)
		Gui.meldung("Versorgungskiste: Bleib 4 Sekunden im Kreis stehen", true)
		Gui.meldung("Hammer gestartet! Ziel: Team Blau", true)
	end, halten)
	lage("Basis-Menü offen, Ansage kommt", function()
		Menue.zeigen(false)
		Menue.zeigen(true, 3)
		Gui.meldung("Hammer gestartet! Ziel: Team Blau", true)
		Ansage.sagen("SANDSTURM", "Kaum Sicht – Türme und Abwehr treffen schlechter", GELB)
	end, halten, 3.2)
	Menue.zeigen(false)
	lage("Nachladen, Schutz, zerstört", function()
		Gui.meldung("Notstrom für Team Rot: +4 Schrott, schneller zurück", true)
	end, function()
		halten()
		Gui.zustandText.Text = "STARTSCHUTZ – endet beim ersten Schuss"
		Gui.hinweisText.Text = "NUTZEN: Sturmgewehr kaufen (120 Schrott)"
		Gui.totTafel.Visible = false
	end)
elseif MODUS == "tdm" then
	local Bild = geladen["client/Tdmmehrbild"]
	local function mehr(voll: boolean): any
		local s = table.clone(stand)
		s.mehr = table.clone(s.mehr)
		s.mehr.vorrat, s.mehr.serie = { voll, voll, voll, voll }, 7
		s.mehr.zone, s.mehr.panzer = { nr = 2, bald = 3 }, 34
		s.mehr.gesucht = { { name = "Kultiviiert_Blech_09", team = 1 - (s.mehr.team or 0), u = 0, rest = 28 } }
		s.mehr.akku = { 7, 4 }
		return s
	end
	local voll = false
	local function halten() if stand.phase == "spiel" then Bild.stand(nil, mehr(voll)) end end
	lauf(6, halten)
	lage("Zone, Gesucht, Marken, Serie", function()
		Bild.effekt("tdm_verst", { pos = M.Vector3.new(0, 0, 0), sorte = 1, wer = 1, u = 1001, sek = 10 })
		Bild.effekt("tdm_schwung", { team = 0, sek = 8 })
		Bild.effekt("tdm_schwung", { team = 1, sek = 8 })
		Gui.meldung("Sammle 10 Marken der Gegner: Dein Team wird repariert", true)
		treffer()
	end, halten)
	voll = true
	lage("Lohn bereit, Steckbrief", function()
		Bild.effekt("tdm_lohn", { nr = 1 })
		Bild.effekt("tdm_gesucht", { was = "neu", name = "Kultiviiert", id = 5, team = 1, sek = 30, bild = { farbe = ROT, akzent = GELB, arm = GELB, hut = 0, skin = 0, wi = 3 } })
		Gui.meldung("Kopfgeld: 2 Punkte für Team Blau", false)
	end, halten, 1.6)
	lage("Steckbrief hängt, Meldung kommt", function()
		Bild.effekt("tdm_gesucht", { was = "neu", name = "Kultiviiert", id = 5, team = 1, sek = 30, bild = { farbe = ROT, akzent = GELB, arm = GELB, hut = 0, skin = 0, wi = 3 } })
		leeren()
		Gui.meldung("Kopfgeld: 2 Punkte für Team Blau", false)
		Gui.meldung("3 Abschüsse ohne Tod: Drohne. Bei 5, 7 und 10 gibt es mehr", true)
	end, halten)
	lage("Schlussphase", function()
		Bild.effekt("tdm_schluss", { gold = false })
		Gui.meldung("Verstärkung für Team Blau unterwegs", false)
	end, halten)
elseif MODUS == "zm" then
	local Zk, Zo, W = geladen["server/ZmKauf"], geladen["client/ZmOrte"], geladen["shared/ZmWaren"]
	-- alles, was am Rand stehen kann: sechs Perks, drei laufende Extras, viele Punkte
	local pause: number?, bosse, zuletzt, flucht = nil, 0, nil :: any, nil :: any
	aendern = function(s: any): any
		if s.phase ~= "spiel" or type(s.zm) ~= "table" then return s end
		s = table.clone(s)
		s.zm = table.clone(s.zm)
		s.zm.pause, s.zm.flucht = pause, flucht
		if pause then s.zm.naechst, s.zm.bereit, s.zm.menschen, s.zm.ich = "regen", 1, 4, false end
		s.zm.kauf = table.clone(s.zm.kauf)
		local k = s.zm.kauf
		k.perks, k.plaetze, k.strom = { haut = true, lader = true, lauf = true, frost = true, geld = true, druck = true }, 6, true
		k.doppelt, k.halb, k.schutz = 28, 17, 9
		k.ziele = { auf = { art = "raum", ziel = 24, hat = 23, lohn = 900, n = "Verwaltung", phase = "laeuft" }, such = { n = 1, wo = 0, fertig = false, teile = {} } } -- der längste Text oben im Bild
		s.boss = if bosse > 0 then { zahl = bosse } else nil
		for i, v in { "Boss", "Boss2" } do
			workspace:SetAttribute(v .. "Name", if i <= bosse then "Schrotthornisse" else nil)
			workspace:SetAttribute(v .. "Leben", if i <= bosse then 32000 else nil)
			workspace:SetAttribute(v .. "Max", if i <= bosse then 48000 else nil)
		end
		zuletzt = s
		return s
	end
	local k = Kampf.von(ich)
	local function hin(p: any?) -- vor einen Kaufplatz, sonst weit weg von allem
		local ort = if p then p.kauf + W.vorn(p.blick) * 0.5 else nil
		if not ort then
			for x = -20, 20, 5 do
				local o = M.Vector3.new(x, 0, 0)
				local frei_ = true
				for _, q in Zo.plaetze do if (q.kauf - o).Magnitude < 12 then frei_ = false end end
				if frei_ then ort = o break end
			end
		end
		Kampf.versetzen(k, ort + M.Vector3.new(0, 2.35, 0))
	end
	local function platz(art: string): any
		for _, p in Zo.plaetze do if p.art == art and p.ware ~= "" and (art ~= "kiste" or p.nr == Zk.zustand.kiste.nr) then return p end end
		return nil
	end
	local function halten() if stand.phase == "spiel" then k.punkte = 123450 end end
	hin(nil)
	lauf(6, halten)
	pause = 8
	lage("Pause: Karte, Perks, Extras", function()
		Gui.meldung("Team-Hilfe: +1250 Punkte", true)
		treffer()
	end, halten, 2.4)
	lage("Pause mit Ansage", function()
		Ansage.sagen("WELLE 10 GESCHAFFT", "Belohnung: 200 Coins + 5 Juwelen", GELB)
		Gui.meldung("Der Strom ist an! Automaten, Fallen, Schmiede und Schnellbahn laufen.", true)
	end, halten, 2.4)
	hin(platz("kiste"))
	lauf(1, halten)
	pruefe("Vor der Zufallskiste steht der Kaufhinweis", ich.PlayerGui.Zmorte.Kaufhinweis.Visible and Zo.jetzt() ~= nil and Zo.jetzt().art == "kiste")
	lage("Pause vor der Zufallskiste", function()
		Gui.meldung("Kultiviiert_Blech_09 hat den Weg geöffnet: Fuhrpark und Werkstatt", true)
		Gui.meldung("Zu wenig Punkte (12500 nötig).", false)
	end, halten, 2.4)
	hin(nil)
	flucht = { p = "angebot", rest = 20, t0 = 0, runde = 20, gerufen = true, ja = 1, noetig = 3, sitze = {}, ich = false }
	lauf(2.5, halten)
	pruefe("Die Leiste zum Zustimmen steht da", ich.PlayerGui.Fluchtkarte.Karte.Visible)
	lage("Pause mit Abstimmung zur Flucht", function() Gui.meldung("Kultiviiert_Blech_09 will fliehen. Stimmst du zu?", true) end, halten, 2.4)
	pause = nil
	flucht = { p = "warten", rest = 40, t0 = 0, runde = 20, gerufen = true, ja = 3, noetig = 3, sitze = {}, ich = true }
	lage("Der Hubschrauber wartet", function() Gui.meldung("Kultiviiert_Blech_09 ist eingestiegen.", true) end, halten, 2.4)
	flucht = nil
	hin(platz("kiste"))
	lauf(1, halten)
	lage("Vor der Zufallskiste, Ansage und Treffer", function()
		Ansage.sagen("WELLE 31", "Neu: Schildträger. Ziel auf den Kopf oder triff sie von hinten!", ROT)
		Gui.meldung("Die Zufallskiste ist umgezogen: Fuhrpark", true)
		treffer()
	end, halten, 2.4)
	hin(platz("waffe"))
	bosse = 2
	lauf(6, halten) -- „BOSS KOMMT!“ ist vorbei
	lage("Zwei Bosse, Kaufhinweis", function()
		Ansage.sagen("WELLE 75", "zwei Bosse: Schrotthornisse und Glutofen", ROT)
		Gui.meldung("Während der Welle kaufst du an den Orten auf der Karte.", false)
	end, halten, 3.2) -- am kleinsten Handy kommt die Meldung erst nach der Ansage dran
	hin(nil)
	lage("Boss, Nachladen, Schutz", function() Gui.meldung("Ersatz-Akku eingesetzt. Übrig: 2", true) end, function()
		halten()
		Gui.zustandText.Text = "STARTSCHUTZ – endet beim ersten Schuss"
	end, 2.4)
	bosse = 0
	pruefe("Zombies: Die gestellten Lagen kamen wirklich an", zuletzt ~= nil and zuletzt.zm.kauf.plaetze == 6)
else
	local Bild = geladen["client/Klmehrbild"]
	local P = geladen["shared/PerkDaten"]
	local ups: any = {}
	for i = 1, 8 do ups[P.LISTE[i].id] = 1 + i % 2 end
	local art = "kampf"
	local karten = nil :: any
	local function s2(): any
		local s = table.clone(stand)
		s.mehr = table.clone(s.mehr or {})
		s.mehr.sonder, s.mehr.nr, s.mehr.mischen, s.mehr.naechste, s.mehr.gold = "dunkel", s.mehr.nr or 1, 1, "mond", 2
		s.ups, s.klPhase, s.klWahl = ups, art, karten
		return s
	end
	local function halten()
		if stand.phase ~= "spiel" then return end
		local s = s2()
		Gui.klWahl(karten, if art == "wahl" then 12 else nil)
		for _, e in { "Visible", "AnchorPoint", "Size" } do Gui.wahlFenster:GetPropertyChangedSignal(e):Fire() end -- der Nachbau meldet Änderungen nicht von selbst
		Bild.stand(nil, s)
		Gui.eigeneBilder(ups)
	end
	warten(function() return stand.klPhase == "kampf" end, 60)
	lauf(5, halten)
	lage("Sonderrunde, Kombo und Ansage", function()
		Ansage.sagen("RUNDE 3", "Wer als Letzter steht, gewinnt", ROT)
		Bild.effekt("kl_zwei", { a = "TeddybearEvil", b = "Kultiviiert" })
		Bild.effekt("kl_kombo", { id = "eis" })
		Gui.meldung("Rot umrandet: Wer dich zuletzt zerstört hat. Räche dich!", true)
	end, halten, 4)
	lage("Zeichen, Fähigkeiten, Treffer", function()
		Bild.tafel.Visible = false
		Bild.effekt("kl_reserve", {})
		Bild.effekt("kl_schall", {})
		Bild.effekt("kl_wall", { pos = M.Vector3.new(0, 0, 0), u = 1001 })
		Gui.meldung("Runde 2: TeddybearEvil gewinnt (2/5)", true)
		treffer()
	end, halten, 0.8)
	karten = {}
	for i, id in { "chain", "hp", "spd", "mag" } do
		local u = P.VON[id]
		karten[i] = { id = id, n = u.n, d = u.d, farbe = if i == 1 then "ffb020" else "b0b8c8", selten = if i == 1 then "Legendär" else "Gewöhnlich", stufe = 1, max = 3 }
	end
	ups = { slow = 1 }
	art = "wahl"
	local function neu() Gui.klWahl(nil) halten() end
	lage("Kartenwahl", function()
		neu()
		Gui.meldung("Runde 1: TeddybearEvil gewinnt (1/5)", true)
		Gui.meldung("Zwei passende Fähigkeiten ergeben eine Kombo.", true)
	end, halten)
	art = "kampf"
	lage("Kartenwahl, die anderen kämpfen noch", function()
		neu()
		Gui.meldung("Passt keine Karte? Du kannst neu mischen.", true)
	end, halten)
	karten, art = nil, "kampf"
	lage("Nach der Wahl", function() neu() end, halten)
end
pruefe("Anzeige: kein Fehler im Spieler-Teil", #M.fehler == 0, M.fehler[1])
print(if ok then "\nAnzeige " .. MODUS .. ": alles in Ordnung (" .. n .. " Prüfungen)" else "\nAnzeige " .. MODUS .. ": FEHLER")
if not ok then error("Anzeige " .. MODUS .. ": rot", 0) end
