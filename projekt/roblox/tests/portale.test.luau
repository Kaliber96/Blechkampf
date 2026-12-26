-- Prüfungen zu den sieben Portalen (26.12., zweite Runde). Geht auch an einem alten Stand (PROJEKT=…): Dort sind sie rot.
local gut, schlecht = 0, 0
local function pruefe(name: string, ok: boolean, zusatz: string?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "✓ " else "✗ ") .. name .. (if zusatz then "  (" .. zusatz .. ")" else ""))
end
local V, C = M.Vector3.new, M.CFrame
local Lob, Lei, PO, G, Ton = holen("server/Lobby"), holen("client/Leistung"), holen("client/Portalbild"), holen("client/Portalgang"), holen("client/Ton")
local HM, R, Bau, Halle = holen("shared/Hallenmass"), holen("shared/Regeln"), holen("shared/Bau"), nil
local rs = game:GetService("RunService")
Lob.MITTE = V(0, 0, 0)
local ich = game:GetService("Players").LocalPlayer or M.spieler("Probe", 1, true)
if not ich:FindFirstChildOfClass("PlayerGui") then M.Instance.new("PlayerGui").Parent = ich end
Lob.sofort = true
Lob.bauen()
local halle: any = workspace.Lobby
local wahl = {}
for i, m in R.PORTALE do wahl[i] = { modus = m, karte = 2, modusName = m, karteName = m } end
local cam = workspace.CurrentCamera or M.Instance.new("Camera")
workspace.CurrentCamera, cam.FieldOfView, cam.Parent = cam, 70, workspace
local stand = { phase = "pause", wartet = true, wahl = wahl, stimmen = { 0, 0, 0, 0, 0, 0, 0 } }

-- ---------- 1) Schüsse gehen im Trubel der Portale nicht unter (vor allem anderen: noch läuft kein Ton) ----------
Ton.start()
M.lauf(4)
cam.CFrame = C.new(0, 5, 0)
do
	local function schuesse(): number
		local da = 0
		for i = 1, 5 do if Ton.ton("schuss_rifle", 1, 0.35, V(95, 5, i)) or Ton.ton("schuss_smg", 1, 0.35, V(95, 5, i)) then da += 1 end end
		return da
	end
	local vorher = schuesse()
	M.lauf(6)
	for i = 1, 8 do
		Ton.ton("portal_schlag", 1.1, 0.5, V(10, 5, i), 70)
		Ton.ton("portal_knistern", 1.1, 0.35, V(10, 5, i), 60)
		Ton.ton("portal_hall", 1.15, 0.25, V(10, 5, i), 80)
	end
	M.lauf(1)
	local danach = schuesse()
	pruefe("Töne: Laufen acht Spieler zugleich durch die Portale, hört man eine Sekunde später ferne Schüsse wie sonst", vorher == 5 and danach == 5, string.format("vorher %d von 5, danach %d von 5", vorher, danach))
	M.lauf(6)
end

-- ---------- 2) Die Halle kommt beim Spieler in Stücken an ----------
do
	local Riss = holen("client/Portalriss")
	local bauten = 0
	local alt = Riss.bauen
	Riss.bauen = function(...) bauten += 1 return alt(...) end
	local spaet = {}
	for _, t in halle:GetChildren() do if string.find(t.Name, "^Portal") or t.Name == "Bildschirm" then table.insert(spaet, t) end end
	for _, t in spaet do t.Parent = nil end
	PO.start()
	local i, vorher, weg = 1, 0, 0
	for bild = 1, 150 do
		for _ = 1, 10 do if spaet[i] then spaet[i].Parent = halle i += 1 end end
		if bild == 2 or bild % 33 == 0 then PO.stand(stand) Ton.stand(stand) end
		rs.RenderStepped:Fire(1 / 30)
		if #PO.portale < vorher then weg += 1 end
		vorher = #PO.portale
		M.lauf(0.03)
	end
	local summt, matt = 0, 0
	for _, t in halle:GetChildren() do
		if t.Name == "PortalScheibe" and t:FindFirstChild("PortalSummen") then summt += 1 end
		if t.Name == "PortalStein" and t.Material ~= holen("client/Portalstoff").STOFFE[wahl[t:GetAttribute("Nr")].modus].felsstoff then matt += 1 end
	end
	Riss.bauen = alt
	pruefe("Ankunft in Stücken (10 Teile je Bild): Jedes Portal wird genau einmal gebaut, keines verschwindet wieder, alle sieben können summen, jeder Randstein trägt den Stoff der Spielart", bauten == 7 and weg == 0 and #PO.portale == 7 and summt == 7 and matt == 0,
		string.format("%d gebaut, %d-mal wieder weg, %d da, %d summen, %d Steine ohne Stoff", bauten, weg, #PO.portale, summt, matt))
	-- Grafik-Stufe wechseln: Nie fehlt eines
	local wenigst = 7
	for _, st in { 2, 1, 2, 3 } do
		Lei.stufe = st
		for _ = 1, 40 do
			rs.RenderStepped:Fire(1 / 30)
			local o = workspace:FindFirstChild("Portalbild")
			local da = 0
			for _, p in PO.portale do if p.ordner.Parent and o then da += 1 end end
			wenigst = math.min(wenigst, da)
			M.lauf(0.03)
		end
	end
	pruefe("Grafik-Stufe umgestellt: Jedes Portal bleibt stehen, bis sein Nachfolger da ist – in keinem Bild fehlt eines", wenigst == 7 and #PO.portale == 7, "wenigstens " .. wenigst .. " da")
end

-- ---------- 3) Durchgang: Teilchen und Töne ----------
Lei.stufe = 3
for _ = 1, 40 do rs.RenderStepped:Fire(1 / 30) M.lauf(0.03) end
local figur = Bau.roboter({ name = "Ich", farbe = M.Color3.fromRGB(230, 120, 40) })
figur.Parent = workspace
ich.Character = figur
G.start()
local raus = 0
M.meta.METH.Emit = function(_, n) raus += n end
local klang: { any } = {}
local zeit = 0
local echt = Ton.ton
Ton.ton = function(n, tempo, laut, ort, weit)
	local s = { SoundId = if n == "portal_sog" or n == "portal_tunnel" then "rbxassetid://9114365483" else "x", PlaybackSpeed = (tempo or 1) * (if n == "portal_sog" then 0.9 else 1), TimePosition = 0, Stop = function() end }
	table.insert(klang, { n = n, t = zeit, s = s, laut = laut or 0.5, ort = ort })
	return s
end
local function lauf(sek: number, je: ((i: number) -> ())?)
	for i = 1, math.floor(sek / 0.03 + 0.5) do -- M.lauf rechnet in Bildern zu 0,03 s und ruft alles auf, was am Bild hängt
		if je then je(i) end
		zeit += 0.03
		Ton.summenNah(cam.CFrame.Position)
		rs.RenderStepped:Fire(0.03)
		M.lauf(0.02)
	end
end
local cf = HM.portal(V(0, 0, 0), 1)
local function hinter(z: number, dreh: number): any return C.lookAt((cf * C.new(0.4, 7, z - 12 * dreh)).Position, (cf * C.new(0.4, 5, z + 4 * dreh)).Position) end
local function stelle(z: number, dreh: number?)
	figur.PrimaryPart.CFrame = cf * C.new(0.4, 3.7, z) * C.Angles(0, math.pi, 0)
	cam.CFrame = hinter(z, dreh or 1)
end
stelle(-14)
lauf(6)
stelle(-14, -1)
lauf(1)
stelle(-14)
lauf(0.3)
raus = 0
table.clear(klang)
local quert = nil
lauf(1.3, function(i)
	local z = -14 + i * 22 * 0.03
	stelle(z)
	if not quert and z >= 0 then quert = zeit end
end)
pruefe("Durchgang: Auch gleich nach dem Umschauen reißt es im Riss kräftig (mindestens 40 Teilchen)", raus >= 40, raus .. " Teilchen")
do
	local spitze, sog
	for _, k in klang do if k.n == "portal_sog" then sog = k end end
	if sog then spitze = sog.t + (2.2 - sog.s.TimePosition) / sog.s.PlaybackSpeed end
	pruefe("Durchgang: Der Sog schwillt genau bis zu dem Augenblick an, in dem man im Riss steht (Höhepunkt höchstens 0,2 s daneben)", spitze ~= nil and math.abs(spitze - quert) <= 0.2, if spitze then string.format("%.2f s daneben", spitze - quert) else "kein Sog")
end
-- Fünf laufen kurz nacheinander durch dasselbe Portal
do
	lauf(6)
	figur.PrimaryPart.CFrame = C.new(0, 3.7, 6)
	cam.CFrame = C.lookAt(V(0, 7, 16), V(0, 7, -40))
	local andere = {}
	for i = 1, 5 do
		local p = M.spieler("S" .. i, 10 + i, false)
		local f = Bau.roboter({ name = "S", farbe = M.Color3.fromRGB(230, 120, 40) })
		f.Parent = workspace
		p.Character = f
		f.PrimaryPart.CFrame = C.new(0, 3.7, 60 + i * 4)
		andere[i] = f
	end
	lauf(6)
	raus = 0
	local vor, bisher, je = G.fremd, 0, {}
	lauf(4.4, function(i)
		for k, f in andere do
			local t = i * 0.03 - 1 - (k - 1) * 0.4
			if t > -1 and t < 1.2 then f.PrimaryPart.CFrame = cf * C.new((k % 3 - 1) * 1.5, 3.7, -11 + math.max(0, t) * 22) elseif t >= 1.2 then f.PrimaryPart.CFrame = C.new(0, 3.7, 60 + k * 4) end
		end
		if G.fremd > vor then
			table.insert(je, raus - bisher)
			vor, bisher = G.fremd, raus
		end
	end)
	local wenig = 99
	for _, n in je do wenig = math.min(wenig, n) end
	pruefe("Durchgang: Laufen fünf im Abstand von 0,4 s hindurch, sieht man es bei jedem (mindestens 12 Teilchen)", #je >= 5 and wenig >= 12, table.concat(je, ", "))
	for _, f in andere do f:Destroy() end
end
-- Im Riss hin und her zappeln
do
	stelle(-6)
	lauf(6)
	table.clear(klang)
	local z, r, vor = -2.2, 1, G.zahl
	lauf(3, function()
		z += r * 22 * 0.03
		if z > 2.2 then r = -1 elseif z < -2.2 then r = 1 end
		stelle(z)
	end)
	local schlaege = 0
	for _, k in klang do if k.n == "portal_schlag" then schlaege += 1 end end
	pruefe("Durchgang: Wer drei Sekunden im Riss hin und her läuft, löst das volle Programm höchstens alle 2,5 s aus, sonst knistert es leise", G.zahl - vor >= 8 and schlaege <= 2, string.format("%d-mal hindurch, %d Schläge", G.zahl - vor, schlaege))
end
-- Hineinlaufen zählt als Stimme: Der Schlag kommt einmal (beim Durchgang), nicht schon beim Betreten. Dabei das Summen
do
	stelle(-45)
	lauf(4)
	table.clear(klang)
	local summ
	for _, t in halle:GetDescendants() do if t.Name == "PortalSummen" and (t.Parent.Position - cf.Position).Magnitude < 12 then summ = t end end
	local tief, hoch, sprung, vorS = 9, 0, 0, nil
	local gesagt = false
	lauf(3.4, function(i)
		local z = math.min(8, -45 + i * 22 * 0.03)
		stelle(z)
		if not gesagt and z > -6 then
			gesagt = true
			PO.stand({ phase = "pause", wartet = false, rest = 20, wahl = wahl, stimmen = { 1, 0, 0, 0, 0, 0, 0 }, meineStimme = 1 })
		end
		if summ then
			tief, hoch = math.min(tief, summ.PlaybackSpeed), math.max(hoch, summ.PlaybackSpeed)
			if vorS then sprung = math.max(sprung, math.abs(summ.PlaybackSpeed - vorS) / vorS) end
			vorS = summ.PlaybackSpeed
		end
	end)
	local schlaege, raste = 0, 0
	for _, k in klang do if k.n == "portal_schlag" then schlaege += 1 elseif k.n == "portal_raste" then raste += 1 end end
	pruefe("Stimme durch Hineinlaufen: Ein Schlag beim Durchgang, dazu das Einrasten – kein zweiter Schlag kurz davor", schlaege == 1 and raste == 1, schlaege .. " Schläge, " .. raste .. "-mal eingerastet")
	pruefe("Summen: Wird beim Herankommen lauter, aber höchstens ein Achtel höher (sonst reibt es sich mit dem Nachbarportal)", summ ~= nil and hoch / tief <= 1.13, if summ then string.format("%.0f %% höher", (hoch / tief - 1) * 100) else "kein Summen")
end
Ton.ton = echt

-- ---------- 4) Gestell ----------
do
	local arten: { [number]: string } = {}
	for i = 1, 7 do
		local q = HM.portal(V(0, 0, 0), i)
		local namen: { [string]: number } = {}
		for _, t in halle:GetChildren() do
			if string.find(t.Name, "^Portal") and t.Name ~= "PortalAnker" and (t.Position - q.Position).Magnitude < 26 then
				local n = t.Name .. (if t.Shape == M.Enum.PartType.Cylinder then "o" else "")
				namen[n] = (namen[n] or 0) + 1
			end
		end
		local l = {}
		for n, k in namen do table.insert(l, n .. k) end
		table.sort(l)
		arten[i] = table.concat(l, " ")
	end
	local viele, zahl, gleich = {}, 0, 0
	for _, a in arten do if not viele[a] then viele[a] = true zahl += 1 end end
	for i = 1, 6 do if arten[HM.VON_LINKS[i]] == arten[HM.VON_LINKS[i + 1]] then gleich += 1 end end
	pruefe("Gestell: Drei Bauarten halten die sieben Risse offen, nebeneinander stehen nie zwei gleiche", zahl >= 3 and gleich == 0, zahl .. " Bauarten, " .. gleich .. " gleiche Nachbarn")
	local fest = 0
	for _, t in halle:GetChildren() do if t.Name == "Schirmholm" and t.CanCollide then fest += 1 end end
	pruefe("Gestell: An den Masten klettert niemand auf den Bildschirm", fest == 0, fest .. " Masten halten Figuren")
	-- Nahschild: Spielart und Karte auf Augenhöhe
	Lob.anzeigen({ { modusName = "A", karteName = "B" } }, { 0 }, 9, true)
	local nah, richtig, leer = 0, 0, true
	for _, t in halle:GetDescendants() do
		if t.Name == "Nahschild" then
			nah += 1
			local x = {}
			for _, k in t:GetChildren() do if k:IsA("TextLabel") then table.insert(x, k.Text) end end
			if table.concat(x, "/") == "A/B" and t.AutoLocalize == false and t.MaxDistance <= 30 then richtig += 1 end
		end
	end
	for _, t in halle:GetDescendants() do if t:IsA("TextLabel") and t.Text == "noch keine Stimme" then leer = false end end
	pruefe("Schild: Wer dicht vor dem Riss steht, liest Spielart und Karte auf Augenhöhe; ohne Stimme steht über dem Portal keine leere Zeile", nah == 7 and richtig == 1 and leer, nah .. " Nahschilder")
end

-- ---------- 5) Halle: Kabel, Lüfter, Theke (die abgerissenen Leitungen in der Schulter des Kolosses sollen lose hängen) ----------
do
	local rohre, alle = {}, {}
	for _, t in halle:GetDescendants() do
		if t:IsA("BasePart") and t.Transparency < 1 then
			table.insert(alle, t)
			if t.Shape == M.Enum.PartType.Cylinder and t.Material == M.Enum.Material.Rubber and t.Position.Y > 30 and math.sqrt((t.Position.X - HM.KOLOSS.X) ^ 2 + (t.Position.Z - HM.KOLOSS.Z) ^ 2) > 24 then table.insert(rohre, t) end
		end
	end
	local lose, enden = {}, 0
	for _, t in rohre do
		for _, s in { -1, 1 } do
			local e = (t.CFrame * C.new(s * t.Size.X / 2, 0, 0)).Position
			enden += 1
			local hat = false
			for _, u in alle do
				if u ~= t and (u.Position - e).Magnitude < u.Size.Magnitude / 2 + 0.6 then
					local q = u.CFrame:PointToObjectSpace(e)
					if math.abs(q.X) < u.Size.X / 2 + 0.5 and math.abs(q.Y) < u.Size.Y / 2 + 0.5 and math.abs(q.Z) < u.Size.Z / 2 + 0.5 then hat = true break end
				end
			end
			if not hat then table.insert(lose, string.format("%.0f/%.0f/%.0f", e.X, e.Y, e.Z)) end
		end
	end
	pruefe("Halle: Kein Kabel unter dem Dach endet in der Luft", #rohre > 40 and #lose == 0, #rohre .. " Stücke, lose: " .. table.concat(lose, " ", 1, math.min(6, #lose)))
	local luefter, theke, bar, wort, schild, glas = 0, 0, 0, 0, 0, 0
	local dort = HM.platz(V(0, 0, 0), 360 - HM.WERKSTATT, HM.RADIUS - 3.6).Position
	for _, t in halle:GetDescendants() do
		local a = t:GetAttribute("Klang")
		if a == "luefter" then luefter += 1 elseif a == "theke" then theke += 1 elseif a == "bar" then bar += 1 end
		if t:IsA("TextLabel") then
			if string.find(string.lower(t.Text), "bar$") or string.find(t.Text, "ÖLBAR", 1, true) then wort += 1 end
			if t.Text == "ERSATZTEILE" then schild += 1 end
		end
		if t:IsA("BasePart") and t.Material == M.Enum.Material.Glass and (t.Position - dort).Magnitude < 16 then glas += 1 end
	end
	pruefe("Halle: Die vier großen Lüfter in der Wand haben einen Ton, und er reicht bis auf den Laufgang", luefter == 4 and holen("client/Effekthalle").SCHLEIFE.luefter[3] >= 40, luefter .. " Lüfter, " .. holen("client/Effekthalle").SCHLEIFE.luefter[3] .. " Studs weit")
	pruefe("Halle: An der Westwand steht eine Theke für Ersatzteile – keine Bar, keine Flaschen, keine Gläser", schild == 1 and theke == 1 and bar == 0 and wort == 0 and glas == 0, string.format("Schild %d, Theke %d, Bar %d, Glas %d", schild, theke, bar, glas))
end

-- ---------- 6) Untätig mitten im Match: Die Portale zeigen ihre Spielart, sonst nichts ----------
do
	Lob.abbauen()
	workspace.Lobby = nil
	workspace:SetAttribute("TestModus", nil)
	M.studio = true
	skript("server/Main", sv)
	local Kampf, Netz = geladen["server/Kampf"], geladen["shared/Netz"]
	M.karte = function() return geladen["server/Karten"].ordner end
	local Sp = game:GetService("Players")
	local a, b = M.spieler("A", 91, false), M.spieler("B", 92, false)
	Sp.PlayerAdded:Fire(a)
	Sp.PlayerAdded:Fire(b)
	M.lauf(1)
	for _, sp in { a, b } do Netz.holen("Aktion").OnServerEvent:Fire(sp, "stimme", 1) end
	local n = 0
	while not Kampf.von(a) and n < 60 do M.lauf(1) n += 1 end
	if Kampf.von(a) then Kampf.von(a).stillSek = 1000 end
	M.lauf(4)
	local falsch, titel = {}, 0
	local L2 = geladen["server/Lobby"]
	local namen = {}
	for _, m in R.PORTALE do namen[R.MODI and R.MODI[m] and R.MODI[m].n or m] = true end
	for _, x in if workspace:FindFirstChild("Lobby") then workspace.Lobby:GetDescendants() else {} do
		if x:IsA("TextLabel") and x.Parent and x.Parent.Parent and x.Parent.Parent.Name == "Bildschirm" and x.Text ~= "" then
			titel += 1
			if x.Text == "Modus" or x.Text == "Karte" or x.Text == "0 Stimmen" or x.Text == "Stimm ab" then table.insert(falsch, x.Text) end
		end
		if x:IsA("TextLabel") and x.Text == "Stimm ab" then table.insert(falsch, x.Text) end
	end
	pruefe("Untätig im Match: In der Halle steht über jedem Portal seine Spielart (vorn und hinten), keine Platzhalter, kein „Stimm ab“", L2.hat(a) and titel == 14 and #falsch == 0, titel .. " Zeilen, falsch: " .. table.concat(falsch, ", ", 1, math.min(5, #falsch)))
end
if #M.fehler > 0 then pruefe("Keine Fehler im Hintergrund", false, #M.fehler .. ": " .. string.sub(tostring(M.fehler[1]), 1, 300)) end
print(string.format("%d gut, %d schlecht", gut, schlecht))
if schlecht > 0 then error("Portal-Prüfungen: " .. schlecht .. " rot", 0) end
