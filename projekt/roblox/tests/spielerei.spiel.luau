-- ===== Spielereien im ganzen Spiel (Server und Spieler-Teil): MODUS = "dm" | "zm" | "rk" stellt das .sh voran =====
local gut, schlecht = 0, 0
local function pruefe(was: string, ok: boolean, mehr: any?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. was .. (if mehr ~= nil and mehr ~= "" then "  (" .. tostring(mehr) .. ")" else ""))
end
M.studio = true
local UIS = game:GetService("UserInputService")
local FINGER = MODUS == "zm"
UIS._p.TouchEnabled, UIS._p.MouseEnabled, UIS._p.KeyboardEnabled = FINGER, not FINGER, not FINGER
local cam = M.workspace.CurrentCamera
cam.ViewportSize = if FINGER then M.Vector2.new(844, 390) else M.Vector2.new(1280, 720)
workspace:SetAttribute("TestModus", MODUS)
workspace:SetAttribute("TestKarte", 2)
workspace:SetAttribute("PauseStart", 14)
local V, CF, E = M.Vector3, M.CFrame, M.Enum
skript("server/Main", sv)
local ich = M.spieler("Tester", 1001, true)
game:GetService("Players").PlayerAdded:Fire(ich)
local gast = M.spieler("Gast", 1002)
game:GetService("Players").PlayerAdded:Fire(gast)
M.lauf(1)
local Kampf, Karten, Spielstand = geladen["server/Kampf"], geladen["server/Karten"], geladen["server/Spielstand"]
M.karte = function() return Karten.ordner end
for _, s in geladen["shared/Fortschritt"].SCHRITTE do for _, sp in { ich, gast } do Spielstand.von(sp).ew[s.id] = true end end
local stand: any = nil
local Netz = geladen["shared/Netz"]
Netz.holen("Stand").OnClientEvent:Connect(function(s) stand = s end)
skript("client/Main", cl)
geladen["client/Leistung"].setze(1) -- die Nachbildung läuft mit 20 bis 33 Bildern: Die Automatik schaltete sonst mitten in der Prüfung herunter und baute alles um
local Bild, SP, Gui, Waffe, S = geladen["client/Spielereibild"], geladen["server/Spielereien"], geladen["client/Gui"], geladen["client/Waffe"], geladen["shared/Spielerei"]
local bitten, meldungen = {}, {}
do
	local METH = M.meta.METH
	local alt, alle = METH.FireServer, METH.FireAllClients
	METH.FireServer = function(self, a, ...)
		if self.Name == "Aktion" and (a == "spielerei" or a == "zmOrt" or a == "rkBenutzen") then table.insert(bitten, { a, (...) }) end
		return alt(self, a, ...)
	end
	METH.FireAllClients = function(self, a, ...)
		if self.Name == "Effekt" and a == "spielerei" then table.insert(meldungen, (...)) end
		return alle(self, a, ...)
	end
end
local ruhig = true
local function lauf(sek: number, je: (() -> ())?)
	local bis = M.jetzt() + sek
	repeat
		for _, k in Kampf.liste do
			if k.bot or k.zombie then k.stunBis = 1e9 end
			if k.spieler and ruhig then
				k.stillSek = 0
				if k.lebt then k.hp, k.schutzBis = k.maxHp, os.clock() + 1 end
			end
		end
		if je then je() end
		M.lauf(0.05)
		game:GetService("RunService").Heartbeat:Fire(0.05)
	until M.jetzt() >= bis
end
local function warten(f: () -> any, sek: number): boolean
	local bis = M.jetzt() + sek
	while not f() and M.jetzt() < bis do lauf(0.2) end
	return f() and true or false
end
local function taste(k: any) UIS.InputBegan:Fire({ UserInputType = E.UserInputType.Keyboard, KeyCode = k }, false) end
local function stehe(b: any, z: number)
	local w = ich.Character and ich.Character.PrimaryPart
	local p = (b * CF.new(0, 0, z)).Position
	local fuss = w.Position.Y
	if MODUS == "zm" then fuss = geladen["server/ZmWege"].bodenBei(p) + 3 elseif b.Position.X > 2000 then fuss = 3 else fuss = 3 end
	local wer = Kampf.von(ich)
	if wer then wer.pruefFigur, wer.startOrt = nil, nil end -- hierher versetzt ihn die Prüfung, nicht der Spieler: Der Weg zählt nicht
	w.CFrame = CF.new(V.new(p.X, fuss, p.Z), V.new(b.Position.X, fuss, b.Position.Z))
	cam.CFrame = CF.new(V.new(p.X, fuss + 1.5, p.Z), b.Position)
end
local function ruhe() warten(function() return #Bild.aktiv == 0 end, 14) end

-- 1) Lobby
if MODUS == "dm" then
	pruefe("Lobby: Die Dinge hängen da und sind gebaut", warten(function() return #Bild.dinge >= 7 and Bild.dinge[1].nr > 100 end, 11), #Bild.dinge)
	Gui.menu(false)
	if #Bild.dinge > 0 and ich.Character then
		stehe(Bild.dinge[1].b, 3)
		lauf(0.5)
		taste(E.KeyCode.E)
		lauf(0.2)
		pruefe("Lobby: davor stehen, Taste E – es geht los und alle erfahren es", Bild.dinge[1].an and #meldungen == 1 and meldungen[1].nr == Bild.dinge[1].nr, #meldungen)
	end
end
-- 2) Match
pruefe("Das Match läuft", warten(function() return stand and stand.phase == "spiel" and ich.Character ~= nil and Kampf.von(ich) and Kampf.von(ich).lebt end, 60))
pruefe("Im Match hängen die Dinge der Karte", warten(function() return #Bild.dinge >= 9 and Bild.dinge[1].nr < 100 and #Bild.dinge == #SP.liste() end, 20), #Bild.dinge)
lauf(1)
Gui.menu(false)
local k = Kampf.von(ich)
local function werte(): string
	local s = Spielstand.von(ich)
	return table.concat({ tostring(k.hp), tostring(k.k), tostring(k.punkte), tostring(s.coins), tostring(s.xp), tostring(s.gems), tostring(k.sh) }, "/")
end
table.clear(bitten)
table.clear(meldungen)
local d = Bild.dinge[1]
if MODUS == "zm" then -- eines im Startraum (die anderen Türen sind noch zu)
	for _, x in Bild.dinge do if geladen["server/ZmWege"].freiHier((x.b * CF.new(0, 0, 3)).Position) then d = x break end end
end
stehe(d.b, 3)
ruhe()
lauf(0.8)
local vorher = werte()
if FINGER then
	local b = geladen["client/Hud"].teile.nutzen
	pruefe("Handy: Vor einem Ding ist der Knopf NUTZEN da", b and b.Visible == true)
else
	pruefe("Der Hinweis nennt die Taste", string.find(Gui.hinweisText.Text, "NUTZEN", 1, true) ~= nil or string.find(Gui.hinweisText.Text, "USE", 1, true) ~= nil, Gui.hinweisText.Text)
end
taste(E.KeyCode.E)
lauf(0.2)
local art = {}
for _, b in bitten do art[b[1]] = (art[b[1]] or 0) + 1 end
pruefe("Taste E: eine Bitte an den Server, eine Meldung an alle, das Ding bewegt sich", art.spielerei == 1 and #meldungen == 1 and d.an and not art.zmOrt, `{#meldungen} Meldungen`)
ruhe()
pruefe("Es bringt nichts ein (Leben, Abschüsse, Punkte, Coins, XP, Juwelen, Schild)", werte() == vorher, vorher .. " → " .. werte())
-- Ein anderer Spieler benutzt es
Netz.holen("Effekt"):FireAllClients("spielerei", { nr = d.nr, u = 1002 })
pruefe("Benutzt es ein anderer, sieht man es auch", d.an)
ruhe()
-- Schuss eines anderen: das Ereignis, das es ohnehin gibt
Netz.holen("Effekt"):FireClient(ich, "spur", { von = (d.b * CF.new(3, 0, 9)).Position, nach = { d.b.Position }, wi = 1 })
pruefe("Trifft ein anderer es, sieht man es auch", d.an)
ruhe()
-- Eigener Schuss
if MODUS ~= "zm" then
	table.clear(bitten)
	stehe(d.b, 8)
	ruhig = false
	cam.CFrame = CF.new((d.b * CF.new(0, 0, 8)).Position, d.b.Position)
	lauf(0.3, function() cam.CFrame = CF.new((d.b * CF.new(0, 0, 8)).Position, d.b.Position) end)
	Waffe.feuert = true
	local an = false
	lauf(1.5, function()
		cam.CFrame = CF.new((d.b * CF.new(0, 0, 8)).Position, d.b.Position)
		an = an or d.an
	end)
	Waffe.feuert = false
	pruefe("Der eigene Schuss löst es aus, ohne eigene Nachricht an den Server", an and #bitten == 0, #bitten)
	ruhig = true
	ruhe()
end
-- Vorrang
if MODUS == "zm" then
	local ZW, ZK, ZO = geladen["shared/ZmWaren"], geladen["shared/ZmKarte"], geladen["client/ZmOrte"]
	local n, falsch = 0, 0
	for _, p in ZW.verteilen(ZK) do
		local w = ich.Character.PrimaryPart
		w.CFrame = CF.new(p.kauf + V.new(0, 3, 0))
		if ZO.suchen() then
			n += 1
			table.clear(bitten)
			Bild.nah = d -- selbst wenn genau daneben etwas hinge
			taste(E.KeyCode.E)
			for _, b in bitten do if b[1] == "spielerei" then falsch += 1 end end
		end
	end
	pruefe("An jeder Kaufstelle gilt NUTZEN dem Kauf, nie der Spielerei", n > 10 and falsch == 0, `{n} Stellen, {falsch} falsch`)
elseif MODUS == "rk" then
	local RD, D = geladen["shared/RaketenDaten"], geladen["shared/Daten"]
	local q, falsch = RD.STAENDER[3], 0
	ich.Character.PrimaryPart.CFrame = CF.new(V.new(q.x / D.MASS - D.RAKETENKARTE.w / 2 + 2, 3, q.y / D.MASS - D.RAKETENKARTE.h / 2 + 2))
	table.clear(bitten)
	Bild.nah = d
	taste(E.KeyCode.E)
	for _, b in bitten do if b[1] == "spielerei" then falsch += 1 end end
	pruefe("Am Waffenständer gilt NUTZEN dem Kauf", falsch == 0 and #bitten == 1, #bitten)
end
local boese = 0
for _, f in M.fehler do
	boese += 1
	if boese <= 5 then print("     " .. string.sub(f, 1, 400)) end
end
pruefe("Keine Fehler unterwegs", boese == 0, boese)
print(string.format("%s (%s): %d richtig, %d falsch", if schlecht == 0 then "Spielereien im Spiel: alles in Ordnung" else "Spielereien im Spiel: FEHLER", MODUS, gut, schlecht))
if schlecht > 0 then error("Spielerei-Prüfung nicht bestanden", 0) end
