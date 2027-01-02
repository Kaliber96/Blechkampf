-- ===== Granaten werfen (siehe tests/wurf.sh) =====
-- Geprüft wird das ganze Spiel: echte Tasten, echter Server-Teil, echte Karte „Sperrwerk“. Nicht geprüft werden kann hier, wie es aussieht und klingt.
M.lauf(0.5)
local UIS = game:GetService("UserInputService")
UIS._p.TouchEnabled, UIS._p.MouseEnabled = true, false -- damit Main die Knöpfe fürs Handy baut; die Tasten gelten trotzdem
do -- echte Normalen: Die Nachbildung meldet sonst nur die Gegenrichtung des Strahls, dann prallte nichts schräg ab. Gilt für Server und Bildschirm zugleich
	local alt = M.meta.METH.Raycast
	M.meta.METH.Raycast = function(s: any, von: any, weg: any, p: any)
		local t = alt(s, von, weg, p)
		local c = t and t.Instance.CFrame
		if not c or math.abs(c.UpVector.Y) < 0.999 or math.min(math.abs(c.LookVector.X), math.abs(c.LookVector.Z)) > 0.001 then return t end
		local g, d = t.Instance.Size, t.Position - c.Position
		local quer = math.abs(c.LookVector.X) > 0.5
		local fx, fy, fz = math.abs(math.abs(d.X) - (if quer then g.Z else g.X) / 2), math.abs(math.abs(d.Y) - g.Y / 2), math.abs(math.abs(d.Z) - (if quer then g.X else g.Z) / 2)
		t.Normal = if fy <= fx and fy <= fz then V3.new(0, math.sign(d.Y), 0) elseif fx <= fz then V3.new(math.sign(d.X), 0, 0) else V3.new(0, 0, math.sign(d.Z))
		return t
	end
end
skript("client/Main", cl)
UIS._p.TouchEnabled, UIS._p.MouseEnabled = false, true
local Gui, Zo, Wu, HudC, Waffe = geladen["client/Gui"], geladen["client/ZmOrte"], geladen["client/Wurf"], geladen["client/Hud"], geladen["client/Waffe"]
local Hand, Ziel, Regung = geladen["client/Wurfhand"], geladen["client/Wurfziel"], geladen["client/Regung"]
ZZ.runde = 3
Zm.zustand.werte = Wel.werte(3, 3)
ruhe()
M.lauf(1.5)
Gui.menu(false)
local K, T = M.Enum.KeyCode, M.Enum.UserInputType
local function taste(k: any, art: any?) UIS.InputBegan:Fire({ UserInputType = art or T.Keyboard, KeyCode = k, Position = { X = 0, Y = 0 } }, false) end
local function los(k: any, art: any?) UIS.InputEnded:Fire({ UserInputType = art or T.Keyboard, KeyCode = k, Position = { X = 0, Y = 0 } }, false) end
local gesendet: { any } = {}
do
	local alt = M.meta.METH.FireServer
	M.meta.METH.FireServer = function(self: any, ...)
		if self.Name == "Aktion" then table.insert(gesendet, { ... }) end
		return alt(self, ...)
	end
end
local function zahl(was: string): number
	local n = 0
	for _, g in gesendet do if g[1] == was then n += 1 end end
	return n
end
local k = kampf(A)
local cam = workspace.CurrentCamera
local fx = workspace:FindFirstChild("Effekte") or workspace
-- Ein freier Platz auf der Karte: in alle Richtungen etwas Luft
local strahlen = Zo.kartenStrahl()
local frei, weit = V3.new(0, 0, 0), -1
do
	local start = k.wurzel.Position
	for i = 1, 400 do
		local p = start + V3.new(math.random(-60, 60), 0, math.random(-60, 60))
		local b = workspace:Raycast(p + V3.new(0, 2, 0), V3.new(0, -12, 0), strahlen)
		if not b then continue end
		local q, eng = b.Position, 99
		for w = 0, 11 do
			local d = V3.new(math.cos(w / 6 * math.pi), 0, math.sin(w / 6 * math.pi)) * 30
			local t = workspace:Raycast(q + V3.new(0, 1.2, 0), d, strahlen)
			eng = math.min(eng, if t then (t.Position - q).Magnitude else 30)
		end
		if eng > weit then frei, weit = q, eng end
	end
end
print(string.format("  Platz mit %.0f Studs Luft", weit))
local function vorrat(art: string, n: number)
	k.zm.art, k.zm.n = art, n
	Zo.vorratSetzen(art, n)
end
local function blick(d: any) cam.CFrame = M.CFrame.lookAt(k.wurzel.Position + V3.new(0, 1.45, 0), k.wurzel.Position + V3.new(0, 1.45, 0) + d) end
local function bereit()
	k = kampf(A) or error("Ada ist nicht mehr im Match: " .. tostring(ZZ.phase))
	if not k.lebt or not k.wurzel then -- nach einem Tod: neues Leben
		Kampf.aufstellen(k, frei + V3.new(0, 3, 0))
		M.lauf(0.5)
	end
	if Gui.menuOffen then Gui.menu(false) end
	weg()
	steh(A, frei)
	vorrat("splitter", 9)
	blick(V3.new(0.2, 0.1, 1))
	M.lauf(1.3)
	ruhe()
end
bereit()

if not Hand or not Ziel then
	-- Am alten Stand: Es gibt weder Hand noch Bogen aus Beams
	for _, was in { "Phasen", "Kein Sprung", "Abbruch", "Kreis", "Arm der anderen" } do pruefe(was .. ": Wurfhand und Wurfziel sind da", false) end
	taste(K.G) M.lauf(0.3)
	pruefe("Rechte Maustaste bricht das Zielen ab", (function() taste(K.Unknown, T.MouseButton2) M.lauf(0.05) return not Wu.zielt end)())
	print(string.format("wurf: %d gut, %d schlecht", gut, schlecht))
	error("wurf: Hand und Bogen fehlen", 0)
end

-- ---------- 1) Phasen ----------
local folge: { string } = {}
local function merken() if folge[#folge] ~= Hand.phase then table.insert(folge, Hand.phase) end end
do
	local v0 = zahl("zmWurf")
	table.clear(folge) merken()
	taste(K.G)
	M.lauf(0.8, merken)
	local mitte = table.concat(folge, " ")
	pruefe("Halten: Hand holt die Granate, zieht den Splint, holt aus und wartet", mitte == "ruhe holen ziehen halten" and Wu.zielt and zahl("zmWurf") == v0, mitte)
	pruefe("Solange die Granate in der Hand ist, schießt die Waffe nicht", Hand.sperrt() and not Waffe.zielt)
	local arm = Hand.modell
	pruefe("Der Arm ist im Bild", arm and arm.Parent ~= nil and (arm.PrimaryPart.Position - cam.CFrame.Position).Magnitude < 3)
	local t0, bereitNach, raus = M.jetzt(), nil, nil
	los(K.G)
	M.lauf(1.2, function()
		merken()
		if not raus and zahl("zmWurf") > v0 then raus = M.jetzt() - t0 end
		if not bereitNach and not Hand.sperrt() then bereitNach = M.jetzt() - t0 end
	end)
	pruefe("Loslassen: Wurf, Nachschwingen, Waffe zurück, fertig", table.concat(folge, " ") == "ruhe holen ziehen halten wurf nach zurueck ruhe", table.concat(folge, " "))
	pruefe("Losgelassen heißt gleich geworfen (höchstens zwei Bilder)", raus and raus <= 0.0601, raus)
	pruefe("Nach dem Loslassen schießt die Waffe binnen 0,45 s wieder", bereitNach and bereitNach <= 0.45, bereitNach)
	-- Tippen
	bereit()
	table.clear(folge) merken()
	local v1 = zahl("zmWurf")
	t0, raus, bereitNach = M.jetzt(), nil, nil
	local bogen = false
	taste(K.G)
	M.lauf(0.03, merken)
	los(K.G)
	M.lauf(1.6, function()
		merken()
		if Ziel.sichtbar() then bogen = true end
		if not raus and zahl("zmWurf") > v1 then raus = M.jetzt() - t0 end
		if not bereitNach and Hand.phase == "zurueck" and not Hand.sperrt() then bereitNach = M.jetzt() - t0 end
	end)
	pruefe("Tippen: dieselbe Folge in schnell, genau ein Wurf, kein aufblitzender Bogen", table.concat(folge, " ") == "ruhe holen ziehen halten wurf nach zurueck ruhe" and zahl("zmWurf") == v1 + 1 and not bogen, table.concat(folge, " "))
	pruefe("Tippen: Der Wurf ist binnen 0,35 s unterwegs, die Waffe binnen 0,75 s zurück", raus and raus <= 0.35 and bereitNach and bereitNach <= 0.75, string.format("%.2f / %.2f s", raus or -1, bereitNach or -1))
end

-- ---------- 1b) Andere sehen es ----------
do
	bereit()
	local kb = kampf(B)
	kb.zm.art, kb.zm.n = "kaelte", 3
	steh(B, frei + V3.new(4, 0, 6))
	cam.CFrame = M.CFrame.lookAt(k.wurzel.Position, kb.wurzel.Position)
	M.lauf(1)
	local li = kb.figur:FindFirstChild("G_SchulterL", true)
	local rec = Regung.von(kb.figur)
	tun(B, "zmHalten", true)
	M.lauf(0.6)
	local oben = rec and rec.wA or 0
	local faust = fx:FindFirstChild("Faustgranate") ~= nil
	tun(B, "zmWurf", V3.new(0, 0.2, 1))
	local schwung = 0
	M.lauf(0.4, function() if rec then schwung = math.max(schwung, rec.wS) end end)
	local fort = fx:FindFirstChild("Faustgranate") == nil
	M.lauf(2)
	pruefe("Andere sehen: Arm hoch mit Granate in der Faust, Schwung, Arm wieder unten", oben > 0.95 and faust and schwung > 0.5 and fort and rec.wA < 0.02 and rec.wS < 0.02, string.format("Ausholen %.2f, Schwung %.2f, danach %.3f", oben, schwung, rec and rec.wA + rec.wS or -1))
end

-- ---------- 2) Kein Sprung ----------
-- Gerechnet in 1/240 s. Die schnellste Feder (31 je Sekunde, Weg 2,6 Studs) kommt höchstens auf 2,6 × 31 / e = 30 Studs/s, das sind 0,125 je Schritt; dazu der Ruck am Splint.
-- Grenze 0,16 Studs. Drehung: 1,1 Bogenmaß × 31 / e = 12,5/s → 3 Grad je Schritt, Grenze 4. Ein gesetzter statt gefederter Ort läge weit darüber (Phasen sind 0,2 bis 2,5 Studs auseinander).
local DT = 1 / 240
local alteLage: any = nil
local maxW, maxG, maxKamera = 0, 0, 0
local function winkel(a: any, b: any): number
	local d = (a.RightVector:Dot(b.RightVector) + a.UpVector:Dot(b.UpVector) + a.LookVector:Dot(b.LookVector) - 1) / 2
	return math.deg(math.acos(math.clamp(d, -1, 1)))
end
local waffeAlt: any = nil
local alteKamera = M.CFrame.new()
local maxWaffe = 0
local EINS = M.CFrame.new(0.4, -0.5, -1.2)
local function schritte(n: number)
	for _ = 1, n do
		Hand.takt(DT, cam.CFrame, workspace)
		local h, w, c = Hand.handLage(), Hand.waffe(EINS), Hand.kamera(DT) or M.CFrame.new()
		-- Unter -1,5 Studs ist die Hand unter dem Bildrand: Dort wird sie am Ende zurückgesetzt
		if alteLage and (h.Position.Y > -1.5 and alteLage.Position.Y > -1.55) then
			maxW = math.max(maxW, (h.Position - alteLage.Position).Magnitude)
			maxG = math.max(maxG, winkel(h, alteLage))
		end
		if waffeAlt then
			maxWaffe = math.max(maxWaffe, (w.Position - waffeAlt.Position).Magnitude)
			maxKamera = math.max(maxKamera, winkel(c, alteKamera))
		end
		alteLage, waffeAlt, alteKamera = h, w, c
	end
end
local altSenden, altFliegt, altDarf = Hand.senden, Hand.fliegt, Hand.darf
Hand.senden = function() return true end
Hand.fliegt = function() end
Hand.darf = nil
do
	Hand.aus()
	schritte(60)
	Hand.start("splitter") schritte(200) Hand.los() schritte(300)
	local a, b, c, d = maxW, maxG, maxWaffe, maxKamera
	pruefe("Ganzer Wurf ohne Sprung (Hand, Drehung, Waffe, Kamera je 1/240 s)", a < 0.16 and b < 4 and c < 0.16 and d < 0.25 and a > 0.02, string.format("%.3f Studs, %.2f Grad, Waffe %.3f Studs, Kamera %.3f Grad", a, b, c, d))
	-- Abbruch und Neuanfang in jedem Augenblick
	maxW, maxG, maxWaffe, maxKamera = 0, 0, 0, 0
	for i = 0, 40 do
		Hand.start("brand") schritte(i * 6)
		if i % 3 == 0 then Hand.los() schritte(i * 2) end
		Hand.ab() schritte(i % 7 * 12)
		Hand.start("splitter") schritte(20 + i)
		Hand.senken(true) schritte(15) Hand.senken(false) schritte(9)
		Hand.los() schritte(i * 5)
	end
	schritte(500)
	pruefe("Abbrechen, neu anfangen, wegziehen, loslassen in 41 verschiedenen Augenblicken: nie ein Sprung", maxW < 0.16 and maxG < 4 and maxWaffe < 0.16 and maxKamera < 0.25, string.format("%.3f Studs, %.2f Grad, Waffe %.3f Studs, Kamera %.3f Grad", maxW, maxG, maxWaffe, maxKamera))
	pruefe("Danach ist die Hand weg und in Ruhe", Hand.phase == "ruhe" and not Hand.sperrt() and Hand.modell.PrimaryPart.Position.Y > 1000)
	-- Fällt ein Bild lange aus (0,1 s), bleibt sie trotzdem beherrscht
	local fern = 0
	Hand.start("splitter")
	for i = 1, 40 do
		if i == 15 then Hand.los() end
		Hand.takt(0.1, cam.CFrame, workspace)
		fern = math.max(fern, Hand.handLage().Position.Magnitude)
	end
	pruefe("Auch bei zehn Bildern je Sekunde läuft nichts davon", fern < 4 and Hand.phase == "ruhe", fern)
end
Hand.senden, Hand.fliegt, Hand.darf = altSenden, altFliegt, altDarf

-- ---------- 3) Abbruch in jeder Phase ----------
local function sauber(): (boolean, string)
	local bogen, ring = Ziel.zahlen()
	local kreis = fx:FindFirstChild("Wurfkreis")
	local s = string.format("Phase %s, Bogen %d, Ring %d, zielt %s, Arm %s", Hand.phase, bogen, ring, tostring(Wu.zielt), tostring(k.figur and k.figur:GetAttribute("Ausholen")))
	return Hand.phase == "ruhe" and bogen == 0 and ring == 0 and not Wu.zielt and not Hand.sperrt() and (not k.figur or k.figur:GetAttribute("Ausholen") == nil) and (not kreis or kreis.Position.Y < -100) and Hand.weg() == 0, s
end
do
	local W_: { [string]: () -> () } = {
		["Nachladen (R)"] = function() taste(K.R) los(K.R) end,
		["rechte Maustaste"] = function() taste(K.Unknown, T.MouseButton2) los(K.Unknown, T.MouseButton2) end,
		["Nachladen (Controller X)"] = function() taste(K.ButtonX, T.Gamepad1) los(K.ButtonX, T.Gamepad1) end,
		["L2"] = function() taste(K.ButtonL2, T.Gamepad1) los(K.ButtonL2, T.Gamepad1) end,
		["Menü"] = function() Gui.menu(true) end,
		["Fenster gewechselt"] = function()
			local t = Gui.touch
			Gui.touch = false -- am Handy gibt es kein Fenster
			UIS.WindowFocusReleased:Fire()
			UIS.WindowFocused:Fire()
			Gui.touch = t
		end,
	}
	for name, tun_ in W_ do
		local alle, info = true, ""
		for _, dauer in { 0.03, 0.12, 0.21, 0.6 } do -- holen, holen, ziehen, halten
			bereit()
			local v = zahl("zmWurf")
			taste(K.G)
			M.lauf(dauer)
			local ph = Hand.phase
			tun_()
			M.lauf(0.9)
			los(K.G)
			M.lauf(0.2)
			local s, wie = sauber()
			if not s or zahl("zmWurf") ~= v or k.zm.n ~= 9 then alle, info = false, ph .. " → " .. wie .. " Würfe " .. zahl("zmWurf") - v end
		end
		pruefe("Abbruch mit " .. name .. " in jeder Phase: nichts geworfen, alles aufgeräumt", alle, info)
	end
	bereit()
	taste(K.G) M.lauf(0.4)
	Gr.beginn() Zo.vorratSetzen("splitter", 0)
	k.zm.n = 0
	M.lauf(0.1) los(K.G)
	M.lauf(1)
	local s, wie = sauber()
	pruefe("Rundenende beim Zielen (Vorrat und Merkmale weg): aufgeräumt", s, wie)
	bereit()
	-- Waffenwechsel mitten im Wurf
	local ok = true
	for _, dauer in { 0.1, 0.4 } do
		taste(K.G) M.lauf(dauer)
		local w = table.clone(Waffe.zustand or { wi = 1 })
		if Waffe.zustand then w.wi = if w.wi == 1 then 2 else 1 Waffe.setzen(w) end
		M.lauf(0.2) los(K.G) M.lauf(1.6)
		if not sauber() then ok = false end
	end
	pruefe("Waffenwechsel beim Ausholen: Der Wurf läuft weiter, danach ist alles aufgeräumt", ok)
	bereit()
	taste(K.G) M.lauf(0.4) vorrat("brand", 2) M.lauf(0.8) los(K.G) M.lauf(0.4)
	local s2, w2 = sauber()
	pruefe("Bekommt man beim Zielen eine andere Sorte, geht die alte zurück", s2, w2)
end

-- ---------- 4) Die Anzeige stimmt ----------
do
	local wo = ""
	local am, sum, n, amBogen, stoesse, spaetestens = 0, 0, 0, 0, 0, 0
	local auf = Zk.zustand.plaetze
	for i = 1, 60 do
		local art = ({ "splitter", "kaelte", "brand", "magnet" })[i % 4 + 1]
		bereit()
		if i % 3 == 0 and #auf > 0 then -- auch in engen Ecken der Karte
			local p = auf[i % #auf + 1].pos
			local b = p and workspace:Raycast(p + V3.new(0, 2, 0), V3.new(0, -8, 0), strahlen)
			if b then steh(A, b.Position) end
		end
		vorrat(art, 5)
		local d = V3.new(math.random() * 2 - 1, math.random() * 1.6 - 0.6, math.random() * 2 - 1)
		if d.Magnitude < 0.2 then d = V3.new(1, 0, 0) end
		blick(d.Unit)
		M.lauf(0.05)
		table.clear(effekte)
		taste(K.G)
		M.lauf(0.5)
		if not Wu.zielt then continue end
		local g = W.GRANATE[art]
		local bahn = Ziel.rechnen(k.wurzel.Position + V3.new(0, 1.45, 0), Ziel.richtung, g)
		local boden = Ziel.boden
		-- Die gemalten Kurven gegen die geflogenen Punkte
		local st = Ziel.stuecke(bahn)
		if #bahn.stoss < Ziel.STUECKE and #st > 0 then -- (landet sie vor den Füßen, gibt es keinen Bogen)
			for j, p in bahn.l do
				local nah = 99
				for _, s in st do
					local a = s.von
					for f = 1, 40 do -- Abstand zur gemalten Linie
						local b = Ziel.punkt(s, f / 40)
						local ab = b - a
						local w = math.clamp((p - a):Dot(ab) / math.max(ab:Dot(ab), 1e-6), 0, 1)
						nah = math.min(nah, (a + ab * w - p).Magnitude)
						a = b
					end
				end
				if nah > amBogen then amBogen, wo = nah, string.format("%s, Punkt %d von %d, %d Abpraller, %d Stücke", art, j, #bahn.l, #bahn.stoss, #st) end
			end
		end
		los(K.G)
		M.lauf(0.12)
		local e = effekt("zmGranate")
		if not e then continue end
		local ab = (e.punkte[#e.punkte] - bahn.ende).Magnitude
		am, sum, n, stoesse = math.max(am, ab), sum + ab, n + 1, stoesse + #e.stoss
		spaetestens = math.max(spaetestens, bahn.dauer)
		M.lauf(bahn.dauer + 0.1)
		local w = effekt("zmWirkung")
		if w then am = math.max(am, (w.pos - bahn.ende).Magnitude) end
	end
	pruefe("Vorschau = Einschlag auf dem Server: 60 Würfe, alle Sorten, mit Abprallern, unter 1 Stud", n >= 55 and am < 1 and stoesse > 20, string.format("%d Würfe, größte Abweichung %.4f, im Mittel %.4f, %d Abpraller", n, am, sum / math.max(n, 1), stoesse))
	pruefe("Die gemalte Kurve liegt auf der geflogenen Bahn (unter 0,5 Studs)", amBogen < 0.5, string.format("%.3f bei %s", amBogen, wo))
end
do -- im Laufen: Der Server steht dort, wo der Spieler vor der Leitung war
	local g = W.GRANATE.splitter
	local von = frei + V3.new(0, 3.8, 0)
	local d = V3.new(0.2, 0.1, 1).Unit
	local a, b = Ziel.rechnen(von, d, g).ende, Ziel.rechnen(von - V3.new(1.6, 0, 0), d, g).ende
	print(string.format("  (nur gemessen) Im Laufen mit 16 Studs/s und 0,1 s Leitung verschiebt sich der Einschlag um %.2f Studs", (a - b).Magnitude))
end

-- ---------- 5) Kreis ----------
do
	bereit()
	taste(K.G) M.lauf(0.6)
	local r = Ziel.radius
	local schlimm, gemessen = 0, 0
	for _, p in Ziel.ringOrte do
		local d = p - Ziel.boden
		if math.abs(d.Y) < 0.3 then
			local l = V3.new(d.X, 0, d.Z).Magnitude
			if l > r + 0.05 then schlimm += 1 end
			if math.abs(l - r) < 0.05 then gemessen += 1 end
		end
	end
	pruefe("Der Ring zeigt den echten Wirkungskreis (Radius der Sorte)", schlimm == 0 and gemessen >= 6 and r <= W.GRANATE.splitter.r + 0.001 and r > W.GRANATE.splitter.r - 0.8, string.format("%.2f von %.0f", r, W.GRANATE.splitter.r))
	pruefe("Niemand im Kreis: Farbe der Sorte", not Ziel.trefferDa)
	local ende = Ziel.boden
	local z = zombie(ende + V3.new(2, 0, 0))
	M.lauf(0.5)
	local an = Ziel.trefferDa
	z.wurzel.CFrame = M.CFrame.new(ende + V3.new(W.GRANATE.splitter.r + 4, 2.4, 0))
	M.lauf(0.5)
	pruefe("Steht ein Gegner im Kreis, färbt er sich um, und danach wieder zurück", an and not Ziel.trefferDa, tostring(an) .. " / " .. tostring(Ziel.trefferDa))
	Wu.abbrechen()
	M.lauf(1)
	-- Nie anders als der Server: Wer grün sieht, trifft auch
	local gleich, falsch, gruen = 0, 0, 0
	for i = 1, 24 do
		bereit()
		local w, l = math.random() * 6.28, if i % 3 == 0 then 1 + math.random() * 4 else 3 + (i * 7 % 24 + math.random()) / 24 * 20 -- gleichmäßig von nah bis fern, dazu jeder dritte ganz nah: Sonst lagen bei mancher Saat zu wenige im Kreis
		local p = ende + V3.new(math.cos(w) * l, 0, math.sin(w) * l)
		local zz = zombie(p)
		M.lauf(0.1)
		zz.hp, zz.maxHp = 1e9, 1e6 -- überlebt jeden Treffer
		taste(K.G) M.lauf(0.5)
		zz.wurzel.CFrame = M.CFrame.new(p + V3.new(0, 2.4, 0))
		M.lauf(0.4)
		zz.wurzel.CFrame = M.CFrame.new(p + V3.new(0, 2.4, 0))
		local vorher, sagt = zz.hp, Ziel.trefferDa
		los(K.G)
		for _ = 1, 100 do M.lauf(0.03) zz.wurzel.CFrame = M.CFrame.new(p + V3.new(0, 2.4, 0)) end
		if sagt then gruen += 1 end
		if (zz.hp < vorher) == sagt then gleich += 1 else falsch += 1 end
	end
	pruefe("Farbe und Treffer auf dem Server sind sich einig (24 Gegner an Zufallsorten)", falsch <= 1 and gruen >= 5 and gruen <= 20, gruen .. " im Kreis; " .. gleich .. " gleich, " .. falsch .. " anders")
end

-- ---------- 6) Tasten: PC, Controller, Handy ----------
do
	bereit()
	local v = zahl("zmWurf")
	taste(K.ButtonR1, T.Gamepad1) M.lauf(0.5)
	local z1 = Wu.zielt
	los(K.ButtonR1, T.Gamepad1) M.lauf(0.3)
	pruefe("Controller: R1 halten zielt, loslassen wirft", z1 and zahl("zmWurf") == v + 1)
	bereit()
	taste(K.ButtonR1, T.Gamepad1) M.lauf(0.03) los(K.ButtonR1, T.Gamepad1) M.lauf(0.6)
	pruefe("Controller: R1 tippen wirft", zahl("zmWurf") == v + 2)
	-- Handy
	local alt = Zo.eingabe
	Zo.eingabe = function() return "touch" end
	bereit()
	local kn = HudC.teile.granate
	kn.AbsoluteSize = M.Vector2.new(60, 60)
	local function finger(x: number, y: number) return { UserInputType = T.Touch, KeyCode = K.Unknown, Position = { X = x, Y = y } } end
	local f = finger(500, 200)
	local function hin(x: number, y: number)
		f.Position = { X = x, Y = y }
		UIS.InputChanged:Fire(f, false)
	end
	kn.InputBegan:Fire(f) M.lauf(0.4)
	local z2, vorher = Wu.zielt, cam.CFrame.LookVector
	hin(460, 180) M.lauf(0.1)
	local gedreht = (cam.CFrame.LookVector - vorher).Magnitude
	UIS.InputEnded:Fire(f, false) M.lauf(0.3)
	pruefe("Handy: Knopf halten zielt, ziehen dreht den Blick, loslassen wirft", z2 and gedreht > 0.05 and zahl("zmWurf") == v + 3, gedreht)
	bereit()
	f = finger(500, 200)
	kn.InputBegan:Fire(f) M.lauf(0.03) UIS.InputEnded:Fire(f, false) M.lauf(0.6)
	pruefe("Handy: Tippen wirft", zahl("zmWurf") == v + 4)
	bereit()
	f = finger(500, 200)
	kn.InputBegan:Fire(f) M.lauf(0.4)
	hin(320, 200) M.lauf(0.3)
	local fort = not Ziel.sichtbar() and k.figur:GetAttribute("Ausholen") == nil
	hin(480, 200) M.lauf(0.3)
	local wieder = Ziel.sichtbar()
	hin(300, 200) M.lauf(0.2)
	UIS.InputEnded:Fire(f, false) M.lauf(1)
	local s, wie = sauber()
	pruefe("Handy: Weit wegziehen und loslassen bricht ab; kommt der Finger zurück, wird weiter gezielt", fort and wieder and s and zahl("zmWurf") == v + 4 and k.zm.n == 9, wie)
	-- Hilfe beim Zielen: nur Handy und Controller, höchstens Z.HILFE Grad je Achse, und sie bringt den Wurf näher
	bereit()
	kn.InputBegan:Fire(finger(0, 0)) M.lauf(0.5)
	local ende = Ziel.boden
	local p = ende + V3.new(4, 0, -1)
	zombie(p)
	M.lauf(1.2)
	local hier, grad = (V3.new(Ziel.boden.X, 0, Ziel.boden.Z) - V3.new(p.X, 0, p.Z)).Magnitude, math.deg(math.acos(math.clamp(Ziel.richtung:Dot(cam.CFrame.LookVector), -1, 1)))
	Zo.eingabe = function() return "tastatur" end
	M.lauf(1.5)
	local ohne = math.deg(math.acos(math.clamp(Ziel.richtung:Dot(cam.CFrame.LookVector), -1, 1)))
	pruefe("Zielhilfe rückt den Einschlag sanft zum Gegner, mit der Maus tut sie nichts", hier < 3.6 and grad > 0.3 and grad < math.deg(Ziel.HILFE) * 1.5 and ohne < 0.1, string.format("4,1 → %.1f Studs, %.1f Grad; Maus %.2f Grad", hier, grad, ohne))
	Wu.abbrechen()
	Zo.eingabe = alt
end

-- ---------- 7) Der Server glaubt nichts ----------
do
	bereit()
	M.lauf(1)
	local n0 = k.zm.n
	for _, x in { 0 / 0, "vor", {}, V3.new(0 / 0, 0, 1), V3.new(1e9, 0, 0), V3.new(0, 0, 0), V3.new(math.huge, 0, 0), true } do
		tun(A, "zmWurf", x) M.lauf(0.1)
	end
	pruefe("Unsinnige Richtungen: kein Wurf, kein Vorrat weg", k.zm.n == n0)
	for _, x in { "ja", {}, 5, V3.new(0, 0, 1), 0 / 0 } do tun(A, "zmHalten", x) M.lauf(0.06) end
	pruefe("Unsinn beim Ausholen: nichts passiert", k.figur:GetAttribute("Ausholen") == nil)
	tun(A, "zmHalten", true) M.lauf(0.06)
	local art = k.figur:GetAttribute("Ausholen")
	k.zm.n = 0 tun(A, "zmHalten", false) M.lauf(0.06) tun(A, "zmHalten", true) M.lauf(0.06)
	pruefe("Ausholen zeigt die eigene Sorte, ohne Vorrat gar nichts", art == "splitter" and k.figur:GetAttribute("Ausholen") == nil, art)
	k.zm.n = 9
	tun(A, "zmWurf", V3.new(0, 0, 1)) tun(A, "zmWurf", V3.new(0, 0, 1)) tun(A, "zmWurf", V3.new(0, 0, 1))
	M.lauf(0.1)
	pruefe("Dreimal zugleich: ein Wurf", k.zm.n == 8, k.zm.n)
	-- Lange halten macht nicht stärker
	local function schaden_(halten: number): number
		bereit()
		table.clear(effekte)
		local d = V3.new(0.2, 0.1, 1).Unit
		local ende = Ziel.rechnen(k.wurzel.Position + V3.new(0, 1.45, 0), d, W.GRANATE.splitter).ende
		local z = zombie(V3.new(ende.X + 4, frei.Y, ende.Z))
		M.lauf(0.1)
		z.hp, z.maxHp = 1e9, 1e6
		local p = M.CFrame.new(ende.X + 4, frei.Y + 2.4, ende.Z)
		if halten > 0 then tun(A, "zmHalten", true) M.lauf(halten) end
		z.wurzel.CFrame = p
		tun(A, "zmWurf", d)
		for _ = 1, 100 do z.wurzel.CFrame = p M.lauf(0.03) end
		return 1e9 - z.hp
	end
	M.lauf(4) -- die vorige muss erst weg sein
	local a, b = schaden_(0), schaden_(8)
	pruefe("Acht Sekunden halten macht keinen Punkt mehr Schaden", a > 0 and math.abs(a - b) < 1e-3 * a, a .. " / " .. b)
end

-- ---------- 9) Aufwand ----------
do
	bereit()
	taste(K.G) M.lauf(0.6)
	local neu, gebaut = M.Instance.new, 0
	M.Instance.new = function(...) gebaut += 1 return neu(...) end
	local s0 = Ziel.strahlen
	local bilder = 0
	for i = 1, 60 do
		blick(V3.new(0.2 + i * 0.004, 0.1, 1))
		M.lauf(0.03)
		bilder += 1
	end
	local proBild = (Ziel.strahlen - s0) / bilder
	M.Instance.new = neu
	local _, _, teile = Ziel.zahlen()
	pruefe("Beim Zielen entsteht je Bild kein neues Teil", gebaut == 0, gebaut)
	print(string.format("  (nur gemessen) %d Beams und Anhänge, %.0f Kartenstrahlen je Bild bei bewegtem Blick (Hoch)", teile, proBild))
	Wu.abbrechen() M.lauf(1)
	-- echte Zeit je Bild in der Nachbildung
	local Leistung = geladen["client/Leistung"]
	local altStufe = Leistung.stufe
	for _, st in { 1, 2, 3 } do
		Leistung.stufe = st
		bereit()
		taste(K.G) M.lauf(0.6)
		local von = k.wurzel.Position + V3.new(0, 1.45, 0)
		local g = W.GRANATE.splitter
		local s1 = Ziel.strahlen
		local t0 = ECHTEUHR()
		for i = 1, 300 do
			local _, b = Ziel.zielen(1 / 60, von, V3.new(0.2 + i * 0.002, 0.1, 1).Unit, g, false)
			Ziel.neu = true
			Ziel.zeigen(1 / 60, b, g, von)
		end
		local t1 = ECHTEUHR()
		local ss = (Ziel.strahlen - s1) / 300
		local t2 = ECHTEUHR()
		for _ = 1, 300 do Hand.takt(1 / 60, cam.CFrame, cam) end
		print(string.format("  (nur gemessen) Stufe %d: Bogen und Ring %.3f ms, Hand %.3f ms, %.0f Strahlen je Rechnung", st, (t1 - t0) / 300 * 1000, (ECHTEUHR() - t2) / 300 * 1000, ss))
		Wu.abbrechen() M.lauf(1)
	end
	Leistung.stufe = altStufe
	-- Viele Würfe: Flugmodelle werden wiederverwendet
	bereit()
	local function anzahl(): number return #fx:GetChildren() end
	taste(K.G) M.lauf(0.05) los(K.G) M.lauf(4)
	local a0 = anzahl()
	for _ = 1, 8 do vorrat("splitter", 5) taste(K.G) M.lauf(0.05) los(K.G) M.lauf(4) end
	pruefe("Acht Würfe später liegt nichts Zusätzliches herum", anzahl() <= a0 + 2, a0 .. " → " .. anzahl())
end
-- ---------- 10) Menü oder Tod mitten im Schwung ----------
do
	-- Mitten im Schwung: Geworfen ist geworfen, aber es bleibt nichts stehen
	for _, ende in { "Menü", "Tod" } do
		local alle, info = true, ""
		for _, dauer in { 0.03, 0.06, 0.12, 0.2 } do
			bereit()
			local v = zahl("zmWurf")
			taste(K.G) M.lauf(0.5) los(K.G)
			M.lauf(dauer)
			if ende == "Menü" then Gui.menu(true) else Kampf.tot(k, nil) end
			M.lauf(0.6)
			local s, wie = sauber()
			if not s or zahl("zmWurf") ~= v + 1 then alle, info = false, dauer .. " → " .. wie .. " Würfe " .. zahl("zmWurf") - v .. " Waffe " .. Hand.weg() .. " Kreis " .. tostring(fx:FindFirstChild("Wurfkreis") and fx.Wurfkreis.Position.Y) end
			M.lauf(3)
			if Wu.zahlen() ~= 0 then alle, info = false, dauer .. " → Granate hängt in der Luft" end
		end
		pruefe(ende .. " mitten im Schwung: ein Wurf, alles aufgeräumt", alle, info)
	end
end
local fehler = 0
for _, f in (M.fehler or {}) do fehler += 1 end
pruefe("Kein Fehler im Spieler-Teil", fehler == 0, fehler)
print(string.format("wurf: %d gut, %d schlecht", gut, schlecht))
if schlecht > 0 then error("wurf: " .. schlecht .. " Prüfungen schlugen fehl", 0) end
