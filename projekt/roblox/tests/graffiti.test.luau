-- ===== Graffiti-Prüfungen (siehe graffiti.sh) =====
-- Gesprühte Wandbilder: die Motive (client/GraffitiBilder1–3), die Plätze an den Wänden (server/Spruehwand), das Malen (client/Graffiti) und die gestörten
-- Leuchttafeln (client/Leuchttafel). Jede Prüfung ist eine Funktion, die Fehler auflistet, und läuft zweimal: am echten Spiel und an etwas absichtlich
-- Kaputtem („Gegenprobe“). Findet sie den eingebauten Fehler nicht, ist sie selbst rot.
local Karten, D, Raum = holen("server/Karten"), holen("shared/Daten"), holen("server/Raum")
local Lei, Zier, Tafel = holen("client/Leistung"), holen("client/Zierwerk"), holen("client/Leuchttafel")
local function vielleicht(pfad: string): any -- am alten Stand gibt es diese Module noch nicht
	local ok, m = pcall(holen, pfad)
	return if ok then m else nil
end
local G, Bau, SW = vielleicht("client/Graffiti"), vielleicht("client/GraffitiBau"), vielleicht("server/Spruehwand")
local RunService = game:GetService("RunService")
local V, C = M.Vector3.new, M.CFrame

local gut, schlecht = 0, 0
local function pruefe(was: string, ok: boolean, mehr: string?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. was .. (if mehr and mehr ~= "" then "  (" .. mehr .. ")" else ""))
end
local function kurz(l: { string }): string return #l .. ": " .. table.concat(l, "; ", 1, math.min(5, #l)) end
-- Meldet eine Prüfung mit ihren Gegenproben: fehler = am echten Spiel gefunden (muss leer sein), proben = { { Name des eingebauten Fehlers, gefundene Fehler, Suchwort } }
local function doppelt(was: string, fehler: { string }, proben: { { any } }, mehr: string?)
	local blind = {}
	for _, p in proben do
		local da = false
		for _, s in p[2] do da = da or string.find(s, p[3], 1, true) ~= nil end
		if not da then table.insert(blind, p[1]) end
	end
	pruefe(was, #fehler == 0 and #blind == 0, if #fehler > 0 then kurz(fehler) elseif #blind > 0 then "Gegenprobe nicht gefunden: " .. table.concat(blind, ", ") else (if mehr then mehr .. "; " else "") .. #proben .. (if #proben == 1 then " Gegenprobe" else " Gegenproben"))
end

-- Diese Wörter dürfen an den Wänden und auf den Tafeln stehen (hart, kurz, in jeder Sprache verständlich), auch auf zwei Zeilen verteilt
local WORTE = { "RAGE", "KILLZONE", "NO MERCY", "BOOM", "DANGER", "WAR", "K.O.", "SCRAP", "DOOM", "BLECH" }
local ERLAUBT: { [string]: boolean } = {}
for _, w in WORTE do
	ERLAUBT[w] = true
	for teil in string.gmatch(w, "%S+") do ERLAUBT[teil] = true end
end
local function erlaubt(t: string): boolean return ERLAUBT[t] == true or not string.find(t, "%w") end -- ohne Buchstaben und Ziffern: Sprühstaub aus Punkten

-- ---------- 1. Die Motive ----------
local function zutaten(teile: { any }, da: { [string]: boolean }, worte: { string })
	for _, t in teile do
		da[t[1]] = true
		if t[1] == "wort" or t[1] == "schriftzug" then table.insert(worte, t[2]) end
		if t[1] == "gruppe" then
			if t.nebel then da.nebel = true end
			if t.kontur then da.kontur = true end
			zutaten(t.teile or t[2] or {}, da, worte)
		end
	end
end
local function motivFehler(m: any): { string }
	local l: { string } = {}
	local function f(s: string) table.insert(l, "„" .. tostring(m.n) .. "“ " .. s) end
	if type(m.n) ~= "string" or m.n == "" then f("ohne Namen") return l end
	if type(m.b) ~= "number" or type(m.h) ~= "number" or m.b / m.h < 0.6 or m.b / m.h > 2.6 then f("Seitenverhältnis passt an keine Wand") return l end
	if type(m.teile) ~= "table" or #m.teile == 0 then f("ohne Bausteine") return l end
	local da: { [string]: boolean }, worte: { string } = {}, {}
	zutaten(m.teile, da, worte)
	for _, z in { "nebel", "spritzer", "laeufer", "kontur" } do
		if not da[z] then f("ohne " .. z .. ": wirkt gedruckt statt gesprüht") end
	end
	for _, w in worte do
		if not erlaubt(w) then f("verbotenes Wort „" .. w .. "“") end
	end
	local ok, plan = pcall(Bau.plan, m)
	if not ok then f("rechnet nicht: " .. tostring(plan)) return l end
	for _, q in Bau.hinaus(plan) do f(string.format("ragt hinaus: Baustein %s (%s) um %.1f", tostring(q[1]), tostring(q[2]), q[7])) end
	local vorher = 0
	for stufe = 1, 3 do
		for _, satz in G.saetze(m) do
			if not G.FARBEN[satz] then f("Farbsatz „" .. satz .. "“ gibt es nicht") continue end
			local malt, bild, zahl = pcall(G.malen, plan, G.FARBEN[satz], stufe)
			if not malt then f("malt nicht: " .. tostring(bild)) break end
			local n = #bild:GetChildren()
			if n ~= zahl then f("zählt falsch: " .. n .. " statt " .. zahl) end
			if n > G.HOECHST[stufe] then f(string.format("zu viele Teile: %d auf Stufe %d (erlaubt %d)", n, stufe, G.HOECHST[stufe])) end
			if stufe == 1 and n < 15 then f("Kern fast leer: nur " .. n .. " Teile, auf der Leuchttafel wäre kaum etwas zu sehen") end
			if n < vorher then f("hat auf Stufe " .. stufe .. " weniger Teile als darunter") end
			for _, e in bild:GetDescendants() do
				if e.ClassName == "TextLabel" then
					if e:GetAttribute("Fest") ~= true then f("Schrift ohne „Fest“ würde übersetzt") end
					if not erlaubt(e.Text) then f("verbotenes Wort „" .. e.Text .. "“") end
					if e.TextSize > 100 then f("Schrift größer als 100 Punkte") end
				elseif e.ClassName == "ImageLabel" then
					if e.Image ~= G.BILD.schein and e.Image ~= G.BILD.rauch then f("fremdes Bild " .. tostring(e.Image)) end
				elseif e.ClassName == "Path2D" and #(e:GetControlPoints()) > 100 then
					f("Kurve mit über 100 Punkten")
				end
			end
			vorher = n
			bild:Destroy()
		end
	end
	-- zweimal gerechnet = zweimal dasselbe (jeder Spieler sieht das gleiche Bild)
	local plan2 = Bau.plan(m)
	if #plan2.teile ~= #plan.teile then f("wird jedes Mal anders") else
		for i = 1, #plan.teile, 7 do
			local a, b = plan.teile[i], plan2.teile[i]
			if math.abs(a.x - b.x) + math.abs(a.y - b.y) + math.abs(a.r - b.r) > 1e-6 then f("wird jedes Mal anders") break end
		end
	end
	return l
end
-- Ein gesundes Motiv, das wir für die Gegenproben kaputt machen
local function probe(name: string, aendern: (m: any) -> ()): any
	local m: any = { n = name, b = 100, h = 60, farben = "pink", teile = {
		{ "nebel", 50, 30, 25, 18 },
		{ "gruppe", kontur = 1.2, schatten = { 2, 2 }, nebel = 5, teile = { { "vieleck", { 20, 45, 30, 12, 44, 30, 60, 8, 66, 34, 84, 18, 72, 50, 46, 42 } }, { "zug", { 16, 50, 0.3, 40, 40, 4, 80, 48, 0.3 }, zacken = { 3, 5 } } } },
		{ "laeufer", 50, 42, 10, 1 }, { "spritzer", 50, 30, 24, 10 }, { "glanz", 40, 24, 8, 30, 1 },
	} }
	aendern(m)
	return m
end
if G then
	local fehler: { string }, zeilen: { string }, namen: { [string]: boolean } = {}, {}, {}
	for _, m in G.motive() do
		for _, s in motivFehler(m) do table.insert(fehler, s) end
		if namen[m.n] then table.insert(fehler, "Name „" .. m.n .. "“ gibt es doppelt") end
		namen[m.n] = true
		local ok, plan = pcall(Bau.plan, m)
		if ok then table.insert(zeilen, string.format("%s %d/%d/%d", m.n, plan.zahl[1], plan.zahl[2], plan.zahl[3])) end
	end
	local gesund = motivFehler(probe("Gesund", function() end))
	if #gesund > 0 then table.insert(fehler, "Das gesunde Probemotiv fällt durch: " .. kurz(gesund)) end
	local function kaputt(name: string, such: string, aendern: (m: any) -> ()): { any } return { name, motivFehler(probe(name, aendern)), such } end
	doppelt("Motive: jedes baut ohne Fehler, hält die Höchstzahl je Stufe, liegt in seiner Fläche, ist gesprüht (Nebel, Läufer, Spritzer, Kontur) und sagt nur erlaubte Wörter", fehler, {
		kaputt("unbekannter Baustein", "nicht", function(m) table.insert(m.teile, { "herzchen", 50, 30, 10 }) end),
		kaputt("unbekannte Farbe", "malt nicht", function(m) m.teile[3].f = "lila" end),
		kaputt("ragt hinaus", "ragt hinaus", function(m) table.insert(m.teile, { "vieleck", { 90, 20, 118, 30, 90, 40 } }) end),
		kaputt("zu viele Teile", "zu viele Teile", function(m) for i = 1, 60 do table.insert(m.teile, { "kreis", 20 + i, 30, 1 }); table.insert(m.teile, { "kasten", 20 + i, 20, 3, 3, i }) end end),
		kaputt("verbotenes Wort", "verbotenes Wort", function(m) table.insert(m.teile, { "wort", "24H", 50, 30, 12 }) end),
		kaputt("verbotener Schriftzug", "verbotenes Wort", function(m) table.insert(m.teile, { "schriftzug", "GO!", 50, 30, 12 }) end),
		kaputt("glatt wie ein Aufkleber", "gedruckt", function(m) table.remove(m.teile, 4) end),
		kaputt("falscher Farbsatz", "gibt es nicht", function(m) m.gut = { "rosa" } end),
		kaputt("leerer Kern", "Kern fast leer", function(m) m.teile[2].st = 3 end),
	}, #G.motive() .. " Motive (Teile auf Leuchttafel/Mittel/Hoch): " .. table.concat(zeilen, ", "))
	-- „Fest“: eigene Gegenprobe, weil der Maler es selbst setzt
	local plan = Bau.plan(probe("Wort", function(m) table.insert(m.teile, { "wort", "DOOM", 50, 30, 12 }) end))
	local bild = G.malen(plan, G.FARBEN.pink, 3)
	local mit, ohne = 0, 0
	for _, e in bild:Clone():GetDescendants() do
		if e.ClassName == "TextLabel" then
			if e:GetAttribute("Fest") then mit += 1 else ohne += 1 end
		end
	end
	pruefe("Motive: Auch in der Kopie eines Bildes trägt jede Schrift „Fest“ (sonst würde „DOOM“ übersetzt)", mit >= 2 and ohne == 0, mit .. " Schriften")
else
	pruefe("Motive: Es gibt gesprühte Motive", false, "client/Graffiti fehlt")
end
if NUR_MOTIVE then
	print(gut .. " Graffiti-Prüfungen bestanden, " .. schlecht .. " fehlgeschlagen (nur die Motive)")
	if schlecht > 0 then error("FEHLER in der Graffiti-Prüfung") end
	return
end

-- ---------- 2. Die Plätze ----------
-- So viele Träger darf eine Karte haben; Mond, Tempel und das Raketenfeld bekommen keine
local ANZAHL: { [string]: { number } } = { neon = { 8, 14 }, moon = { 0, 0 }, temple = { 0, 0 } }
local function traegerVon(o: any): { any }
	local l = {}
	for _, t in o:GetDescendants() do
		if t.Name == "Fassade" and t:IsA("BasePart") and t:GetAttribute("Graffiti") then table.insert(l, t) end
	end
	table.sort(l, function(a, b) return a:GetAttribute("Graffiti") < b:GetAttribute("Graffiti") end)
	return l
end
-- Alles Sichtbare der Karte, einmal in Zahlen (Mitte, Achsen, halbe Maße). Anderer Weg als in Spruehwand.luau: Dort zählt die Ausdehnung vor der Wand,
-- hier wird die Luft vor dem Bild Punkt für Punkt abgetastet
local function dinge(o: any): { any }
	local l = {}
	for _, t in o:GetDescendants() do
		if t:IsA("BasePart") and (t.Transparency or 0) < 0.6 and not t:GetAttribute("Graffiti") then
			local g, cf = t.Size / 2, t.CFrame
			local kurzeSeiten = (if g.X < 0.18 then 1 else 0) + (if g.Y < 0.18 then 1 else 0) + (if g.Z < 0.18 then 1 else 0)
			table.insert(l, { t = t, p = cf.Position, r = cf.RightVector, u = cf.UpVector, n = cf.LookVector, a = g.X, b = g.Y, c = g.Z, weit = g.Magnitude, seil = kurzeSeiten >= 2,
				form = if t.Shape then t.Shape.Name else "Block", dicht = (t.Transparency or 0) < 0.05 })
		end
	end
	return l
end
local DAVOR, DAHINTER = { 0.06, 0.3, 0.7, 1.2, 1.8, 2.4, 2.9 }, { -0.1, -0.25, -0.4 }
local function platzFehler(m: any, welt: string, traeger: { any }, alles: { any }, raeume: { any }, flink: boolean?): { string }
	local l: { string } = {}
	local function f(s: string) table.insert(l, m.n .. " " .. s) end
	local soll = if m.rk then { 0, 0 } else ANZAHL[welt] or { 2, 6 }
	if #traeger < soll[1] or #traeger > soll[2] then f(string.format("falsche Zahl: %d Träger statt %d bis %d", #traeger, soll[1], soll[2])) end
	local nummern: { [number]: boolean } = {}
	for i, t in traeger do
		local nr = t:GetAttribute("Graffiti")
		local p, b, h = t.Position, t.Size.X, t.Size.Y
		local wo = string.format("Nr. %s (%g×%g bei %.0f/%.0f/%.0f)", tostring(nr), b, h, p.X, p.Y, p.Z)
		if type(nr) ~= "number" or nr < 1 or nr > #traeger or nummern[nr] then f(wo .. " trägt eine falsche Nummer") else nummern[nr] = true end
		if t.Transparency ~= 1 or t.CanCollide ~= false or t.CanQuery ~= false or t.CanTouch ~= false or t.CastShadow ~= false or t.Anchored ~= true then f(wo .. " ist zu sehen oder zu spüren") end
		local passt = if welt == "neon" then b >= 4 and b <= 9 and h >= 3 and h <= 6 else b >= 5 and b <= 9 and h >= 4 and h <= 9
		if not passt or t.Size.Z > 0.11 then f(wo .. " hat eine falsche Größe") end
		if math.abs(p.X) > m.w / 2 + 1.5 or math.abs(p.Z) > m.h / 2 + 1.5 or p.Y - h / 2 < 0.9 or p.Y + h / 2 > 24 then f(wo .. " hängt zu tief, zu hoch oder neben der Karte") end
		for j = 1, i - 1 do
			if (traeger[j].Position - p).Magnitude < 8 then f(wo .. " hängt zu nah an Nr. " .. tostring(traeger[j]:GetAttribute("Graffiti"))) end
		end
		local r, u, n = t.CFrame.RightVector, t.CFrame.UpVector, -t.CFrame.LookVector
		for _, s in raeume do -- Fenster der Räume
			local q = s.b:PointToObjectSpace(p)
			if math.abs(q.Z) < 1 and (-s.b.LookVector):Dot(n) > 0.9 then
				for _, w in s.fenster do
					if math.abs(q.X - w.x) < (b + w.b) / 2 and p.Y - h / 2 < Raum.OBEN and p.Y + h / 2 > Raum.BRUESTUNG then f(wo .. " hängt über einem Fenster") end
				end
			end
		end
		if flink then continue end
		-- Punkte im Abstand von einem halben Stud: davor muss Luft sein, dahinter Wand
		local xs, ys = {}, {}
		for k = 0, math.ceil(b * 2) do xs[k + 1] = -b / 2 + 0.06 + (b - 0.12) * k / math.ceil(b * 2) end
		for k = 0, math.ceil(h * 2) do ys[k + 1] = -h / 2 + 0.06 + (h - 0.12) * k / math.ceil(h * 2) end
		local wand: { [number]: boolean }, getroffen = {}, 0
		local radius = math.sqrt(b * b + h * h) / 2 + 3
		for _, d in alles do
			local weg = d.p - p
			if weg.Magnitude > d.weit + radius then continue end
			local x0, y0, z0 = weg:Dot(r), weg:Dot(u), weg:Dot(n)
			local rx, ry, rz = d.r:Dot(r), d.r:Dot(u), d.r:Dot(n)
			local ux, uy, uz = d.u:Dot(r), d.u:Dot(u), d.u:Dot(n)
			local nx, ny, nz = d.n:Dot(r), d.n:Dot(u), d.n:Dot(n)
			local ez = math.abs(rz) * d.a + math.abs(uz) * d.b + math.abs(nz) * d.c
			local steht = false
			for seite, tiefen in { DAVOR, DAHINTER } do
				if seite == 2 and not d.dicht then continue end
				for _, z in tiefen do
					if math.abs(z - z0) > ez or (seite == 1 and steht) or (d.seil and z > 0.8) then continue end
					for ix, x in xs do
						for iy, y in ys do
							local vx, vy, vz = x - x0, y - y0, z - z0
							local qa, qb, qc = vx * rx + vy * ry + vz * rz, vx * ux + vy * uy + vz * uz, vx * nx + vy * ny + vz * nz
							local drin = math.abs(qa) <= d.a and math.abs(qb) <= d.b and math.abs(qc) <= d.c
							if drin and d.form == "Ball" then drin = qa * qa + qb * qb + qc * qc <= d.a * d.a elseif drin and d.form == "Cylinder" then drin = qb * qb + qc * qc <= d.b * d.b end
							if drin then
								if seite == 1 then steht = true else
									local k = ix * 100 + iy
									if not wand[k] then
										wand[k] = true
										getroffen += 1
									end
								end
							end
						end
					end
				end
			end
			if steht then f(wo .. " ist verdeckt von „" .. d.t.Name .. "“") end
		end
		local anteil = getroffen / (#xs * #ys)
		if anteil < 0.97 then f(string.format("%s hängt halb in der Luft (nur %.0f %% Wand dahinter)", wo, anteil * 100)) end
	end
	return l
end
-- Die alten Zeichen: Wörter und Bilder aus Leuchtstäben an den Wänden, der gemalte Roboterkopf
local ALT: { [string]: boolean } = {}
for _, w in { "24H", "GO!", "ARENA", "BAR", "ROBO", "MAX", "ROBO BAR", "TURBO", "MEGA OIL", "BANG!", "VOLT", "I LOVE BOTS", "MEGA BOX" } do ALT[w] = true end
local function altesZeichen(name: string, o: any): { string }
	local l: { string } = {}
	local function nah(a: number, b: number): boolean return math.abs(a - b) < 0.02 end
	for _, t in o:GetDescendants() do
		if t.ClassName == "TextLabel" and ALT[t.Text] then
			table.insert(l, name .. ": alte Schrift „" .. t.Text .. "“")
		elseif t.Name == "Fassade" and t:IsA("BasePart") then
			local g = t.Size
			if nah(g.X, 3.6) and nah(g.Y, 3.2) then table.insert(l, name .. ": Zeichen aus Leuchtstäben (Herz, Blitz, Krone, Pfeil)")
			elseif nah(g.X, 5) and nah(g.Y, 4.2) then table.insert(l, name .. ": gemalter Roboterkopf") end
		end
	end
	return l
end

-- ---------- 3. An der Wand: was der Maler daraus macht ----------
-- Auf Karten mit vielen Plätzen braucht es viele verschiedene Motive. Solange die Künstler noch malen, helfen Kopien mit anderem Namen aus
local kopien: { any } = {}
local function mitVielen(zahl: number, f: () -> ())
	local l = G.motive()
	local da = #l
	for i = 1, zahl - da do
		if not kopien[i] then
			kopien[i] = table.clone(l[(i - 1) % da + 1])
			kopien[i].n ..= " " .. i
		end
		table.insert(l, kopien[i])
	end
	f()
	while #l > da do table.remove(l) end
end
-- Hängt dasselbe Motiv zweimal in Sichtweite? (Rücken an Rücken an derselben Mauer sieht man nie beide)
local function sichtFehler(name: string, wahl: { any }): { string }
	local l: { string } = {}
	for i, a in wahl do
		for j = 1, i - 1 do
			local b = wahl[j]
			if a.motiv ~= b.motiv then continue end
			local d = b.t.Position - a.t.Position
			if d.Magnitude >= 90 then continue end
			-- Gibt es eine Stelle, die vor beiden Wänden liegt? Bei entgegengesetzten Wänden, die einander den Rücken kehren, keine
			local va, vb = -a.t.CFrame.LookVector, -b.t.CFrame.LookVector
			if va:Dot(vb) < -0.5 and d:Dot(va) < 0.6 and d:Dot(vb) > -0.6 then continue end
			table.insert(l, string.format("%s: „%s“ hängt zweimal, %.0f Studs auseinander", name, a.motiv.n, d.Magnitude))
		end
	end
	return l
end
local ohneLicht = { neon = true, lava = true, cave = true } -- hier leuchtet die Farbe ein wenig
local function wandFehler(name: string, welt: string, traeger: { any }, stufe: number, erwartet: number): { string }
	local l: { string } = {}
	local function f(s: string) table.insert(l, name .. " Stufe " .. stufe .. ": " .. s) end
	local da, teile = 0, 0
	for _, t in traeger do
		local g = nil
		for _, k in t:GetChildren() do
			if k.ClassName ~= "SurfaceGui" then continue end
			if g then f("zwei Bilder auf einem Träger") end
			g = k
		end
		if not g then continue end
		da += 1
		local bild = g:FindFirstChild("Motiv")
		if not bild then f("Bild ohne Motiv") continue end
		local n = #bild:GetChildren()
		teile += n
		if n < 20 or n > G.HOECHST[stufe] then f("„" .. bild.Name .. "“ mit " .. n .. " Teilen") end
		local bb, bh = bild.Size.X.Offset / g.PixelsPerStud, bild.Size.Y.Offset / g.PixelsPerStud
		if bb > t.Size.X + 0.03 or bh > t.Size.Y + 0.03 or math.max(bb / t.Size.X, bh / t.Size.Y) < 0.97 then f(string.format("Bild %.1f×%.1f auf Träger %g×%g", bb, bh, t.Size.X, t.Size.Y)) end
		if g.Face ~= M.Enum.NormalId.Back or g.ZIndexBehavior ~= M.Enum.ZIndexBehavior.Sibling or g.Adornee ~= t then f("falsch aufgehängt") end
		if ohneLicht[welt] then
			if g.LightInfluence >= 0.8 or g.LightInfluence < 0.1 or g.Brightness <= 1 then f("Farbe leuchtet nicht leicht") end
		elseif g.LightInfluence ~= 1 or g.Brightness > 1.01 then f("Farbe leuchtet, statt wie Farbe auf der Wand zu wirken") end
		for _, e in bild:GetDescendants() do
			if e.ClassName == "TextLabel" and e:GetAttribute("Fest") ~= true then f("Schrift ohne „Fest“") end
		end
	end
	if da ~= erwartet then f(da .. " Bilder statt " .. erwartet) end
	if da ~= G.zahl or teile ~= G.teile then f("zählt falsch") end
	return l
end
local function uebrig(): number -- hängt noch irgendwo ein Wandbild?
	local n = 0
	for _, t in workspace:GetDescendants() do
		if t.ClassName == "SurfaceGui" and t.Name == "Graffiti" or t.Name == "Motiv" and t.ClassName == "Frame" and not t:FindFirstAncestorOfClass("SurfaceGui") then n += 1 end
	end
	return n
end
local IMMER = function(): boolean return true end

do
	local orte: { string }, zeichen: { string }, sicht: { string }, malt: { string }, gleich: { string }, farbe: { string } = {}, {}, {}, {}, {}, {}
	local liste: { string }, heute: { string } = {}, {}
	local meistTeile = 0
	local probenOrt: { any }, probenZeichen: { any }, probenSicht: { any }, probenMalt: { any } = {}, {}, {}, {}
	local nK = 0
	for nr = 1, 21 do
		if NUR_KARTEN ~= "" and not string.find("," .. NUR_KARTEN .. ",", "," .. nr .. ",", 1, true) then continue end
		nK += 1
		local m = if nr <= 20 then Karten.bauen(nr) else Karten.bauen(1, D.RAKETENKARTE)
		local o = Karten.ordner
		local welt = o:GetAttribute("Welt")
		local name = m.n .. (if nr == 21 then " (Raketenfeld)" else "")
		for _, s in altesZeichen(name, o) do table.insert(zeichen, s) end
		local traeger = traegerVon(o)
		local alles, raeume = dinge(o), Raum.stellen()
		for _, s in platzFehler(m, welt, traeger, alles, raeume) do table.insert(orte, s) end
		table.insert(liste, name .. " " .. #traeger)
		-- Gegenproben an der ersten Neonkarte
		if welt == "neon" and #probenOrt == 0 and #traeger > 3 then
			local t = traeger[1]
			local cf, gross = t.CFrame, t.Size
			local function mitFehler(such: string, wort: string, an: () -> (), aus: () -> ())
				an()
				table.insert(probenOrt, { such, platzFehler(m, welt, traegerVon(o), dinge(o), raeume), wort })
				aus()
			end
			local kiste = M.inst("Part", "Kiste")
			kiste.Size, kiste.CFrame, kiste.Transparency = V(2, 2, 2), cf * C.new(gross.X * 0.3, -gross.Y * 0.3, 1.8), 0
			mitFehler("Kiste vor dem Bild", "verdeckt von „Kiste“", function() kiste.Parent = o end, function() kiste.Parent = nil end)
			mitFehler("Bild in der Luft", "in der Luft", function() t.CFrame = cf * C.new(0, 0, 6) end, function() t.CFrame = cf end)
			mitFehler("Träger sichtbar", "zu sehen", function() t.Transparency = 0.5 end, function() t.Transparency = 1 end)
			mitFehler("Träger zu groß", "falsche Größe", function() t.Size = V(14, 6, 0.05) end, function() t.Size = gross end)
			local s = nil
			for _, q in raeume do if #q.fenster > 0 and not s then s = q end end
			if s then mitFehler("Bild über einem Fenster", "Fenster", function() t.CFrame = s.b * C.new(s.fenster[1].x, 4, 0.06) end, function() t.CFrame = cf end) end
			mitFehler("zu wenige Plätze", "falsche Zahl", function() for i = 4, #traeger do traeger[i]:SetAttribute("Graffiti", nil) end end, function() for i = 4, #traeger do traeger[i]:SetAttribute("Graffiti", i) end end)
			local schild = M.inst("TextLabel", "TextLabel")
			schild.Text = "24H"
			schild.Parent = t
			table.insert(probenZeichen, { "Schrift „24H“ an der Wand", altesZeichen(name, o), "24H" })
			schild.Parent = nil
			local tafel = M.inst("Part", "Fassade")
			tafel.Size = V(3.6, 3.2, 0.46)
			tafel.Parent = o
			table.insert(probenZeichen, { "Herz aus Leuchtstäben", altesZeichen(name, o), "Leuchtstäben" })
			tafel:Destroy()
		end
		-- dieselbe Karte noch einmal: dieselben Plätze
		if nr % 6 == 2 or NUR_KARTEN ~= "" then
			local vorher = {}
			for i, t in traeger do vorher[i] = { t.Position, t.Size } end
			Karten.bauen(nr <= 20 and nr or 1, if nr == 21 then D.RAKETENKARTE else nil)
			o = Karten.ordner
			traeger = traegerVon(o)
			if #traeger ~= #vorher then table.insert(gleich, name) else
				for i, t in traeger do
					if (t.Position - vorher[i][1]).Magnitude > 0.001 or (t.Size - vorher[i][2]).Magnitude > 0.001 then table.insert(gleich, name) break end
				end
			end
		end
		if not G then continue end
		-- mit den Motiven von heute: nie dasselbe zweimal in Sichtweite
		local jetzt = G.zuordnen(traeger, welt)
		for _, s in sichtFehler(name, jetzt) do table.insert(sicht, s) end
		if #traeger > 0 then table.insert(heute, name .. " " .. math.min(#jetzt, G.BILDER[3]) .. " von " .. #traeger) end
		if #G.motive() >= 12 and #jetzt < math.min(#traeger, 8) then table.insert(malt, name .. ": nur " .. #jetzt .. " Bilder, obwohl es " .. #G.motive() .. " Motive gibt") end
		if #jetzt >= 2 and #probenSicht == 0 then
			local falsch = table.clone(jetzt)
			local a, b = table.clone(jetzt[1]), table.clone(jetzt[2])
			b.motiv = a.motiv
			b.t = { Position = a.t.Position + a.t.CFrame.RightVector * 40, CFrame = a.t.CFrame }
			falsch[1], falsch[2] = a, b
			table.insert(probenSicht, { "zweimal dasselbe an einer Wand", sichtFehler(name, falsch), "zweimal" })
		end
		mitVielen(14, function()
			local wahl, nochmal = G.zuordnen(traeger, welt), G.zuordnen(traeger, welt)
			for _, s in sichtFehler(name, wahl) do table.insert(sicht, s) end
			for i, w in wahl do
				if not nochmal[i] or nochmal[i].motiv ~= w.motiv or nochmal[i].farben ~= w.farben or nochmal[i].t ~= w.t then table.insert(gleich, name .. ": andere Motive") break end
			end
			for _, w in wahl do
				local satz = G.FARBEN[w.farben]
				if not table.find(G.saetze(w.motiv), w.farben) or not satz then table.insert(farbe, name .. ": „" .. w.motiv.n .. "“ in fremden Farben " .. tostring(w.farben)) continue end
				local x, y = satz.haupt, w.t.Color
				if math.sqrt((x.R - y.R) ^ 2 + (x.G - y.G) ^ 2 + (x.B - y.B) ^ 2) < 0.2 then table.insert(farbe, name .. ": „" .. w.motiv.n .. "“ in " .. w.farben .. " ist auf dieser Mauer nicht zu sehen") end
			end
			for stufe = 3, 1, -1 do
				G.alle(traeger, welt, stufe, IMMER)
				for _, s in wandFehler(name, welt, traeger, stufe, math.min(#wahl, ({ 0, 8, 14 })[stufe])) do table.insert(malt, s) end
				meistTeile = math.max(meistTeile, G.teile)
				if stufe == 3 and #traeger > 0 and #probenMalt == 0 then
					local g = traeger[1]:FindFirstChild("Graffiti")
					local px = g.PixelsPerStud
					g.PixelsPerStud = px / 1.5
					table.insert(probenMalt, { "Bild größer als sein Platz", wandFehler(name, welt, traeger, stufe, G.zahl), "auf Träger" })
					g.PixelsPerStud = px
					table.insert(probenMalt, { "ein Bild fehlt", wandFehler(name, welt, traeger, stufe, G.zahl + 1), "Bilder statt" })
				end
			end
			if uebrig() > 0 then table.insert(malt, name .. ": auf „Niedrig“ hängen noch " .. uebrig() .. " Bilder") end
		end)
	end
	doppelt("Alte Zeichen: Auf keiner Karte hängt noch ein Herz, „24H“, „GO!“, „ARENA“ oder ein niedlicher Roboterkopf an der Wand", zeichen, probenZeichen, nK .. " Karten")
	doppelt("Plätze: Zahl je Karte, Größe, frei von Fenstern und Räumen, nichts steht davor, überall Wand dahinter, unsichtbar und durchlässig", if SW then orte else { "server/Spruehwand fehlt, es gibt keine Plätze" }, probenOrt, table.concat(liste, ", "))
	pruefe("Plätze: Dieselbe Karte bekommt jedes Mal dieselben Plätze und dieselben Bilder", SW ~= nil and #gleich == 0, kurz(gleich))
	if G then
		doppelt("Wandbilder: Nie hängt dasselbe Motiv zweimal in Sichtweite", sicht, probenSicht, "mit den heutigen Motiven: " .. table.concat(heute, ", "))
		pruefe("Wandbilder: Farben passen zum Motiv und heben sich von der Mauer ab", #farbe == 0, kurz(farbe))
		doppelt("Wandbilder: „Hoch“ zeigt bis zu 14, „Mittel“ bis zu 8, „Niedrig“ keins; jedes passt auf seinen Platz, in Neon leuchtet die Farbe leicht", malt, probenMalt, "höchstens " .. meistTeile .. " Teile auf einer Karte")
	end
end

-- ---------- 4. Im Spiel: Kartenwechsel, Grafikstufe, kaputte Motive ----------
local function fertig(): boolean
	for _ = 1, 700 do
		if Zier.fertig then return true end
		M.lauf(0.03)
	end
	return false
end
Zier.start()
if G then
	local fehler: { string } = {}
	local function f(s: string) table.insert(fehler, s) end
	local alteFehler = #M.fehler
	mitVielen(14, function()
		for _, nr in { 2, 1, 3 } do
			Lei.stufe = 3
			local m = Karten.bauen(nr)
			Zier.pruefen()
			if not fertig() then f(m.n .. " wird nicht fertig") end
			local traeger = traegerVon(Karten.ordner)
			local hoch = G.zahl
			local soll = #traeger
			if hoch ~= math.min(soll, 14) then f(string.format("%s: %d Bilder für %d Plätze", m.n, hoch, soll)) end
			Lei.stufe = 2
			Zier.pruefen()
			fertig()
			if G.zahl ~= math.min(soll, 8) or uebrig() ~= G.zahl then f(m.n .. ": auf „Mittel“ " .. G.zahl .. " Bilder") end
			Lei.stufe = 1
			Zier.pruefen()
			M.lauf(1)
			if G.zahl ~= 0 or uebrig() ~= 0 then f(m.n .. ": auf „Niedrig“ bleiben " .. uebrig() .. " Bilder hängen") end
			if #traegerVon(Karten.ordner) ~= soll then f(m.n .. ": „Niedrig“ hat die Träger weggeräumt") end
			Lei.stufe = 3
			Zier.pruefen()
			fertig()
			if G.zahl ~= hoch then f(m.n .. ": wieder auf „Hoch“ sind es " .. G.zahl .. " statt " .. hoch) end
			-- Kartenwechsel mitten im Malen: nichts bleibt zurück
			Lei.stufe = 2
			Zier.pruefen()
			M.lauf(0.62)
			Karten.abbauen()
			Zier.pruefen()
			M.lauf(1.5)
			if G.zahl ~= 0 or uebrig() ~= 0 then f(m.n .. ": nach dem Abbau hängen noch " .. uebrig() .. " Bilder") end
		end
	end)
	for i = alteFehler + 1, #M.fehler do f(string.sub(M.fehler[i], 1, 200)) end
	pruefe("Im Spiel: Grafikstufe wechseln, neue Karte (auch mitten im Malen) – immer die richtige Zahl, nichts bleibt zurück", #fehler == 0, if #fehler > 0 then kurz(fehler) else "")
	-- Leistung.luau räumt auf „Niedrig“ alle Fassaden weg: Die Träger müssen bleiben, sonst kämen die Bilder nie wieder
	do
		Lei.start()
		Lei.setze(1) -- so zählt das Menü: 1 = Hoch, 2 = Mittel, 3 = Niedrig
		Karten.bauen(2)
		local vor = #traegerVon(Karten.ordner)
		local function fassaden(): number
			local n = 0
			for _, t in Karten.ordner:GetDescendants() do if t.Name == "Fassade" and not t:GetAttribute("Graffiti") then n += 1 end end
			return n
		end
		local alle = fassaden()
		Lei.setze(3)
		for _ = 1, 400 do RunService.Heartbeat:Fire(1 / 60) end -- weggeräumt wird nach und nach, ein paar Teile je Bild
		local nach, rest = #traegerVon(Karten.ordner), fassaden()
		pruefe("Im Spiel: „Niedrig“ räumt den Wandschmuck weg, die unsichtbaren Träger bleiben für später", vor > 0 and nach == vor and rest < alle * 0.5, string.format("%d Träger vorher, %d nachher; Fassadenteile %d → %d", vor, nach, alle, rest))
		Lei.setze(1)
	end
	-- Abbrechen: weiter() sagt mitten im Malen „halt“
	do
		local m = Karten.bauen(2)
		local traeger = traegerVon(Karten.ordner)
		local n = 0
		mitVielen(14, function()
			G.alle(traeger, "neon", 3, function(): boolean n += 1 return n < 900 end)
		end)
		local halb = 0
		for _, t in traeger do
			local g = t:FindFirstChild("Graffiti")
			if g and #g:FindFirstChild("Motiv"):GetChildren() < 100 then halb += 1 end
		end
		local da = G.zahl
		G.weg()
		pruefe("Im Spiel: Gemalt wird in kleinen Happen; beim Abbrechen bleibt kein halbes Bild hängen", n == 900 and da >= 1 and da < #traeger and halb == 0 and uebrig() == 0 and G.zahl == 0, string.format("%s: nach %d Happen %d Bilder", m.n, n, da))
		-- Ein kaputtes Motiv hält die anderen nicht auf
		local l = G.motive()
		local kaputt = { n = "Kaputt", b = 100, h = 62, farben = "pink", teile = { { "herzchen", 50, 30, 10 } } }
		local warnungen = #M.warnungen
		local vorher, mit, danach = 0, 0, 0
		mitVielen(14, function()
			G.alle(traeger, "neon", 3, IMMER)
			vorher = G.zahl
			for _ = 1, 40 do table.insert(l, 1, kaputt) end -- 40 Lose: So kommt es sicher an eine Wand, egal wie die Würfel fallen
			G.alle(traeger, "neon", 3, IMMER)
			mit = G.zahl
			G.alle(traeger, "neon", 3, IMMER)
			danach = G.zahl
			for _ = 1, 40 do table.remove(l, 1) end
		end)
		G.weg()
		local gemeldet = 0
		for i = warnungen + 1, #M.warnungen do if string.find(M.warnungen[i], "Kaputt", 1, true) then gemeldet += 1 end end
		pruefe("Im Spiel: Ein kaputtes Motiv wird einmal gemeldet und hält die anderen nicht auf", mit < vorher and mit >= vorher - 5 and danach == vorher and gemeldet == 1, string.format("%d Bilder, mit dem kaputten %d, danach %d, %d Meldung", vorher, mit, danach, gemeldet))
	end
end

-- ---------- 5. Die Leuchttafeln ----------
local GROESSEN = { { 15.7, 4.2 }, { 18.2, 4.2 }, { 9, 1.8 }, { 5.5, 1.8 }, { 3, 3.2 }, { 2.3, 2.2 }, { 2, 3.5 }, { 5, 7.7 } }
local meistTafel = 0
local function tafelFehler(nummern: number, sekunden: number): { string }
	local l: { string } = {}
	for _, gr in GROESSEN do
		for nr = 1, nummern do
			local p = M.inst("Part", "Tafel")
			p.Size, p.CFrame = V(gr[1], gr[2], 0.2), C.new(0, 10, 0)
			local function f(s: string) table.insert(l, string.format("Tafel %g×%g Nr. %d %s", gr[1], gr[2], nr, s)) end
			local ok, g, takt = pcall(Tafel.haengen, p, nr, p, nil)
			if not ok then f("geht nicht: " .. tostring(g)) continue end
			local texte = {}
			for _, e in g:GetDescendants() do
				if e.ClassName == "TextLabel" then
					table.insert(texte, e)
					if e:GetAttribute("Fest") ~= true then f("Schrift ohne „Fest“") end
				end
			end
			if G and #G.motive() > 0 and not g:FindFirstChild("Motiv", true) then f("ohne gesprühtes Motiv") end
			local ganz, zerfallen, stoerung = 0, 0, 0
			for i = 0, math.floor(sekunden * 20) do
				local lief, warum = pcall(takt, i / 20)
				if not lief then f("Takt bricht ab: " .. tostring(warum)) break end
				local steht, bricht = false, false
				for _, e in texte do
					local t = e.Text
					if string.find(t, "^ERR %w%w$") then continue end
					if ERLAUBT[t] then steht = true elseif string.find(t, "[#/%%&!%?%+=%*]") and not string.find(t, "%d") then bricht = true else f("sagt „" .. t .. "“") break end
				end
				if steht then ganz += 1 end
				if bricht then zerfallen += 1 end
				local offen = 0
				for _, e in g:GetChildren()[1]:GetChildren() do if e.ClassName == "Frame" and e.ZIndex == 15 and e.Visible then offen += 1 end end -- die Störstreifen
				if offen > 0 then stoerung += 1 end
				if #l > 6 then break end
			end
			if ganz < sekunden * 20 * 0.4 then f("zeigt sein Wort zu selten (" .. ganz .. "-mal)") end
			if zerfallen == 0 or stoerung == 0 then f("reißt nie auf") end
			if stoerung > sekunden * 20 * 0.25 then f("flackert zu viel") end
			local n = 0
			for _, e in g:GetDescendants() do if e:IsA("GuiObject") then n += 1 end end
			meistTafel = math.max(meistTafel, n)
			if n > 150 then f("hat " .. n .. " Teile") end
			p:Destroy()
			if #l > 12 then return l end
		end
	end
	return l
end
do
	local fehler = tafelFehler(if G then 10 else 8, 10)
	local proben = {}
	if G then
		local s = Tafel.LISTE[1]
		local alt = s[1]
		s[1] = "I LOVE BOTS"
		table.insert(proben, { "altes Wort „I LOVE BOTS“", tafelFehler(1, 5), "sagt" })
		s[1] = "24H"
		table.insert(proben, { "altes Wort „24H“", tafelFehler(1, 5), "sagt" })
		s[1] = alt
		local malen = G.malen
		G.malen = function() return nil, 0 end -- der Maler liefert nichts
		table.insert(proben, { "Tafel ohne Motiv", tafelFehler(1, 5), "ohne gesprühtes Motiv" })
		G.malen = malen
		local haengen = Tafel.haengen
		Tafel.haengen = function(...) return haengen(...), function() end end -- der Takt tut nichts
		table.insert(proben, { "Tafel steht still", tafelFehler(1, 5), "reißt nie auf" })
		Tafel.haengen = haengen
	end
	doppelt("Leuchttafeln: dunkler Bildschirm mit gesprühtem Motiv, das Wort zerfällt und rastet wieder ein; keine alten Wörter, jede Größe geht", fehler, proben, #GROESSEN .. " Größen, höchstens " .. meistTafel .. " Teile")
end
do
	-- Eine Neonkarte auf „Hoch“: So viel hängt höchstens gleichzeitig
	local cam = workspace.CurrentCamera
	local schlimm: { string }, zeile = {}, ""
	for _, nr in { 2, 16 } do
		Lei.stufe = 3
		local m = Karten.bauen(nr)
		cam.CFrame = M.CFrame.lookAt(V(-6, 7, 22), V(-60, 8, -120))
		cam.Focus = M.CFrame.new(-6, 7, 22)
		Zier.pruefen()
		if not fertig() then table.insert(schlimm, m.n .. " wird nicht fertig") end
		for _ = 1, 60 do RunService.Heartbeat:Fire(0.4) end
		local an, teile = 0, 0
		for _, t in Karten.ordner:GetDescendants() do
			if t.ClassName == "SurfaceGui" and t.Name == "Leuchttafel" and t.Enabled ~= false then
				an += 1
				for _, e in t:GetDescendants() do
					if e:IsA("GuiObject") then teile += 1 end
					if e.ClassName == "TextLabel" and ALT[e.Text] then table.insert(schlimm, m.n .. ": Tafel sagt „" .. e.Text .. "“") end
				end
			end
		end
		if an < 5 or an > Zier.TAFELN[3] then table.insert(schlimm, m.n .. ": " .. an .. " Tafeln an") end
		if teile + (if G then G.teile else 0) > 7000 then table.insert(schlimm, m.n .. ": zu viele Flächen auf einmal") end
		zeile ..= (if zeile == "" then "" else ", ") .. string.format("%s %d Tafeln mit %d Teilen, %d Wandbilder mit %d", m.n, an, teile, if G then G.zahl else 0, if G then G.teile else 0)
	end
	Karten.abbauen()
	Zier.pruefen()
	pruefe("Neonkarten auf „Hoch“: Tafeln und Wandbilder zusammen bleiben im Rahmen, nirgends ein altes Wort", #schlimm == 0, if #schlimm > 0 then kurz(schlimm) else zeile)
end
pruefe("Nichts benutzt, was echtes Roblox ablehnt (Eigenschaft, Wert, Klasse, Enum)", #M.verboten == 0, if #M.verboten > 0 then #M.verboten .. "x, z. B. " .. table.concat(M.verboten, " | ", 1, math.min(3, #M.verboten)) else "")
print(gut .. " Graffiti-Prüfungen bestanden, " .. schlecht .. " fehlgeschlagen")
if schlecht > 0 then error("FEHLER in der Graffiti-Prüfung") end
