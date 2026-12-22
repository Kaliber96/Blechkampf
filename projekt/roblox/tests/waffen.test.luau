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
	L.stufe = 3
end
local _ = mauer
fehlerZeigen("Waffen-Werkbank")
if not ok then error("Waffen-Werkbank: Fehler") end
print("Alle " .. n .. " Waffen-Prüfungen bestanden")
