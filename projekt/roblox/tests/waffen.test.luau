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
	pruefe("Leuchtspur: ragt nie hinter die Mündung oder durch das Ziel, ist danach weg", raus < 0.05 and laenge > 15 and laenge < 20.1 and E.spurZahl() == 0, string.format("%.2f über, %.1f lang, %d fliegen", raus, laenge, E.spurZahl()))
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
	pruefe("Leuchtspur: in 60 Studs Abstand mindestens dreimal so dick wie in 2 Studs", nahD < 0.08 and fernD > nahD * 3 and fernD < 0.26, string.format("%.3f / %.3f", nahD, fernD))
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
end

-- 11) „Niedrig“: wenig Teile, aber Zielen geht; keine Hülsen und Löcher
do
	L.stufe = 1
	W.aus()
	geben(nr("ak"))
	bilder(0.6)
	local n = teile(W.modell)
	pruefe("Grafik „Niedrig“: Waffe samt Armen höchstens 45 Teile, Rotpunkt trotzdem da", n <= 45 and W.modell:FindFirstChild("Rotpunkt") ~= nil, n)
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
