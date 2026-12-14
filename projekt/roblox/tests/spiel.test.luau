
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
for _, n in { "Daten", "Regeln", "Bau", "Netz" } do modul("shared/" .. n, sh) end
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
		-- wie ein echter Spieler auf den Gegner zulaufen, bis er in Reichweite ist
		local weg = best.wurzel.Position - k.wurzel.Position
		k.hum:Move(if bd > 22 then M.Vector3.new(weg.X, 0, weg.Z) else M.Vector3.zero)
	end
end
local abschuesse, matches = 0, 0
for _ = 1, 12 do
	local offen = 0
	for _, m in { "dm", "tdm", "gg", "zm" } do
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
	local schritt = 0
	while standLetzt.phase == "spiel" and M.jetzt() - t0 < (if echt == "zm" then 240 else 520) do
		-- Zombies: Der Test-Spieler steht still; damit er mehrere Wellen sieht, hat er 150 s lang riesige Lebenspunkte
		M.lauf(2, function()
			zielen()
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
		pruefe("Spieler trifft Gegner (Schaden kommt beim Server an)", kk and kk.d > 0, zeile)
	end
	abschuesse += if kk then kk.k else 0
	pruefe("Match endet von selbst", standLetzt.phase == "ende", standLetzt.phase)
	-- Gewertet wird wie im Browser-Spiel erst ab 60 s Spielzeit mit Beteiligung (ohne Wände enden Matches hier manchmal früher)
	local mitgemacht = kk ~= nil and (kk.k > 0 or kk.d >= 100 or (echt == "zm" and (standLetzt.runde or 0) > 1))
	local soll = if not mitgemacht or dauer < 58 then 0 elseif dauer > 64 then 1 else nil
	pruefe("Ergebnis: XP gutgeschrieben", p.xp > xpVor, "+" .. (p.xp - xpVor) .. " XP")
	pruefe("Match zählt nur ab 60 s mit Beteiligung", soll == nil or p.st.matches == matchesVor + soll, "Dauer " .. math.floor(dauer) .. " s, gezählt: " .. (p.st.matches - matchesVor))
	M.lauf(3)
	fehlerZeigen("Ergebnis-Anzeige " .. tostring(echt))
end
local anzahl = 0
for _ in gespielt do anzahl += 1 end
pruefe("Alle vier Spielarten gespielt", anzahl == 4, anzahl .. " Spielarten in " .. matches .. " Matches")
pruefe("Spieler erzielt Abschüsse", abschuesse > 0, abschuesse)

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
