-- Zeichen-Prüfungen (Aufruf: tests/zeichen.sh)
-- Teil 1 baut jede Karte, das Raketenfeld und die Lobby und sucht nach den schlichten Zeichen, die es bis zum 23.12. gab.
-- Teil 2 prüft die gesprühten Bestien, die an ihre Stelle getreten sind: richtiges Tier beim richtigen Team, nichts verdeckt, je Grafikstufe die richtige Zahl, alles räumt sich weg.
local gut, schlecht = 0, 0
local function pruefe(n: string, ok: boolean, mehr: string?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. n .. (if mehr and mehr ~= "" then "  (" .. mehr .. ")" else ""))
end
local function kurz(l: { string }): string
	return #l .. ": " .. table.concat(l, "; ", 1, math.min(#l, 5))
end
local D = holen("shared/Daten")
local Karten = holen("server/Karten")
local RK = holen("server/Raketen")
local function gewaehlt(nr: number): boolean
	return NUR_KARTEN == "" or string.find("," .. NUR_KARTEN .. ",", "," .. nr .. ",", 1, true) ~= nil
end
local function feldBauen()
	if not workspace:FindFirstChild("Effekte") then
		local o = M.inst("Folder", "Effekte")
		o.Parent = workspace
	end
	Karten.bauen(1, D.RAKETENKARTE)
	RK.aufbauen(2, M.jetzt() + 700, 720)
end

if TEIL ~= 2 then
	-- ---------- 1. Keine schlichten Zeichen mehr ----------
	-- So hießen die Teile, aus denen sie gebaut waren …
	local TEILE = {}
	for _, n in { "Pfeil", "Pfeilkopf", "Leitpfeil", "Teamwinkel", "Zeichen", "Landezeichen", "Mittelstrahl", "Mittelscheibe", "Bluetenblatt", "Bluetenmitte", "Sonnenscheibe", "Bildschrift" } do TEILE[n] = true end
	-- … und das stand an den Wänden. Eine nackte Nummer (auch zwei Ziffern wie die einer bekannten Hassgruppe) hängt nirgends mehr
	local WORTE = {}
	for _, n in { "24H", "GO!", "ARENA", "BAR", "ROBO", "MAX", "LUNA", "BLECH-COLA", "ROBO-PIZZA", "BLD 12", "DOCK 3", "PIER 9", "M-1", "M-4", "A3", "B7", "C9", "HERZ", "VOLT" } do WORTE[n] = true end
	local BILDZEICHEN = { "►", "→", "➜", "↑", "↓", "▲", "▼", "◄", "⚡", "♥", "❤", "★", "◆", "✓", "●", "⚙", "✚", "☢", "☠", "🔋", "⚠" }
	local function altesZeichen(wurzel: any, wo: string): { string }
		local l = {}
		for _, t in wurzel:GetDescendants() do
			if TEILE[t.Name] then table.insert(l, wo .. ": " .. t.Name) end
			if t.ClassName == "TextLabel" and type(t.Text) == "string" then
				local s = t.Text
				if WORTE[s] or string.match(s, "^%d%d+$") then table.insert(l, wo .. ": Schrift „" .. s .. "“") end
				for _, z in BILDZEICHEN do
					if string.find(s, z, 1, true) then table.insert(l, wo .. ": Zeichen " .. z .. " in „" .. s .. "“") end
				end
			end
		end
		return l
	end
	-- „Schrift“, Schilder und Warnstreifen aus geraden Balken sahen nach einfacher Programmierung aus: Es sind jetzt Hiebe, Klingen, Augen und Zähne (Keile)
	local SCHRIFT = {}
	for _, n in { "Tafelschrift", "Dachschrift", "Laufschrift", "Reklameschrift", "Frachtschild", "Containerschild", "Warnstreifen", "Wandteppich" } do SCHRIFT[n] = true end
	local balken: { string }, hiebe = {}, 0
	local function balkenSuchen(wurzel: any, wo: string)
		for _, t in wurzel:GetDescendants() do
			if not SCHRIFT[t.Name] then continue end
			if t.Shape == M.Enum.PartType.Wedge then hiebe += 1 else table.insert(balken, wo .. ": " .. t.Name) end
		end
	end
	local funde: { string }, karten, teile = {}, 0, 0
	for nr = 1, 20 do
		if not gewaehlt(nr) then continue end
		local m = Karten.bauen(nr)
		karten += 1
		teile += #Karten.ordner:GetDescendants()
		for _, s in altesZeichen(Karten.ordner, m.n) do table.insert(funde, s) end
		balkenSuchen(Karten.ordner, m.n)
		Karten.abbauen()
	end
	feldBauen()
	for _, s in altesZeichen(Karten.ordner, "Raketenfeld") do table.insert(funde, s) end
	holen("server/Lobby").bauen()
	local lobby = workspace.Lobby
	for _, s in altesZeichen(lobby, "Lobby") do table.insert(funde, s) end
	balkenSuchen(lobby, "Lobby")
	pruefe("Keine Schilder aus schlichten Balken mehr: Was auf Tafeln, Dächern, Kisten und Containern steht, ist ein Hieb, ein Auge oder ein Zahn", #balken == 0 and (hiebe > 0 or NUR_KARTEN ~= ""), if #balken > 0 then kurz(balken) else hiebe .. " Hiebe, Augen und Zähne")
	-- Die schwarze Tafel der Neonwelt: Früher lagen darauf fünf gelbe Balken, jetzt lauert dort ein Gesicht (gleich viele Teile, gleich viele Würfe)
	do
		local FA = holen("server/Fassade")
		local alle = FA.BILDER.neon
		local nurdas = table.clone(alle[3])
		nurdas.tief, nurdas.breit = nil, 6
		FA.BILDER.neon = { nurdas }
		local keile, gelb, stueck, wuerfe, schlecht = 0, 0, 0, 0, ""
		for v = 1, 4 do
			local k, n = 0, 0
			local s = v * 104729
			local function z() s = (s * 16807) % 2147483647 wuerfe += 1 return s / 2147483647 end
			FA.bauen(function(name: string, form: any, size: any, cf: any, farbe: any, mat: any, eltern: any): any
				local p = M.inst("Part", name)
				if form then p.Shape = form end
				p.Size, p.CFrame, p.Color, p.Material = size, cf, farbe, mat
				n += 1
				if mat == M.Enum.Material.Neon then
					if form == M.Enum.PartType.Wedge then k += 1 end
					if farbe.R > 0.9 and farbe.G > 0.6 and farbe.B < 0.5 then gelb += 1 end
				end
				return p
			end, { w = 40, h = 40, parts = { { 16, 19, 8, 1, 0, 6 } } }, "neon", M.Color3.fromRGB(255, 60, 60), z, function() return 0 end, {})
			if k < 4 then schlecht ..= v .. " " end
			keile += k
			stueck += n
		end
		FA.BILDER.neon = alle
		pruefe("Neonwelt, schwarze Tafel: ein Gesicht aus Augen und Reißzähnen statt gelber Balken, nicht teurer als vorher", schlecht == "" and gelb == 0 and stueck <= 48, keile .. " Zacken, " .. gelb .. " gelbe Teile, " .. stueck .. " Teile, " .. wuerfe .. " Würfe")
	end
	pruefe("Kein Pfeil, kein Blitz, kein Herz, keine Nummer und keine Zielscheibe mehr: alle Karten, Raketenfeld und Lobby", #funde == 0, if #funde > 0 then kurz(funde) else karten .. " Karten, " .. teile .. " Teile durchgesehen")
	-- Gegenprobe: Ein altes Teil, eine Nummer und ein Bildzeichen fallen auf
	local p = M.inst("Part", "Leitpfeil") p.Parent = lobby
	local q = M.inst("TextLabel", "Schrift") q.Text = "07" q.Parent = lobby
	local r = M.inst("TextLabel", "Schrift") r.Text = "Los ►" r.Parent = lobby
	local n = #altesZeichen(lobby, "Probe")
	pruefe("Gegenprobe: ein untergeschobener Pfeil, eine Nummer und ein Bildzeichen werden gefunden", n == #altesZeichen(lobby, "Probe") and n >= 3, n .. " gefunden")
end

if TEIL ~= 1 then
	-- ---------- Tasten, Lebensanzeige und Belohnungen sind Zeichnungen ----------
	do (function()
		if not game:GetService("Players").LocalPlayer then M.spieler("Probe", 1, true) end
		local Glas: any, W: any, Hud: any = holen("client/Glas"), holen("client/Werk"), holen("client/Hud")
		local gui = M.inst("ScreenGui", "Zeichenprobe")
		gui.Parent = workspace
		local WEISS, TINTE = M.Color3.new(1, 1, 1), M.Color3.fromRGB(20, 26, 40)
		-- Jede Taste: eine Zeichnung aus vielen Teilen, mit Aussparungen in der Gegenfarbe. Die alten Zeichen (Pfeil, Winkel, Haus, Punkt im Kreis) hatten zwei bis fünf Balken in einer Farbe
		local arm: { string }, flau: { string }, gleich: { string }, zahl = {}, {}, {}, 0
		local muster: { [string]: string } = {}
		local flach: { string } = {}
		for art in Glas.ZEICHEN do
			local s = Glas.symbol(gui, art, 40, WEISS, 3)
			local n, loecher, spitzen, l = 0, 0, 0, {}
			for _, f in s:GetDescendants() do
				if f.ClassName ~= "Frame" then continue end
				n += 1
				if f.Name == "Loch" then loecher += 1 end
				if f.Name == "Spitze" then spitzen += 1 end
				table.insert(l, string.format("%.2f/%.2f/%.2f/%.2f", f.Position.X.Scale, f.Position.Y.Scale, f.Size.X.Scale, f.Size.Y.Scale))
			end
			zahl += 1
			-- Tiefe: Hauptteile haben Licht und eine Umrisslinie; dazu eine Schattenseite oder Glut. Glut bleibt auch auf der weißen Taste glühend
			local licht, ton = 0, 0
			for _, f in s:GetDescendants() do
				if f.Name == "Umriss" and f.Parent:FindFirstChildOfClass("UIGradient") then licht += 1 end
				if f.Name == "Glut" or f.Name == "Schatten" then ton += 1 end
			end
			if ton == 0 or licht == 0 and art ~= "zielen" or n > 40 then table.insert(flach, art) end
			if art ~= "welt" and (n < 8 or loecher + spitzen == 0) then table.insert(arm, art .. " (" .. n .. " Teile)") end
			local m = table.concat(l, " ")
			if muster[m] then table.insert(gleich, art .. " = " .. muster[m]) end
			muster[m] = art
			-- eingeschaltet (weiße Taste): Die Zeichnung wird dunkel, ihre Aussparungen hell
			Glas.faerben(s, TINTE)
			for _, f in s:GetDescendants() do
				if f.ClassName == "Frame" and f.BackgroundTransparency < 1 then
					local c = f.BackgroundColor3
					local hell = c.R + c.G + c.B > 1.5
					if hell ~= (f.Name == "Loch") then
						table.insert(flau, art)
						break
					end
				end
			end
		end
		pruefe("Handy-Tasten: Jedes Zeichen ist eine richtige Zeichnung (mindestens 8 Teile, Aussparungen oder Spitzen), keines doppelt", zahl >= 12 and #arm == 0 and #gleich == 0,
			zahl .. " Zeichen" .. (if #arm > 0 then ", zu schlicht: " .. table.concat(arm, ", ") else "") .. (if #gleich > 0 then ", gleich: " .. table.concat(gleich, ", ") else ""))
		pruefe("Handy-Tasten: Auf der eingeschalteten, weißen Taste ist die Zeichnung dunkel und ihre Aussparungen sind hell", #flau == 0, table.concat(flau, ", "))

		pruefe("Handy-Tasten: Jedes Zeichen hat Tiefe (Licht von oben links, Umrisslinie, Schattenseite oder Glut) und bleibt sparsam (höchstens 40 Rahmen)", #flach == 0, table.concat(flach, ", "))
		do
			local b = M.inst("TextButton", "Probe") b.Parent = gui
			Glas.taste(b, "laden", "LADEN")
			Glas.groesse(b, 40)
			local s = b:FindFirstChild("Symbol")
			local g = if s then s.Size.X.Offset else 0
			pruefe("Handy-Tasten: Das Zeichen füllt auch die kleine Taste (40 Punkte) mindestens zur Hälfte", g >= 20, g .. " von 40")
			b:Destroy()
		end
		-- Kein Auge aus zwei gekreuzten Strichen mehr, auch nicht beim zerstörten Kopf
		do
			local kreuze = 0
			for _, a in Glas.ZEICHEN.kopf do for _, b in Glas.ZEICHEN.kopf do
				if a ~= b and a[1] == "x" and b[1] == "x" and a[2] == b[2] and a[3] == b[3] and math.abs((a[6] or 0) - (b[6] or 0)) == 90 then kreuze += 1 end
			end end
			pruefe("Lebensanzeige: Der kaputte Kopf hat kein Auge aus einem Kreuz, sondern hängende Lider und abgeplatztes Blech", kreuze == 0, kreuze // 2 .. " Kreuze")
		end

		-- Das Gesicht neben dem Lebensbalken nimmt Schaden
		local hud = M.inst("Frame", "Anzeige")
		hud.Size = M.UDim2.fromScale(1, 1)
		hud.Parent = gui
		local ging = pcall(Hud.bauen, hud)
		local s: any = nil
		for _, f in hud:GetDescendants() do
			if f.Name == "Symbol" and f:GetAttribute("Art") == "kopf" then s = f end
		end
		local function bild(hp: number): (number?, number, string)
			Hud.leben(hp, 100)
			local n, l = 0, {}
			for _, f in if s then s:GetChildren() else {} do
				if f.Name == "Loch" and f.Visible then
					n += 1
					table.insert(l, string.format("%.2f/%.2f/%.0f", f.Position.X.Scale, f.Position.Y.Scale, f.Rotation))
				end
			end
			return if s then s:GetAttribute("Stufe") else nil, n, table.concat(l, " ")
		end
		local a, na, ba = bild(100)
		local b, nb, bb = bild(50)
		local c, nc, bc = bild(20)
		local d, nd, bd = bild(0)
		local e, _, be = bild(100)
		pruefe("Lebensanzeige: Statt eines Herzens schaut der eigene Roboter heraus und nimmt sichtbar Schaden (Riss, ein Auge aus, zerstört), nach dem Heilen ist er wieder heil",
			ging and s ~= nil and a == 0 and b == 1 and c == 2 and d == 3 and e == 0 and na < nb and ba ~= bb and bb ~= bc and bc ~= bd and be == ba,
			string.format("Stufen %s %s %s %s %s, Aussparungen %d %d %d %d", tostring(a), tostring(b), tostring(c), tostring(d), tostring(e), na, nb, nc, nd))

		-- Belohnungsbilder: gezeichnet, ohne einen einzigen Buchstaben
		local schrift: { string }, duenn: { string } = {}, {}
		for _, art in { "c", "gem", "tok", "schloss", "paket", "schaedel", "auftrag" } do
			local k = W.wert(gui, art, 3, 0.8)
			local n = 0
			for _, x in k:GetDescendants() do
				if x.ClassName == "TextLabel" then table.insert(schrift, art) end
				if x.ClassName == "Frame" then n += 1 end
			end
			if n < (if art == "gem" then 5 else 9) then table.insert(duenn, art .. " (" .. n .. ")") end
		end
		pruefe("Belohnungen: Münze, Juwel, Erkennungsmarke, Schloss, Panzerkiste, Blechschädel und Steckbrief sind gezeichnet, keines ist ein Schriftzeichen", #schrift == 0 and #duenn == 0,
			"Schrift: " .. table.concat(schrift, ", ") .. " | zu dünn: " .. table.concat(duenn, ", "))
		-- Juwel mit Schliff, Schloss mit Glut im Schlüsselloch, Ziel der Schuss-Vorschau ist ein Schädel statt einer Scheibe mit Punkt
		do
			local function zahl(art: string): number
				local n = 0
				for _, x in W.wert(gui, art, 3, 0.8):GetDescendants() do if x.ClassName == "Frame" then n += 1 end end
				return n
			end
			local feld = M.inst("Frame", "Feld") feld.Parent = gui
			W.schuss(feld, { WEISS }, nil, 3, true)
			local ziel = nil
			for _, x in feld:GetDescendants() do if x.Name == "Scheibe" then ziel = x end end
			local gem, schloss = zahl("gem"), zahl("schloss")
			pruefe("Belohnungen: Juwel und Schloss haben Einzelheiten, die Schuss-Vorschau zielt auf einen Blechschädel", gem >= 12 and schloss >= 14 and ziel ~= nil and ziel:FindFirstChild("Wert_schaedel") ~= nil,
				"Juwel " .. gem .. ", Schloss " .. schloss .. " Flächen, Ziel " .. (if ziel and ziel:FindFirstChild("Wert_schaedel") then "Schädel" else "Scheibe"))
		end
		-- Juwel: groß mit vielen Schliff-Flächen in vielen Tönen, klein (Preise, Pass) sparsam; nichts ragt aus dem Kasten, keine Fläche liegt über der Beschriftung
		do
			local function juwel(b: number, h: number): (number, number, number, number)
				local kasten = M.inst("Frame", "Kasten") kasten.Size = M.UDim2.fromOffset(b, h) kasten.Parent = gui
				local n, hoch, raus, toene, anzahl = 0, 0, 0, {} :: { [string]: boolean }, 0
				for _, x in W.wert(kasten, "gem", 3, 1):GetDescendants() do
					if x.ClassName == "Frame" and x.Name ~= "Schein" then
						n += 1
						hoch = math.max(hoch, x.ZIndex - 3)
						local w, p, g = math.rad(x.Rotation), x.Position, x.Size
						local hb = (math.abs(math.cos(w)) * g.X.Scale + math.abs(math.sin(w)) * g.Y.Scale) / 2
						if p.X.Scale - hb < -0.12 or p.X.Scale + hb > 1.12 then raus += 1 end
						local c = x.BackgroundColor3
						local k = string.format("%.2f %.2f %.2f", c.R, c.G, c.B)
						if not toene[k] then toene[k] = true anzahl += 1 end
					end
				end
				return n, hoch, raus, anzahl
			end
			local gross, hoch, raus, toene = juwel(120, 120)
			local klein = juwel(24, 24)
			local pass = juwel(90, 34)
			pruefe("Juwel: groß mindestens 60 Flächen in 20 Farbtönen, klein höchstens 45, nichts ragt weit heraus oder über die Beschriftung", gross >= 60 and toene >= 20 and klein <= 45 and klein >= 25 and pass == klein and hoch <= 3 and raus == 0,
				string.format("groß %d, Töne %d, klein %d, Pass %d, Ebene %d, draußen %d", gross, toene, klein, pass, hoch, raus))
		end
		gui:Destroy()
	end)() end
	-- ---------- 2. Die Bestien ----------
	local Lei = holen("client/Leistung")
	local Zier = holen("client/Zierwerk")
	local da, Wappen = pcall(holen, "client/Wappen")
	if not da or not Wappen.TEAM then
		pruefe("Es gibt gesprühte Bestien für die Teams", false, "client/Wappen fehlt")
		print(gut .. " Zeichen-Prüfungen bestanden, " .. schlecht .. " fehlgeschlagen")
		error("FEHLER in der Zeichen-Prüfung")
	end
	local ROT, BLAU = "Drache rot", "Haimaul eis"
	pruefe("Team Rot hat den Drachen, Team Blau den Hai", Wappen.TEAM[1].motiv .. " " .. Wappen.TEAM[1].farben == ROT and Wappen.TEAM[2].motiv .. " " .. Wappen.TEAM[2].farben == BLAU)
	local cam = workspace.CurrentCamera
	Lei.setze(1)
	local function warte(f: () -> boolean, sek: number): boolean
		for _ = 1, math.ceil(sek / 0.03) do
			M.lauf(0.03)
			if f() then return true end
		end
		return false
	end
	local function motive(wurzel: any): { any } -- alle gesprühten Wappen darunter
		local l = {}
		for _, g in wurzel:GetDescendants() do
			if g.ClassName == "SurfaceGui" and g.Name == "Wappen" then table.insert(l, g) end
		end
		return l
	end

	-- Teamseiten: genau zwei Tiere, links das rote, rechts das blaue, flach über dem Boden, kaum etwas steht darauf
	local seiten, banner, riesen, stufen, weg = {}, {}, {}, {}, {}
	local zahl = { tiere = 0, banner = 0, riesen = 0, meist = 0 }
	for _, nr in { 2, 5, 9, 16, 18, 20 } do
		if not gewaehlt(nr) then continue end
		local m = Karten.bauen(nr)
		local o = Karten.ordner
		local W, H = o:GetAttribute("Breite"), o:GetAttribute("Tiefe")
		cam.CFrame = M.CFrame.new(0, 8, 0)
		Lei.stufe = 3
		Zier.pruefen()
		if not warte(function() return Zier.fertig end, 40) then table.insert(seiten, m.n .. " wird nicht fertig") continue end
		local ordner = workspace:FindFirstChild("Zierwerk")
		local links, rechts = 0, 0
		local fest = {}
		for _, t in o:GetDescendants() do
			if t:IsA("BasePart") and t.CanCollide ~= false and t.Name ~= "Boden" and t.Name ~= "Mauer" and t.Position.Y - t.Size.Y / 2 < 3 and t.Size.X < 60 and t.Size.Z < 60 then table.insert(fest, t) end
		end
		for _, t in ordner:GetDescendants() do
			if t.Name ~= "Wappenboden" then continue end
			local g = t:FindFirstChild("Wappen")
			local p, s = t.Position, t.Size
			local wo = string.format("%s bei %.0f/%.0f", m.n, p.X, p.Z)
			if not g then table.insert(seiten, wo .. " ohne Bild") continue end
			zahl.tiere += 1
			local motiv = g:GetAttribute("Motiv")
			if p.X < 0 then links += 1 else rechts += 1 end
			if motiv ~= (if p.X < 0 then ROT else BLAU) then table.insert(seiten, wo .. " trägt „" .. tostring(motiv) .. "“") end
			if math.abs(p.X) < W / 2 - 40 or math.abs(p.X) + s.X / 2 > W / 2 - 1 or math.abs(p.Z) + s.Z / 2 > H / 2 - 1 then table.insert(seiten, wo .. " liegt nicht vor der Mauer des Teams") end
			if p.Y + s.Y / 2 < 0.2 or p.Y + s.Y / 2 > 0.3 then table.insert(seiten, string.format("%s liegt auf Höhe %.2f", wo, p.Y + s.Y / 2)) end
			if t.CanCollide ~= false or t.CanQuery ~= false or t.Anchored ~= true or t.Transparency ~= 1 then table.insert(seiten, wo .. ": der Träger ist zu sehen oder zu spüren") end
			-- unabhängig nachgemessen: 40 × 40 Punkte, darüber soll nichts Festes stehen (Wände, Kisten, Fässer, Baumstämme)
			local nah = {}
			for _, q in fest do
				local w = q.Position - p
				if math.sqrt(w.X * w.X + w.Z * w.Z) < s.Magnitude / 2 + q.Size.Magnitude / 2 then table.insert(nah, q) end
			end
			local zu, alle = 0, 0
			for i = 1, 40 do
				for k = 1, 40 do
					local x, z = p.X + (i - 20.5) / 40 * s.X, p.Z + (k - 20.5) / 40 * s.Z
					alle += 1
					local belegt = false
					for _, q in nah do
						for _, y in { 0.6, 1.6, 2.6 } do
							local v = q.CFrame:PointToObjectSpace(M.Vector3.new(x, y, z))
							if math.abs(v.X) < q.Size.X / 2 and math.abs(v.Y) < q.Size.Y / 2 and math.abs(v.Z) < q.Size.Z / 2 then belegt = true break end
						end
						if belegt then break end
					end
					if belegt then zu += 1 end
				end
			end
			zahl.meist = math.max(zahl.meist, zu / alle)
			if zu / alle > 0.05 then table.insert(seiten, string.format("%s: %.0f %% verdeckt", wo, zu / alle * 100)) end
		end
		if links ~= 1 or rechts ~= 1 then table.insert(seiten, string.format("%s: %d links, %d rechts", m.n, links, rechts)) end
		-- Kriegsbanner im Eis und Riesenbilder an den Hochhäusern der Neonstadt
		local stoffe, tuerme = {}, {}
		for _, t in o:GetDescendants() do
			if t:IsA("BasePart") and t:GetAttribute("Wappen") then table.insert(stoffe, t) end
			if t.Name == "Grossbild" then table.insert(tuerme, t) end
		end
		local function bemalt(l: { any }): number
			local n = 0
			for _, t in l do if t:FindFirstChild("Wappen") then n += 1 end end
			return n
		end
		local nB = bemalt(stoffe)
		zahl.banner += nB
		if nB ~= math.min(#stoffe, Zier.BANNER[3]) then table.insert(banner, string.format("%s: %d von %d Bannern auf Hoch", m.n, nB, #stoffe)) end
		if o:GetAttribute("Welt") == "ice" and #stoffe == 0 then table.insert(banner, m.n .. " ohne Kriegsbanner") end
		if o:GetAttribute("Welt") == "neon" and #tuerme < 2 then table.insert(riesen, m.n .. ": " .. #tuerme .. " Hochhäuser mit Bild") end
		for _, t in tuerme do
			local g = t:FindFirstChild("Wappen")
			zahl.riesen += 1
			if not g then table.insert(riesen, m.n .. ": Hochhaus ohne Tier") continue end
			if g:GetAttribute("Motiv") ~= (if t.Position.X < 0 then ROT else BLAU) then table.insert(riesen, m.n .. ": falsches Tier am Hochhaus „" .. tostring(g:GetAttribute("Motiv")) .. "“") end
			-- Das Bild muss zur Arena zeigen, sonst sieht es niemand
			local vor = (t.CFrame * M.CFrame.new(t.Size.X / 2 + 1, 0, 0)).Position
			if g.Face ~= M.Enum.NormalId.Right or math.abs(vor.X) > math.abs(t.Position.X) then table.insert(riesen, m.n .. ": Bild zeigt von der Arena weg") end
			-- … und es darf kein anderes Hochhaus davor oder darin stehen
			for _, h in o:GetDescendants() do
				if h.Name ~= "Hochhaus" then continue end
				local l = t.CFrame:PointToObjectSpace(h.Position)
				local r = h.Size.X / 2 + h.Size.Z / 2 -- grob: gedreht
				local vorn = l.X + math.min(h.Size.X, h.Size.Z) / 2
				if vorn > t.Size.X / 2 and l.X < 30 and math.abs(l.Z) < t.Size.Z / 2 + r * 0.5 and math.abs(l.Y) < (t.Size.Y + h.Size.Y) / 2 then table.insert(riesen, m.n .. ": ein Haus steht vor dem Tier") break end
			end
		end
		-- Mittel: weniger Banner. Niedrig: gar nichts. Danach Hoch: alles wieder da, nichts doppelt
		Lei.stufe = 2
		Zier.pruefen()
		warte(function() return Zier.fertig end, 40)
		if bemalt(stoffe) ~= math.min(#stoffe, Zier.BANNER[2]) then table.insert(stufen, m.n .. ": " .. bemalt(stoffe) .. " Banner auf Mittel") end
		Lei.stufe = 1
		Zier.pruefen()
		M.lauf(0.6)
		local rest = #motive(workspace)
		if rest > 0 then table.insert(stufen, m.n .. ": " .. rest .. " Bilder auf Niedrig") end
		Lei.stufe = 3
		Zier.pruefen()
		warte(function() return Zier.fertig end, 40)
		local soll = 2 + math.min(#stoffe, Zier.BANNER[3]) + #tuerme
		if #motive(workspace) ~= soll then table.insert(stufen, string.format("%s: %d statt %d Bilder, zurück auf Hoch", m.n, #motive(workspace), soll)) end
		Karten.abbauen()
		Zier.pruefen()
		M.lauf(1)
		if #motive(workspace) > 0 then table.insert(weg, m.n .. ": " .. #motive(workspace) .. " Bilder nach dem Abbau") end
	end
	pruefe("Teamseiten: links liegt der rote Drache, rechts der blaue Hai, frei vor der eigenen Mauer", #seiten == 0 and zahl.tiere > 0, if #seiten > 0 then kurz(seiten) else string.format("%d Tiere, höchstens %.0f %% verdeckt", zahl.tiere, zahl.meist * 100))
	pruefe("Eis: Auf den Kriegsbannern ist der Wolf", #banner == 0 and (zahl.banner > 0 or NUR_KARTEN ~= ""), if #banner > 0 then kurz(banner) else zahl.banner .. " Banner")
	pruefe("Neonstadt: Die Hochhäuser zeigen das Tier ihres Teams, zur Arena hin", #riesen == 0 and (zahl.riesen > 0 or NUR_KARTEN ~= ""), if #riesen > 0 then kurz(riesen) else zahl.riesen .. " Hochhäuser")
	pruefe("Je Grafikstufe die richtige Zahl, auf „Niedrig“ keins, beim Umschalten nichts doppelt", #stufen == 0, if #stufen > 0 then kurz(stufen) else "")
	pruefe("Nach der Karte bleibt kein Bild liegen", #weg == 0, if #weg > 0 then kurz(weg) else "")

	-- Lobby: sechs Banner, das Bild hinter dem Pokal und das Bild auf der Startplatte („oben“). Der Server baut in Schritten, der Rechner des Spielers fängt schon an zu malen: Was später dazukommt, wird nachgeholt
	Lei.stufe = 3
	holen("server/Lobby").bauen()
	local lobby = workspace.Lobby
	local function traeger(): number
		local n = 0
		for _, t in lobby:GetDescendants() do if t:IsA("BasePart") and t:GetAttribute("Wappen") then n += 1 end end
		return n
	end
	Wappen.pruefen()
	local fertig = warte(function() return Wappen.fertig end, 30)
	local zuerst = traeger()
	M.lauf(4)
	Wappen.pruefen()
	fertig = fertig and warte(function() return Wappen.fertig end, 30)
	local soll, tiere = 0, {}
	for _, t in lobby:GetDescendants() do
		local w = t:IsA("BasePart") and t:GetAttribute("Wappen")
		if w then
			soll += 1
			local q = string.split(w, " ")
			if not Wappen.finde(q[1]) then table.insert(tiere, "unbekanntes Tier „" .. w .. "“") end
		end
	end
	local gemalt = motive(lobby)
	for _, g in gemalt do
		local q = string.split(g.Parent:GetAttribute("Wappen"), " ")
		if g:GetAttribute("Motiv") ~= q[1] .. " " .. q[2] then table.insert(tiere, "falsches Tier „" .. tostring(g:GetAttribute("Motiv")) .. "“") end
		if g.Face ~= (if q[4] == "hinten" then M.Enum.NormalId.Back elseif q[4] == "oben" then M.Enum.NormalId.Top else M.Enum.NormalId.Front) then table.insert(tiere, "falsche Seite bei „" .. q[1] .. "“") end
	end
	pruefe("Lobby: Auf jedem Banner ist ein Tier", fertig and soll >= 7 and #gemalt == soll and #tiere == 0, if #tiere > 0 then kurz(tiere) else string.format("%d von %d, davon %d erst später dazugekommen", #gemalt, soll, soll - zuerst))
	Wappen.pruefen()
	Lei.stufe = 1
	Wappen.pruefen()
	M.lauf(1)
	local niedrig, platte = #motive(lobby), 0
	for _, g in motive(lobby) do if g.Parent.Name == "Startbild" then platte += 1 end end
	Lei.stufe = 2
	Wappen.pruefen()
	M.lauf(0.2) -- mitten im Malen umgeschaltet
	Lei.stufe = 3
	Wappen.pruefen()
	warte(function() return Wappen.fertig end, 30)
	pruefe("Lobby: auf „Niedrig“ nur das Tier auf der Startplatte, beim Umschalten keins doppelt", niedrig == 1 and platte == 1 and #motive(lobby) == soll, string.format("Niedrig %d, danach %d von %d", niedrig, #motive(lobby), soll))
	Lei.stufe = 1
	Wappen.pruefen()
	Lei.stufe = 3

	-- Raketenkrieg: Jede Basis trägt ihr Tier, der Funkturm das Tier des Teams, das ihn hält
	local BB, FB = holen("client/Basenbild"), holen("client/Feldbild")
	M.spieler("Ich", 1, true)
	feldBauen()
	for _ = 1, 4 do RK.schritt(0.1) end
	local function bild() BB.bild(0.03) FB.bild(0.03) end
	cam.CFrame = M.CFrame.new(-150, 20, -80)
	M.lauf(5, bild)
	local basen = workspace:FindFirstChild("Basenbild")
	local basis: { string }, nR, nB2, nT = {}, 0, 0, 0
	local turm: any = nil
	for _, g in motive(basen) do
		local t = g.Parent
		local p, motiv = t.Position, g:GetAttribute("Motiv")
		if math.abs(p.X) < 60 then
			turm = t
			nT += 1
			if motiv ~= "Blechschaedel weiss" then table.insert(basis, "Funkturm ohne Besitzer zeigt „" .. tostring(motiv) .. "“") end
		elseif motiv ~= (if p.X < 0 then ROT else BLAU) then table.insert(basis, string.format("Basis bei %.0f/%.0f zeigt „%s“", p.X, p.Z, tostring(motiv)))
		elseif p.X < 0 then nR += 1 else nB2 += 1 end
	end
	pruefe("Raketenkrieg: vier Platten am Kern und das Tier auf dem Boden, je Basis das richtige", #basis == 0 and nR == 5 and nB2 == 5, if #basis > 0 then kurz(basis) else string.format("rot %d, blau %d", nR, nB2))
	-- Der Turm wechselt den Besitzer
	local klotz: any = nil
	for _, t in Karten.ordner:GetDescendants() do if t:IsA("BasePart") and t:GetAttribute("Basis") == "funk" then klotz = t end end
	local wechsel: { string } = {}
	if not klotz then table.insert(wechsel, "kein Funkturm gefunden") else
		for _, e in { { 0, ROT }, { 1, BLAU }, { -1, "Blechschaedel weiss" }, { 1, BLAU } } do
			klotz:SetAttribute("Haelt", e[1])
			M.lauf(4, bild)
			local n, falsch = 0, 0
			for _, g in motive(basen) do
				if math.abs(g.Parent.Position.X) < 60 then
					n += 1
					if g:GetAttribute("Motiv") ~= e[2] then falsch += 1 end
				end
			end
			if n ~= 4 or falsch > 0 then table.insert(wechsel, string.format("Besitzer %d: %d Banner, %d falsch", e[1], n, falsch)) end
		end
	end
	pruefe("Funkturm: vier Banner, und sie wechseln mit dem Team, das ihn hält", nT == 4 and #wechsel == 0, if #wechsel > 0 then kurz(wechsel) else nT .. " Banner")

	-- Viele Flächen wollen im selben Augenblick dasselbe Motiv, danach kommen mehr verschiedene, als liegen bleiben dürfen. Gemalt wird über mehrere Bilder.
	-- Bis zum 24.12. stand das Motiv dann mehrfach in der Reihe, das Aufräumen griff ins Leere und die Fläche blieb leer (im echten Studio gesehen, hier nie:
	-- Die Uhr der Nachbildung steht innerhalb eines Bildes, und jeder malte in einem Zug)
	do
		local echt, schritte = Lei.bauzeit, 0
		Lei.bauzeit = function(gilt: () -> boolean): any
			return { weiter = function(): boolean
				schritte += 1
				if schritte % 40 == 0 then M.task.wait() end
				return gilt()
			end, warten = function(g: () -> ()) g() end, sekunden = function(): number return 0 end }
		end
		local ordner = M.inst("Folder", "Tuchprobe") ordner.Parent = workspace
		local alle: { any } = {}
		local function tuch(motiv: string, farben: string)
			local p = M.inst("Part", "Tuch")
			p.Size, p.CFrame = M.Vector3.new(4, 9, 0.2), M.CFrame.new(-150 + #alle * 5, 10, -60)
			p.Parent = ordner
			table.insert(alle, p)
			Wappen.spaeter(p, M.Enum.NormalId.Front, motiv, farben, 1)
		end
		local function leer(): number
			local n = 0
			for _, p in alle do if not p:FindFirstChild("Wappen") then n += 1 end end
			return n
		end
		local vorher, fehler = Wappen.gemalt or 0, #M.fehler
		for _ = 1, 8 do tuch("Rabe", "violett") end
		warte(function() return leer() == 0 end, 20)
		local einmal, leer1 = (Wappen.gemalt or 0) - vorher, leer()
		for _, m in holen("client/Graffiti").motive() do tuch(m.n, "gift") tuch(m.n, "gift") end
		warte(function() return leer() == 0 end, 40)
		pruefe("Dasselbe Motiv an acht Flächen zugleich wird einmal gemalt und kommt überall an, auch wenn danach mehr Motive kommen, als liegen bleiben",
			einmal == 1 and leer1 == 0 and leer() == 0 and #alle > 8 + Wappen.VORRAT and #M.fehler == fehler,
			string.format("%d-mal gemalt, %d von %d Flächen leer, %d Fehler%s", einmal, leer(), #alle, #M.fehler - fehler, if #M.fehler > fehler then ": " .. string.sub(M.fehler[fehler + 1], 1, 160) else ""))
		Lei.bauzeit = echt
		ordner:Destroy()
	end
	if #M.fehler > 0 then
		local l = {}
		for i, x in M.fehler do if i <= 3 then table.insert(l, string.sub(x, 1, 200)) end end
		pruefe("Kein Fehler in den Skripten", false, table.concat(l, " | "))
	end
end

pruefe("Nichts benutzt, was echtes Roblox ablehnt (Eigenschaft, Wert, Klasse, Enum)", #M.verboten == 0, if #M.verboten > 0 then #M.verboten .. "x, z. B. " .. table.concat(M.verboten, " | ", 1, math.min(3, #M.verboten)) else "")
print(gut .. " Zeichen-Prüfungen bestanden, " .. schlecht .. " fehlgeschlagen")
if schlecht > 0 then error("FEHLER in der Zeichen-Prüfung") end
