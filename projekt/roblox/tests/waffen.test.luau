-- Waffen-Werkbank (tests/waffen.sh): Waffenmodelle, Haltung, Nachladen, Effekte, Zielbild. Läuft ohne Server.
local Players = game:GetService("Players")
local ich = M.spieler("Tester", 1001, true)
local eff = M.inst("Folder", "Effekte")
eff.Parent = workspace
local karte = M.inst("Folder", "Karte")
karte.Parent = workspace
M.karte = function() return karte end
local function block(name: string, groesse: any, ort: any, material: any): any
	local b = M.inst("Part", name)
	b.Size, b.CFrame, b.Anchored, b.CanCollide = groesse, M.CFrame.new(ort), true, true
	b.Material, b.Color = material, M.Color3.fromRGB(150, 120, 90)
	b.Parent = karte
	return b
end
local V3, CF = M.Vector3.new, M.CFrame.new
local mauer = block("Mauer", V3(60, 40, 2), V3(0, 0, -30), M.Enum.Material.Concrete)
block("Boden", V3(200, 1, 200), V3(0, -5, 0), M.Enum.Material.Concrete)
-- Eigene Uhr für die Prüfungen mit verschiedenen Bildraten (die Uhr der Nachbildung läuft nur in Schritten von 0,03 s)
local uhr0 = M.os.clock
local eigen: number? = nil
M.os.clock = function() return eigen or uhr0() end
-- Zier.luau (Schussfarben) anmelden, falls die Liste am Anfang von spiel.test.luau es noch nicht kennt
if not sh:FindFirstChild("Zier") then modul("shared/Zier", sh) end
local D, Bau, R = holen("shared/Daten"), holen("shared/Bau"), holen("shared/Regeln")
local L = holen("client/Leistung")
local E, H, W, Z = holen("client/Effekte"), holen("client/Haltung"), holen("client/Waffe"), holen("client/Zielbild")
local cam = workspace.CurrentCamera
cam.CFrame = CF(0, 0, 0)

local function teile(m: any): number
	local n = 0
	for _, t in m:GetDescendants() do
		if t:IsA("BasePart") then n += 1 end
	end
	return n
end
local function anhang(m: any, name: string): any return m.PrimaryPart:FindFirstChild(name) end

-- 1) Modelle: elf verschiedene Waffen, reich in der eigenen Hand, sparsam an den anderen Robotern
do
	local formen, wenig, viel, fernMax, summe = {}, 999, 0, 0, 0
	local neonGross, fehlt = "", ""
	for i, w in D.WAFFEN do
		local m = Bau.waffe(i)
		local n, f = teile(m), teile(Bau.waffe(i, nil, true))
		wenig, viel, fernMax, summe = math.min(wenig, n), math.max(viel, n), math.max(fernMax, f), summe + f
		local _, g = m:GetBoundingBox()
		formen[string.format("%.1f/%.1f/%.1f/%d", g.X, g.Y, g.Z, n)] = true
		for _, a in { "Muendung", "Ziel", "Auswurf" } do
			if not anhang(m, a) then fehlt ..= w.m .. ":" .. a .. " " end
		end
		-- Leuchtfläche: höchstens ein kleiner Teil der Waffe (früher: große Neonflächen)
		for _, t in m:GetDescendants() do
			if t:IsA("BasePart") then
				if t.Material == M.Enum.Material.Neon and t.Size.Y > 0.15 and t.Size.Z > 0.15 then neonGross ..= w.m .. ":" .. t.Name .. " " end
				if t.CanCollide ~= false or t.CanQuery ~= false or t.CastShadow ~= false then fehlt ..= w.m .. ":" .. t.Name .. " stört " end
			end
		end
	end
	local arten = 0
	for _ in formen do arten += 1 end
	pruefe("Waffen: elf verschiedene Umrisse, in der eigenen Hand 38 bis 75 Teile", arten == #D.WAFFEN and wenig >= 38 and viel <= 75, arten .. " Umrisse, " .. wenig .. "–" .. viel .. " Teile")
	pruefe("Waffen an anderen Robotern: höchstens 12 Teile, im Mittel unter 11", fernMax <= 12 and summe / #D.WAFFEN < 11, fernMax .. ", im Mittel " .. string.format("%.1f", summe / #D.WAFFEN))
	pruefe("Waffen: nur kleine Leuchtakzente, alle Anhänge da, kein Teil stößt an oder wirft Schatten", neonGross == "" and fehlt == "", neonGross .. fehlt)
end

local figur: any
do
	figur = Bau.roboter({ name = "Tester", farbe = M.Color3.fromRGB(46, 196, 182), akzent = M.Color3.fromRGB(255, 0, 200) })
	figur:PivotTo(CF(0, -1.5, 0))
	figur.Parent = workspace
	ich.Character = figur
	figur:FindFirstChildOfClass("Humanoid").FloorMaterial = M.Enum.Material.Concrete
end
local wurzel = figur.PrimaryPart
local hum = figur:FindFirstChildOfClass("Humanoid")
local DT = 1 / 60
local function geben(i: number)
	local w = R.waffe(i)
	w.reichweite = 200
	W.setzen({ wi = i, w = w, ammo = w.mag })
end
-- lässt die Uhr laufen und ruft jedes Bild auf
local function bilder(sek: number, je: (() -> ())?)
	local ende = M.jetzt() + sek
	while M.jetzt() < ende - 1e-9 do
		M.lauf(0.03)
		W.bild(0.03, true, true, cam.CFrame)
		if je then je() end
	end
end
local function nr(art: string): number
	for i, w in D.WAFFEN do
		if w.m == art then return i end
	end
	return 0
end

-- 2) Farben: Arme in Skinfarbe, Leuchtstreifen in der Leuchtfarbe des Roboters
geben(nr("ak"))
bilder(0.6)
do
	local haut, akz, arme = 0, 0, 0
	for _, t in W.modell:GetChildren() do
		if t:IsA("BasePart") then
			if t:GetAttribute("Haut") == 1 and t.Color:ToHex() == W.gedaempft(M.Color3.fromRGB(46, 196, 182)):ToHex() then haut += 1 end
			if t.Material == M.Enum.Material.Neon and t.Color:ToHex() == "ff00c8" then akz += 1 end
			if t.Name == "LArm" or t.Name == "RArm" then arme += 1 end
		end
	end
	pruefe("Ich-Sicht: zwei Roboterarme in Skinfarbe, Leuchtteile in der Farbe des Roboters", arme == 2 and haut >= 8 and akz >= 3, arme .. " Arme, " .. haut .. " / " .. akz)
end

do
	-- neues Leben mit anderem Skin, Waffe bleibt dieselbe: Die Arme übernehmen die neue Farbe
	local rumpf = figur.Rumpf
	local zweite = Bau.roboter({ name = "Tester", farbe = M.Color3.fromRGB(200, 30, 40) })
	zweite:PivotTo(CF(0, -1.5, 0))
	zweite.Parent = workspace
	ich.Character = zweite
	bilder(0.1)
	local da = false
	for _, t in W.modell:GetChildren() do
		if t:IsA("BasePart") and t:GetAttribute("Haut") == 1 and t.Color:ToHex() == W.gedaempft(M.Color3.fromRGB(200, 30, 40)):ToHex() then da = true end
	end
	ich.Character = figur
	zweite:Destroy()
	bilder(0.1)
	pruefe("Ich-Sicht: neuer Skin im nächsten Leben färbt die Arme um, ohne neue Waffe", da and rumpf.Parent ~= nil)
end

-- 3) Zielen: Der Visierpunkt liegt bei jeder Waffe genau in der Bildmitte – auch wenn die Kamera gerade ruckt
do
	local schlimm, wer = 0, ""
	for i, w in D.WAFFEN do
		geben(i)
		bilder(0.6)
		W.zielt = true
		bilder(1.6)
		local g = W.modell.PrimaryPart
		-- Kamera durch den Rückstoß 2 Grad nach oben gedrückt, geschossen wird weiter geradeaus
		local gerade = cam.CFrame
		cam.CFrame = M.CFrame.Angles(0.035, 0, 0)
		W.bild(0.03, true, true, gerade)
		local d = g.CFrame * g.Ziel.Position - cam.CFrame.Position
		local ab = math.max(math.abs(d:Dot(cam.CFrame.RightVector)), math.abs(d:Dot(cam.CFrame.UpVector)))
		if ab > schlimm or d:Dot(cam.CFrame.LookVector) < 0.8 then schlimm, wer = ab, w.m end
		cam.CFrame = gerade
		W.zielt = false
	end
	pruefe("Zielen: Visierpunkt bei allen elf Waffen in der Bildmitte (Abweichung unter 0,01), auch wenn der Rückstoß die Kamera hebt", schlimm < 0.01, string.format("%.4f (%s)", schlimm, wer))
end

-- 4) Nachladen: dauert genau die Nachladezeit; Magazin verschwindet nach unten und kommt zurück, am Ende sitzt alles wieder
do
	local gut, text = true, ""
	for i, w in D.WAFFEN do
		geben(i)
		bilder(0.5)
		W.ammo = if w.m == "shotgun" then W.w.mag - 3 else 0
		W.nachladen()
		local ab = M.jetzt()
		local dauer = W.w.reload
		local tief, fertig, patronen, vorher = 0, 0, 0, false
		local name = if w.m == "rpg" then "Rakete" elseif w.m == "shotgun" or w.m == "jagd" then "Patrone" else "Magazin"
		local g = H.gelenk(name)
		local ruhe = g and g.C0.Position
		bilder(dauer + 0.3, function()
			if g then tief = math.max(tief, (g.C0.Position - ruhe).Magnitude) end
			if name == "Patrone" then
				local da = g.Part1.Transparency == 0
				if da and not vorher then patronen += 1 end
				vorher = da
			end
			if not W.laedt and fertig == 0 then fertig = M.jetzt() - ab end
		end)
		local zurueck = g ~= nil and (g.C0.Position - ruhe).Magnitude < 1e-6
		local h = H.gelenk("HandL")
		local soll = if w.m == "shotgun" then 3 elseif w.m == "jagd" then W.w.mag else 0
		local ok1 = tief > 0.5 and zurueck and math.abs(fertig - dauer) < 0.07 and W.ammo == W.w.mag and patronen == soll and h ~= nil
		if not ok1 then
			gut = false
			text ..= string.format("%s: Weg %.2f, zurück %s, %.2f statt %.2f s, Patronen %d/%d; ", w.m, tief, tostring(zurueck), fertig, dauer, patronen, soll)
		end
	end
	pruefe("Nachladen: bei allen Waffen genau so lang wie die Nachladezeit, Magazin/Rakete raus und rein, Schrot und Jagdgewehr Patrone für Patrone", gut, text)
end

-- 5) Schießen: Feuerrate bleibt; Verschluss läuft mit; Hülsen, Löcher und Funken aus dem Vorrat, nichts Neues im Dauerfeuer
do
	geben(nr("lmg"))
	bilder(0.6)
	local w = W.w
	local schuesse = 0
	local netz = holen("shared/Netz").holen("Schuss")
	netz.OnServerEvent:Connect(function() schuesse += 1 end)
	W.feuert = true
	bilder(1.5)
	local vorher = table.clone(M.zaehler)
	local vorS = schuesse
	local weit, huelsen, loecher = 0, 0, 0
	local v = H.gelenk("Verschluss")
	local ruhe = v.C0.Position
	M.teilchen = {}
	bilder(3, function()
		weit = math.max(weit, (v.C0.Position - ruhe).Magnitude)
		huelsen, loecher = math.max(huelsen, E.huelsenZahl()), math.max(loecher, E.lochZahl())
	end)
	local jeSek = (schuesse - vorS) / 3
	W.feuert = false
	local neu = (M.zaehler.Part or 0) - (vorher.Part or 0)
	local neuS = (M.zaehler.ParticleEmitter or 0) - (vorher.ParticleEmitter or 0)
	pruefe("Dauerfeuer (LMG): nie schneller als die Feuerrate", jeSek <= w.rate + 0.34 and jeSek > w.rate * 0.6, string.format("%.1f je Sekunde, erlaubt %.1f", jeSek, w.rate))
	pruefe("Dauerfeuer: Verschluss läuft mit", weit > 0.05, weit)
	pruefe("Dauerfeuer: Hülsen fliegen, höchstens 20 auf einmal; Einschusslöcher höchstens 26", huelsen > 5 and huelsen <= 20 and loecher > 5 and loecher <= 26, huelsen .. " Hülsen, " .. loecher .. " Löcher")
	pruefe("Dauerfeuer: Nach dem Einschießen entsteht kaum noch etwas neu (Vorräte)", neu <= 24 and neuS <= 6, neu .. " Teile, " .. neuS .. " Strahler in 3 s bei " .. (schuesse - vorS) .. " Schüssen")
	pruefe("Dauerfeuer: Mündungsfeuer und Staub am Einschlag (Beton)", (M.teilchen.Glut or 0) > 10 and (M.teilchen.Staub or 0) > 10, (M.teilchen.Glut or 0) .. " / " .. (M.teilchen.Staub or 0))
	bilder(3.2)
	pruefe("Hülsen verschwinden nach kurzer Zeit", E.huelsenZahl() == 0, E.huelsenZahl())
	bilder(12)
	pruefe("Einschusslöcher verschwinden nach 14 Sekunden", E.lochZahl() == 0, E.lochZahl())
end

-- Feuerrate: Bei gehaltenem Abzug kommen so viele Schüsse heraus, wie in der Tabelle stehen (die Nachbildung rechnet hier 33 Bilder je Sekunde,
-- also den schweren Fall; andere Bildraten nur von Hand gemessen)
do
	local zeiten = {} :: { number }
	local horcher = holen("shared/Netz").holen("Schuss").OnServerEvent:Connect(function() table.insert(zeiten, M.jetzt()) end)
	local falsch, zahlen = {}, {}
	for wi, x in D.WAFFEN do
		local w = R.waffe(wi)
		w.mag = 1e6
		W.setzen({ wi = wi, w = w, ammo = w.mag })
		W.feuert = false
		bilder(1)
		table.clear(zeiten)
		W.feuert = true
		bilder(20)
		W.feuert = false
		local rate = if #zeiten > 1 then (#zeiten - 1) / (zeiten[#zeiten] - zeiten[1]) else 0
		if math.abs(rate / x.d.rate - 1) > 0.015 then table.insert(falsch, string.format("%s %.2f statt %.2f", x.n, rate, x.d.rate)) end
		if x.m == "lmg" then table.insert(zahlen, string.format("%.2f", rate)) end
	end
	-- Nach einer Pause sammelt sich nichts an: die ersten zwei Schüsse liegen einen ganzen Takt auseinander
	geben(nr("lmg"))
	bilder(1)
	table.clear(zeiten)
	W.feuert = true
	bilder(1)
	W.feuert = false
	local erst = if #zeiten > 1 then zeiten[2] - zeiten[1] else 0
	horcher:Disconnect()
	pruefe("Feuerrate: Jede Waffe schießt so schnell, wie in der Tabelle steht; nach einer Pause kommt kein Schuss zu früh",
		#falsch == 0 and erst >= 1 / R.waffe(nr("lmg")).rate - 0.001, table.concat(falsch, " | ") .. " / LMG " .. table.concat(zahlen, " ") .. " / " .. string.format("%.3f", erst))
	geben(nr("lmg"))
end

-- 6) Einschlag je Material
do
	local function probe(mat: string): any
		M.teilchen = {}
		E.einschlag(V3(0, 0, -29), V3(0, 0, 1), M.Enum.Material[mat], M.Color3.fromRGB(100, 80, 60))
		return M.teilchen
	end
	local me, ho, sc, st = probe("Metal"), probe("WoodPlanks"), probe("Snow"), probe("Concrete")
	pruefe("Einschlag: Metall sprüht Funken, Holz splittert, Schnee stäubt, Stein staubt und bröckelt",
		(me.Funken or 0) > 5 and not me.Splitter and (ho.Splitter or 0) > 5 and not ho.Funken and (sc.Staub or 0) > 3 and not sc.Funken and (st.Staub or 0) > 2 and (st.Splitter or 0) > 2)
end

-- 7) Bewegung: Sprint senkt die Waffe, Rutschen kippt sie, Landung stößt, Umsehen zieht nach, neue Waffe kommt hoch
do
	geben(nr("m4"))
	bilder(1)
	local g = W.modell.PrimaryPart
	local ruhe = g.CFrame
	local function lauf(v: any, sek: number)
		local ende = M.jetzt() + sek
		while M.jetzt() < ende do
			M.lauf(0.03)
			wurzel.AssemblyLinearVelocity = v
			W.bild(0.03, true, true, cam.CFrame)
		end
	end
	W.sprintet = true
	lauf(V3(0, 0, -22), 0.6)
	local sprintBlick, plus = g.CFrame.LookVector, W.sichtPlus
	pruefe("Sprint: Waffe dreht sich quer (über 25 Grad), Sichtfeld geht 5 Grad auf", sprintBlick:Dot(ruhe.LookVector) < math.cos(math.rad(25)) and math.abs(plus - 5) < 0.2, string.format("%.2f / %.1f", sprintBlick:Dot(ruhe.LookVector), plus))
	W.feuert = true
	lauf(V3(0, 0, -22), 0.35)
	W.feuert = false
	pruefe("Sprint: Schießen hebt die Waffe in 0,35 s wieder an", g.CFrame.LookVector:Dot(ruhe.LookVector) > 0.96, g.CFrame.LookVector:Dot(ruhe.LookVector))
	W.sprintet = false
	W.rutscht = true
	lauf(V3(0, 0, -27), 0.4)
	pruefe("Rutschen: Waffe kippt zur Seite", g.CFrame.UpVector.X < -0.2 or g.CFrame.UpVector.X > 0.2, g.CFrame.UpVector.X)
	W.rutscht = false
	lauf(V3(0, 0, 0), 1)
	local still = g.CFrame.Position.Y
	hum.FloorMaterial = M.Enum.Material.Air
	hum._p._luftBis = M.jetzt() + 0.7
	lauf(V3(0, -30, 0), 0.7)
	hum.FloorMaterial = M.Enum.Material.Concrete
	local tief = 0
	local ende = M.jetzt() + 0.4
	while M.jetzt() < ende do
		lauf(V3(0, 0, 0), 0.03)
		tief = math.min(tief, g.CFrame.Position.Y - still)
	end
	pruefe("Landung: Waffe sackt kurz ab und federt zurück", tief < -0.03, tief)
	lauf(V3(0, 0, 0), 1)
	local blick0 = cam.CFrame
	local x0 = g.CFrame.Position.X
	for i = 1, 8 do
		cam.CFrame = M.CFrame.Angles(0, -0.05 * i, 0)
		W.bild(0.03, true, true, cam.CFrame)
	end
	local rel = (g.CFrame.Position):Dot(cam.CFrame.RightVector)
	pruefe("Umsehen nach rechts: Waffe hinkt nach links hinterher", rel < x0 - 0.02, rel - x0)
	cam.CFrame = blick0
	bilder(1)
	local alteWaffe = W.modell
	geben(nr("sniper"))
	W.bild(0.03, true, true, cam.CFrame)
	local nochDa = alteWaffe.Parent == cam
	bilder(0.2)
	local unten = W.modell.PrimaryPart.CFrame.Position.Y
	bilder(0.6)
	pruefe("Waffenwechsel: alte Waffe sinkt weg und wird entfernt, neue kommt von unten hoch", nochDa and alteWaffe.Parent == nil and unten < W.modell.PrimaryPart.CFrame.Position.Y - 0.1, string.format("%.2f → %.2f", unten, W.modell.PrimaryPart.CFrame.Position.Y))
end

-- 7b) Eigene Sicht im Match: Beim Laufen schwingt die Waffe kräftig, beim Zielen bleibt sie ruhig, Absprung und Landung sind zu spüren
do
	geben(nr("m4"))
	bilder(1)
	local g = W.modell.PrimaryPart
	local function lauf(v: any, sek: number): (number, number)
		local ende, tief = M.jetzt() + sek, { 9, -9, 9 }
		while M.jetzt() < ende do
			M.lauf(0.03)
			wurzel.AssemblyLinearVelocity = v
			W.bild(0.03, true, true, cam.CFrame)
			local p = cam.CFrame:PointToObjectSpace(g.CFrame.Position)
			tief[1], tief[2], tief[3] = math.min(tief[1], p.X), math.max(tief[2], p.X), math.min(tief[3], p.Y)
		end
		return tief[2] - tief[1], tief[3]
	end
	lauf(V3(0, 0, -17), 1)
	local huefte = lauf(V3(0, 0, -17), 1.5)
	W.zielt = true
	lauf(V3(0, 0, -17), 1)
	local ziel = lauf(V3(0, 0, -17), 1.5)
	W.zielt = false
	lauf(V3(0, 0, 0), 1.5)
	local still = cam.CFrame:PointToObjectSpace(g.CFrame.Position).Y
	hum.FloorMaterial = M.Enum.Material.Air
	hum._p._luftBis = M.jetzt() + 0.6
	local _, ab = lauf(V3(0, 26, 0), 0.15)
	lauf(V3(0, -27, 0), 0.42)
	hum.FloorMaterial = M.Enum.Material.Concrete
	local _, auf = lauf(V3(0, 0, 0), 0.4)
	lauf(V3(0, 0, 0), 1)
	local danach = cam.CFrame:PointToObjectSpace(g.CFrame.Position).Y
	pruefe("Lauf und Sprung aus eigener Sicht: Waffe schwingt aus der Hüfte weit, beim Zielen kaum; Absprung und Landung ziehen sie hinunter, danach ist sie wieder da", huefte > 0.08 and ziel < huefte * 0.75 and still - ab > 0.07 and still - auf > 0.1 and math.abs(danach - still) < 0.03,
		string.format("Schwung %.3f / %.3f Studs, Absprung %.3f, Landung %.3f tiefer, danach %.3f", huefte, ziel, still - ab, still - auf, danach - still))
	geben(nr("sniper"))
	bilder(0.8)
end

-- 8) Repetierer: Kammerstengel nach dem Schuss, Hülse erst beim Durchziehen, fertig vor dem nächsten Schuss
do
	local v = H.gelenk("Verschluss")
	local ruhe = v.C0.Position
	E.leeren()
	W.feuert = true
	W.bild(0.03, true, true, cam.CFrame)
	W.feuert = false
	local sofort, weit = E.huelsenZahl(), 0
	bilder(1 / W.w.rate - 0.1, function() weit = math.max(weit, (v.C0.Position - ruhe).Magnitude) end)
	pruefe("Scharfschützengewehr: Verschluss von Hand durchgezogen, Hülse kommt erst dabei, fertig vor dem nächsten Schuss", sofort == 0 and weit > 0.25 and E.huelsenZahl() == 1 and (v.C0.Position - ruhe).Magnitude < 1e-6, weit)
end

-- 9) Explosion: Bild wackelt nah, fern nicht; klingt ab
do
	E.beben = 0
	E.explosion(V3(0, 0, -200), 9)
	local fern = E.beben
	E.explosion(V3(0, 0, -8), 9)
	local nah = E.beben
	bilder(1.5)
	pruefe("Explosion: rüttelt nah am Bild, in 200 Studs nicht, nach 1,5 s ist Ruhe", fern == 0 and nah > 0.3 and E.beben < 0.01, fern .. " / " .. nah .. " / " .. E.beben)
	local vor = table.clone(M.zaehler)
	for i = 1, 20 do E.explosion(V3(0, 0, -20 - i), 9) end
	pruefe("Explosion: 20 Stück brauchen kaum neue Teile (Vorräte von 4 bis 8)", (M.zaehler.Part or 0) - (vor.Part or 0) <= 45, (M.zaehler.Part or 0) - (vor.Part or 0))
end

-- 9b) Effekte: jedes Material spritzt anders, schräg getroffen in Flugrichtung; Druckwelle, Glut und Brandfleck; Spuren enden am Ziel
do
	local function teilVon(name: string): { any }
		local l = {}
		for _, t in eff:GetChildren() do if t.Name == name then table.insert(l, t) end end
		return l
	end
	local function probe(mat: string, flug: any?): any
		M.teilchen = {}
		E.einschlag(V3(0, 0, -29), V3(0, 0, 1), M.Enum.Material[mat], M.Color3.fromRGB(100, 80, 60), false, flug)
		return M.teilchen
	end
	local gr, sa, gl, me = probe("Grass"), probe("Sand"), probe("Glass"), probe("Metal")
	pruefe("Einschlag: Rasen wirft Krümel und Staub, Sand nur Staub, Glas nur Splitter – alle ohne Funken; Metall blitzt kurz auf",
		(gr.Splitter or 0) > 5 and (gr.Staub or 0) > 1 and not gr.Funken and (sa.Staub or 0) > 3 and not sa.Splitter and not sa.Funken and (gl.Splitter or 0) > 5 and not gl.Staub and not gl.Funken and me.Punkt == 1)
	local gedreht = true
	for _, f in { V3(0.7, 0, -0.7), V3(-0.7, 0, -0.7) } do
		local vorher = {}
		for _, t in teilVon("Einschlag") do vorher[t] = t.CFrame.UpVector.X end
		probe("Metal", f)
		local x = 0
		for _, t in teilVon("Einschlag") do
			if math.abs(t.CFrame.UpVector.X) > 0.2 and math.sign(t.CFrame.UpVector.X) == math.sign(f.X) and t.CFrame.UpVector.Z > 0.5 then x += 1 end
		end
		if x == 0 then gedreht = false end
	end
	pruefe("Einschlag: Schräg getroffen, fliegen die Funken in Flugrichtung weiter und von der Wand weg", gedreht)
	E.leeren()
	bilder(1)
	M.teilchen = {}
	block("Platz", V3(40, 1, 40), V3(60, -5, 0), M.Enum.Material.Concrete)
	E.explosion(V3(60, -3.5, 0), 9)
	local ring, fleck = nil, nil
	for _, t in teilVon("Ring") do if (t.Position - V3(60, -4.4, 0)).Magnitude < 0.5 then ring = t end end
	for _, t in teilVon("Brandfleck") do if t.Bild.Transparency < 1 or (t.Position - V3(60, -4.5, 0)).Magnitude < 0.2 then fleck = t end end
	pruefe("Explosion: Druckwelle liegt flach auf dem Boden, dazu Glut, Rauch und ein Brandfleck", ring ~= nil and ring.CFrame.UpVector.Y > 0.99 and ring.Size.X > 40 and fleck ~= nil and fleck.CFrame.UpVector.Y > 0.99 and (M.teilchen.Glut or 0) > 8 and (M.teilchen.Rauch or 0) > 4 and (M.teilchen.Schwaden or 0) > 2)
	if fleck then fleck.Bild.Transparency = 0.3 end -- in der Nachbildung ist das Verblassen sofort fertig
	local einmal = M.teilchen.Schwaden
	for _ = 1, 10 do E.explosion(V3(60, -3.5, 0), 9) end
	pruefe("Explosion: Im Hagel kommen die großen, lange stehenden Schwaden nur einmal", M.teilchen.Schwaden == einmal, M.teilchen.Schwaden)
	E.leeren()
	local weg = true
	for _, t in teilVon("Brandfleck") do if t.Bild.Transparency < 1 then weg = false end end
	pruefe("Brandflecken sind nach dem Match weg", weg)
	bilder(1)
	-- Hülsen: klimpern auf Beton, nicht auf Rasen; liegen am Ende flach
	local function klimpert(material: any): (number, boolean)
		local boden = block("Hülsenboden", V3(20, 1, 20), V3(-160, -5, 0), material) -- neben dem großen Boden
		local zahl, flach = 0, true
		local alt = E.klimpern
		E.klimpern = function() zahl += 1 if alt then alt() end end
		E.huelse(CF(-160, -2, 0), V3(1, 5, 0), "ak")
		bilder(1.5)
		for _, t in teilVon("Huelse") do
			if t.Transparency < 1 and math.abs(t.CFrame.RightVector.Y) > 0.01 then flach = false end
		end
		E.klimpern = alt
		E.leeren()
		boden:Destroy()
		return zahl, flach
	end
	local hart, flach1 = klimpert(M.Enum.Material.Concrete)
	local weich, flach2 = klimpert(M.Enum.Material.Grass)
	pruefe("Hülsen: klimpern auf Beton, fallen auf Rasen lautlos und liegen am Ende flach", hart >= 1 and hart <= 3 and weich == 0 and flach1 and flach2, hart .. " / " .. weich)
	-- Rutschen: Staub in der Farbe des Bodens, Funken nur auf hartem Boden
	local function rutscht(material: any): (string, boolean)
		E.rutschen(V3(0, -4, 0), material)
		local t = eff:FindFirstChild("Rutschstaub")
		local farbe, funken = t.Staub.Color.a[1]:ToHex(), t.Funken.Enabled
		E.rutschen(nil)
		return farbe, funken
	end
	local f1, an1 = rutscht(M.Enum.Material.Concrete)
	local f2, an2 = rutscht(M.Enum.Material.Snow)
	pruefe("Rutschen: Funken auf Beton, auf Schnee nur weißer Staub", an1 and not an2 and f1 ~= f2 and eff.Rutschstaub.Staub.Enabled == false, f1 .. " / " .. f2)
	-- Spur: bei jeder Bildrate zwischen Mündung und Ziel, danach verschwunden
	local raus, laenge = 0, 0
	E.spur(V3(0, 0, 0), V3(0, 0, -60))
	for _ = 1, 40 do
		for _, t in teilVon("Spur") do
			if t.Transparency < 1 then
				raus = math.max(raus, -60 - (t.Position.Z - t.Size.Z / 2), t.Position.Z + t.Size.Z / 2)
				laenge = math.max(laenge, t.Size.Z)
			end
		end
		E.bild(1 / 120)
	end
	pruefe("Leuchtspur: ragt nie hinter die Mündung oder durch das Ziel, ist danach weg", raus < 0.05 and laenge > 15 and laenge < 21.1 and E.spurZahl() == 0, string.format("%.2f über, %.1f lang, %d fliegen", raus, laenge, E.spurZahl()))
	-- Sichtbar im Kampf: überall mindestens zwei Bildpunkte breit (Bild 600 hoch, 70 Grad), mit kräftigem Schein, lange genug für vier Bilder
	do
		local stufe0 = L.stufe
		L.stufe = 3
		local auge = workspace.CurrentCamera.CFrame.Position
		local schmal, zuKurz, blass = "", "", ""
		for _, weg in { 12, 30, 60, 124 } do
			for _, f in { false, M.Color3.fromRGB(255, 124, 98) } do
				E.spur(auge + V3(1, -1, 0), auge + V3(1, -1, -weg), if f then f else nil)
				local bilder, schein, punkte = 0, false, 0
				for _ = 1, 40 do
					local da = false
					for _, name in { "Spur", "SpurZusatz" } do
						for _, t in teilVon(name) do
							if t.Transparency < 0.95 then
								da = true
								if name == "Spur" then
									punkte = (t.Size.X / ((t.Position - auge).Magnitude * 2 * math.tan(math.rad(35)) / 600)) -- es zählt das letzte Bild, ganz am Ziel
								elseif math.min(t.Color.R, t.Color.G, t.Color.B) < 0.15 then
									schein = true
								end
							end
						end
					end
					if da then bilder += 1 end
					E.bild(1 / 60)
				end
				if punkte < 2 then schmal ..= string.format("%d: %.1f ", weg, punkte) end
				if bilder < 4 then zuKurz ..= weg .. ": " .. bilder .. " " end
				if not schein then blass ..= weg .. " " end
			end
		end
		L.stufe = stufe0
		pruefe("Schüsse sind zu sehen: nah und quer über das Raketenfeld mindestens zwei Bildpunkte breit, vier Bilder lang, mit kräftigem Schein (eigene und fremde)", schmal == "" and zuKurz == "" and blass == "", "zu schmal " .. schmal .. " | zu kurz " .. zuKurz .. " | ohne Schein " .. blass)
	end
	-- Dicke: weit weg dicker als vor der Nase, sonst wäre sie dort schmaler als ein Bildpunkt
	local function dicke(weg: number): number
		local von = cam.CFrame.Position + V3(0, 0, -weg)
		E.spur(von, von + V3(12, 0, 0))
		local d = 0
		for _, t in teilVon("Spur") do if t.Transparency < 1 then d = math.max(d, t.Size.X) end end
		for _ = 1, 40 do E.bild(1 / 60) end
		return d
	end
	local nahD, fernD = dicke(2), dicke(60)
	pruefe("Leuchtspur: in 60 Studs Abstand mindestens dreimal so dick wie in 2 Studs", nahD < 0.08 and fernD > nahD * 3 and fernD < 0.5, string.format("%.3f / %.3f", nahD, fernD))
	-- Der Getroffene leuchtet kurz auf, danach kostet es nichts mehr
	local ziel = M.Instance.new("Model")
	ziel.Parent = M.workspace
	E.aufblitzen(ziel, true)
	local h = eff:FindFirstChild("Trefferblitz")
	local an, gold = h ~= nil and h.Enabled == true and h.Adornee == ziel, h and h.FillColor:ToHex()
	M.lauf(0.2)
	E.bild(1 / 60)
	local aus = h and h.Enabled == false and h.Adornee == nil
	E.aufblitzen(ziel, false)
	local weiss = h and h.FillColor:ToHex()
	M.lauf(0.2)
	E.bild(1 / 60)
	ziel:Destroy()
	E.aufblitzen(ziel, false)
	pruefe("Treffer: der Getroffene leuchtet auf (Kopf gold, sonst weiß), nach 0,2 s aus, weggeräumte Figuren nie", an and aus and gold ~= weiss and h.Enabled == false, tostring(an) .. " / " .. tostring(aus) .. " / " .. tostring(gold) .. " / " .. tostring(weiss))
	-- Fremde Kugeln: knapp vorbei zischt es, sonst nicht
	local auge = V3(0, 5, 0)
	local nahV = W.vorbei(V3(-40, 5, 3), V3(40, 5, 3), auge)
	local weitV = W.vorbei(V3(-40, 5, 9), V3(40, 5, 9), auge)
	local trifft = W.vorbei(V3(-40, 5, 0), V3(-0.5, 5, 0), auge)
	local dicht = W.vorbei(V3(-5, 5, 3), V3(60, 5, 3), auge)
	local weg = W.vorbei(V3(5, 5, 2), V3(60, 5, 2), auge)
	pruefe("Knapp vorbei: zischt bei 3 Studs genau am Kopf, nicht bei 9 Studs, nicht bei Treffern, nicht direkt an der Mündung", nahV ~= nil and (nahV - V3(0, 5, 3)).Magnitude < 0.01 and not weitV and not trifft and not dicht and not weg, tostring(nahV))
end

-- 9c) Schussfarben (Zier.SCHUESSE): jede Art in ihren Farben, danach alles wieder weg, Vorräte begrenzt, ohne Nummer wie immer
do
	local Zi = holen("shared/Zier")
	holen("shared/Neuheiten").einraeumen(4e9) -- auch die Farben, die erst später kommen
	local AKZENT, ORANGE = "ffd668", "ff7c62" -- eigener und fremder Schuss ohne Schussfarbe
	local VON, NACH = V3(0, 2, -4), V3(0, 2, -64)
	local function ruhe(sek: number) for _ = 1, math.ceil(sek * 60) do E.bild(1 / 60) end end
	local function sichtbar(name: string?): { any }
		local l = {}
		for _, t in eff:GetChildren() do
			if (t.Name == "Spur" or t.Name == "SpurZusatz") and t.Transparency < 1 and (not name or t.Name == name) then table.insert(l, t) end
		end
		return l
	end
	local function zahl(name: string): number
		local z = 0
		for _, t in eff:GetChildren() do if t.Name == name then z += 1 end end
		return z
	end
	local function normal(ort: any): number return E.strichDicke((cam.CFrame.Position - ort).Magnitude) end -- Strichdicke ohne Schussfarbe
	local function mit(art: string): number
		for i, st in Zi.SCHUESSE do if st.art == art then return i end end
		return 0
	end
	-- schießt und lässt es ausfliegen; je(Teile, Sekunden) sieht jedes Bild
	local function flug(nummer: any, je: (({ any }, number) -> ())?, einfach: boolean?)
		E.spur(VON, NACH, nil, nummer, einfach)
		for b = 0, 60 do
			if je then je(sichtbar(), b / 60) end
			E.bild(1 / 60)
		end
	end
	L.stufe = 3
	ruhe(1)

	-- Jede der Farben: alle ihre Farben sind zu sehen, nach einer Sekunde ist alles weg, nichts ist zu dick, etwas leuchtet immer hell
	local fehlt, bleibt, dick, finster = "", "", "", ""
	local heute: { [number]: number } = {} -- so dick ist der Strich ohne Schussfarbe in diesem Augenblick
	flug(nil, function(l, t) if l[1] then heute[t] = l[1].Size.X end end)
	for i, st in Zi.SCHUESSE do
		local gesehen: { [string]: boolean } = {}
		local hell = 0
		for _ = 1, #st.f do
			M.teilchen = {}
			flug(i, function(l, zeit)
				-- die zweite Farbe von „funken“ steckt in den Funken
				for _, p in if M.teilchen.Goldfunken then eff:GetChildren() else {} do
					if p.Name == "SpurFunken" then for _, c in p.Goldfunken.Color.a do gesehen[c:ToHex()] = true end end
				end
				for _, t in l do
					gesehen[t.Color:ToHex()] = true
					local mal = t.Size.X / math.max(heute[zeit] or 0, normal(t.Position))
					if mal > 4.05 or (mal > 2.05 and t.Transparency < 0.5) then dick ..= string.format("%s %.1f/%.2f ", st.n, mal, t.Transparency) end
					if t.Material == M.Enum.Material.Neon then hell = math.max(hell, (math.max(t.Color.R, t.Color.G, t.Color.B))) end
				end
			end)
		end
		for _, f in st.f do if not gesehen[f:ToHex()] then fehlt ..= st.n .. " " .. f:ToHex() .. " " end end
		if #sichtbar() > 0 or E.spurZahl() > 0 then bleibt ..= st.n .. " " .. #sichtbar() .. " " end
		if hell < 0.7 then finster ..= st.n .. " " end
	end
	pruefe("Schussfarben: Bei allen " .. #Zi.SCHUESSE .. " sieht man jede ihrer Farben, und nach einer Sekunde ist alles wieder weg", fehlt == "" and bleibt == "", "fehlt: " .. fehlt .. "| bleibt: " .. bleibt)
	pruefe("Schussfarben: Kern höchstens doppelt, Schein höchstens viermal so dick wie bisher und durchsichtig; auch die dunklen haben etwas, das hell leuchtet", fehlt == "" and dick == "" and finster == "", string.sub(dick, 1, 200) .. "| " .. finster)

	-- Ohne Nummer und mit Unsinn: ein einziger gelber Strich wie immer, auch gleich nach einer schwarzen Kugel; Nummer 1 daneben ist rot
	do
		local function erstes(nummer: any): string
			flug(mit("dunkel"))
			E.spur(VON, NACH, nil, nummer)
			ruhe(0.05)
			local l = sichtbar()
			local t = l[1]
			local text = if #l == 2 and l[2].Name == "SpurZusatz" then string.format("%s %s %.5f %.3f %.3f %.4f", t.Color:ToHex(), t.Material.Name, t.Size.X, t.Size.Z, t.Position.Z, t.Transparency) else #l .. " Teile"
			ruhe(1)
			return text
		end
		local ohne = erstes(nil)
		local anders = ""
		for _, x in { 0, -1, 999, 1.5, 0 / 0, "kaputt", true } :: { any } do
			if erstes(x) ~= ohne then anders ..= tostring(x) .. ": " .. erstes(x) .. " " end
		end
		local rot = erstes(1)
		pruefe("Schussfarbe: ohne Nummer und bei Unsinn (−1, 999, NaN, Text) genau der gewöhnliche Strich (gelber Kern mit Schein), mit Nummer 1 derselbe in Rot",
			anders == "" and string.sub(ohne, 1, 11) == AKZENT .. " Neon" and rot == Zi.SCHUESSE[1].f[1]:ToHex() .. string.sub(ohne, 7), ohne .. " / " .. rot .. " / " .. anders)
	end

	-- Bewegungen der einzelnen Arten
	do
		local vornErste, zwei = true, 0
		flug(mit("verlauf"), function(l)
			if #l ~= 2 then return end
			zwei += 1
			local a, b = l[1], l[2]
			if a.Name ~= "Spur" then a, b = b, a end
			if a.Position.Z > b.Position.Z or a.Color:ToHex() ~= Zi.SCHUESSE[mit("verlauf")].f[1]:ToHex() then vornErste = false end
		end)
		pruefe("Schussfarbe „verlauf“: vorn die erste, hinten die zweite Farbe", vornErste and zwei > 3, zwei)
		local puls: { [string]: boolean } = {}
		local arten = 0
		flug(mit("plasma"), function(l)
			for _, t in l do
				local s = string.format("%.1f", t.Size.X / normal(t.Position))
				if t.Name == "SpurZusatz" and not puls[s] then puls[s] = true arten += 1 end
			end
		end)
		pruefe("Schussfarbe „plasma“: Der Schein pulsiert", arten >= 4, arten .. " Dicken")
		local lang, langN, dunkler, dahinter = 0, 0, false, true
		flug(mit("komet"), function(l)
			local a, e = -1e9, 1e9
			for _, t in l do a, e = math.max(a, t.Position.Z + t.Size.Z / 2), math.min(e, t.Position.Z - t.Size.Z / 2) end
			lang = math.max(lang, a - e)
			local kopf = nil
			for _, t in l do if t.Name == "Spur" then kopf = t end end
			for _, t in l do
				if t.Color.R < 0.75 then dunkler = true end
				if kopf and t.Size.X < kopf.Size.X * 0.7 and t.Position.Z < kopf.Position.Z then dahinter = false end
			end
		end)
		flug(nil, function(l) for _, t in l do langN = math.max(langN, t.Size.Z) end end)
		pruefe("Schussfarbe „komet“: doppelt so langer Schweif, hinten dünner und dunkler", lang > langN * 1.9 and lang < langN * 2.1 and dunkler and dahinter, string.format("%.1f statt %.1f", lang, langN))
		-- Funken unterwegs und beim Einschlag
		M.teilchen = {}
		E.spur(VON, NACH, nil, mit("funken"))
		ruhe(0.05)
		local weg = M.teilchen.Goldfunken or 0
		ruhe(1)
		local ganz = M.teilchen.Goldfunken or 0
		pruefe("Schussfarbe „funken“: Es sprüht unterwegs und noch einmal beim Einschlag", weg >= 2 and ganz >= weg + 6 and ganz < 40, weg .. " / " .. ganz)
		-- „helix“: zwei Bänder, je eine Farbe, die sich umeinander drehen und nah an der Bahn bleiben
		for stufe, soll in { [3] = 8, [2] = 2 } do
			L.stufe = stufe
			local voll, mitte, weit, winkel, farben = 0, true, 0, {} :: { [string]: boolean }, {} :: { [string]: number }
			flug(mit("helix"), function(l)
				voll = math.max(voll, #l)
				if #l ~= soll then return end
				local x, y = 0, 0
				table.clear(farben)
				for _, t in l do
					x += t.Position.X
					y += t.Position.Y - 2
					weit = math.max(weit, math.sqrt(t.Position.X ^ 2 + (t.Position.Y - 2) ^ 2) / normal(t.Position))
					farben[t.Color:ToHex()] = (farben[t.Color:ToHex()] or 0) + 1
				end
				if math.abs(x) + math.abs(y) > 0.4 then mitte = false end
				winkel[string.format("%.0f", math.atan2(l[1].Position.Y - 2, l[1].Position.X) * 2)] = true
			end)
			local arten = 0
			for _ in winkel do arten += 1 end
			local f1, f2 = Zi.SCHUESSE[mit("helix")].f[1]:ToHex(), Zi.SCHUESSE[mit("helix")].f[2]:ToHex()
			pruefe("Schussfarbe „helix“, Stufe " .. stufe .. ": zwei gleich lange Bänder in zwei Farben drehen sich um die Bahn", voll == soll and mitte and weit < 3 and arten >= 4 and farben[f1] == soll / 2 and farben[f2] == soll / 2,
				string.format("%d Teile, %.1f Dicken weit, %d Winkel, %s/%s", voll, weit, arten, tostring(farben[f1]), tostring(farben[f2])))
		end
		L.stufe = 3
		ruhe(1)
		do
			local voll, kleiner, luecken = 0, true, true
			flug(mit("perlen"), function(l, zeit)
				voll = math.max(voll, #l)
				if #l ~= 5 or l[1].Transparency > 0.3 then return end
				table.sort(l, function(a: any, b: any) return a.Position.Z < b.Position.Z end) -- vorn zuerst (die Kugel fliegt nach −Z)
				for i = 2, #l do
					if l[i].Size.X / normal(l[i].Position) > l[i - 1].Size.X / normal(l[i - 1].Position) + 0.6 then kleiner = false end
					if l[i].Position.Z - l[i].Size.Z / 2 < l[i - 1].Position.Z + l[i - 1].Size.Z / 2 + 0.01 and l[i].Size.Z > 0.06 then luecken = false end
				end
			end)
			pruefe("Schussfarbe „perlen“: fünf Perlen mit Lücken, vorn die größte", voll == 5 and kleiner and luecken, voll .. " " .. tostring(kleiner) .. " " .. tostring(luecken))
		end
		-- Nachglühen: Wenn die Kugel eingeschlagen ist, steht der dünne Strich noch auf der ganzen Bahn und verblasst
		E.spur(VON, NACH, nil, mit("nach"))
		while E.spurZahl() > 0 do E.bild(1 / 60) end
		local a, e, durch, duenn = -1e9, 1e9, 0, true
		for _, t in sichtbar() do
			a, e = math.max(a, t.Position.Z + t.Size.Z / 2), math.min(e, t.Position.Z - t.Size.Z / 2)
			durch = math.max(durch, t.Transparency)
			if t.Size.X > normal(t.Position) then duenn = false end
		end
		ruhe(0.15)
		local spaeter = if sichtbar()[1] then sichtbar()[1].Transparency else 1
		ruhe(0.25)
		pruefe("Schussfarbe „nach“: Die ganze Bahn bleibt als dünner Strich stehen, verblasst und ist nach 0,4 s weg", math.abs(a - VON.Z) < 0.1 and math.abs(e - NACH.Z) < 0.1 and duenn and durch < 0.8 and spaeter > durch and spaeter < 1 and #sichtbar() == 0,
			string.format("%.1f bis %.1f, %.2f → %.2f, danach %d", a, e, durch, spaeter, #sichtbar()))
		-- Blitz: 5 bis 8 Stücke, hängen aneinander von der Mündung bis zum Ziel, springen und sind nach 0,12 s weg
		local wenig, viel, formen, letzte, luecke, bis, krumm = 99, 0, 0, "", 0, 0, 0
		flug(mit("zacken"), function(l, t)
			if #l == 0 then return end
			bis = t
			wenig, viel = math.min(wenig, #l), math.max(viel, #l)
			table.sort(l, function(x, y) return x.Position.Z > y.Position.Z end)
			local ende, form = VON, ""
			for _, p in l do
				local anfang = (p.CFrame * CF(0, 0, p.Size.Z / 2)).Position
				luecke = math.max(luecke, (anfang - ende).Magnitude)
				ende = (p.CFrame * CF(0, 0, -p.Size.Z / 2)).Position
				krumm = math.max(krumm, math.abs(ende.X))
				form ..= string.format("%.2f ", ende.X)
			end
			luecke = math.max(luecke, (ende - NACH).Magnitude)
			if form ~= letzte then formen += 1 end
			letzte = form
		end)
		pruefe("Schussfarbe „zacken“: gezackter Blitz aus 5 bis 8 Stücken ohne Lücke, springt mehrmals und ist nach 0,12 s weg", wenig >= 5 and viel <= 8 and luecke < 0.01 and krumm > 0.3 and krumm < 2 and formen >= 3 and formen <= 5 and bis > 0.08 and bis < 0.14,
			string.format("%d–%d Stücke, %d Formen, Lücke %.3f, %.1f krumm, bis %.2f s", wenig, viel, formen, luecke, krumm, bis))
		local stuecke = {}
		for i, l in { 15, 150 } do
			E.spur(VON, VON + V3(0, 0, -l), nil, mit("zacken"))
			stuecke[i] = #sichtbar()
			ruhe(1)
		end
		pruefe("Schussfarbe „zacken“: auf kurzen Wegen 5 Stücke, auf weiten 8", stuecke[1] == 5 and stuecke[2] == 8, stuecke[1] .. " / " .. stuecke[2])
		-- Bunte Arten: Jede Kugel die nächste Farbe; ein zweiter Schütze bringt die eigene Reihe nicht durcheinander
		local folge, fremd = {}, {}
		local wn = mit("wechsel")
		for _ = 1, 4 do
			E.spur(VON, NACH, nil, wn)
			folge[#folge + 1] = sichtbar("Spur")[1].Color:ToHex()
			ruhe(1)
			E.spur(VON, NACH, M.Color3.fromRGB(255, 150, 110), wn)
			fremd[#fremd + 1] = sichtbar("Spur")[1].Color:ToHex()
			ruhe(1)
		end
		pruefe("Schussfarbe „wechsel“: jede Kugel die nächste Farbe, eigene und fremde zählen getrennt", folge[1] ~= folge[2] and folge[1] == folge[3] and folge[2] == folge[4] and fremd[1] ~= fremd[2] and fremd[1] == fremd[3], table.concat(folge, " ") .. " / " .. table.concat(fremd, " "))
	end

	-- Grafik „Niedrig“: nur der Kern in der Farbe; „Mittel“: höchstens ein Zusatz je Schuss
	do
		local text = ""
		for stufe = 1, 2 do
			L.stufe = stufe
			for i, st in Zi.SCHUESSE do
				M.teilchen = {}
				local zus, bunt = 0, false
				flug(i, function(l)
					zus = math.max(zus, #sichtbar("SpurZusatz"))
					for _, t in l do
						for _, f in st.f do if t.Color:ToHex() == f:ToHex() then bunt = true end end
						if stufe == 1 and (t.Material ~= M.Enum.Material.Neon or math.max(t.Color.R, t.Color.G, t.Color.B) < 0.7) then text ..= st.n .. " zu dunkel " end
					end
				end)
				if not bunt or zus > stufe - 1 or (stufe == 1 and M.teilchen.Goldfunken) or (stufe == 2 and zus > 0 and M.teilchen.Goldfunken) then text ..= stufe .. ": " .. st.n .. " " .. zus .. " " end
			end
		end
		L.stufe = 3
		pruefe("Schussfarben: auf „Niedrig“ nur der Kern in seiner Farbe, auf „Mittel“ höchstens ein Zusatz je Schuss", text == "", text)
	end

	-- Dauerfeuer von 8 Schützen (je 10 Schuss je Sekunde) quer durch alle Farben: Vorräte werden einmal gefüllt, dann entsteht nichts mehr
	do
		local function feuern(sek: number, schuetzen: number, was: (number) -> number): number
			local meist, k = 0, 0
			for b = 1, math.ceil(sek * 60) do
				for s = 1, schuetzen do
					if (b + s) % 6 == 0 then
						k += 1
						local w = s / schuetzen * math.pi * 2
						E.spur(V3(math.cos(w) * 40, 2, math.sin(w) * 40), V3(math.sin(k) * 45, 3, math.cos(k) * 45), nil, was(k))
					end
				end
				E.bild(1 / 60)
				meist = math.max(meist, #sichtbar("SpurZusatz"))
			end
			return meist
		end
		local bunt = { mit("zacken"), mit("nach"), mit("komet") }
		local viel = feuern(2, 24, function(k) return bunt[k % 3 + 1] end)
		local zus, spr, kerne = zahl("SpurZusatz"), zahl("SpurFunken"), zahl("Spur")
		local vorher = table.clone(M.zaehler)
		feuern(5, 8, function(k) return (k - 1) % #Zi.SCHUESSE + 1 end)
		local neu = 0
		for klasse, z in M.zaehler do neu += z - (vorher[klasse] or 0) end
		ruhe(1)
		pruefe("Schussfarben im Dauerfeuer: höchstens 90 Zusatzteile für alle Schüsse zusammen, danach entsteht nichts Neues mehr, am Ende ist alles unsichtbar",
			viel >= 60 and zus + spr <= 90 and spr >= 4 and kerne <= 40 and neu == 0 and #sichtbar() == 0, string.format("%d + %d Zusätze, %d Kerne, %d neu, %d übrig", zus, spr, kerne, neu, #sichtbar()))
	end

	-- Eigene Waffe: Strich, Mündungsfeuer, Licht und Einschlag nehmen die gewählte Farbe an und verlieren sie wieder
	do
		local BLAU = 2
		local ton = Zi.SCHUESSE[BLAU].f[1]
		local function lage(farbe: any, waffe: string): any
			W.schussFarbe = farbe
			geben(nr(waffe))
			bilder(3) -- auch Schrotflinte und Raketenwerfer dürfen dann wieder schießen
			ruhe(1)
			for _, t in eff:GetChildren() do if t.Name == "Blitzlicht" then t.Licht.Color = M.Color3.new(0, 0, 0) end end -- Schwarz: seitdem nicht benutzt
			local erg = { kerne = {}, zus = 0, feuer = "", licht = "", funken = "", geschoss = 0 }
			local alt = E.spur
			E.spur = function(...) -- gleich nach dem Abschuss zählen: Bei Schrot sind alle Kugeln noch unterwegs
				alt(...)
				table.clear(erg.kerne)
				for _, t in sichtbar("Spur") do erg.kerne[#erg.kerne + 1] = t.Color:ToHex() end
				erg.zus = #sichtbar("SpurZusatz")
			end
			-- der Einschlag nimmt reihum einen von zehn Plätzen: Der gebrauchte ist der, der danach an der Mauer steht
			for _, t in eff:GetChildren() do if t.Name == "Einschlag" then t.CFrame = CF(0, 500, 0) end end
			W.feuert = true
			W.bild(0.03, true, true, cam.CFrame)
			W.feuert = false
			E.spur = alt
			for _, t in W.modell:GetChildren() do if t.Name == "Feuerzunge" then erg.feuer = t.Color:ToHex() break end end
			for _, t in eff:GetChildren() do
				if t.Name == "Geschoss" and t.Transparency < 1 then erg.geschoss += 1 end
				if t.Name == "Blitzlicht" and t.Licht.Color:ToHex() ~= "000000" then erg.licht = t.Licht.Color:ToHex() end
				if t.Name == "Einschlag" and t.Position.Y < 400 then erg.funken = t.Funken.Color.a[1]:ToHex() .. "/" .. t.Punkt.Color.a[1]:ToHex() end
			end
			return erg
		end
		local function halb(r: number, g: number, b: number): string return M.Color3.fromRGB(r, g, b):Lerp(ton, 0.6):ToHex() end
		local vorher = lage(0, "ak")
		local blau = lage(BLAU, "ak")
		local danach = lage(0, "ak")
		pruefe("Eigener Schuss: in der gewählten Farbe, Mündungsfeuer, Licht und Funken am Einschlag zu 60 % eingefärbt",
			#blau.kerne == 1 and blau.kerne[1] == ton:ToHex() and blau.feuer == halb(255, 196, 92) and blau.licht == halb(255, 214, 140) and blau.funken == halb(255, 240, 196) .. "/" .. halb(255, 222, 160),
			string.format("%s, %s, %s, %s", tostring(blau.kerne[1]), blau.feuer, blau.licht, blau.funken))
		pruefe("Eigener Schuss: farbig nur mit gewählter Farbe – abgelegt ist alles wieder genau wie vorher",
			vorher.kerne[1] == AKZENT and danach.kerne[1] == AKZENT and blau.kerne[1] ~= AKZENT and vorher.feuer == "ffc45c" and danach.feuer == "ffc45c" and vorher.licht == "ffd68c" and danach.licht == "ffd68c" and vorher.funken == "fff0c4/ffdea0" and danach.funken == vorher.funken,
			danach.kerne[1] .. ", " .. danach.feuer .. ", " .. danach.licht .. ", " .. danach.funken)
		local schrot = lage(mit("schein"), "shotgun")
		local farbig = 0
		for _, h in schrot.kerne do if h ~= AKZENT then farbig += 1 end end
		pruefe("Schrot: Alle Kugeln haben die Farbe, den Schein nur die ersten drei", #schrot.kerne >= 6 and farbig == #schrot.kerne and schrot.zus == 3, farbig .. " von " .. #schrot.kerne .. " farbig, " .. schrot.zus .. " mit Schein")
		-- Raketenwerfer: Rakete, Feuer und Licht wie immer
		local rakete = lage(BLAU, "rpg")
		pruefe("Raketenwerfer: bleibt mit Schussfarbe wie immer, die Waffe daneben wird farbig", rakete.geschoss == 1 and #rakete.kerne == 0 and rakete.feuer == "ffc45c" and rakete.licht == "ffd68c" and blau.feuer ~= "ffc45c", rakete.geschoss .. " Rakete, " .. rakete.feuer .. " " .. rakete.licht)
		W.schussFarbe = 0
		geben(nr("ak"))
		bilder(0.6)
	end

	-- Fremde Schüsse: sf aus dem Netz, auch wenn Unsinn darin steht
	do
		local function fremd(sf: any, wi: number?): string
			ruhe(1)
			for _, t in eff:GetChildren() do if t.Name == "FernFeuer" then t.CFrame = CF(0, 500, 0) end end
			local gut = pcall(W.fremderSchuss, V3(-20, 2, -10), { V3(20, 2, -24) }, wi or 1, false, sf)
			local text = if gut then "" else "Fehler "
			for _, t in sichtbar("Spur") do text ..= t.Color:ToHex() .. " " end
			for _, t in eff:GetChildren() do if t.Name == "FernFeuer" and t.Position.Y < 400 then text ..= "Feuer " .. t.Glut.Color.a[1]:ToHex() end end
			return text
		end
		local ohne = fremd(nil)
		local gruen = fremd(3)
		local anders = ""
		for _, x in { 0, -1, 999, 2.5, 0 / 0, math.huge, "3", true, {} } :: { any } do
			for _ = 1, 5 do -- auch auf den Plätzen, die eben noch grün gebrannt haben
				local t = fremd(x)
				if t ~= ohne then anders ..= tostring(x) .. ": " .. t .. " " end
			end
		end
		local soll = Zi.SCHUESSE[3].f[1]
		pruefe("Fremder Schuss: in der Farbe des Schützen samt Mündungsfeuer; ohne oder mit ungültiger Nummer (Text, −1, 999, NaN) wie immer und ohne Fehler",
			ohne == ORANGE .. " Feuer ffc464" and gruen == soll:ToHex() .. " Feuer " .. M.Color3.fromRGB(255, 196, 100):Lerp(soll, 0.6):ToHex() and anders == "" and fremd(3, nr("rpg")) == "Feuer ffc464", ohne .. " / " .. gruen .. " / " .. string.sub(anders, 1, 200))
		ruhe(1)
		-- Treffer am Roboter: Funken in der Farbe; das Gold des Kopftreffers bleibt
		local function trifft(kopf: boolean, nummer: number?): string
			for _, t in eff:GetChildren() do if t.Name == "Einschlag" or t.Name == "Lichtfleck" then t.CFrame = CF(0, 500, 0) end end
			E.treffer(V3(0, 0, -20), V3(0, 0, 1), kopf, nummer)
			local text = ""
			for _, name in { "Einschlag", "Lichtfleck" } do
				for _, t in eff:GetChildren() do
					if t.Name == name and t.Position.Y < 400 then text ..= (if name == "Einschlag" then t.Funken else t.Schein).Color.a[1]:ToHex() .. " " end
				end
			end
			return text
		end
		local leib, kopf = trifft(false, 2), trifft(true, 2)
		pruefe("Treffer am Roboter: Funken in der Schussfarbe, das Gold des Kopftreffers bleibt", trifft(false) == "fff0c4 ffecc8 " and not string.find(leib, "fff0c4") and not string.find(leib, "ffecc8") and string.sub(kopf, 1, 6) == string.sub(leib, 1, 6) and string.sub(kopf, 8, 13) == "ffd65a", leib .. "/ " .. kopf)
	end
end

-- 10) Zielbild: rundes Fernrohr, Trefferzeichen, Windlinien
do
	Z.fernrohr(true, 0.03, cam.CFrame)
	local an = Z.fernrohrRahmen.Visible
	Z.fernrohr(false, 0.03, cam.CFrame)
	pruefe("Zielfernrohr: erscheint und verschwindet", an and not Z.fernrohrRahmen.Visible)
	Z.treffer(true, true)
	local tot = Z.zeichenArt
	Z.treffer(false, false)
	pruefe("Trefferzeichen: Abschuss wird nicht sofort von einem normalen Treffer überdeckt", tot == "tot" and Z.zeichenArt == "tot")
	M.lauf(0.6)
	Z.bild(1)
	Z.treffer(true, false)
	pruefe("Trefferzeichen: Kopftreffer hat ein eigenes Zeichen", Z.zeichenArt == "kopf")
	-- auch ohne Farbe zu unterscheiden: Splitter nur bei Kopftreffer und Abschuss, dort an anderer Stelle; die Bildmitte bleibt frei
	local zeichen = Z.fernrohrRahmen.Parent:FindFirstChild("Trefferzeichen")
	local arten, naechste = {}, 99
	for _, a in { { false, false }, { true, false }, { false, true } } do
		M.lauf(0.6)
		Z.bild(0)
		Z.treffer(a[1], a[2])
		Z.bild(0)
		local form = ""
		for _, f in zeichen:GetChildren() do
			if f.ClassName == "Frame" and f.Name ~= "Ring" and f.BackgroundTransparency < 1 then
				local x, y = f.Position.X.Offset, f.Position.Y.Offset
				naechste = math.min(naechste, math.sqrt(x * x + y * y) - f.Size.X.Offset / 2)
				form ..= f.Name .. (if x == 0 or y == 0 then "+" else "x")
			end
		end
		table.insert(arten, form)
	end
	pruefe("Trefferzeichen: Treffer, Kopftreffer und Abschuss haben verschiedene Formen, und die Bildmitte bleibt frei", string.find(arten[1], "Splitter", 1, true) == nil and string.find(arten[2], "Splitterx", 1, true) ~= nil and string.find(arten[3], "Splitter+", 1, true) ~= nil and naechste >= 5, string.format("%.1f px", naechste))
end

-- 11) „Niedrig“: wenig Teile, aber Zielen geht; keine Hülsen und Löcher
do
	L.stufe = 1
	W.aus()
	geben(nr("ak"))
	bilder(0.6)
	local n = teile(W.modell)
	pruefe("Grafik „Niedrig“: Waffe samt Armen höchstens 45 Teile, Rotpunkt trotzdem da", n <= 45 and W.modell:FindFirstChild("Rotpunkt") ~= nil, n)
	W.aus()
	geben(nr("rpg"))
	bilder(0.6)
	W.zielt = true
	bilder(1.6)
	local punkt = W.modell:FindFirstChild("Rotpunkt")
	local o = if punkt then cam.CFrame:PointToObjectSpace(punkt.Position) else V3(9, 9, -1)
	W.zielt = false
	pruefe("Grafik „Niedrig“: Auch der Raketenwerfer hat beim Zielen einen Punkt genau in der Bildmitte", punkt ~= nil and math.deg(math.atan2(math.max(math.abs(o.X), math.abs(o.Y)), -o.Z)) < 0.3 and teile(W.modell) <= 45, teile(W.modell) .. " Teile")
	W.feuert = true
	bilder(0.8)
	W.feuert = false
	pruefe("Grafik „Niedrig“: keine Hülsen, keine Einschusslöcher", E.huelsenZahl() == 0 and E.lochZahl() == 0)
	M.teilchen = {}
	E.explosion(V3(60, -3.5, 0), 9)
	local summe = 0
	for _, z in M.teilchen do summe += z end
	pruefe("Grafik „Niedrig“: Explosion mit Feuer und Funken, aber ohne Rauch und mit höchstens 25 Teilchen", (M.teilchen.Feuer or 0) >= 2 and (M.teilchen.Funken or 0) > 2 and not M.teilchen.Rauch and not M.teilchen.Schwaden and summe <= 25, summe)
	L.stufe = 3
end

-- Gekaufte Aufsätze an der eigenen Waffe: nur auf „Hoch“, wenige Teile, Mündung und Zielpunkt bleiben, beim Zielen ist die Mitte frei
do
	local function geben4(wi: number, att: any)
		W.setzen({ wi = wi, w = R.waffe(wi), ammo = 5, stufe = 1, stufen = 1, modus = "dm", lack = nil, att = att })
	end
	local function zahl(): number
		local z = 0
		for _, t in W.modell:GetDescendants() do
			if t:IsA("BasePart") and string.sub(t.Name, 1, 7) == "Aufsatz" then z += 1 end
		end
		return z
	end
	local function punkte(): string
		local a, b = anhang(W.modell, "Muendung").Position, anhang(W.modell, "Ziel").Position
		return string.format("%.4f %.4f %.4f %.4f %.4f %.4f", a.X, a.Y, a.Z, b.X, b.Y, b.Z)
	end
	-- Was liegt auf dem Weg vom Auge zum roten Punkt und durch die Öffnung des Visiers? (die Teile sind für echte Strahlen unsichtbar, darum gerechnet)
	local function verdeckt(): string
		local liste = {}
		for _, t in W.modell:GetDescendants() do
			if t:IsA("BasePart") and string.sub(t.Name, 1, 7) == "Aufsatz" and t.LocalTransparencyModifier < 1 then
				for _, wx in { -0.045, 0, 0.045 } do
					for _, wy in { -0.03, 0, 0.045 } do
						local von, weg = t.CFrame:PointToObjectSpace(cam.CFrame.Position), t.CFrame:VectorToObjectSpace(cam.CFrame:VectorToWorldSpace(V3(wx, wy, -1) * 6))
						local lo, hi = 0, 1
						for _, ac in { "X", "Y", "Z" } do
							local h, o, d = t.Size[ac] / 2, von[ac], weg[ac]
							if math.abs(d) < 1e-9 then
								if math.abs(o) > h then hi = -1 end
							else
								local p, q = (-h - o) / d, (h - o) / d
								lo, hi = math.max(lo, math.min(p, q)), math.min(hi, math.max(p, q))
							end
						end
						if lo <= hi and not table.find(liste, t.Name) then table.insert(liste, t.Name) end
					end
				end
			end
		end
		return table.concat(liste, ",")
	end
	W.zielt, W.sprintet, W.rutscht, W.feuert = false, false, false, false
	L.stufe = 3
	local falschZahl, bewegt, imWeg, stoert, meist, minde = "", "", "", "", 0, 99
	for wi = 1, 9 do
		W.aus()
		geben4(wi, { 0, 0, 0, 0 })
		local ohne, orte = teile(W.modell), punkte()
		for platz = 1, 4 do
			for stufe = 1, 3 do
				local att = { 0, 0, 0, 0 }
				att[platz] = stufe
				geben4(wi, att)
				local z = zahl()
				meist, minde = math.max(meist, z), math.min(minde, z)
				if z < 1 or z > 5 or teile(W.modell) ~= ohne + z then falschZahl ..= wi .. "/" .. platz .. "/" .. stufe .. ":" .. z .. " " end
				if punkte() ~= orte then bewegt ..= wi .. "/" .. platz .. "/" .. stufe .. " " end
			end
		end
		for stufe = 1, 3 do
			W.aus()
			geben4(wi, { stufe, stufe, stufe, stufe })
			for _, t in W.modell:GetDescendants() do
				if t:IsA("BasePart") and (t.CanCollide or t.CanQuery or t.CanTouch or t.CastShadow or not t.Massless) then stoert ..= t.Name .. " " end
			end
			if not W.fern then -- mit Zielfernrohr-Waffen sieht man beim Zielen nur das Fernrohr-Bild, die Waffe ist weg
				bilder(0.5)
				W.zielt = true
				bilder(1.5)
				local v = verdeckt()
				if v ~= "" then imWeg ..= wi .. "/" .. stufe .. ":" .. v .. " " end
				W.zielt = false
				bilder(1.5)
				if stufe == 3 and W.modell:FindFirstChild("AufsatzFernrohr") and W.modell.AufsatzFernrohr.LocalTransparencyModifier ~= 0 then imWeg ..= wi .. ": Rohr bleibt weg " end
			end
		end
	end
	pruefe("Aufsätze an der eigenen Waffe („Hoch“): jeder der 12 ist an allen neun Waffen zu sehen, mit 1 bis 5 Teilen", falschZahl == "" and minde >= 1 and meist <= 5, falschZahl .. minde .. "–" .. meist .. " Teile")
	pruefe("Aufsätze: Mündung und Zielpunkt bleiben genau, wo sie sind, und kein Teil stößt an oder fängt Strahlen", bewegt == "" and stoert == "" and minde >= 1 and minde < 99, bewegt .. stoert)
	pruefe("Aufsätze: Beim Zielen ist die Öffnung des Visiers frei, das Rohr des Zielfernrohrs kommt danach wieder", imWeg == "" and minde >= 1, imWeg)
	-- Magazin geht beim Nachladen mit
	W.aus()
	geben4(5, { 0, 0, 3, 0 })
	bilder(0.5)
	local trommel, fuss = W.modell:FindFirstChild("AufsatzTrommel"), W.modell:FindFirstChild("Magazinfuss")
	local gruppe = false
	for _, w in (if trommel then trommel:GetChildren() else {}) do
		if w:IsA("WeldConstraint") and w.Part0:FindFirstChild("Gelenk") and w.Part0.Gelenk:GetAttribute("Gruppe") == "Magazin" then gruppe = true end
	end
	pruefe("Aufsätze: Die Trommel hängt am Magazin und geht beim Nachladen mit", gruppe and fuss ~= nil)
	-- Dieselben Aufsätze: kein neues Modell; andere: neu; Mittel und Niedrig: keine
	local m1 = W.modell
	geben4(5, { 0, 0, 3, 0 })
	local gleich = W.modell == m1
	geben4(5, { 1, 0, 3, 0 })
	local anders = W.modell ~= m1 and zahl() == 5
	geben4(5, nil)
	local weg = zahl()
	local wenig = 0
	for _, st in { 2, 1 } do
		L.stufe = st
		W.aus()
		geben4(5, { 3, 3, 3, 3 })
		wenig += zahl()
	end
	L.stufe = 3
	W.aus()
	geben4(5, { 3, 3, 3, 3 })
	local voll = zahl()
	pruefe("Aufsätze: gleiche Ausrüstung baut nichts neu, andere schon; auf „Mittel“ und „Niedrig“ kommt kein Teil dazu", gleich and anders and weg == 0 and wenig == 0 and voll == 12, tostring(gleich) .. " " .. tostring(anders) .. ", ohne " .. weg .. ", Mittel/Niedrig " .. wenig .. ", Hoch " .. voll)
	W.aus()
	geben4(1, nil)
	bilder(0.5)
end

-- Fadenkreuz: grau, wenn der Gegner darin weiter weg ist, als die Waffe reicht
do
	local gegner = Bau.roboter({ name = "Ziel", farbe = M.Color3.fromRGB(200, 60, 60), akzent = M.Color3.fromRGB(255, 0, 0) })
	gegner.Parent = workspace
	local hum2 = gegner:FindFirstChildOfClass("Humanoid")
	local camAlt = cam.CFrame
	mauer.Parent = nil
	cam.CFrame = CF(0, 0, 0)
	local function stand(wi: number, att: any, weit: number, seite: any, eigen2: any): any
		W.aus()
		W.setzen({ wi = wi, w = R.waffe(wi, att), ammo = 5, modus = "dm" })
		gegner:PivotTo(CF(0, 0, -weit))
		gegner:SetAttribute("Seite", seite)
		figur:SetAttribute("Seite", eigen2)
		bilder(0.4)
		return W.zuFern
	end
	local nah, fern = stand(1, nil, 45), stand(1, nil, 56) -- Blaster reicht 49,5 Studs
	local lang = stand(1, { 0, 1, 0, 0 }, 56) -- mit langem Lauf 68,3
	local freund, feind = stand(1, nil, 56, 0, 0), stand(1, nil, 56, 1, 0)
	local davor = block("Davor", V3(20, 20, 1), V3(0, 0, -52), M.Enum.Material.Concrete)
	local wand = stand(1, nil, 56)
	davor.Parent = nil
	hum2.Health = 0
	local hin = stand(1, nil, 56)
	hum2.Health = hum2.MaxHealth
	stand(1, nil, 56)
	local strahlen, echt = 0, M.meta.METH.Raycast
	M.meta.METH.Raycast = function(s: any, von: any, w: any, ...)
		if math.abs(w.Magnitude - 250) < 1 then strahlen += 1 end
		return echt(s, von, w, ...)
	end
	bilder(2)
	local jeSek = strahlen / 2
	strahlen = 0
	W.zielt = true
	bilder(0.5)
	strahlen = 0
	bilder(1)
	local zielend = strahlen
	W.zielt = false
	bilder(1)
	M.meta.METH.Raycast = echt
	local vorAus = W.zuFern
	W.bild(DT, false, false)
	local aus = W.zuFern
	pruefe("Fadenkreuz: grau nur, wenn ein lebender Gegner darin außer Reichweite ist – Aufsätze zählen mit, Wand davor, eigenes Team und Zerstörte nicht",
		nah == false and fern == true and lang == false and freund == false and feind == true and wand == false and hin == false and vorAus == true and aus == false,
		string.format("45 Studs %s, 56 Studs %s, langer Lauf %s, Team %s, Gegner %s, Wand %s, zerstört %s, Menü %s", tostring(nah), tostring(fern), tostring(lang), tostring(freund), tostring(feind), tostring(wand), tostring(hin), tostring(aus)))
	pruefe("Fadenkreuz: höchstens zehn Strahlen je Sekunde, beim Zielen keiner", jeSek > 5 and jeSek <= 10.5 and zielend == 0, jeSek .. " je Sekunde, beim Zielen " .. zielend)
	figur:SetAttribute("Seite", nil)
	gegner:Destroy()
	mauer.Parent, cam.CFrame = karte, camAlt
	W.aus()
	geben(1)
end

-- Jeder Schuss nennt dem Server die Waffe, mit der er abgegeben wurde: Was beim Wechsel noch unterwegs ist (Gun Game, Einkauf), zählt so nicht für die nächste.
do
	local nummern: { string } = {}
	local echt = M.meta.METH.FireServer
	M.meta.METH.FireServer = function(s: any, liste: any, wi: any, ...)
		if type(liste) == "table" then table.insert(nummern, tostring(wi)) end
		return echt(s, liste, wi, ...)
	end
	W.zielt, W.sprintet, W.rutscht = false, false, false
	for _, i in { 5, 3 } do
		geben(i)
		bilder(1.2)
		W.feuert = true
		W.bild(0.03, true, true, cam.CFrame)
		W.feuert = false
	end
	M.meta.METH.FireServer = echt
	pruefe("Schuss: Der Server erfährt, mit welcher Waffe geschossen wurde", table.concat(nummern, " ") == "5 3", table.concat(nummern, " "))
end

-- 12) Gefühl der Waffe in der Hand – mit eigener Uhr, damit jede Bildrate geprüft werden kann
do
	eigen = uhr0() + 100
	-- n Sekunden bei `rate` Bildern; je(t) vor jedem Bild, danach(t) dahinter
	local function ablauf(sek: number, rate: number, v: any, je: ((number) -> ())?, danach: ((number) -> ())?)
		for i = 1, math.floor(sek * rate + 0.5) do
			eigen = (eigen :: number) + 1 / rate
			if je then je(i / rate) end
			wurzel.AssemblyLinearVelocity = v
			W.bild(1 / rate, true, true, cam.CFrame)
			if danach then danach(i / rate) end
		end
	end
	local function griff(): any return W.modell.PrimaryPart.CFrame end
	local function drehung(a: any, b: any): number return math.deg(math.acos(math.clamp(a.LookVector:Dot(b.LookVector), -1, 1))) end
	local STEHT = V3(0, 0, 0)
	W.zielt, W.sprintet, W.feuert, W.rutscht = false, false, false, false

	-- a) gleiche Bewegung bei 30, 60 und 144 Bildern je Sekunde
	do
		local proben: { [number]: { any } } = {}
		for _, rate in { 30, 60, 144 } do
			geben(nr("ak"))
			H.ruhe()
			cam.CFrame = CF(0, 0, 0)
			ablauf(1, rate, STEHT)
			local l = {}
			math.randomseed(7)
			local tat = 0
			ablauf(2, rate, V3(4, 0, -17), function(t)
				cam.CFrame = M.CFrame.Angles(0, 0.6 * math.sin(t * 4), 0)
			end, function(t)
				local n = t * 6
				if math.abs(n - math.floor(n + 0.5)) < 1e-4 then table.insert(l, cam.CFrame:Inverse() * griff()) end
				-- Schuss und Landung in jedem Durchlauf genau zum selben Zeitpunkt
				if tat == 0 and t >= 0.5 - 1e-6 then tat = 1 H.schuss(0.1, 1) end
				if tat == 1 and t >= 1 - 1e-6 then tat = 2 H.landen(1) end
			end)
			proben[rate] = l
		end
		local ort, winkel = 0, 0
		for i, c in proben[144] do
			for _, rate in { 30, 60 } do
				ort = math.max(ort, (proben[rate][i].Position - c.Position).Magnitude)
				winkel = math.max(winkel, drehung(proben[rate][i], c))
			end
		end
		pruefe("Bewegung der Waffe ist bei 30, 60 und 144 Bildern je Sekunde dieselbe (Gehen, Umsehen, Schuss, Landung)", #proben[144] == 12 and #proben[30] == 12 and ort < 0.012 and winkel < 0.7, string.format("höchstens %.4f Studs und %.2f Grad auseinander", ort, winkel))
		cam.CFrame = CF(0, 0, 0)
	end

	-- b) Zielen: Der rote Punkt bleibt beim Laufen, Umsehen und im Dauerfeuer genau in der Mitte
	do
		local schlimm, wer = 0, ""
		for i, w in D.WAFFEN do
			geben(i)
			W.zielt = true
			ablauf(1.5, 60, STEHT)
			W.feuert = true
			ablauf(1, 60, V3(9, 0, -9), function(t) cam.CFrame = M.CFrame.Angles(0, 1.2 * math.sin(t * 5), 0) end, function()
				if W.adsT < 1 then return end
				local p = (cam.CFrame:Inverse() * griff()) * W.modell.PrimaryPart.Ziel.Position
				local ab = math.max(math.abs(p.X), math.abs(p.Y))
				if ab > schlimm then schlimm, wer = ab, w.m end
			end)
			W.feuert, W.zielt = false, false
			cam.CFrame = CF(0, 0, 0)
		end
		pruefe("Zielen im Laufen, Umsehen und Dauerfeuer: Der Visierpunkt bleibt bei allen Waffen genau in der Bildmitte", schlimm < 0.001, string.format("%.5f (%s)", schlimm, wer))
	end

	-- c) Takt der Schritte: Bei jedem Schritt-Ton sinkt die Waffe ab, so oft wie der Weg es verlangt
	do
		M.lauf(4.5) -- alte Töne ausklingen lassen (im Gedränge fallen Schritte weg)
		geben(nr("m4"))
		ablauf(1, 60, STEHT)
		local tritte, tiefs = {}, {}
		local y1, y2 = 0, 0
		local alt = H.tritt
		H.tritt = function(tempo: number)
			table.insert(tritte, eigen)
			if alt then alt(tempo) end
		end
		table.clear(M.gespielt)
		ablauf(4, 60, V3(0, 0, -17), nil, function(t)
			local y = griff().Position.Y
			if t > 0.5 and y1 < y and y1 < y2 then table.insert(tiefs, (eigen :: number) - 1 / 60) end
			y2, y1 = y1, y
		end)
		local offen = #tritte
		ablauf(0.7, 60, STEHT)
		-- durchs Fernrohr (Waffe unsichtbar): Die Schritte klingen weiter
		for _ = 1, 120 do
			eigen = (eigen :: number) + 1 / 60
			wurzel.AssemblyLinearVelocity = V3(0, 0, -17)
			W.bild(1 / 60, true, false, cam.CFrame)
		end
		local fern = #tritte - offen
		H.tritt = alt
		for _ = 1, fern do table.remove(tritte) end
		local toene = -fern
		for _, g in M.gespielt do if g.name == "schritt" then toene += 1 end end
		local soll, weit = 17 * 4 / 5.6, 0
		for _, a in tiefs do
			local nah = 9
			for _, b in tritte do if a >= b - 0.02 then nah = math.min(nah, a - b) end end
			weit = math.max(weit, nah)
		end
		pruefe("Gehen: Die Waffe schwingt im Takt der Schritte – tiefster Punkt gleich nach jedem Schritt-Ton", math.abs(#tritte - soll) <= 1 and #tiefs >= 9 and #tiefs <= 12 and weit < 0.09 and toene == #tritte and fern >= 5 and fern <= 7, string.format("%d Schritte, %d Töne, %d Tiefpunkte, höchstens %.3f s danach; %d Schritte in 2 s am Fernrohr", #tritte, toene, #tiefs, weit, fern))
	end

	-- d) Rückstoß: je Waffe verschieden stark, jedes Mal ein wenig anders, kehrt sauber zurück
	do
		local hoch: { [string]: number } = {}
		local rest, anders, zahl = 0, 0, 0
		for i, w in D.WAFFEN do
			geben(i)
			local spitzen = {}
			for s = 1, 2 do
				H.ruhe() -- gleicher Atemzug bei beiden Schüssen: Der Unterschied kommt nur vom Rückstoß
				ablauf(1.2, 120, STEHT)
				local ruhe = griff()
				W.feuert = true
				ablauf(1 / 120, 120, STEHT)
				W.feuert = false
				local m = 0
				ablauf(math.max(1.3, 1 / W.w.rate), 120, STEHT, nil, function(t)
					if t < 0.13 then m = math.max(m, math.deg(math.asin(griff().LookVector.Y - ruhe.LookVector.Y))) end
				end)
				spitzen[s] = m
				if not W.laedt then rest = math.max(rest, drehung(griff(), ruhe)) end
			end
			hoch[w.m] = spitzen[1]
			if W.w.mag > 1 then
				anders += math.abs(spitzen[1] - spitzen[2]) / spitzen[1]
				zahl += 1
			end
		end
		pruefe("Rückstoß: Deagle schlägt mehr als fünfmal so hoch wie die MP, Sturmgewehr dazwischen; jeder Schuss ein wenig anders; danach steht die Waffe wieder ruhig", hoch.deagle > 5 * hoch.smg and hoch.ak > hoch.smg * 1.3 and hoch.ak < hoch.deagle and hoch.smg > 0.4 and anders / zahl > 0.015 and anders / zahl < 0.16 and rest < 1, string.format("MP %.1f, AK %.1f, Deagle %.1f Grad; von Schuss zu Schuss %.0f %% anders; Rest %.2f Grad", hoch.smg, hoch.ak, hoch.deagle, 100 * anders / zahl, rest))
	end

	-- e) Leeres Magazin: klickt einmal je Druck, auch während schon nachgeladen wird; die Nachladezeit bleibt
	do
		local function klicks(): number
			local z = 0
			for _, g in M.gespielt do if g.name == "leer" then z += 1 end end
			return z
		end
		geben(nr("ak"))
		ablauf(1, 60, STEHT)
		W.ammo = 0
		table.clear(M.gespielt)
		W.feuert = true
		ablauf(0.5, 60, STEHT)
		local eins, laedt = klicks(), W.laedt
		W.feuert = false
		ablauf(0.1, 60, STEHT)
		W.feuert = true
		ablauf(0.3, 60, STEHT)
		W.feuert = false
		local zwei = klicks()
		ablauf(W.w.reload, 60, STEHT)
		pruefe("Leeres Magazin: Der Abzug klickt einmal je Druck (auch beim Nachladen), dann ist die Waffe wieder voll", eins == 1 and laedt and zwei == 2 and not W.laedt and W.ammo == W.w.mag, eins .. " / " .. zwei .. " Klicks, " .. W.ammo .. " Schuss")
	end

	-- f) Nachladen: Es klickt genau dann, wenn sich etwas bewegt; durchgeladen wird nur, wenn die Waffe leer war
	do
		local text, gut = "", true
		for _, art in { "ak", "pistol", "m4", "sniper" } do
			for _, leer in { true, false } do
				geben(nr(art))
				ablauf(1, 120, STEHT)
				W.ammo = if leer then 0 else 1
				local mag, ver = H.gelenk("Magazin"), H.gelenk("Verschluss")
				local m0, v0 = mag.C0.Position, ver.C0.Position
				ablauf(0.1, 120, STEHT)
				local folge, magDa, verWeit = "", 9, 0
				local alt = H.klang
				H.klang = function(name: string, tempo: number, laut: number)
					folge ..= name .. " "
					if name == "magRein" then magDa = (mag.C0.Position - m0).Magnitude end
					if alt then alt(name, tempo, laut) end
				end
				W.nachladen()
				ablauf(W.w.reload + 0.1, 120, STEHT, nil, function(t)
					if t > 0.05 then verWeit = math.max(verWeit, (ver.C0.Position - v0).Magnitude) end
				end)
				H.klang = alt
				local kurz = art == "pistol"
				local soll = if not leer then "laden magRein " elseif kurz then "laden magRein durchladen " else "laden magRein durchladen durchladen "
				local ok1 = folge == soll and magDa < 0.12 and (verWeit > 0.1) == leer
				if not ok1 then
					gut = false
					text ..= string.format("%s %s: %s, Magazin %.2f, Verschluss %.2f; ", art, if leer then "leer" else "halb voll", folge, magDa, verWeit)
				end
			end
		end
		pruefe("Nachladen: Klick beim Lösen, beim Einrasten und beim Durchladen – und der Verschluss bewegt sich nur, wenn die Waffe leer war", gut, text)
	end

	-- g) Ab und zu ein Blick auf die eigene Waffe – sofort vorbei, sobald etwas passiert
	do
		geben(nr("m4"))
		ablauf(1, 60, STEHT)
		local ruhe = griff()
		local nach, weit = 0, 0
		ablauf(60, 60, STEHT, nil, function(t)
			if H.schaut and nach == 0 then nach = t end
			if nach > 0 and t < nach + 3.2 then weit = math.max(weit, drehung(griff(), ruhe)) end
		end)
		local fertig = false
		for _ = 1, 60 * 60 do
			ablauf(1 / 60, 60, STEHT)
			if H.schaut then fertig = true break end
		end
		ablauf(0.8, 60, STEHT)
		local mitten = drehung(griff(), ruhe)
		W.feuert = true
		ablauf(1 / 60, 60, STEHT)
		W.feuert = false
		ablauf(0.25, 60, STEHT)
		local zurueck = drehung(griff(), ruhe)
		local unterwegs = false
		ablauf(60, 60, V3(0, 0, -17), nil, function() if H.schaut then unterwegs = true end end)
		pruefe("Waffe ansehen: erst nach über 10 s Ruhe, gut 30 Grad gedreht; ein Schuss holt sie in 0,25 s zurück; nie beim Laufen", nach > 10 and nach < 50 and weit > 30 and fertig and mitten > 20 and zurueck < 6 and not unterwegs, string.format("nach %.0f s, %.0f Grad, mitten %.0f → %.1f Grad", nach, weit, mitten, zurueck))
		ablauf(1, 60, STEHT)
	end

	-- h) Einzelne Schüsse im Sprint: Die Waffe bleibt oben und flattert nicht
	do
		geben(nr("m4"))
		ablauf(1, 60, STEHT)
		local ruhe = griff()
		W.sprintet = true
		ablauf(1, 60, V3(0, 0, -22))
		local gesenkt = drehung(griff(), ruhe)
		local weit = 0
		ablauf(2, 60, V3(0, 0, -22), function(t) W.feuert = t % 0.28 < 0.05 end, function(t)
			if t > 0.3 then weit = math.max(weit, drehung(griff(), ruhe)) end
		end)
		W.feuert, W.sprintet = false, false
		pruefe("Sprint: Wer alle 0,28 s einzeln schießt, dessen Waffe bleibt oben", gesenkt > 30 and weit < 12, string.format("gesenkt %.0f Grad, beim Schießen höchstens %.1f", gesenkt, weit))
		ablauf(1, 60, STEHT)
	end

	-- i) Kammerstengel: Die rechte Hand greift hin und kommt zurück
	do
		geben(nr("jagd"))
		ablauf(1, 60, STEHT)
		local hand = H.gelenk("HandR")
		local h0 = hand.C0.Position
		local weit = 0
		W.feuert = true
		ablauf(1 / 60, 60, STEHT)
		W.feuert = false
		ablauf(1 / W.w.rate, 60, STEHT, nil, function() weit = math.max(weit, (hand.C0.Position - h0).Magnitude) end)
		pruefe("Jagdgewehr: Die rechte Hand zieht den Verschluss durch und liegt vor dem nächsten Schuss wieder am Griff", weit > 0.4 and (hand.C0.Position - h0).Magnitude < 1e-6, weit)
	end

	-- j) Kamera: Der Ruck beim Schuss ist klein, springt nicht und klingt bei jeder Bildrate gleich ab
	do
		local spitze, sprung, nachher = {}, 0, {}
		for _, rate in { 30, 60, 144 } do
			W.kick, W.ruetteln = 0, 0
			for _ = 1, 60 do W.kameraZusatz(0.05) end
			W.kick = 0.02
			local m, vor, bei = 0, 0, 0
			for i = 1, rate do
				eigen = (eigen :: number) + 1 / rate
				local x = math.asin(W.kameraZusatz(1 / rate).LookVector.Y)
				m = math.max(m, x)
				if rate == 144 then sprung = math.max(sprung, math.abs(x - vor)) end
				vor = x
				if math.abs(i / rate - 0.2) < 0.5 / rate + 1e-6 and bei == 0 then bei = x end
			end
			spitze[rate], nachher[rate] = m, bei
		end
		pruefe("Kamera: Ruck unter 1,2 Grad, steigt über mehrere Bilder an und klingt bei 30 und 144 Bildern gleich ab", spitze[144] < 0.021 and spitze[144] > 0.01 and sprung < 0.008 and math.abs(nachher[30] - nachher[144]) < 0.0012, string.format("Spitze %.4f, größter Sprung %.4f, nach 0,2 s %.4f / %.4f", spitze[144], sprung, nachher[30], nachher[144]))
	end

	-- k) Mündungsfeuer verglüht in wenigen Bildern
	do
		geben(nr("ak"))
		ablauf(1, 60, STEHT)
		W.feuert = true
		ablauf(1 / 60, 60, STEHT)
		W.feuert = false
		local stufen, an = {}, 0
		local kern: any = nil
		for _, t in W.modell:GetChildren() do if t.Name == "Feuerzunge" and t.Shape == M.Enum.PartType.Ball then kern = t end end
		an = kern.Transparency
		ablauf(0.1, 60, STEHT, nil, function() table.insert(stufen, kern.Transparency) end)
		local zwischen = 0
		for _, t in stufen do if t > 0.05 and t < 0.95 then zwischen += 1 end end
		pruefe("Mündungsfeuer: hell beim Schuss, verglüht über mehrere Bilder, nach 0,1 s aus", an < 0.05 and zwischen >= 2 and stufen[#stufen] == 1, an .. ", " .. zwischen .. " Zwischenstufen")
	end
	eigen = nil
end
-- Waffen-Lack (Meisterschaft): färbt nur um, kein Teil mehr; jede Stufe sieht anders aus; ohne Lack ist alles wie vorher
do
	local Lack, F = holen("shared/Lack"), holen("shared/Fortschritt")
	local NEON = M.Enum.Material.Neon
	local function bild(m: any): { any }
		local l = {}
		for _, t in m:GetDescendants() do
			if t:IsA("BasePart") then table.insert(l, { t = t, c = t.Color, m = t.Material, r = t.Reflectance }) end
		end
		return l
	end
	local wenig, streifen, gleich, glut, zurueck, mehr = "", "", "", "", "", ""
	for i, w in D.WAFFEN do
		for _, einfach in { false, true } do
			local m = Bau.waffe(i, M.Color3.fromRGB(1, 2, 3), einfach)
			local vor = bild(m)
			local teile0 = Lack.teile(m)
			local farben = {}
			for stufe = 1, #F.MEISTER do
				Lack.faerben(teile0, stufe)
				local anders, leuchtet, summe = 0, 0, M.Vector3.new(0, 0, 0)
				local groesse, bunt = 0, 0
				for _, x in vor do
					local v = x.t.Size.X * x.t.Size.Y * x.t.Size.Z
					if x.t.Transparency < 0.5 then groesse += v end
					if x.t.Color ~= x.c then
						anders += 1
						bunt += v
						summe += M.Vector3.new(x.t.Color.R, x.t.Color.G, x.t.Color.B) * v
					end
					if x.m == NEON and (x.t.Color ~= x.c or x.t.Material ~= NEON) then streifen ..= w.id .. " " end
					if x.m ~= NEON and x.t.Material == NEON then leuchtet += 1 end
				end
				if bunt / groesse < 0.25 then wenig ..= w.id .. (if einfach then "°" else "") .. stufe .. ":" .. string.format("%.2f ", bunt / groesse) end
				if (stufe >= 5) ~= (leuchtet > 0) then glut ..= w.id .. (if einfach then "°" else "") .. stufe .. " " end
				local mittel = summe / math.max(1e-9, bunt)
				for _, f in farben do
					if (f - mittel).Magnitude < 0.12 then gleich ..= w.id .. stufe .. " " end
				end
				table.insert(farben, mittel)
			end
			Lack.faerben(teile0, 0)
			for _, x in vor do
				if x.t.Color ~= x.c or x.t.Material ~= x.m or x.t.Reflectance ~= x.r then zurueck ..= w.id .. " " end
			end
			if #bild(m) ~= #vor then mehr ..= w.id .. " " end
		end
	end
	pruefe("Lack: Auf jeder Waffe ist jede Stufe deutlich zu sehen (mindestens ein Viertel der Waffe) und anders als die übrigen", wenig == "" and gleich == "", wenig .. " | " .. gleich)
	pruefe("Lack: Leuchtstreifen behalten die Roboterfarbe, Rillen glühen nur bei Obsidian und Plasma, kein Teil kommt dazu", streifen == "" and glut == "" and mehr == "", streifen .. " | " .. glut)
	pruefe("Lack: Stufe 0 stellt das Aussehen genau wieder her", zurueck == "", zurueck)
	-- In der eigenen Hand
	local function daten(wi: number, lack: any): any return { wi = wi, w = R.waffe(wi), ammo = 5, stufe = 1, stufen = 1, modus = "dm", lack = lack } end
	W.setzen(daten(4, nil))
	local m0 = W.modell
	local function farbe(name: string): any
		local t = W.modell:FindFirstChild(name, true)
		return t and string.format("%.4f %.4f %.4f", t.Color.R, t.Color.G, t.Color.B)
	end
	local roh, arm = farbe("Lauf"), nil :: any
	for _, t in W.modell:GetChildren() do
		if t:IsA("BasePart") and t:GetAttribute("Haut") then arm = t end
	end
	local armRoh = arm and arm.Color
	W.setzen(daten(4, 3))
	local gold, selbes = farbe("Lauf"), W.modell == m0
	local armGold = arm and arm.Color
	W.setzen(daten(4, nil))
	pruefe("Lack in der eigenen Hand: gleiche Waffe wird nur umgefärbt (nicht neu gebaut), gedämpft wie der Rest, die Arme bleiben",
		selbes and gold ~= roh and tonumber(string.sub(gold, 1, 6)) <= 0.78 and farbe("Lauf") == roh and arm ~= nil and armGold == armRoh and W.lack == 0, tostring(roh) .. " → " .. tostring(gold) .. " → " .. tostring(farbe("Lauf")))
	W.setzen(daten(5, 6))
	pruefe("Lack in der eigenen Hand: neue Waffe kommt gleich mit ihrem Lack", W.lack == 6 and W.modell ~= m0)
	W.setzen(daten(1, nil))
end

local _ = mauer
fehlerZeigen("Waffen-Werkbank")
if not ok then error("Waffen-Werkbank: Fehler") end
print("Alle " .. n .. " Waffen-Prüfungen bestanden")
