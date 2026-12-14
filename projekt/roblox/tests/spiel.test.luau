
-- ===== Ablauf-Test: Server und Spieler-Teil laufen in der Nachbildung mehrere Matches lang =====
local game, workspace = M.game, M.workspace
local geladen = {}
local knoten = {}
local function modul(pfad: string, eltern: any)
	local i = M.inst("ModuleScript", string.match(pfad, "[^/]+$"))
	i.Parent = eltern
	knoten[i] = pfad
	return i
end
local env
local function req(i: any)
	local pfad = knoten[i]
	assert(pfad, "require: unbekanntes Modul " .. tostring(i))
	if geladen[pfad] == nil then
		local f = MOD[pfad]
		setfenv(f, env(i))
		geladen[pfad] = f()
	end
	return geladen[pfad]
end
env = function(skript: any)
	return setmetatable({
		game = game, workspace = workspace, script = skript, require = req, Instance = M.Instance, Vector3 = M.Vector3, CFrame = M.CFrame,
		Color3 = M.Color3, UDim2 = M.UDim2, UDim = M.UDim, Vector2 = M.Vector2, TweenInfo = M.TweenInfo, PhysicalProperties = M.PhysicalProperties,
		RaycastParams = M.RaycastParams, Enum = M.Enum, task = M.task, warn = M.warn, typeof = M.typeof,
		os = setmetatable({ clock = M.os.clock, time = M.os.time }, { __index = os }),
	}, { __index = _G })
end
local RS = game:GetService("ReplicatedStorage")
local sh = M.inst("Folder", "Shared")
sh.Parent = RS
for _, n in { "Daten", "PerkDaten", "Regeln", "Bau", "Netz" } do modul("shared/" .. n, sh) end
local sv = M.inst("Folder", "Server")
sv.Parent = game:GetService("ServerScriptService")
for _, n in { "Karten", "Spielstand", "Kampf" } do modul("server/" .. n, sv) end
local cl = M.inst("Folder", "Client")
cl.Parent = game:GetService("StarterPlayer")
for _, n in { "Gui", "Waffe" } do modul("client/" .. n, cl) end
local function skript(pfad: string, eltern: any)
	local s = M.inst("Script", "Main")
	s.Parent = eltern
	local f = MOD[pfad]
	setfenv(f, env(s))
	M.task.spawn(f)
end

local ok, n = true, 0
local function pruefe(name: string, b: any, mehr: any?)
	n += 1
	if not b then
		ok = false
		print("  ✗ " .. name .. (if mehr ~= nil then "  → " .. tostring(mehr) else ""))
	else
		print("  ✓ " .. name .. (if mehr ~= nil then "  (" .. tostring(mehr) .. ")" else ""))
	end
end
local function fehlerZeigen(wo: string)
	if #M.fehler > 0 then
		ok = false
		print("  ✗ Laufzeitfehler bei: " .. wo .. " (" .. #M.fehler .. ")")
		local gesehen = {}
		for _, f in M.fehler do
			local kurz = string.sub(f, 1, 700)
			if not gesehen[kurz] then
				gesehen[kurz] = true
				print("      " .. kurz)
			end
		end
		table.clear(M.fehler)
	end
end

-- 1) Server starten, Spieler kommt dazu
skript("server/Main", sv)
fehlerZeigen("Server-Start")
local ich = M.spieler("Tester", 1001, true)
game:GetService("Players").PlayerAdded:Fire(ich)
local zweiter = M.spieler("Gast", 1002)
game:GetService("Players").PlayerAdded:Fire(zweiter)
M.lauf(1)
fehlerZeigen("Spieler dazu")
local Kampf, Spielstand, Karten = geladen["server/Kampf"], geladen["server/Spielstand"], geladen["server/Karten"]
M.karte = function() return Karten.ordner end -- die Blöcke der Karte sind in der Nachbildung feste Wände
pruefe("Spielstand des Spielers geladen", Spielstand.von(ich) ~= nil)

-- 2) Spieler-Teil starten
local standLetzt: any, profilLetzt: any = nil, nil
local Netz = geladen["shared/Netz"]
Netz.holen("Stand").OnClientEvent:Connect(function(s) standLetzt = s end)
Netz.holen("Profil").OnClientEvent:Connect(function(p) profilLetzt = p end)
skript("client/Main", cl)
fehlerZeigen("Spieler-Teil Start")
M.lauf(1)
fehlerZeigen("Spieler-Teil erste Sekunde")
pruefe("Spieler-Teil bekommt Spielstand und Profil", standLetzt ~= nil and profilLetzt ~= nil)
pruefe("Phase am Anfang: Pause mit 3 Vorschlägen", standLetzt and standLetzt.phase == "pause" and #standLetzt.wahl == 3, standLetzt and standLetzt.phase)

-- 3) Menü: jeden Reiter öffnen, kaufen, Code einlösen
local Gui = geladen["client/Gui"]
for _, r in { "spielen", "arsenal", "skins", "fortschritt", "code" } do
	Gui.menu(r)
	M.lauf(0.2)
	fehlerZeigen("Menü-Reiter " .. r)
end
-- alle Knöpfe in jedem Reiter einmal drücken (kaufen, ausrüsten, auswählen)
local pg = ich:WaitForChild("PlayerGui")
local gedrueckt = 0
for _, r in { "arsenal", "skins", "fortschritt", "code", "spielen" } do
	Gui.menu(r)
	M.lauf(0.1)
	for _, k in pg:GetDescendants() do
		if k.ClassName == "TextButton" and not rawget(k, "_weg") then
			k.Activated:Fire()
			gedrueckt += 1
		end
	end
	M.lauf(0.2)
	fehlerZeigen("Knöpfe im Reiter " .. r)
end
pruefe("Menü: Knöpfe gedrückt ohne Fehler", gedrueckt > 20, gedrueckt)
local Aktion = Netz.holen("Aktion")
local R, D = geladen["shared/Regeln"], geladen["shared/Daten"]
local p = Spielstand.von(ich)
local coinsVor = p.coins
Aktion:FireServer("code", R.dailyCode(R.tagNr(M.os.time())))
M.lauf(0.2)
pruefe("Daily-Code unter Level 25 abgelehnt", p.coins == coinsVor, p.coins)
p.xp = 0
for l = 1, 24 do p.xp += R.xpBedarf(l) end
Aktion:FireServer("code", "  " .. string.lower(R.dailyCode(R.tagNr(M.os.time()))) .. " ")
M.lauf(0.2)
pruefe("Daily-Code ab Level 25 gibt 1500 Coins", p.coins == coinsVor + 1500, p.coins - coinsVor)
Aktion:FireServer("code", R.dailyCode(R.tagNr(M.os.time())))
M.lauf(0.2)
pruefe("Daily-Code nur einmal am Tag", p.coins == coinsVor + 1500)
-- Unsinn vom Spieler darf den Server nicht stören
for _, x in { { "waffeKaufen", 99 }, { "waffeKaufen", "x" }, { "aufsatz", "nix", 3 }, { "aufsatz", nil, nil }, { "skin", -1 }, { "skin", 1e9 }, { "weste", 2.5 }, { "helm", {} }, { "code", {} }, { "stimme", 7 }, { "zmKauf", 0 / 0 }, { 5 }, { "gibtsnicht" } } do
	Aktion:FireServer(x[1], x[2], x[3])
end
local Schuss = Netz.holen("Schuss")
Schuss:FireServer(nil)
Schuss:FireServer("x", 5)
Schuss:FireServer({ { teil = 5, pos = "x" } })
Schuss:FireServer(M.Vector3.new(0, 0, 0), { {} })
M.lauf(0.3)
fehlerZeigen("Unsinn-Nachrichten vom Spieler")
Gui.menu(nil)

-- 4) Matches: jede Spielart einmal, Spieler zielt und schießt
local UIS = game:GetService("UserInputService")
local cam = workspace.CurrentCamera
local gespielt = {}
local function taste(an: boolean, typ: any, key: any)
	(if an then UIS.InputBegan else UIS.InputEnded):Fire({ UserInputType = typ or M.Enum.UserInputType.Keyboard, KeyCode = key or M.Enum.KeyCode.Unknown }, false)
end
local function zielen()
	local k = Kampf.von(ich)
	if not k or not k.lebt or not k.wurzel then return end
	local auge = k.wurzel.Position + M.Vector3.new(0, 1.5, 0)
	local best, bd = nil, 1e9
	for _, f in Kampf.liste do
		if f ~= k and f.lebt and f.wurzel and Kampf.feind(k, f) then
			local d = (f.wurzel.Position - auge).Magnitude
			if d < bd then best, bd = f, d end
		end
	end
	if best then
		cam.CFrame = M.CFrame.lookAt(auge, best.wurzel.Position)
		-- wie ein echter Spieler auf den Gegner zulaufen (um Hindernisse herum), bis er nah ist und freie Sicht hat
		local weg = Kampf.wegZu(k, best.wurzel.Position)
		local sieht = Kampf.sicht(auge, best.wurzel.Position)
		k.hum:Move(if bd > 22 or not sieht then M.Vector3.new(weg.X, 0, weg.Z) else M.Vector3.zero)
	end
end
local abschuesse, matches, schadenSumme = 0, 0, 0

-- Blitz: ein Treffer reicht, Zufallswaffe je Leben, Kopfgeld, nur große Karten
local function blitz(k: any)
	local karteGross = false
	for _, kk in D.KARTEN do
		if kk.n == standLetzt.karte and kk.big then karteGross = true end
	end
	pruefe("Blitz: läuft auf einer großen Karte", karteGross, standLetzt.karte)
	pruefe("Blitz: Ziel 25 Punkte, 3 Minuten", standLetzt.ziel == 25 and standLetzt.rest <= 181 and standLetzt.rest > 150, standLetzt.ziel .. " / " .. standLetzt.rest .. " s")
	-- Waffe je Leben: 160 Leben hintereinander, nie der Blaster, nie zweimal dieselbe, alle 8 kommen vor
	local gesehen, doppelt, falsch, letzte, mitAufsatz = {}, 0, 0, 0, 0
	local basisMag = {}
	for _ = 1, 160 do
		Kampf.aufstellen(k, k.wurzel.Position)
		if k.wi == letzte then doppelt += 1 end
		if not table.find(Kampf.BZ_WAFFEN, k.wi) then falsch += 1 end
		letzte = k.wi
		gesehen[k.wi] = true
		basisMag[k.wi] = R.waffe(k.wi)
		local b = basisMag[k.wi]
		if k.werte.inacc ~= b.inacc or k.werte.mag ~= b.mag or k.werte.rate ~= b.rate or k.werte.spd ~= b.spd or k.werte.reload ~= b.reload or k.werte.sil ~= b.sil or k.werte.range ~= b.range or k.werte.dmg ~= b.dmg then mitAufsatz += 1 end
	end
	local arten = 0
	for _ in gesehen do arten += 1 end
	pruefe("Blitz: jedes Leben eine Zufallswaffe (8 Waffen, kein Blaster, nie zweimal dieselbe)", falsch == 0 and doppelt == 0 and arten == 8, arten .. " Waffen in 160 Leben, " .. doppelt .. " doppelt")
	pruefe("Blitz: Waffen kommen oft mit zufälligen Aufsätzen", mitAufsatz >= 60, mitAufsatz .. " von 160")
	pruefe("Blitz: Startschutz 1,3 s", math.abs((k.schutzBis - M.jetzt()) - 1.3) < 0.05, k.schutzBis - M.jetzt())
	M.lauf(0.1)
	pruefe("Blitz: Spieler sieht den Namen der neuen Waffe", Gui.bannerText.Text == D.WAFFEN[k.wi].n, Gui.bannerText.Text)
	-- ein Treffer reicht
	local gegner = {}
	for _, f in Kampf.liste do
		if f ~= k and not f.zombie then table.insert(gegner, f) end
	end
	local a, b = gegner[1], gegner[2]
	if not a or not b then
		pruefe("Blitz: zwei Gegner da", false)
		return
	end
	local function bereit(f: any)
		if not f.lebt then Kampf.aufstellen(f, M.Vector3.new(0, 3, 0)) end
		f.schutzBis = 0
	end
	for _, f in Kampf.liste do f.punkte = 0 end
	bereit(a)
	a.hp = 100
	Kampf.schaden(a, 1, k, false)
	pruefe("Blitz: ein Treffer reicht (1 Schaden zerstört den Gegner)", not a.lebt and k.punkte == 1, "Punkte " .. k.punkte)
	-- Startschutz hält auch im Blitz
	Kampf.aufstellen(a, M.Vector3.new(0, 3, 0))
	Kampf.schaden(a, 50, k, false)
	pruefe("Blitz: im Startschutz zählt kein Treffer", a.lebt and k.punkte == 1)
	-- Kopfgeld: alleiniger Anführer mit mindestens 3 Punkten gibt 2 Punkte
	a.schutzBis = 0
	a.punkte, b.punkte, k.punkte = 5, 2, 1
	Kampf.schaden(a, 1, k, false)
	M.lauf(0.05)
	pruefe("Blitz: Kopfgeld – Anführer erwischt gibt 2 Punkte und die Meldung „KOPFGELD +2“", k.punkte == 3 and Gui.bannerText.Text == "KOPFGELD +2", k.punkte .. " / " .. Gui.bannerText.Text)
	-- kein Kopfgeld, wenn das Opfer nicht allein führt
	bereit(b)
	b.punkte, a.punkte, k.punkte = 5, 5, 0
	Kampf.schaden(b, 1, k, false)
	pruefe("Blitz: kein Kopfgeld, wenn zwei gleichauf führen", k.punkte == 1, k.punkte)
	-- Rückkehr nach 1,1 s
	local tTot, tDa: number? = M.jetzt(), nil
	for _ = 1, 60 do
		M.lauf(0.05, function()
			if b.lebt and not tDa then tDa = M.jetzt() - tTot end
		end)
		if tDa then break end
	end
	pruefe("Blitz: nach 1,1 s wieder da (nicht früher)", tDa ~= nil and tDa >= 1.05 and tDa <= 1.45, tDa)
	for _, f in Kampf.liste do f.punkte = 0 end
	k.hp = k.maxHp
	fehlerZeigen("Blitz-Regeln")
end

-- Klassik (R-0.4): jede Wirkung einzeln, mit den echten Wegen (Fähigkeit setzen → aufstellen → Schaden)
local granaten = 0
local function klassik(k: any)
	local P = R.PERKS
	local Waffe = geladen["client/Waffe"]
	local alt = Waffe.granate
	Waffe.granate = function(...)
		granaten += 1
		return alt(...)
	end
	local gross = false
	for _, kk in D.KARTEN do
		if kk.n == standLetzt.karte and kk.big then gross = true end
	end
	local nurBlaster = true
	for _, f in Kampf.liste do
		if f.wi ~= 1 then nurBlaster = false end
	end
	pruefe("Klassik: Runde 1, normal große Karte, alle mit dem Blaster, Ziel 5 Rundensiege", standLetzt.runde == 1 and not gross and nurBlaster and standLetzt.ziel == 5, standLetzt.karte)
	local bots = {}
	for _, f in Kampf.liste do
		if f.bot then table.insert(bots, f) end
	end
	local a, b, c = bots[1], bots[2], bots[3]
	if not a or not b or not c then
		pruefe("Klassik: drei Bots da", false)
		return
	end
	-- Niemand soll dazwischenfunken: alle gelähmt (gelähmte Bots denken und schießen nicht)
	local function ruhe()
		for _, f in Kampf.liste do f.stunBis = M.jetzt() + 999 end
	end
	local function mit(f: any, ups: any, pos: any?)
		f.ups = ups
		Kampf.aufstellen(f, pos or (f.wurzel and f.wurzel.Position) or f.totPos or M.Vector3.new(0, 3, 0))
		f.schutzBis = 0
		f.stunBis = M.jetzt() + 999
	end
	ruhe()
	-- Schild
	mit(a, {})
	mit(b, { shield = 1 })
	local hp = b.hp
	Kampf.schaden(b, 10, a, false, nil, { salve = 7 })
	Kampf.schaden(b, 10, a, false, nil, { salve = 7 })
	pruefe("Schild: hält den ganzen ersten Schuss ab", b.hp == hp and b.schildDa == false, b.hp)
	Kampf.schaden(b, 10, a, false, nil, { salve = 8 })
	pruefe("Schild: der nächste Schuss trifft, Schild lädt 6,5 s", b.hp == hp - 10 and math.abs(b.schildAb - M.jetzt() - 6.5) < 0.01, b.schildAb - M.jetzt())
	b.schildAb = 0
	M.lauf(0.3)
	pruefe("Schild: ist nach der Ladezeit wieder da (Anzeige an der Figur)", b.schildDa == true and b.figur:GetAttribute("Schild") == true)
	mit(b, { shield = 2 })
	Kampf.schaden(b, 10, a, false, nil, { salve = 9 })
	pruefe("Schild Stufe 2: lädt in 5 s", math.abs(b.schildAb - M.jetzt() - 5) < 0.01, b.schildAb - M.jetzt())
	-- Ausweichen
	mit(b, { dodge = 2 })
	pruefe("Ausweichchip: 8 % je Stufe", math.abs(b.werte.p.dodge - 0.16) < 1e-9, b.werte.p.dodge)
	b.werte.p.dodge = 1
	hp = b.hp
	Kampf.schaden(b, 10, a, false)
	local ausgewichen = b.hp == hp
	Kampf.schaden(b, 10, a, false, nil, { fest = true })
	pruefe("Ausweichen: Treffer verpufft, Kettenblitz trifft trotzdem", ausgewichen and b.hp == hp - 10, b.hp)
	-- Schwachstelle und Letztes Aufbäumen
	mit(b, {})
	mit(a, { crit = 2, lastst = 1 })
	pruefe("Schwachstelle: 15 % je Stufe", math.abs(a.werte.p.crit - 0.3) < 1e-9)
	a.werte.p.crit = 1
	hp = b.hp
	Kampf.schaden(b, 10, a, false)
	local nachKrit = b.hp
	a.werte.p.crit = 0
	a.hp = a.maxHp * 0.2
	Kampf.schaden(b, 10, a, false)
	pruefe("Schwachstelle doppelt, Letztes Aufbäumen +35 % unter 30 % Leben", nachKrit == hp - 20 and math.abs(nachKrit - b.hp - 13.5) < 1e-6, (hp - nachKrit) .. " / " .. (nachKrit - b.hp))
	-- Phönix
	mit(a, {})
	mit(b, { phoenix = 1 })
	Kampf.schaden(b, 9999, a, false)
	local steht = b.lebt and math.abs(b.hp - 40) < 1e-6
	Kampf.schaden(b, 9999, a, false)
	pruefe("Phönix: einmal mit 40 % wieder aufstehen, beim zweiten Mal nicht", steht and not b.lebt, tostring(steht))
	-- Stacheln und Vampirkern
	mit(b, { thorns = 1 })
	mit(a, { leech = 1 })
	a.hp = 50
	Kampf.schaden(b, 10, a, false)
	pruefe("Stachelpanzer wirft 20 % zurück, Vampirkern heilt 10 %", math.abs(a.hp - (50 - 2 + 1)) < 1e-6 and math.abs(b.hp - 90) < 1e-6, a.hp)
	-- Gift, Frost, Lähmung, Rückstoß
	mit(a, { poison = 1, slow = 1, knock = 1 })
	mit(b, {})
	b.stunBis = 0
	Kampf.tempo(b)
	local tempoVor = b.hum.WalkSpeed
	local vVor = b.wurzel.AssemblyLinearVelocity
	Kampf.schaden(b, 10, a, false, nil, { fx = true })
	local stoss = (b.wurzel.AssemblyLinearVelocity - vVor).Magnitude
	pruefe("Frostmunition: Gegner 1,5 s um 40 % langsamer", math.abs(b.hum.WalkSpeed - tempoVor * 0.6) < 1e-6 and b.figur:GetAttribute("Tempo") == 0.6 and math.abs(b.langsamBis - M.jetzt() - 1.5) < 0.01, b.hum.WalkSpeed)
	pruefe("Rückstoß: Treffer schleudert den Gegner weg (17,5 Studs/s)", math.abs(stoss - 17.5) < 0.01, stoss)
	b.stunBis = M.jetzt() + 999
	hp = b.hp
	M.lauf(1.2)
	pruefe("Säurekugeln: ätzen nach (1,5 Schaden je halbe Sekunde)", b.gift ~= nil and math.abs((hp - b.hp) - 3) < 1e-6, hp - b.hp)
	M.lauf(2.5)
	pruefe("Säurekugeln: nach 3 s vorbei, insgesamt 7,5 Schaden", b.gift == nil and math.abs((hp - b.hp) - 7.5) < 1e-6, hp - b.hp)
	mit(a, { stun = 1 })
	a.werte.p.stun = 1
	mit(b, {})
	b.stunBis = 0
	Kampf.schaden(b, 5, a, false, nil, { fx = true })
	pruefe("Schockkugeln: Gegner 0,6 s gelähmt", math.abs(b.stunBis - M.jetzt() - 0.6) < 0.01 and b.hum.WalkSpeed == 0 and b.figur:GetAttribute("Tempo") == 0, b.hum.WalkSpeed)
	-- Sanitäter und Adrenalin
	mit(a, { medkit = 1, adren = 2 })
	mit(b, {})
	a.hp = 40
	Kampf.schaden(b, 9999, a, false)
	pruefe("Sanitäter +30 Leben, Adrenalin 6 s (Stufe 2) schneller", a.hp == 70 and math.abs(a.adrenBis - M.jetzt() - 6) < 0.01 and a.figur:GetAttribute("Feuer") == 1.3, a.hp)
	-- Letzter Knall
	mit(b, { dbomb = 1 })
	mit(c, {}, b.wurzel.Position + M.Vector3.new(2, 0, 0))
	hp = c.hp
	Kampf.schaden(b, 9999, a, false)
	pruefe("Letzter Knall: Explosion trifft, wer danebensteht", c.hp < hp - 20, hp - c.hp)
	-- Kanonenkugel: jeder 6. Schuss dreifach
	mit(a, { bigshot = 1 })
	local faktoren = {}
	for i = 1, 12 do
		local _, mal = Kampf.salve(a)
		faktoren[i] = mal
	end
	pruefe("Kanonenkugel: jeder 6. Schuss dreifach", faktoren[6] == 3 and faktoren[12] == 3 and faktoren[5] == 1 and faktoren[7] == 1)
	-- Koloss und Winzling: Größe und Leben der Figur
	mit(a, { giant = 1 })
	mit(b, { tiny = 1 })
	pruefe("Koloss ist größer (155 Leben), Winzling kleiner (80 Leben)", math.abs(a.wurzel.Size.X - 2.6 * 29 / 22) < 1e-6 and a.maxHp == 155 and math.abs(b.wurzel.Size.X - 2.6 * 17 / 22) < 1e-6 and b.maxHp == 80, a.wurzel.Size.X .. " / " .. b.wurzel.Size.X)
	-- Minenleger (beim Spieler): erste Mine nach 3 s, scharf nach 0,8 s, geht bei Gegnern hoch
	mit(a, {})
	mit(b, {})
	mit(c, {})
	mit(k, { mines = 1, gren = 1 })
	k.hp = 1e6
	-- ein Gegner steht 8 Studs daneben in Sicht (Ziel für die Granaten, aber außerhalb der Minen), die anderen weit weg
	local neben = k.wurzel.Position + M.Vector3.new(8, 0, 0)
	for _, v in { M.Vector3.new(8, 0, 0), M.Vector3.new(-8, 0, 0), M.Vector3.new(0, 0, 8), M.Vector3.new(0, 0, -8) } do
		if Kampf.sicht(k.wurzel.Position, k.wurzel.Position + v) then
			neben = k.wurzel.Position + v
			break
		end
	end
	local function weg()
		mit(a, {}, neben)
		for i, f in { b, c } do mit(f, {}, k.wurzel.Position + M.Vector3.new(0, 60 + i * 6, 0)) end
		for _, f in { a, b, c } do
			f.wurzel.Anchored = true
			f.hp = 1e6
		end
	end
	weg()
	M.lauf(2.4)
	local frueh = #Kampf.minen
	M.lauf(1.2)
	pruefe("Minenleger: erste Mine nach 3 s", frueh == 0 and #Kampf.minen == 1 and Kampf.minen[1].teil.Parent ~= nil, frueh .. " → " .. #Kampf.minen)
	pruefe("Granatwerfer: wirft von selbst (erste Granate nach 2,5 s)", granaten >= 1, granaten)
	if #Kampf.minen >= 1 then
		local m = Kampf.minen[1]
		local teil = m.teil
		M.lauf(1)
		mit(b, {}, m.pos + M.Vector3.new(1, 2.2, 0))
		b.hp = 100
		M.lauf(0.3)
		pruefe("Mine: geht hoch, wenn ein Gegner draufläuft (bis 38 Schaden), und ist dann weg", b.hp < 100 and b.hp >= 62 and table.find(Kampf.minen, m) == nil and teil.Parent == nil, 100 - b.hp)
	end
	weg()
	M.lauf(30)
	local eigene = 0
	for _, m in Kampf.minen do
		if m.von == k then eigene += 1 end
	end
	pruefe("Minen: höchstens 4 gleichzeitig, Granaten kommen weiter", eigene <= 4 and eigene >= 3 and granaten >= 4, eigene .. " Minen, " .. granaten .. " Granaten")
	-- Spieler: Sprünge in der Luft und Raketenstiefel
	mit(k, { jump = 1, boots = 2 })
	k.stunBis = 0
	Kampf.tempo(k)
	M.lauf(0.2)
	local hum, wurzel = k.hum, k.wurzel
	pruefe("Sprungfedern: Spieler hat 2 Sprünge und springt höher", Waffe.w.spruenge == 2 and math.abs(hum.JumpHeight - 3.85 * 1.15 ^ 2) < 1e-6, hum.JumpHeight)
	taste(true, nil, M.Enum.KeyCode.LeftShift)
	M.lauf(0.2)
	pruefe("Raketenstiefel: Sprint 1,95-fach statt 1,3-fach", math.abs(hum.WalkSpeed - 16.9 * (1.3 + 0.65)) < 1e-6, hum.WalkSpeed / 16.9)
	taste(false, nil, M.Enum.KeyCode.LeftShift)
	hum.Jump = true
	M.lauf(0.06)
	wurzel.AssemblyLinearVelocity = M.Vector3.new(0, -5, 0)
	UIS.JumpRequest:Fire() -- die noch gehaltene Taste direkt nach dem Absprung zählt nicht
	local zuFrueh = wurzel.AssemblyLinearVelocity.Y
	M.lauf(0.3)
	wurzel.AssemblyLinearVelocity = M.Vector3.new(0, -5, 0)
	UIS.JumpRequest:Fire()
	local hoch = wurzel.AssemblyLinearVelocity.Y
	M.lauf(0.35)
	wurzel.AssemblyLinearVelocity = M.Vector3.new(0, -5, 0)
	UIS.JumpRequest:Fire()
	pruefe("Doppelsprung: ein Sprung in der Luft, kein zweiter, gehaltene Taste zählt nicht doppelt", zuFrueh == -5 and hoch > 20 and wurzel.AssemblyLinearVelocity.Y == -5, zuFrueh .. " / " .. hoch)
	M.lauf(0.4)
	fehlerZeigen("Klassik-Fähigkeiten")
	-- Aufräumen: alle wieder ohne Fähigkeiten und mit vollem Leben, Minen weg
	Kampf.minenWeg()
	for _, f in table.clone(Kampf.liste) do
		f.ups = {}
		Kampf.aufstellen(f, (f.wurzel and f.wurzel.Position) or f.totPos or M.Vector3.new(0, 3, 0))
		f.k, f.d, f.t, f.serie, f.bs = 0, 0, 0, 0, 0
	end
	Waffe.granate = alt
end

-- Spielgefühl (R-0.2): Startschutz, Ducken, Rutschen, Rückstoß, Kopfschuss, Richtungsanzeige
local gefuehlFertig = false
local function gefuehl(k: any)
	local Waffe = geladen["client/Waffe"]
	local function lebender(): any
		for _ = 1, 40 do
			for _, f in Kampf.liste do
				if f ~= k and f.lebt and f.wurzel and Kampf.feind(k, f) then return f end
			end
			M.lauf(0.25)
		end
		return nil
	end
	local feind: any = lebender()
	if not feind then
		pruefe("Spielgefühl: ein Gegner ist da", false)
		return
	end
	-- 1) Startschutz: sichtbares Schild, Schaden zählt nicht, Anzeige beim Spieler, weg nach 1,6 s
	Kampf.aufstellen(k, k.wurzel.Position)
	M.lauf(0.1)
	pruefe("Startschutz: Schild an der Figur sichtbar", k.figur:FindFirstChild("Startschutz") ~= nil and k.figur:FindFirstChild("Startschutz").Visible == true)
	local hp = k.hp
	Kampf.schaden(k, 30, feind, false)
	pruefe("Startschutz: Treffer zählen nicht", k.hp == hp, k.hp)
	pruefe("Startschutz: Anzeige beim Spieler", string.find(Gui.zustandText.Text, "STARTSCHUTZ", 1, true) ~= nil, Gui.zustandText.Text)
	M.lauf(1.7)
	pruefe("Startschutz: nach 1,6 s ist das Schild weg", k.figur == nil or k.figur:FindFirstChild("Startschutz") == nil)
	-- wer schießt, verliert den Schutz sofort
	Kampf.aufstellen(k, k.wurzel.Position)
	M.lauf(0.1)
	zielen()
	k.hum:Move(M.Vector3.zero)
	taste(true, M.Enum.UserInputType.MouseButton1)
	M.lauf(0.4)
	taste(false, M.Enum.UserInputType.MouseButton1)
	pruefe("Startschutz: endet beim ersten Schuss", k.schutzBis == 0 and k.figur:FindFirstChild("Startschutz") == nil, k.schutzBis)
	fehlerZeigen("Startschutz")

	-- Für die übrigen Prüfungen bekommt der Spieler viele Lebenspunkte und steht still
	k = Kampf.von(ich)
	if not k.lebt then
		Kampf.aufstellen(k, k.wurzel and k.wurzel.Position or M.Vector3.new(0, 3, 0))
	end
	k.hp = 1e6
	local hum = k.hum
	local spd: number = Waffe.w.spd
	M.lauf(0.6)
	local normal: number = hum.WalkSpeed
	pruefe("Tempo normal: 16,9 Studs/s mal Waffenwert", math.abs(normal - 16.9 * spd) < 0.01, normal)
	-- 2) Ducken
	local wAlt = k.wi
	local ak = 1
	for i, w in D.WAFFEN do
		if w.id == "ak47" then ak = i end
	end
	Kampf.waffeSetzen(k, ak) -- eine Waffe, die streut (der Blaster streut im Stand gar nicht)
	M.lauf(0.3)
	spd = Waffe.w.spd
	normal = hum.WalkSpeed
	local streuVor = Waffe.streuung()
	taste(true, nil, M.Enum.KeyCode.C)
	M.lauf(0.8)
	pruefe("Ducken: Tempo 0,55-fach", math.abs(hum.WalkSpeed - normal * 0.55) < 0.01, hum.WalkSpeed)
	pruefe("Ducken: Figur sinkt ab (Hüfthöhe 0,5 statt 1,0)", math.abs(hum.HipHeight - 0.5) < 0.03, hum.HipHeight)
	pruefe("Ducken: Kamera 0,9 tiefer", math.abs(hum.CameraOffset.Y + 0.9) < 0.03, hum.CameraOffset.Y)
	pruefe("Ducken: Anzeige „geduckt“", Gui.zustandText.Text == "geduckt", Gui.zustandText.Text)
	local streuDuck = Waffe.streuung()
	local soll = if Waffe.w.sg then 0.85 else 0.7
	pruefe("Ducken: Schüsse streuen weniger (0,7-fach, Schrot 0,85-fach)", streuVor > 0 and math.abs(streuDuck / streuVor - soll) < 0.02, streuDuck / streuVor)
	taste(false, nil, M.Enum.KeyCode.C)
	M.lauf(0.8)
	pruefe("Aufstehen: Tempo, Hüfte und Kamera wieder normal", math.abs(hum.WalkSpeed - normal) < 0.01 and math.abs(hum.HipHeight - 1) < 0.03 and math.abs(hum.CameraOffset.Y) < 0.03, hum.WalkSpeed)
	-- 3) Sprinten und Rutschen
	taste(true, nil, M.Enum.KeyCode.LeftShift)
	M.lauf(0.2)
	pruefe("Sprint: Tempo 1,3-fach", math.abs(hum.WalkSpeed - normal * 1.3) < 0.01, hum.WalkSpeed)
	local r = k.wurzel
	feind = lebender() or feind -- der erste Gegner kann inzwischen ausgefallen sein
	local weg = if feind.wurzel then Kampf.wegZu(k, feind.wurzel.Position) else M.Vector3.new(1, 0, 0)
	local t1 = M.jetzt()
	M.lauf(0.5, function() hum:Move(M.Vector3.new(weg.X, 0, weg.Z)) end)
	taste(true, nil, M.Enum.KeyCode.C)
	M.lauf(0.1, function() hum:Move(M.Vector3.new(weg.X, 0, weg.Z)) end)
	local rutschTempo = hum.WalkSpeed
	M.lauf(0.7, function() hum:Move(M.Vector3.new(weg.X, 0, weg.Z)) end)
	local danach = hum.WalkSpeed
	pruefe("Rutschen: Ducken im Sprint gibt 1,6-faches Tempo", math.abs(rutschTempo - normal * 1.6) < 0.01, rutschTempo)
	pruefe("Rutschen: nach 0,6 s vorbei, dann geduckt (0,55-fach)", math.abs(danach - normal * 0.55) < 0.01, danach)
	-- gleich nochmal: 1,15 s Pause, also kein zweites Rutschen
	taste(false, nil, M.Enum.KeyCode.C)
	M.lauf(0.15, function() hum:Move(M.Vector3.new(weg.X, 0, weg.Z)) end)
	taste(true, nil, M.Enum.KeyCode.C)
	M.lauf(0.1, function() hum:Move(M.Vector3.new(weg.X, 0, weg.Z)) end)
	pruefe("Rutschen: Pause von 1,15 s – direkt danach kein zweites Mal", math.abs(hum.WalkSpeed - normal * 0.55) < 0.01, hum.WalkSpeed .. " nach " .. (M.jetzt() - t1) .. " s")
	taste(false, nil, M.Enum.KeyCode.C)
	taste(false, nil, M.Enum.KeyCode.LeftShift)
	hum:Move(M.Vector3.zero)
	M.lauf(0.5)
	fehlerZeigen("Ducken und Rutschen")
	local _ = r

	-- 4) Rückstoß: Bildrütteln nur bei schweren Waffen (rec über 1,4)
	local function schuss(wi: number): (number, number)
		Kampf.waffeSetzen(k, wi)
		k.ammo = k.werte.mag
		k.ladenBis, k.letzterSchuss = 0, 0
		M.lauf(2.5) -- länger als die Pause zwischen zwei Schüssen der langsamsten Waffe
		k.hp = 1e6
		Waffe.ruetteln, Waffe.kick = 0, 0
		zielen()
		hum:Move(M.Vector3.zero)
		local kickMax, ruettelMax = 0, 0
		taste(true, M.Enum.UserInputType.MouseButton1)
		M.lauf(0.25, function()
			kickMax = math.max(kickMax, Waffe.kick)
			ruettelMax = math.max(ruettelMax, Waffe.ruetteln)
		end)
		taste(false, M.Enum.UserInputType.MouseButton1)
		return kickMax, ruettelMax
	end
	local leicht, schwer = nil, nil
	for i, w in D.WAFFEN do
		local rec = R.waffe(i).rec
		if not w.gg and rec <= 1.4 and not leicht then leicht = i end
		if not w.gg and rec > 1.4 and (not schwer or rec > R.waffe(schwer).rec) then schwer = i end
	end
	if leicht and schwer then
		local alt = k.wi
		local kl, rl = schuss(leicht)
		local ks, rs = schuss(schwer)
		pruefe("Rückstoß: leichte Waffe (" .. D.WAFFEN[leicht].n .. ") ruckt, rüttelt das Bild aber nicht", kl > 0 and rl == 0, "Ruck " .. kl .. ", Rütteln " .. rl)
		pruefe("Rückstoß: schwere Waffe (" .. D.WAFFEN[schwer].n .. ") rüttelt das Bild (höchstens 18)", ks > 0 and rs > 0 and rs <= 18, "Ruck " .. ks .. ", Rütteln " .. rs)
		M.lauf(1.2)
		pruefe("Rückstoß: Rütteln klingt in gut 1 s ab", Waffe.ruetteln < 0.2, Waffe.ruetteln)
		Kampf.waffeSetzen(k, alt)
		k.ammo = k.werte.mag
	else
		pruefe("Rückstoß: leichte und schwere Waffe gefunden", false)
	end
	fehlerZeigen("Rückstoß")

	-- 5) Kopfschuss: 1,35-facher Schaden, Meldung, Zahl über dem Gegner
	local function ziel(): any
		if not k.wurzel then return nil end
		for _, f in Kampf.liste do
			-- in Sicht und sicher in Reichweite der Waffe (der Server zählt Treffer nur bis zur Reichweite)
			if f ~= k and f.lebt and f.wurzel and Kampf.feind(k, f) and (f.wurzel.Position - k.wurzel.Position).Magnitude < math.min(40, k.werte.reichweite - 4)
				and Kampf.sicht(k.wurzel.Position + M.Vector3.new(0, 1.5, 0), f.wurzel.Position) then return f end
		end
		return nil
	end
	Kampf.waffeSetzen(k, ak)
	local z, warten = ziel(), 0
	while not z and warten < 120 do
		k.hp = 1e6
		M.lauf(0.5, zielen)
		z = ziel()
		warten += 1
	end
	if z then
		hum:Move(M.Vector3.zero)
		z.schutzBis = 0
		z.hp, z.maxHp = 1e6, 1e6
		Kampf.waffeSetzen(k, ak)
		M.lauf(0.3)
		local abstand = (z.wurzel.Position - k.wurzel.Position).Magnitude
		local zahlen = 0
		local eff = workspace:FindFirstChild("Effekte")
		local function messen(teil: string): (number, boolean)
			M.zielTeil = teil
			k.ammo = k.werte.mag
			k.ladenBis, k.letzterSchuss = 0, 0
			M.lauf(0.4)
			Gui.bannerText.Text = ""
			local vor = k.d
			k.hp = 1e6
			cam.CFrame = M.CFrame.lookAt(k.wurzel.Position + M.Vector3.new(0, 1.5, 0), z.wurzel.Position)
			taste(true, M.Enum.UserInputType.MouseButton1)
			local n = 0
			while k.d == vor and n < 400 do
				-- wie im Match: zum nächsten Gegner laufen, bis er nah ist und frei steht, und auf ihn zielen
				for _, f in Kampf.liste do
					if f ~= k and f.lebt and Kampf.feind(k, f) then
						f.schutzBis = 0
						f.hp, f.maxHp = 1e6, 1e6
					end
				end
				k.hp = 1e6
				M.lauf(0.05, zielen)
				n += 1
			end
			local z2 = ziel()
			if z2 then z = z2 end
			abstand = if z.wurzel then (z.wurzel.Position - k.wurzel.Position).Magnitude else abstand
			taste(false, M.Enum.UserInputType.MouseButton1)
			M.lauf(0.1)
			if eff then
				for _, e in eff:GetChildren() do
					if e:FindFirstChildOfClass("BillboardGui") then zahlen += 1 end
				end
			end
			return k.d - vor, string.find(Gui.bannerText.Text, "KOPFSCHUSS", 1, true) ~= nil
		end
		local dRumpf, bRumpf = messen("Rumpf")
		local dKopf, bKopf = messen("Head")
		M.zielTeil = nil
		local sollR = R.schaden(k.werte, abstand, false, z.werte.kopf, z.werte.ruestung)
		local sollK = R.schaden(k.werte, abstand, true, z.werte.kopf, z.werte.ruestung)
		pruefe("Treffer am Rumpf: Schaden kommt an, keine Kopfschuss-Meldung", dRumpf > 0 and not bRumpf, dRumpf)
		pruefe("Kopfschuss: mehr Schaden als am Rumpf (Regel: " .. string.format("%.1f", sollK) .. " statt " .. string.format("%.1f", sollR) .. ")", dKopf > 0 and sollK > sollR, dKopf)
		pruefe("Kopfschuss: Meldung „KOPFSCHUSS“ erscheint", bKopf, Gui.bannerText.Text)
		pruefe("Treffer: Summe neben dem Fadenkreuz mit „!“ bei Kopfschuss", string.sub(Gui.summeText.Text, -1) == "!", Gui.summeText.Text)
		pruefe("Treffer: Schadenszahlen schweben über dem Gegner", zahlen > 0, zahlen)
		for _, f in Kampf.liste do
			if f ~= k and not f.zombie and f.maxHp > 1000 then
				f.maxHp = 100
				f.hp = 100
			end
		end
		hum:Move(M.Vector3.zero)
		Kampf.waffeSetzen(k, wAlt)
		k.ammo = k.werte.mag
	else
		pruefe("Kopfschuss: Gegner in Sicht gefunden", false)
	end
	fehlerZeigen("Kopfschuss")

	-- 6) Richtungsanzeige: Treffer von hinten zeigt nach unten (180°), von vorn nach oben (0°)
	k = Kampf.von(ich)
	feind = lebender() or feind
	if k.lebt and feind.lebt then
		k.schutzBis = 0
		k.hp = 1e6
		local auge = k.wurzel.Position + M.Vector3.new(0, 1.5, 0)
		local alt = feind.wurzel.Position
		local function von(dx: number, dz: number): number
			cam.CFrame = M.CFrame.lookAt(auge, auge + M.Vector3.new(0, 0, -10))
			feind.wurzel.Position = k.wurzel.Position + M.Vector3.new(dx, 0, dz)
			Kampf.schaden(k, 5, feind, false)
			return (Gui.woher.Rotation % 360 + 360) % 360 -- sofort ablesen, bevor ein anderer Gegner trifft
		end
		local vorn, hinten, rechts = von(0, -10), von(0, 10), von(10, 0)
		feind.wurzel.Position = alt
		pruefe("Richtungsanzeige: vorn 0°, rechts 90°, hinten 180°", (vorn < 2 or vorn > 358) and math.abs(rechts - 90) < 2 and math.abs(hinten - 180) < 2, vorn .. " / " .. rechts .. " / " .. hinten)
	end
	k.hp = k.maxHp
	fehlerZeigen("Richtungsanzeige")
end
-- Festhängen: Läufer (Bot oder Zombie), die laufen wollen, aber sich 4 s lang kaum vom Fleck bewegen
local festMerk: { [any]: any } = {}
local festFaelle, laufSekunden = 0, 0
local FEST_ZEIGEN = false
local function festPruefen()
	for _, f in Kampf.liste do
		if (f.bot or f.zombie) and f.lebt and f.wurzel and f.hum then
			local l = f.hum._p._lauf
			local will = l and M.Vector3.new(l.X, 0, l.Z).Magnitude > 0.1
			-- Nicht mitzählen: Bots im Gefecht (weichen absichtlich auf der Stelle aus) und Zombies, die schon am Ziel stehen
			if f.bot and f.ki.ziel then will = false end
			if will then
				for _, g in Kampf.liste do
					if g ~= f and g.lebt and g.wurzel and Kampf.feind(f, g) and (g.wurzel.Position - f.wurzel.Position).Magnitude < 6 then will = false end
				end
			end
			local m = festMerk[f]
			if not m or not will or (f.wurzel.Position - m.pos).Magnitude > 2.5 then
				festMerk[f] = { pos = f.wurzel.Position, seit = M.jetzt(), gezaehlt = false }
			elseif M.jetzt() - m.seit > 4 and not m.gezaehlt then
				m.gezaehlt = true
				festFaelle += 1
				if FEST_ZEIGEN then
					local wp = f.ki.wp
					print("      fest:", if f.zombie then "Zombie" else "Bot", standLetzt.modus, standLetzt.karte, "bei", math.floor(f.wurzel.Position.X), math.floor(f.wurzel.Position.Z),
						"lauf", l.X, l.Z, "wp", wp and math.floor(wp.X), wp and math.floor(wp.Z), "blockiert", M.blockiert(f.wurzel.Position.X, f.wurzel.Position.Z), "geradeFrei", wp and Karten.geradeFrei(f.wurzel.Position, wp))
				end
			end
			if will then laufSekunden += 2 end
		end
	end
end
for _ = 1, 20 do
	local offen = 0
	for _, m in { "dm", "tdm", "gg", "bz", "kl", "zm" } do
		if not gespielt[m] then offen += 1 end
	end
	if offen == 0 then break end
	matches += 1
	-- warten bis Pause, dann für die gewünschte Spielart stimmen (falls sie zur Wahl steht)
	local sicher = 0
	while standLetzt.phase ~= "pause" and sicher < 400 do
		M.lauf(1)
		sicher += 1
	end
	-- für eine Spielart stimmen, die noch nicht dran war (falls eine zur Wahl steht)
	local nr = nil
	for i, w in standLetzt.wahl do
		if not gespielt[w.modus] then nr = i end
	end
	pruefe("Abstimmung zeigt Spielart und Karte", standLetzt.wahl[1].modus ~= nil and standLetzt.wahl[1].karte ~= nil)
	if nr then
		Aktion:FireServer("stimme", nr)
	end
	sicher = 0
	while standLetzt.phase ~= "spiel" and sicher < 60 do
		M.lauf(1)
		sicher += 1
	end
	fehlerZeigen("Match-Start")
	local echt = standLetzt.modus
	gespielt[echt] = true
	local k = Kampf.von(ich)
	pruefe("Match läuft (" .. tostring(echt) .. "), Spieler hat einen Roboter", standLetzt.phase == "spiel" and k ~= nil and ich.Character ~= nil, #Kampf.liste .. " Kämpfer")
	-- Dauerfeuer, zwischendurch Zielen, Sprinten, Nachladen, Tafel, Zombie-Laden
	taste(true, M.Enum.UserInputType.MouseButton1)
	local t0, xpVor, matchesVor = M.jetzt(), p.xp, p.st.matches
	if (echt == "dm" or echt == "tdm") and not gefuehlFertig then -- nicht in Blitz (ein Treffer reicht) oder Gun Game (Waffe wechselt)
		gefuehlFertig = true
		taste(false, M.Enum.UserInputType.MouseButton1)
		gefuehl(k)
		taste(true, M.Enum.UserInputType.MouseButton1)
		k = Kampf.von(ich)
	end
	if echt == "bz" then
		taste(false, M.Enum.UserInputType.MouseButton1)
		blitz(k)
		taste(true, M.Enum.UserInputType.MouseButton1)
	end
	-- Klassik: Runden beobachten
	local kl = { runden = {} :: { any }, karten = {} :: { [string]: boolean }, mehr = 0, wahlen = 0, falschAnzahl = 0, gewaehlt = 0, letzteRunde = 0, lebend = 99, meinePunkte = 0, grossKarte = 0, gleicheKarte = 0, letzteKarte = "", erste = nil :: any, zeitAus = false }
	if echt == "kl" then
		taste(false, M.Enum.UserInputType.MouseButton1)
		klassik(k)
		taste(true, M.Enum.UserInputType.MouseButton1)
		k = Kampf.von(ich)
		t0 = M.jetzt()
	end
	local function klSehen()
		local s = standLetzt
		if s.modus ~= "kl" or s.phase ~= "spiel" then return end
		if s.runde ~= kl.letzteRunde then
			kl.letzteRunde = s.runde
			kl.lebend = 99
			if s.karte == kl.letzteKarte then kl.gleicheKarte += 1 end
			kl.letzteKarte = s.karte
			for _, kk in D.KARTEN do
				if kk.n == s.karte and kk.big then kl.grossKarte += 1 end
			end
			kl.wahlOffen = true
		end
		if s.klPhase == "kampf" then
			local n = 0
			for _, f in Kampf.liste do
				if f.lebt then n += 1 end
			end
			if n > kl.lebend then kl.mehr += 1 end
			kl.lebend = n
		end
		if Gui.eigeneText.Text ~= "" then kl.anzeige = Gui.eigeneText.Text end
		local f = Kampf.von(ich)
		if s.klPhase == "wahl" and s.klWahl and kl.wahlOffen and f then
			kl.wahlOffen = false
			kl.wahlen += 1
			-- Sieger der Runde: 3 Karten, sonst 4
			local soll = if f.punkte > kl.meinePunkte then 3 else 4
			kl.meinePunkte = f.punkte
			if #s.klWahl ~= soll then kl.falschAnzahl += 1 end
			if not kl.erste then
				-- beim ersten Mal über die Karte auf dem Bildschirm wählen
				kl.erste = { id = s.klWahl[2].id, sichtbar = Gui.wahlFenster.Visible, karten = #Gui.wahlKarten(), titel = Gui.wahlKarten()[2]:FindFirstChild("Titel").Text, name = s.klWahl[2].n }
				Gui.wahlKarten()[2].Activated:Fire()
			else
				Aktion:FireServer("perk", 1)
			end
		end
	end
	local schritt = 0
	while standLetzt.phase == "spiel" and M.jetzt() - t0 < (if echt == "zm" then 240 elseif echt == "kl" then 3000 else 520) do
		-- Zombies: Der Test-Spieler steht still; damit er mehrere Wellen sieht, hat er 150 s lang riesige Lebenspunkte
		M.lauf(2, function()
			zielen()
			if echt == "kl" then klSehen() end
			if echt == "zm" and M.jetzt() - t0 >= 150 then
				local f = Kampf.von(ich)
				if f and f.hp > 1000 then f.hp = 100 end
			end
			if echt == "zm" and M.jetzt() - t0 < 150 then
				for _, f in Kampf.liste do
					if f.spieler == ich and f.lebt then f.hp = 1e6 end
				end
			end
		end)
		schritt += 1
		if schritt % 7 == 0 then
			taste(true, M.Enum.UserInputType.MouseButton2)
			M.lauf(0.5, zielen)
			taste(false, M.Enum.UserInputType.MouseButton2)
		end
		if schritt % 11 == 0 then
			taste(true, nil, M.Enum.KeyCode.R)
			taste(true, nil, M.Enum.KeyCode.Tab)
			M.lauf(0.3)
			taste(false, nil, M.Enum.KeyCode.Tab)
		end
		if echt == "zm" and schritt % 13 == 0 then
			taste(true, nil, M.Enum.KeyCode.B)
			M.lauf(0.2)
			for i = 1, 8 do Aktion:FireServer("zmKauf", i) end
			Gui.menu(nil)
			taste(true, M.Enum.UserInputType.MouseButton1)
		end
		festPruefen()
		if #M.fehler > 0 then break end
	end
	taste(false, M.Enum.UserInputType.MouseButton1)
	fehlerZeigen("Match " .. tostring(echt))
	local dauer = M.jetzt() - t0
	local kk = Kampf.von(ich)
	local zeile = "Abschüsse " .. (if kk then kk.k else "?") .. ", Tode " .. (if kk then kk.t else "?") .. ", Dauer " .. math.floor(M.jetzt() - t0) .. " s"
	if echt == "zm" then
		pruefe("Zombies: Wellen kommen, Spieler trifft", (standLetzt.runde or 0) >= 2 and kk and kk.k > 0, "Welle " .. tostring(standLetzt.runde) .. ", " .. zeile)
		-- Zombies enden erst, wenn alle Menschen am Boden sind: weiterlaufen ohne zu schießen
		sicher = 0
		while standLetzt.phase == "spiel" and sicher < 900 do
			M.lauf(1)
			sicher += 1
		end
		fehlerZeigen("Zombies bis zum Ende")
		dauer = M.jetzt() - t0
	else
		print("    " .. zeile)
		if echt == "kl" then
			local beste, bester = 0, nil
			for _, e in standLetzt.tafel do
				if e.punkte > beste then beste, bester = e.punkte, e.name end
			end
			pruefe("Klassik: endet, sobald jemand 5 Runden gewonnen hat", beste == 5 and standLetzt.sieger == bester, tostring(bester) .. " mit " .. beste .. " nach " .. kl.letzteRunde .. " Runden, " .. math.floor(dauer) .. " s")
			pruefe("Klassik: in einer Runde steht niemand wieder auf", kl.mehr == 0, kl.mehr)
			pruefe("Klassik: jede Runde eine andere, normal große Karte", kl.gleicheKarte == 0 and kl.grossKarte == 0 and kl.letzteRunde >= 5, kl.letzteRunde .. " Runden")
			pruefe("Klassik: nach jeder Runde Karten zur Wahl – 3 für den Sieger, 4 für die anderen", kl.wahlen >= kl.letzteRunde - 1 and kl.wahlen >= 4 and kl.falschAnzahl == 0, kl.wahlen .. " Wahlen, " .. kl.falschAnzahl .. " falsch")
			local e1 = kl.erste
			pruefe("Klassik: Karten erscheinen auf dem Bildschirm und lassen sich antippen", e1 ~= nil and e1.sichtbar and e1.karten >= 3 and e1.titel == e1.name and kk ~= nil and (kk.ups[e1.id] or 0) >= 1, e1 and (e1.name .. " sichtbar=" .. tostring(e1.sichtbar) .. " karten=" .. e1.karten .. " titel=" .. tostring(e1.titel) .. " stufe=" .. tostring(kk and kk.ups[e1.id])))
			local summe, passt = 0, true
			for _, f in Kampf.liste do
				local n = 0
				for _, st in f.ups do n += st end
				if f == kk then summe = n end
				-- jeder hat je gespielter Wahl genau eine Fähigkeit bekommen (auch Bots und der Gast, der nie tippt)
				if n ~= kl.wahlen then passt = false end
			end
			pruefe("Klassik: jeder bekommt je Runde eine Fähigkeit (Bots wählen selbst, ohne Tippen gilt nach 30 s die erste Karte)", passt and summe == kl.wahlen, summe .. " Fähigkeiten nach " .. kl.wahlen .. " Wahlen")
			pruefe("Klassik: eigene Fähigkeiten stehen in der Anzeige", e1 ~= nil and string.find(kl.anzeige or "", e1.name, 1, true) ~= nil, kl.anzeige)
		end
		if echt == "bz" then
			local beste = 0
			for _, e in standLetzt.tafel do beste = math.max(beste, e.punkte) end
			pruefe("Blitz: endet bei 25 Punkten oder nach 3 Minuten", beste >= 25 or dauer >= 178, beste .. " Punkte, " .. math.floor(dauer) .. " s")
		end
	end
	abschuesse += if kk then kk.k else 0
	schadenSumme += if kk then kk.d else 0
	pruefe("Match endet von selbst", standLetzt.phase == "ende", standLetzt.phase)
	-- Gewertet wird wie im Browser-Spiel erst ab 60 s Spielzeit mit Beteiligung (ohne Wände enden Matches hier manchmal früher)
	local mitgemacht = kk ~= nil and (kk.k > 0 or kk.d >= 100 or (echt == "zm" and (standLetzt.runde or 0) > 1))
	local soll = if not mitgemacht or dauer < 58 then 0 elseif dauer > 64 then 1 else nil
	pruefe("Ergebnis: XP passen zur Leistung", (p.xp > xpVor) == (kk ~= nil and (kk.k > 0 or kk.d >= 6 or (echt == "zm" and (standLetzt.runde or 0) > 1))), "+" .. (p.xp - xpVor) .. " XP")
	pruefe("Match zählt nur ab 60 s mit Beteiligung", soll == nil or p.st.matches == matchesVor + soll, "Dauer " .. math.floor(dauer) .. " s, gezählt: " .. (p.st.matches - matchesVor))
	M.lauf(3)
	fehlerZeigen("Ergebnis-Anzeige " .. tostring(echt))
end
local anzahl = 0
for _ in gespielt do anzahl += 1 end
pruefe("Spielgefühl-Prüfungen sind gelaufen", gefuehlFertig)
pruefe("Alle sechs Spielarten gespielt", anzahl == 6, anzahl .. " Spielarten in " .. matches .. " Matches")
pruefe("Spieler trifft und erzielt Abschüsse (Schaden kommt beim Server an)", abschuesse > 0 and schadenSumme > 0, abschuesse .. " Abschüsse, " .. math.floor(schadenSumme) .. " Schaden")
pruefe("Bots und Zombies hängen kaum fest (höchstens 1 Fall je 100 Lauf-Sekunden)", festFaelle <= math.max(2, laufSekunden / 100), festFaelle .. " Fälle in " .. laufSekunden .. " Lauf-Sekunden")

-- 5) Aufräumen: keine Figuren-Leichen, Spieler geht, Spielstand wird gespeichert
local schreibVor = M.lagerSchreiben or 0
game:GetService("Players").PlayerRemoving:Fire(zweiter)
zweiter.Parent = nil
M.lauf(2)
fehlerZeigen("Spieler geht")
pruefe("Spielstand beim Gehen gespeichert", (M.lagerSchreiben or 0) > schreibVor and M.lager["u1002"] ~= nil)
pruefe("Gegangener Spieler ist kein Kämpfer mehr", Kampf.von(zweiter) == nil)
local modelle = 0
for _, k in workspace:GetChildren() do
	if k.ClassName == "Model" and k:FindFirstChild("HumanoidRootPart") then modelle += 1 end
end
pruefe("Keine übrig gebliebenen Roboter in der Welt", modelle <= #Kampf.liste + 1, modelle .. " Roboter, " .. #Kampf.liste .. " Kämpfer")
if M.schliessen then
	M.task.spawn(M.schliessen)
	M.lauf(1)
	fehlerZeigen("Server schließt")
	pruefe("Beim Schließen des Servers gespeichert", M.lager["u1001"] ~= nil and M.lager["u1001"].xp == p.xp)
end
-- gespeicherter Stand wird beim Wiederkommen geladen
local wieder = M.spieler("Tester", 1001)
game:GetService("Players").PlayerAdded:Fire(wieder)
M.lauf(1)
fehlerZeigen("Wiederkommen")
pruefe("Wiederkommen lädt den gespeicherten Stand", Spielstand.von(wieder) and Spielstand.von(wieder).xp == p.xp)

-- 6) Alle Karten bauen, Start- und Randpunkte liegen im Feld
local kartenOk, teile = true, 0
for i = 1, #D.KARTEN do
	local gut, f = pcall(function()
		Karten.bauen(i)
		local m = D.KARTEN[i]
		for _ = 1, 20 do
			for _, pt in { Karten.startpunkt(), Karten.startpunkt(0), Karten.startpunkt(1), Karten.randpunkt() } do
				assert(math.abs(pt.X) <= m.w / 2 + 1 and math.abs(pt.Z) <= m.h / 2 + 1, "Punkt außerhalb der Karte " .. m.n)
			end
		end
		teile += #Karten.nurKarte()[1]:GetDescendants()
	end)
	if not gut then
		kartenOk = false
		print("      Karte " .. i .. ": " .. tostring(f))
	end
end
fehlerZeigen("Karten bauen")
pruefe("Alle " .. #D.KARTEN .. " Karten lassen sich bauen", kartenOk, teile .. " Bauteile zusammen")

-- 7) Wegenetz: Auf jeder Karte läuft ein Läufer von Punkt zu Punkt – gegen die echten Blöcke der Karte, nicht gegen das Netz
local laeufe, angekommen, ohneWeg, schlecht = 0, 0, 0, {}
for i = 1, #D.KARTEN do
	Karten.bauen(i)
	for _ = 1, 12 do
		local a, b = Karten.startpunkt(), Karten.startpunkt()
		laeufe += 1
		local punkt, laenge = Karten.wegpunkt(Karten.feld(b), a)
		if not punkt then
			ohneWeg += 1
		else
			local pos = a
			local zeit, grenze = 0, math.max(laenge, (b - a).Magnitude) / 17 * 1.6 + 4
			local da = false
			while zeit < grenze do
				local flach = M.Vector3.new(b.X - pos.X, 0, b.Z - pos.Z)
				if flach.Magnitude < 3 then
					da = true
					break
				end
				local ziel = if Karten.geradeFrei(pos, b) then b else (Karten.wegpunkt(Karten.feld(b), pos))
				if not ziel then break end
				local r = M.Vector3.new(ziel.X - pos.X, 0, ziel.Z - pos.Z)
				if r.Magnitude > 0.01 then
					r = r.Unit * (17 * 0.05)
					pos = M.schritt(pos, r.X, r.Z, false)
				end
				zeit += 0.05
			end
			if da then angekommen += 1 else table.insert(schlecht, D.KARTEN[i].n) end
		end
	end
end
fehlerZeigen("Wegenetz")
pruefe("Wegenetz: Läufer kommen auf allen 20 Karten um die Hindernisse ans Ziel", angekommen + ohneWeg == laeufe and ohneWeg <= laeufe * 0.1,
	angekommen .. " von " .. laeufe .. " angekommen, " .. ohneWeg .. " ohne Weg" .. (if #schlecht > 0 then ", nicht angekommen auf: " .. table.concat(schlecht, ", ") else ""))

if #M.warnungen > 0 then
	print("  Warnungen des Spiels: " .. #M.warnungen)
	local g = {}
	for _, w in M.warnungen do
		if not g[w] then
			g[w] = true
			print("      " .. string.sub(w, 1, 200))
		end
	end
end
print(if ok then "Alle " .. n .. " Ablauf-Prüfungen bestanden (simulierte Spielzeit " .. math.floor(M.jetzt()) .. " s)" else "FEHLER im Ablauf-Test")
if not ok then error("Ablauf-Test fehlgeschlagen") end
