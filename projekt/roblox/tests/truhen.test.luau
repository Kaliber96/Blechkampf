-- ===== Alle fünf Truhen: allgemeine Prüfungen je Stufe (wird von tests/truhen.sh angehängt, siehe dort) =====
local F = geladen["shared/Fortschritt"]
local FD = F.D
local LOBBY_TEILE = 900 -- alle Truhen der Lobby zusammen
local FIGUR = { t = "s", i = 53, selten = "l", n = "Skin-Probe" } -- einer der Skins mit den meisten Teilen

local function zu()
	Gui.menu(false)
	M.lauf(0.1)
	Gui.menu(true, "kisten")
	M.lauf(0.1)
end
-- Spielt den Film einer Kiste bis zu den Karten; jedes(b, t) läuft in jedem Bild
local function film(art: string, teil: any?, wert: string?, jedes: ((any, number) -> ())?): number
	local ab = M.jetzt()
	Gui.kisteNeu(kiste(art, teil, wert))
	for _ = 1, 480 do
		M.lauf(0.03)
		local b = TF.stand()
		if b and not b.fertig and jedes then jedes(b, b.t) end
		if gibt("Gewinn") then break end
	end
	return M.jetzt() - ab
end
-- Größte Zahl von Ereignissen in einer Sekunde
local function dicht(zeiten: { number }): number
	local meist = 0
	for i, t in zeiten do
		local n = 0
		for j = i, #zeiten do if zeiten[j] - t < 0.999 then n += 1 end end
		meist = math.max(meist, n)
	end
	return meist
end
-- Gipfel einer Helligkeitskurve, die mindestens 20 % über dem Tal davor und danach liegen
local function gipfel(werte: { number }, zeiten: { number }): { number }
	local spitzen, tal, hoch, hz, steigt = {}, werte[1] or 0, werte[1] or 0, zeiten[1] or 0, true
	for i = 2, #werte do
		if steigt then
			if werte[i] > hoch then hoch, hz = werte[i], zeiten[i] elseif werte[i] < hoch / 1.2 then
				if hoch > tal * 1.2 then table.insert(spitzen, hz) end
				steigt, tal = false, werte[i]
			end
		elseif werte[i] < tal then tal = werte[i] elseif werte[i] > tal * 1.2 then steigt, hoch, hz = true, werte[i], zeiten[i] end
	end
	return spitzen
end
local function drin(p: any, rand: number): boolean
	local q = cam.CFrame:Inverse() * p
	if q.Z > -0.5 then return false end
	local h = math.tan(math.rad(cam.FieldOfView) / 2) * -q.Z
	return math.abs(q.Y) < h * rand and math.abs(q.X) < h * cam.ViewportSize.X / cam.ViewportSize.Y * rand
end
local function liste(t: any): string
	local l = {}
	for n, x in t do table.insert(l, tostring(n) .. ": " .. tostring(x)) end
	table.sort(l)
	return table.concat(l, "; ")
end

-- Helligkeit und Kontrast zweier Farben, wie bei Schrift üblich (1 = gleich, 21 = Schwarz auf Weiß)
local function hell(c: any): number
	local function f(v: number): number return if v <= 0.03928 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4 end
	return 0.2126 * f(c.R) + 0.7152 * f(c.G) + 0.0722 * f(c.B)
end
local function kontrast(a: any, b: any): number
	local x, y = hell(a), hell(b)
	return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05)
end
-- Achsen eines Quaders und Abstand zweier Quader: > 0 = getrennt, < 0 = so tief stecken sie ineinander (höchstens)
local function trennt(a: any, b: any): number
	local A, B = { a.CFrame.RightVector, a.CFrame.UpVector, a.CFrame.LookVector }, { b.CFrame.RightVector, b.CFrame.UpVector, b.CFrame.LookVector }
	local ga, gb = { a.Size.X / 2, a.Size.Y / 2, a.Size.Z / 2 }, { b.Size.X / 2, b.Size.Y / 2, b.Size.Z / 2 }
	local d, weit = b.CFrame.Position - a.CFrame.Position, -99
	local function achse(n: any)
		if n.Magnitude < 1e-3 then return end
		n = n.Unit
		local r = 0
		for i = 1, 3 do r += math.abs(A[i]:Dot(n)) * ga[i] + math.abs(B[i]:Dot(n)) * gb[i] end
		weit = math.max(weit, math.abs(d:Dot(n)) - r)
	end
	for i = 1, 3 do
		achse(A[i])
		achse(B[i])
		for j = 1, 3 do achse(A[i]:Cross(B[j])) end
	end
	return weit
end

local function stufe(nr: number, name: string)
	local art = ""
	for a, n in Truhen.KISTEN do if n == name then art = a end end
	local st, form = Truhen.STUFEN[name], TB.form(name)
	local was = FD.KISTEN[art].n
	local vorherSicht = cam.ViewportSize
	Gui.kistenTempo, Leistung.stufe = 1, 3
	zu()
	M.lauf(0.4)
	local vor, k0, l0, schritte = bestand(), kamera(), licht(), #M.renderSchritte
	local raum: { [string]: number } = {}

	-- a) Ganzer Film auf Hoch, ein Roboter als Fund: Folge, Dauer, Deckel, Bild, Licht, Mengen
	do (function()
		cam.ViewportSize = M.Vector2.new(1280, 720)
		local gesehen, wann, ab = table.clone(Werk.gespielt), {} :: any, M.jetzt()
		local hoechst, ruhe, tiefst, fremd = 0, 0, 999, ""
		local farben, werte, zeiten, letzte = {}, {}, {}, nil :: any
		local teile, zerfall, lichter, breit, teileBei = 0, 0, 0, {} :: any, ""
		local wellen = M.teilchen.Truhe_welle or 0
		local d = st.dauer
		local rucke0 = {}
		for n, x in M.teilchen do rucke0[n] = x end
		local ganz = film(art, FIGUR, nil, function(b, t)
			local jetzt = M.jetzt() - ab
			for n, v in Werk.gespielt do if string.sub(n, 1, 6) == "truhe_" and v ~= (gesehen[n] or 0) then wann[string.sub(n, 7)] = wann[string.sub(n, 7)] or jetzt end end
			if gibt("Name") and gibt("Schau") then wann.schrift = wann.schrift or jetzt end
			if b.truhe and t < b.ab.abschluss then
				local dt, kt
				for _, s in b.truhe.stuecke do if s.gruppe == "d" and not dt then dt = s elseif s.gruppe == "k" and not kt then kt = s end end
				local dc, kc = dt.teil.CFrame * dt.ort:Inverse(), kt.teil.CFrame * kt.ort:Inverse()
				local auf = math.deg(math.acos(math.clamp(dc.UpVector:Dot(kc.UpVector), -1, 1)))
				if t > b.ab.oeffnen then hoechst = math.max(hoechst, auf) else ruhe = math.max(ruhe, auf) end
				if t > b.ab.enthuellung + 0.2 then tiefst = math.min(tiefst, auf) end
			end
			if b.stufenNr ~= letzte then letzte = b.stufenNr table.insert(farben, jetzt) end
			local hell, n = 0, 0
			for _, x in b.ordner:GetDescendants() do
				if (x.ClassName == "PointLight" or x.ClassName == "SpotLight" or x.ClassName == "SurfaceLight") and x.Enabled ~= false then
					hell += x.Brightness
					if x.Brightness > 0.01 then n += 1 end
				end
			end
			lichter = math.max(lichter, n)
			table.insert(werte, hell)
			table.insert(zeiten, jetzt)
			if cam.CameraType.Name ~= "Scriptable" or (cam.CFrame.Position - Truhen.ORT).Magnitude > 25 then fremd = string.format("bei %.2f s", t) end
			if #zeiten % 5 == 0 then
				local z, sicht = {} :: any, 0
				for _, m in workspace:GetChildren() do
					if m.Name == "Truhenkammer" or (m.Name == "Truhenfund" and t >= b.ab.belohnung) then
						for _, p in m:GetDescendants() do
							z[p.Name] = (z[p.Name] or 0) + 1
							if p:IsA("BasePart") and p.Transparency < 1 then sicht += 1 end
						end
					end
				end
				for n2, x in z do raum[n2] = math.max(raum[n2] or 0, x) end
				-- im Zerfall fliegen für einen Augenblick viele kleine Splitter; ohne sie gilt die Grenze immer
				zerfall = math.max(zerfall, sicht)
				sicht -= #b.splitter
				if sicht > teile then teile, teileBei = sicht, string.format("%.2f s, davon %d Splitter", t - b.ab.belohnung, #b.splitter) end
			end
			-- Kamera steht frei: nicht in Wand oder Boden
			local c = cam.CFrame.Position - Truhen.ORT
			if c.Y < 0 or c.Y > 16 or math.abs(c.X) > 15.5 or math.abs(c.Z) > 16 then breit["Kamera"] = string.format("bei %.2f s", t) end
			if b.fund and t > b.ab.belohnung + 0.9 and t < b.ab.abschluss then
				for _, q in { V(-1.4, 0, 0), V(1.4, 0, 0), V(0, 1.9, 0), V(0, -1.2, 0) } do if not drin(b.anker.Fund.CFrame.Position + q, 1) then breit["Fund"] = string.format("bei %.2f s", t) end end
			end
		end)
		local z: any = wann
		z.karten = ganz
		local folge, richtig, alt = {}, true, -1
		for _, n in { "sturz", "aufsetzen", "ruck", "klick", "knarren", "stoss", "fund", "schrift", "flug", "inventar", "karten" } do
			table.insert(folge, n .. (if z[n] then string.format(" %.2f", z[n]) else " fehlt"))
			if not z[n] or z[n] < alt then richtig = false end
			alt = z[n] or alt
		end
		pruefe(was .. ": Sturz, Rucke, Schloss, Deckel, Licht, Fund, Schrift, Flug, Karten – in dieser Folge", richtig, table.concat(folge, ", "))
		local bis = ({ 1.2, 1.7, 2.2, 3.0, 4.0 })[nr]
		local offen = d.ankunft + d.spannung + d.schloss
		pruefe(was .. ": Bis zum Aufgehen vergehen rund " .. bis .. " Sekunden", math.abs(offen - bis) < 0.15 and z.knarren ~= nil and math.abs(z.knarren - offen) < 0.15, string.format("%.2f s", z.knarren or 0))
		local soll = offen + d.oeffnen + d.enthuellung + d.belohnung[5] + d.abschluss
		pruefe(was .. ": Der ganze Film dauert so lange, wie es in Truhen.luau steht", math.abs(ganz - soll) < 0.45, string.format("%.2f s, Vorgabe %.2f s", ganz, soll))
		local kurz = offen + d.oeffnen + d.enthuellung + d.belohnung[1] + d.abschluss
		if nr <= 2 then pruefe(was .. ": kurz genug, wenn man viele öffnet", kurz <= ({ 4.1, 5.1 })[nr], string.format("%.2f s ohne besonderen Fund", kurz)) end
		local w = st.deckel.winkel
		pruefe(was .. ": Der Deckel schießt über und federt zurück, vorher geht er nur einen Spalt auf", hoechst > w * 1.03 and hoechst < w * 1.35 and tiefst < w * 1.02 and ruhe < 14, string.format("Ziel %d°, höchstens %.0f°, danach bis %.0f°, vorher %.1f°", w, hoechst, tiefst, ruhe))
		pruefe(was .. ": Im Film gilt nur seine Kamera, sie steht frei und zeigt den Fund ganz", fremd == "" and next(breit) == nil, fremd .. liste(breit))
		local g = dicht(gipfel(werte, zeiten))
		pruefe(was .. ": höchstens drei Lichtgipfel und drei Farben je Sekunde", g <= 3 and dicht(farben) <= 3, g .. " Gipfel, " .. dicht(farben) .. " Farben")
		local m, summe = TF.messung, 0
		for n, x in M.teilchen do if string.sub(n, 1, 6) == "Truhe_" then summe += x - (rucke0[n] or 0) end end
		pruefe(was .. ": auf Hoch höchstens 350 Teile samt Roboter (im Zerfall mit Splittern 400), 3 Lichter, 14 Strahlen", teile <= 350 and zerfall <= 400 and teile > 60 and lichter <= 3 and m.lichter <= 3 and m.strahlen <= 14 and summe <= 450, string.format("%d Teile, im Zerfall %d, %d Lichter, %d Strahlen, %d Teilchen im ganzen Film", teile, zerfall, lichter, m.strahlen, summe) .. " (die meisten bei Fund + " .. teileBei .. ")")
		pruefe(was .. ": ein legendärer Fund bekommt Druckwellen", (M.teilchen.Truhe_welle or 0) - wellen >= 1)
		M.lauf(0.8)
		local karten = 0
		for _, o in pg:GetDescendants() do if o.Name == "Gewinn" and not rawget(o, "_weg") then karten += 1 end end
		knopf("Weiter")
		M.lauf(0.6)
		local ok2, text = gleich(k0, kamera())
		pruefe(was .. ": Alle Gewinne liegen als Karten da, danach stehen Kamera und Licht wie vorher", karten == 2 and ok2 and licht() == l0, karten .. " Karten, " .. text)
	end)() end

	-- b) Handy quer auf „Mittel“, einmal getippt; Handy hochkant auf „Niedrig“; Sturz und offene Truhe sind ganz im Bild
	do (function()
		local schlecht, schnell, farben, werte, zeiten, letzte = {}, 0, {}, {}, {}, nil :: any
		local mengen = {}
		for i, g in { { 844, 390 }, { 390, 844 } } do
			cam.ViewportSize = M.Vector2.new(g[1], g[2])
			Leistung.stufe = 3 - i
			zu()
			local t0, tippt = {}, i == 1
			for n, x in M.teilchen do t0[n] = x end
			local dauer = film(art, if i == 1 then nil else { t = "a", i = 7, selten = "m" }, if i == 1 then "gem" else nil, function(b, t)
				if tippt and t > b.ab.enthuellung + 0.15 then
					tippt = false
					knopf("Ueberspringen")
				end
				if (t > b.ab.ankunft + 0.3 and t < b.ab.spannung + b.sek.spannung * 0.6) or (t > b.ab.enthuellung + 0.1 and t < b.ab.belohnung) then
					local oben = if t > b.ab.enthuellung then form.mund.Y + 2.3 else form.mund.Y + 1.3
					for _, x in { -2.45, 2.45 } do for _, y in { 0.1, oben } do if not drin(Truhen.ORT + V(x, y, 0.5), 1.02) then schlecht[g[1] .. "x" .. g[2] .. " Truhe"] = string.format("bei %.2f s", t) end end end
				end
				if i == 2 and b.fund and t > b.ab.belohnung + 1.2 and t < b.ab.abschluss then
					for _, q in { V(-1.4, 0, 0), V(1.4, 0, 0), V(0, 1.9, 0), V(0, -1.2, 0) } do if not drin(b.anker.Fund.CFrame.Position + q, 1) then schlecht["hochkant Fund"] = string.format("bei %.2f s", t) end end
				end
				if i == 1 then
					local jetzt = M.jetzt()
					if b.stufenNr ~= letzte then letzte = b.stufenNr table.insert(farben, jetzt) end
					local hell = 0
					for _, x in b.ordner:GetDescendants() do if (x.ClassName == "PointLight" or x.ClassName == "SpotLight" or x.ClassName == "SurfaceLight") and x.Enabled ~= false then hell += x.Brightness end end
					table.insert(werte, hell)
					table.insert(zeiten, jetzt)
				end
			end)
			if i == 1 then schnell = dauer end
			local summe, m = 0, TF.messung
			for n, x in M.teilchen do if string.sub(n, 1, 6) == "Truhe_" then summe += x - (t0[n] or 0) end end
			if m.teile > ({ 300, 170 })[i] or m.strahlen > 14 or m.lichter > 3 or summe > ({ 300, 170 })[i] then mengen[({ "Mittel", "Niedrig" })[i]] = m.teile .. " Teile, " .. m.strahlen .. " Strahlen, " .. m.lichter .. " Lichter, " .. summe .. " Teilchen" end
		end
		cam.ViewportSize, Leistung.stufe = vorherSicht, 3
		pruefe(was .. ": Truhe und Fund sind auf dem Handy quer und hochkant ganz zu sehen", next(schlecht) == nil, liste(schlecht))
		pruefe(was .. ": Mittel höchstens 300, Niedrig höchstens 170 Teile", next(mengen) == nil, liste(mengen))
		local d = st.dauer
		local normal = d.ankunft + d.spannung + d.schloss + d.oeffnen + d.enthuellung + d.belohnung[1] + d.abschluss
		pruefe(was .. ": Ein Tipp macht den Film schneller und nicht flackernd", schnell < normal - 0.7 and dicht(farben) <= 3 and dicht(gipfel(werte, zeiten)) <= 3, string.format("%.2f s statt %.2f s, %d Gipfel, %d Farben", schnell, normal, dicht(gipfel(werte, zeiten)), dicht(farben)))
		zu()
	end)() end

	-- c) Alle Mengen auf 0 und „weniger Bewegung“: kein Teilchen, kein Zittern, kein Blitz
	do (function()
		local merk = { st.teilchen, st.treiben, st.strahlen, st.muenzen.zahl, st.nebel, st.schweif, st.splitter.zahl }
		local null = {}
		for n in st.teilchen do null[n] = { 0, 0, 0 } end
		st.teilchen, st.treiben, st.strahlen, st.muenzen.zahl, st.nebel, st.schweif, st.splitter.zahl = null, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }
		local GS = game:GetService("GuiService")
		GS.ReducedMotionEnabled = true
		local t0, doch, zittern, blitz = {}, {} :: any, 0, false
		for n, x in M.teilchen do t0[n] = x end
		Gui.kistenTempo = 0.4
		film(art, { t = "h", i = 5, selten = "l" }, nil, function(b)
			for n, e in b.spruehen do if e.Enabled and e.Rate > 0 then doch[n] = e.Rate end end
			local p, n = TF.kameraBei(b, b.t)
			zittern = math.max(zittern, (cam.CFrame.LookVector - (n - p).Unit).Magnitude)
			if b.blitz.BackgroundTransparency < 0.99 then blitz = true end
		end)
		GS.ReducedMotionEnabled = false
		for n, x in M.teilchen do if string.sub(n, 1, 6) == "Truhe_" and x > (t0[n] or 0) then doch[n] = x - (t0[n] or 0) end end
		st.teilchen, st.treiben, st.strahlen, st.muenzen.zahl, st.nebel, st.schweif, st.splitter.zahl = merk[1], merk[2], merk[3], merk[4], merk[5], merk[6], merk[7]
		pruefe(was .. ": Mengen auf 0 heißt kein einziges Teilchen, „weniger Bewegung“ heißt kein Zittern und kein Blitz", next(doch) == nil and zittern < 0.001 and not blitz, liste(doch) .. string.format(" %.4f", zittern))
		zu()
	end)() end

	-- d) Abbruch in jeder Phase, dann zehn Öffnungen hintereinander: Nichts bleibt zurück
	do (function()
		local schlecht = {}
		Gui.kistenTempo = 0.4
		for _, phase in { "ankunft", "spannung", "schloss", "oeffnen", "enthuellung", "belohnung", "abschluss" } do
			zu()
			local v = kamera()
			Gui.kisteNeu(kiste(art, { t = "s", i = 12, selten = "l" }))
			local da = false
			for _ = 1, 200 do
				M.lauf(0.03)
				local b = TF.stand()
				if b and b.t > b.ab[phase] + b.sek[phase] * 0.3 then da = true break end
			end
			Gui.menu(false)
			M.lauf(0.15)
			local ok2, text = gleich(v, kamera())
			if not da or TF.laeuft() or workspace:FindFirstChild("Truhenkammer") or workspace:FindFirstChild("Truhenfund") or not ok2 or licht() ~= l0 then schlecht[phase] = text end
		end
		pruefe(was .. ": Menü zu in jeder Phase stellt Kamera und Licht wieder her", next(schlecht) == nil, liste(schlecht))
		zu()
		Gui.kistenTempo = 0.1
		local arten = { { t = "s", i = 3, selten = "c" }, { t = "h", i = 5, selten = "l" }, { t = "a", i = 7, selten = "m" }, { t = "f", i = 3, selten = "r" } }
		for i = 1, 10 do
			Gui.kisteNeu(kiste(art, arten[i % 5]))
			M.lauf(if i % 3 == 0 then 0.2 else 0.9)
		end
		knopf("Weiter")
		zu()
		M.lauf(0.6)
		local nach, mehr = bestand(), {}
		for n, x in nach.namen do if x > (vor.namen[n] or 0) then table.insert(mehr, n .. " +" .. (x - (vor.namen[n] or 0))) end end
		pruefe(was .. ": Alle Filme zusammen lassen nichts zurück", nach.figuren == 0 and #mehr == 0 and nach.gui <= vor.gui and #M.renderSchritte == schritte and not TF.laeuft(), table.concat(mehr, ", ") .. " Oberfläche " .. vor.gui .. " → " .. nach.gui)
		Gui.kistenTempo = 1
	end)() end

	-- e) Form: alle Feinheiten, gesperrt, Maße, Punkte der Form; Töne
	do (function()
		local schlecht = {} :: any
		local function bunt(m: any): (number, number, number)
			local s, n, neon = 0, 0, 0
			for _, x in m:GetDescendants() do if x:IsA("BasePart") then
				s += math.max(x.Color.R, x.Color.G, x.Color.B) - math.min(x.Color.R, x.Color.G, x.Color.B)
				n += 1
				if x.Material.Name == "Neon" and x.Transparency < 1 then neon += 1 end
			end end
			return s / math.max(1, n), neon, n
		end
		local text = {}
		for fein = 0, 3 do
			local t = TB.bauen(name, { fein = fein, vorn = fein < 2, innen = fein > 0 })
			local gruppen = {} :: any
			for _, s in t.stuecke do
				gruppen[s.gruppe] = (gruppen[s.gruppe] or 0) + 1
				local g, p = s.teil.Size, s.teil.Position
				if p.Y < -0.05 or p.Y > 7.5 or math.abs(p.X) > 3.4 or math.abs(p.Z) > 3.4 then schlecht["Fein " .. fein .. " Ort"] = tostring(p) end
				if g.X < 0.019 or g.Y < 0.019 or g.Z < 0.019 or not (g.X * g.Y * g.Z < 200) then schlecht["Fein " .. fein .. " Maß"] = tostring(g) end
				if s.teil.CanCollide or not s.teil.Anchored then schlecht["Fein " .. fein] = "nicht fest oder stößt an" end
			end
			if not gruppen.k or not gruppen.d then schlecht["Fein " .. fein .. " Gruppen"] = "Körper oder Deckel fehlt" end
			if fein > 0 and not gruppen.s then schlecht["Fein " .. fein .. " Schloss"] = "fehlt" end
			if t.anzahl > ({ 130, 150, 260, 310 })[fein + 1] then schlecht["Fein " .. fein .. " Teile"] = t.anzahl end
			table.insert(text, fein .. ": " .. t.anzahl)
			t.modell:Destroy()
		end
		local a, b = TB.bauen(name, { fein = 0 }), TB.bauen(name, { fein = 0, gesperrt = true })
		local f1, n1, z1 = bunt(a.modell)
		local f2, n2, z2 = bunt(b.modell)
		if f2 > f1 * 0.45 or n2 > 0 or z2 <= z1 or n1 == 0 then schlecht.gesperrt = string.format("Farbkraft %.2f → %.2f, %d leuchten, %d → %d Teile", f1, f2, n2, z1, z2) end
		a.modell:Destroy()
		b.modell:Destroy()
		pruefe(was .. ": Form in allen vier Feinheiten in Ordnung, gesperrt grau mit Kette", next(schlecht) == nil, table.concat(text, ", ") .. " " .. liste(schlecht))
		pruefe(was .. ": eigenes Kleinbild, bereit und gesperrt", Buehne.kistenNr(art, true) ~= Buehne.kistenNr(art))
		local Ton, fehlt = geladen["client/Ton"], {}
		M.lauf(4.5) -- die Töne der zehn schnellen Filme davor müssen verklungen sein, sonst lässt Ton.luau leise Nebengeräusche weg
		for n, l in st.toene do for _, k in l do
			M.lauf(0.6)
			if not Ton.ton(k.ton, 1, 0.5) then table.insert(fehlt, n .. "/" .. k.ton) end
		end end
		pruefe(was .. ": Alle Töne gibt es", #fehlt == 0, table.concat(fehlt, ", "))
	end)() end

	-- f) Geht ein besonderer Filmteil kaputt, läuft der gemeinsame Film weiter
	do (function()
		zu()
		Gui.kistenTempo = 0.3
		local kaputt, da, weg = {} :: any, false, 0
		Gui.kisteNeu(kiste(art, { t = "h", i = 5, selten = "r" }))
		M.lauf(0.06)
		local b = TF.stand()
		-- jeder Einhängepunkt einmal, alle im selben Film: Nach jedem Fehler muss der eigene Aufräumer übrig sein, sonst nichts
		for _, name1 in if b then { "lage", "glut", "kamera", "bild", "zerfall" } else {} do
			local function raeumt() weg += 1 end
			b.szene = { raeumen = raeumt, [name1] = function() kaputt[name1] = true error("Probe") end }
			for _ = 1, if name1 == "zerfall" then 200 else 2 do
				M.lauf(0.03)
				if kaputt[name1] or gibt("Gewinn") then break end
			end
			if b.szene.raeumen ~= raeumt or b.szene[name1] ~= nil then kaputt[name1] = nil end
		end
		for _ = 1, 200 do
			M.lauf(0.03)
			if gibt("Gewinn") then da = true break end
		end
		pruefe(was .. ": Ein Fehler in den besonderen Filmteilen hält die Kiste nicht auf", kaputt.lage and kaputt.glut and kaputt.kamera and kaputt.bild and kaputt.zerfall and da, liste(kaputt) .. ", Karten " .. tostring(da))
		Gui.kistenTempo = 1
		zu()
		pruefe(was .. ": Danach räumt der eigene Aufräumer genau einmal auf", weg == 1, weg)
	end)() end
	-- g) Schrift: Der Name der Kiste ist auf jedem Grund lesbar, die Marke „Doppelt“ auch auf dem Handy hochkant
	do (function()
		local schlecht, klein = {} :: any, 99
		Gui.kistenTempo = 0.5
		for _, g in { { 1280, 720 }, { 844, 390 }, { 390, 844 } } do
			local wo, sah, sahMarke = g[1] .. "x" .. g[2], false, false
			cam.ViewportSize = M.Vector2.new(g[1], g[2])
			zu()
			film(art, { t = "s", i = 53, selten = "l", doppelt = 1500 }, nil, function(b, t)
				if t < b.ab.enthuellung then
					local l = b.o.titel
					if l and l.Visible then
						sah = true
						local u = l:FindFirstChildOfClass("UIStroke")
						if not u or u.Enabled == false or u.Thickness < 2 or (u.Transparency or 0) > 0 or u.ApplyStrokeMode.Name ~= "Contextual" or l.TextTransparency > 0 then schlecht[wo] = "kein voller Umriss"
						elseif kontrast(l.TextColor3, u.Color) < 4.5 then schlecht[wo] = string.format("Kontrast %.1f", kontrast(l.TextColor3, u.Color)) end
					end
				end
				local m = b.schau and b.schau:FindFirstChild("Neu")
				if m then
					sahMarke = true
					local w, h = m.Size.X.Scale * g[1], m.Size.Y.Scale * g[2]
					-- Schriftgröße, die in den Kasten passt: ein Buchstabe ist im Mittel gut halb so breit wie hoch
					local s = math.min(34, h * 0.9, w * 0.9 / (#m.Text * 0.55))
					if g[1] < g[2] then
						klein = math.min(klein, s)
						if s < 15 or h > s * 2.6 then schlecht[wo .. " Marke"] = string.format("Schrift %.0f in einem Kasten %.0f x %.0f", s, w, h) end
					end
					local dreh = math.rad(m.Rotation)
					local mitte, halb = m.Position.X.Scale * g[1] + w / 2, math.cos(dreh) * w / 2 + math.sin(dreh) * h / 2
					if mitte - halb < 4 or mitte + halb > g[1] - 4 then schlecht[wo .. " Rand"] = string.format("%.0f bis %.0f", mitte - halb, mitte + halb) end
				end
			end)
			if not sah then schlecht[wo .. " Titel"] = "nie zu sehen" end
			if not sahMarke then schlecht[wo .. " Marke"] = "nie zu sehen" end
		end
		cam.ViewportSize = vorherSicht
		pruefe(was .. ": Ihr Name steht im Film mit vollem dunklem Umriss da, die Marke „Doppelt“ ist auch hochkant groß genug und ganz im Bild", next(schlecht) == nil, if next(schlecht) then liste(schlecht) else string.format("Marke hochkant %.0f Pixel hoch", klein))
		zu()
	end)() end

	-- h) Zweimal getippt, in jeder Phase: Hinter den Karten sprüht und leuchtet nur, was auch nach dem ganzen Film dort läuft
	do (function()
		Gui.kistenTempo = 0.4
		local function rest(phase: string?): ({ [string]: number }, boolean)
			zu()
			local lauf, getippt = nil :: any, false
			film(art, FIGUR, nil, function(b, t)
				lauf = b
				if phase and t > b.ab[phase] + b.sek[phase] * 0.7 then
					getippt = true
					for _ = 1, 2 do if not b.fertig then knopf("Ueberspringen") end end
				end
			end)
			M.lauf(0.3)
			local z: { [string]: number } = {}
			for _, x in if lauf and lauf.ordner then lauf.ordner:GetDescendants() else {} do
				local an = (x:IsA("ParticleEmitter") and x.Enabled and x.Rate > 0) or (x:IsA("Beam") and x.Enabled ~= false and x.Brightness > 0.01)
				if an then z[x.Name] = (z[x.Name] or 0) + 1 end
			end
			return z, getippt
		end
		local soll, schlecht = rest(nil), {} :: any
		for _, phase in { "ankunft", "spannung", "schloss", "oeffnen", "enthuellung", "belohnung", "abschluss" } do
			local z, getippt = rest(phase)
			if not getippt then schlecht[phase] = "nicht getippt" end
			for n, x in z do if x > (soll[n] or 0) then schlecht[phase .. " " .. n] = x .. " statt " .. (soll[n] or 0) end end
		end
		pruefe(was .. ": Zwei Tipps mitten im Film lassen keine Funken und Strahlen hinter den Karten laufen", next(schlecht) == nil, if next(schlecht) then liste(schlecht) else "es bleiben: " .. liste(soll))
		Gui.kistenTempo = 1
		zu()
	end)() end
	if EIGENE[nr] then
		EIGENE[nr]({ st = st, form = form, was = was, art = art, nr = nr, raum = raum, zaehle = function(r: any, n: string): number return r[n] or 0 end, pruefe = pruefe,
			film = function(teil: any, jedes: any) zu() film(art, teil, nil, jedes) zu() end })
	end
	cam.ViewportSize, Leistung.stufe, Gui.kistenTempo = vorherSicht, 3, 1
	fehlerZeigen(was)
end

for nr, name in Truhen.REIHE do if string.find(NUR, "," .. nr .. ",", 1, true) then
	local lief, f = pcall(stufe, nr, name)
	if not lief then
		pruefe("Stufe " .. nr .. " (" .. name .. "): Der Film läuft und die Prüfungen kommen bis zum Ende", false, tostring(f))
		fehlerZeigen("Stufe " .. nr)
		Gui.menu(false)
	end
end end

-- Menü, Shop, Lobby, Farben: alle fünf nebeneinander
do (function()
	local pi = Spielstand.von(ich)
	local merk = { pi.coins, pi.gems, pi.boxes }
	local function zeilen(): { [string]: any }
		Spielstand.senden(ich)
		M.lauf(0.3)
		local z = {}
		-- „Deine Kisten“ zeigt, was bereitliegt, „Kaufen“ alle fünf Arten: beide Seiten zählen zusammen
		for _, seite in { "kisten", "kistenkauf" } do
		zu()
		Gui.menu(true, seite)
		M.lauf(0.4)
		for _, o in pg:GetDescendants() do
			if o.Name == "Titel" and o.ClassName == "TextLabel" and not rawget(o, "_weg") then
				for _, art in F.KISTEN_ARTEN do
					local name = FD.KISTEN[art].n
					if o.Text == name .. " kaufen und öffnen" or o.Text == F.PACK.n .. " × " .. name then
						z[art] = z[art] or { zeilen = 0, bilder = 0, bereit = 0 }
						z[art].zeilen += 1
						local t = o.Parent:FindFirstChild("Truhe")
						if t then
							z[art].bilder += 1
							if t:FindFirstChildOfClass("UIStroke") then z[art].bereit += 1 end
						end
					elseif o.Text == name then
						z[art] = z[art] or { zeilen = 0, bilder = 0, bereit = 0 }
						if z[art].farbe == nil and not z[art].bunt then z[art].farbe = o.TextColor3 end
						z[art].zeilen += 1
						local t = o.Parent:FindFirstChild("Truhe")
						if t then
							z[art].bilder += 1
							if t:FindFirstChildOfClass("UIStroke") then z[art].bereit += 1 end
						end
						local c, c0 = o.TextColor3, z[art].farbe
						if c0 and math.abs(c.R - c0.R) + math.abs(c.G - c0.G) + math.abs(c.B - c0.B) > 0.001 then z[art].farbe, z[art].bunt = nil, true end
					end
				end
			end
		end
		end
		return z
	end
	pi.coins, pi.gems, pi.boxes = 0, 0, { b = 0, g = 0, m = 0, t = 0, d = 0 }
	local arm = zeilen()
	pi.coins, pi.gems, pi.boxes = 900000, 9000, { b = 1, g = 1, m = 1, t = 1, d = 1 }
	local reich = zeilen()
	pi.coins, pi.gems, pi.boxes = merk[1], merk[2], merk[3]
	local schlecht = {}
	for _, art in F.KISTEN_ARTEN do
		local a, r = arm[art], reich[art]
		local soll = Werk.seltenFarbe(F.KISTEN_SELTEN[art])
		if not a or not r then schlecht[art] = "keine Zeile" elseif a.bilder ~= a.zeilen or r.bilder ~= r.zeilen or a.bereit ~= 0 or r.bereit ~= r.zeilen then
			schlecht[art] = string.format("arm %d/%d/%d, reich %d/%d/%d", a.zeilen, a.bilder, a.bereit, r.zeilen, r.bilder, r.bereit)
		elseif a.bunt or r.farbe == nil or math.abs(r.farbe.R - soll.R) + math.abs(r.farbe.G - soll.G) + math.abs(r.farbe.B - soll.B) > 0.02 then schlecht[art] = "Farbe des Namens" end
	end
	pruefe("Menü: Jede Kiste zeigt überall ihre Truhe, gesperrt ohne Geld, sonst bereit; ihr Name hat die Farbe ihrer Seltenheit", next(schlecht) == nil, liste(schlecht))
	-- Lobby: alle fünf stehen da, zusammen im Rahmen, jede atmet nach ihrer eigenen Vorgabe
	local lobby = workspace:FindFirstChild("Lobby")
	local n, da = 0, {} :: any
	for _, x in if lobby then lobby:GetDescendants() else {} do
		if (x.Name == "Truhe" or x.Name == "TruheKlein") and x:IsA("BasePart") then
			n += 1
			if x.Material.Name == "Neon" then da[x:GetAttribute("Stufe") or "episch"] = true end
		end
	end
	local fehlt = {}
	for _, s in Truhen.REIHE do if not da[s] then table.insert(fehlt, s) end end
	pruefe("Lobby: Alle fünf Truhen stehen im Lager, zusammen höchstens " .. LOBBY_TEILE .. " Teile", #fehlt == 0 and n <= LOBBY_TEILE, n .. " Teile " .. table.concat(fehlt, ", "))
	-- Die Drachentruhe ist die höchste Stufe: Im Lager steht sie größer da als die Titan-Kiste (ohne deren Deckel und Lichtsäule) und weiter vorn; sie steckt in nichts und bleibt in der Koje
	local hof, koje = nil :: any, nil :: any
	for _, x in if lobby then lobby:GetDescendants() else {} do if x.Name == "Lichthof" and x:FindFirstChild("Treiben") then hof = x end end
	-- (zur Drachentruhe links zählt alles unter dem Regalboden und ihre Hörner: beinfarben, die Kristalle der Mega-Kiste dahinter sind lila)
	for _, x in if hof then lobby:GetDescendants() else {} do
		if x.Name == "Sperre" and x.Size.X > 20 and (not koje or (x.Position - hof.Position).Magnitude < (koje.Position - hof.Position).Magnitude) then koje = x end
	end
	local gut, text = false, "Lager nicht gefunden"
	if koje then
		local rahmen = koje.CFrame * M.CFrame.new(0, -koje.Position.Y, -7.6) -- Nullpunkt der Koje in Halle.luau: Wand hinten, Boden unten
		local gruppen, sonst = { d = {}, t = {} } :: any, {}
		for _, x in lobby:GetDescendants() do if x:IsA("BasePart") and x ~= hof then
			local p = rahmen:Inverse() * x.Position
			if math.abs(p.X) < 13 and p.Z > -2 and p.Z < 12 and p.Y < 17 then
				if x.Name == "Truhe" and p.Y < 9.5 and math.abs(p.X) < 3.7 then table.insert(gruppen.t, x) elseif x.Name == "Truhe" and p.X < -3.7 and (p.Y < 6.1 or (p.Y < 9 and p.Z > 2.95 and x.Color.R > x.Color.B * 1.15)) then table.insert(gruppen.d, x) else table.insert(sonst, x) end
			end
		end end
		local mass: any = {}
		for n, l in gruppen do
			local m = { 99, -99, 99, -99, 99, -99, -99 }
			for _, x in l do
				local c, g = rahmen:Inverse() * x.CFrame, x.Size / 2
				local r = V(math.abs(c.RightVector.X) * g.X + math.abs(c.UpVector.X) * g.Y + math.abs(c.LookVector.X) * g.Z, math.abs(c.RightVector.Y) * g.X + math.abs(c.UpVector.Y) * g.Y + math.abs(c.LookVector.Y) * g.Z, math.abs(c.RightVector.Z) * g.X + math.abs(c.UpVector.Z) * g.Y + math.abs(c.LookVector.Z) * g.Z)
				local p = c.Position
				-- der offene Deckel der Titan-Kiste steht hinten hoch, er zählt nicht zur Breite und Tiefe ihres Körpers
				m = { math.min(m[1], p.X - r.X), math.max(m[2], p.X + r.X), math.min(m[3], p.Y - r.Y), math.max(m[4], p.Y + r.Y), math.min(m[5], p.Z - r.Z), math.max(m[6], p.Z + r.Z) }
			end
			mass[n] = m
		end
		local d, t = mass.d, mass.t
		local tief, woran = 9, ""
		for _, a in gruppen.d do
			for _, l in { sonst, gruppen.t } do for _, x in l do
				-- der Boden darunter zählt nicht; die Lichtsäule ist nur Luft
				if x.Name ~= "Lichthof" and (rahmen:Inverse() * x.Position).Y + x.Size.Y / 2 > 0.75 then
					local w = trennt(a, x)
					if w < tief then tief, woran = w, x.Name .. string.format(" bei %.1f, %.1f, %.1f", (rahmen:Inverse() * x.Position).X, (rahmen:Inverse() * x.Position).Y, (rahmen:Inverse() * x.Position).Z) end
				end
			end end
		end
		local drache = false
		for _, a in gruppen.d do if a:GetAttribute("Stufe") == "mythisch" then drache = true end end
		local bd, bt = d[2] - d[1], t[2] - t[1]
		gut = drache and #gruppen.d > 40 and #gruppen.t > 60 and bd > bt * 0.95 and d[6] > t[6] + 0.3 and d[4] - d[3] > 5.5 and tief > 0 and d[6] < 7.3
		text = string.format("Drache %d Teile, %.1f breit, %.1f hoch, vorn bei %.1f; Titan-Kiste %d Teile, %.1f breit, vorn bei %.1f; nächster Abstand %.2f (%s)", #gruppen.d, bd, d[4] - d[3], d[6], #gruppen.t, bt, t[6], tief, woran)
	end
	pruefe("Lobby: Die Drachentruhe steht im Lager groß und ganz vorn und steckt in nichts", gut, text)
	Gui.menu(false)
	M.lauf(0.3)
	fehlerZeigen("Menü und Lobby")
end)() end

print(if ok then "Alle Truhen: alle Prüfungen bestanden" else "Alle Truhen: FEHLER")
if not ok then error("Prüfung aller Truhen nicht bestanden", 0) end
