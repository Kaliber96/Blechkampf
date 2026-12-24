-- ===== Ruckel-Prüfungen =====
-- Gezählt wird, was in der Nachbildung wirklich geschieht: geschriebene Eigenschaften, neue Dinge, gerechnete Felder. Zeiten sagen hier nichts über echtes Roblox.
local D, Bau = holen("shared/Daten"), holen("shared/Bau")
local Lei, Karten = holen("client/Leistung"), holen("server/Karten")
local V3, CFr = M.Vector3.new, M.CFrame
local RunService = game:GetService("RunService")
local cam = workspace.CurrentCamera
M.spieler("Tester", 1, true)
local gut, schlecht = 0, 0
local function pruefe(was: string, ok: boolean, mehr: any?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. was .. (if mehr ~= nil and mehr ~= "" then "  (" .. tostring(mehr) .. ")" else ""))
end
-- Zähler: jede geschriebene Eigenschaft und jedes neue Ding, solange zaehl.an
local zaehl = { an = false, n = 0, neu = 0, wer = nil :: any }
do
	local I = getmetatable(M.Instance.new("Folder"))
	local alt = I.__newindex
	I.__newindex = function(s: any, k: any, v: any)
		if zaehl.an and (not zaehl.wer or zaehl.wer(s, k)) then zaehl.n += 1 end
		return alt(s, k, v)
	end
	local neu = M.Instance.new
	M.Instance.new = function(k: any, e: any)
		if zaehl.an then zaehl.neu += 1 end
		return neu(k, e)
	end
end
local function zaehle(f: () -> (), wer: any?): (number, number)
	zaehl.an, zaehl.n, zaehl.neu, zaehl.wer = true, 0, 0, wer
	f()
	zaehl.an = false
	return zaehl.n, zaehl.neu
end

-- ---------- 1. Weiche Entlastung für „Auto“ ----------
Lei.start()
local function neueKarte()
	local k = M.inst("Model", "Karte")
	k.Parent = workspace
	k:Destroy()
end
-- sek Sekunden lang Bilder, dauer(i) = Länge von Bild i
local function bilder(sek: number, dauer: (number) -> number, je: (() -> ())?)
	local t, i = 0, 0
	while t < sek do
		i += 1
		local dt = dauer(i)
		t += dt
		RunService.Heartbeat:Fire(dt)
		if je then je() end
	end
end
local function fest(dt: number): (number) -> number return function() return dt end end
local function unruhig(i: number): number return if i % 3 == 0 then 1 / 36 else 1 / 60 end -- rund 49 Bilder je Sekunde, jedes dritte zu lang: So ruckelt es „ein bisschen“
local function spart(): number return Lei.sparen or 0 end
do
	Lei.setze(0)
	bilder(300, fest(1 / 60))
	local ruhig = spart()
	bilder(16, unruhig)
	local bald = spart()
	bilder(60, unruhig)
	local spaeter = spart()
	pruefe("Auto: Bei 60 Bildern bleibt alles an; ruckelt es ein wenig (49 Bilder, jedes dritte zu lang), wird in Schritten entlastet – „Hoch“ bleibt", ruhig == 0 and bald >= 1 and bald <= 2 and spaeter == 3 and Lei.stufe == 3,
		string.format("ruhig %d, nach 16 s %d, nach 76 s %d, Stufe %d", ruhig, bald, spaeter, Lei.stufe))
	bilder(120, unruhig)
	pruefe("Auto: Über 45 Bildern kommt danach kein „Mittel“", Lei.stufe == 3, "Stufe " .. Lei.stufe)
	bilder(40, function(i: number): number return if i % 6 == 0 then 1 / 60 else 1 / 41 end)
	pruefe("Auto: Reicht auch die größte Entlastung nicht (unter 45 Bilder), kommt doch „Mittel“", Lei.stufe == 2 and spart() == 0, "Stufe " .. Lei.stufe .. ", Entlastung " .. spart())
	Lei.setze(1)
	bilder(120, unruhig)
	pruefe("Von Hand gewähltes „Hoch“ bleibt ganz „Hoch“", Lei.stufe == 3 and spart() == 0, spart())
end
do -- hilft Schritt 2, bleibt es dabei: kein Hin und Her
	Lei.setze(0)
	bilder(20, fest(1 / 60))
	local wechsel, zuletzt, zurueck = 0, spart(), 0
	local function merken()
		local s = spart()
		if s ~= zuletzt then
			wechsel += 1
			if s < zuletzt then zurueck += 1 end
			zuletzt = s
		end
	end
	local function lage(i: number): number return if spart() >= 2 then 1 / 60 else unruhig(i) end
	bilder(600, lage, merken)
	local imMatch = zurueck
	for _ = 1, 12 do
		neueKarte()
		merken()
		bilder(150, lage, merken)
	end
	pruefe("Auto: Im Match geht die Entlastung nie zurück; mit neuen Karten wird es einmal versucht, scheitert, und dabei bleibt es", imMatch == 0 and spart() == 2 and wechsel >= 4 and wechsel <= 6 and Lei.stufe == 3,
		string.format("%d Wechsel in 40 Minuten, am Ende %d", wechsel, spart()))
	-- läuft es wieder flüssig, geht es mit jeder neuen Karte einen Schritt zurück
	Lei.setze(0)
	bilder(16, fest(1 / 60))
	bilder(80, unruhig)
	local hoch = spart()
	local l = {}
	for _ = 1, 4 do
		bilder(100, fest(1 / 60))
		neueKarte()
		table.insert(l, spart())
	end
	pruefe("Auto: Läuft es wieder ganz flüssig, kommt mit jeder neuen Karte ein Schritt zurück", hoch == 3 and table.concat(l, " ") == "2 1 0 0", hoch .. " → " .. table.concat(l, " "))
end
do -- Bildschirme mit festem Takt
	Lei.setze(0)
	bilder(300, fest(1 / 50))
	local f50 = spart()
	Lei.setze(0)
	local meist = 0
	for _ = 1, 10 do
		bilder(120, fest(1 / 30))
		neueKarte()
	end
	bilder(60, fest(1 / 30))
	meist = Lei.stufe
	pruefe("Auto: Ein 50-Hz-Bildschirm gilt nicht als Ruckeln; ein 30-Hz-Bildschirm kommt wie bisher zurück auf „Hoch“ und dort bis ohne Entlastung", f50 == 0 and meist == 3 and spart() == 0, string.format("50 Hz: %d; 30 Hz: Stufe %d, Entlastung %d", f50, meist, spart()))
	-- sehr langsam: Mittel kommt nicht später als früher
	Lei.setze(0)
	bilder(16, fest(1 / 60))
	bilder(13, fest(1 / 32))
	pruefe("Auto: Sehr langsam – „Mittel“ kommt so schnell wie bisher", Lei.stufe == 2, "Stufe " .. Lei.stufe)
	Lei.setze(1)
end

-- ---------- 2. Schatten unter den Füßen ----------
do
	local Boden = holen("client/Bodenlicht")
	Lei.stufe = 3
	Boden.start()
	cam.CFrame = CFr.lookAt(V3(0, 8, 30), V3(0, 2, 0))
	local l = {}
	for i = 1, 8 do
		local f = Bau.roboter({ name = "T" .. i, farbe = M.Color3.new(1, 0, 0), akzent = M.Color3.new(0, 1, 0), arm = M.Color3.new(0, 0, 1), waffe = 1, skin = 1 })
		f.PrimaryPart.CFrame = CFr.new(i * 3 - 12, 2.3, 0)
		f.Parent = workspace
		l[i] = f
	end
	for _ = 1, 30 do RunService.RenderStepped:Fire(1 / 60) end
	local steht = zaehle(function() for _ = 1, 100 do RunService.RenderStepped:Fire(1 / 60) end end)
	local laeuft = zaehle(function()
		for i = 1, 100 do
			for k, f in l do f.PrimaryPart.CFrame = CFr.new(k * 3 - 12 + i * 0.2, 2.3, 0) end
			RunService.RenderStepped:Fire(1 / 60)
		end
	end, function(s: any): boolean return s.ClassName ~= "Part" end)
	pruefe("Fußschatten: Stehen alle, wird nichts geschrieben; laufen acht, höchstens eine Eigenschaft je Roboter und Bild", steht == 0 and laeuft > 100 and laeuft <= 8 * 100 + 20, string.format("stehend %.1f, laufend %.1f je Bild", steht / 100, laeuft / 100))
	for _, f in l do f:Destroy() end
end

-- ---------- 3. Neonkreuzung: Leuchttafeln, Ventilatoren, Kleinkram ----------
do
	local Zier, Tafel, MW = holen("client/Zierwerk"), holen("client/Leuchttafel"), holen("client/Mauerwerk")
	local daK, Klein = pcall(holen, "client/Kleinkram")
	-- mitzählen, wie viele Tafeln in einem Bild dran sind und wie viele in einem Durchgang gemalt werden
	local dran, gemalt = 0, 0
	local mitBauzeit, alleGemalt = 0, 0
	local haengen = Tafel.haengen
	Tafel.haengen = function(...)
		gemalt += 1
		alleGemalt += 1
		if select(5, ...) ~= nil then mitBauzeit += 1 end
		local g, takt = haengen(...)
		return g, function(zeit: number)
			dran += 1
			takt(zeit)
		end
	end
	Lei.setze(1)
	Zier.start()
	MW.start()
	if daK then Klein.start() end
	Karten.bauen(2)
	cam.CFrame = CFr.lookAt(V3(0, 9, 0), V3(40, 9, 12))
	local malt, meistTakt, takte, n = 0, 0, 0, 0
	local function bild()
		dran, gemalt = 0, 0
		RunService.Heartbeat:Fire(1 / 60)
		malt = math.max(malt, gemalt)
		meistTakt = math.max(meistTakt, dran)
		takte += dran
		n += 1
	end
	local t0 = 0
	while not MW.fertig and t0 < 90 do
		M.lauf(1, bild)
		t0 += 1
	end
	M.lauf(12, bild)
	meistTakt, takte, n = 0, 0, 0
	-- einmal rundherum
	M.lauf(12, function()
		local w = n / 400 * 2 * math.pi
		cam.CFrame = CFr.lookAt(V3(0, 9, 0), V3(math.cos(w) * 40, 9, math.sin(w) * 40))
		bild()
	end)
	pruefe("Leuchttafeln: je Bild wird höchstens eine gemalt, und höchstens drei bewegen sich im selben Bild", malt == 1 and meistTakt >= 1 and meistTakt <= 3, string.format("gemalt %d, bewegt höchstens %d, Mittel %.2f", malt, meistTakt, takte / math.max(1, n)))
	-- Das große Bild steht still, solange nichts reißt: Nur der Balken auf seiner eigenen Oberfläche wandert
	local platte = M.Instance.new("Part")
	platte.Size = V3(9, 5, 0.3)
	platte.Parent = workspace
	local g, takt = haengen(platte, 3, platte, nil)
	local ruhe, bewegt = 0, 0
	for i = 0, 91 do -- ein ganzer Durchgang von 4,6 s
		local im = zaehle(function() takt(100 + i * 0.05) end, function(s: any): boolean return s:IsDescendantOf(g) end)
		if im == 0 then ruhe += 1 end
		bewegt += zaehle(function() takt(100 + i * 0.05 + 0.01) end)
	end
	pruefe("Leuchttafeln: Zwischen den Störungen ändert sich im großen Bild nichts (Roblox müsste es sonst ganz neu rechnen), der Balken wandert daneben", ruhe >= 40 and bewegt >= 92, ruhe .. " von 92 Zeitpunkten ohne Änderung")
	platte:Destroy()
	-- Gemalt wird in Häppchen: Zwischen zwei Fragen an die Bauzeit entstehen nur wenige Stücke, und das Zierwerk fragt auch wirklich
	local platte2 = M.Instance.new("Part")
	platte2.Size = V3(9, 5, 0.3)
	platte2.Parent = workspace
	local neuGesamt, neuSeit, meistNeu, fragen = 0, 0, 0, 0
	local altNeu = M.Instance.new
	M.Instance.new = function(...)
		neuGesamt += 1
		neuSeit += 1
		meistNeu = math.max(meistNeu, neuSeit)
		return altNeu(...)
	end
	local function gefragt(): boolean
		fragen += 1
		neuSeit = 0
		return true
	end
	local altBau = Lei.bauzeit
	Lei.bauzeit = function(gilt)
		local z = altBau(gilt)
		return { weiter = function(): boolean gefragt() return z.weiter() end, warten = z.warten, sekunden = z.sekunden }
	end
	local g2, takt2 = haengen(platte2, 5, platte2, nil, gefragt)
	-- Auch die beiden Doppelgänger beim ersten Aufreißen (mitten im Match) entstehen in Häppchen – und sind danach da
	local tafelTeile, doppel = #g2:GetDescendants(), 0
	for i = 0, 183 do
		neuSeit = 0
		takt2(100 + i * 0.05)
		M.lauf(0.05)
	end
	doppel = #g2:GetDescendants() - tafelTeile
	Lei.bauzeit = altBau
	M.Instance.new = altNeu
	pruefe("Leuchttafeln: Gemalt wird in Häppchen – zwischen zwei Blicken auf die Bauzeit entstehen höchstens 40 Stücke", mitBauzeit > 0 and mitBauzeit == alleGemalt and neuGesamt > 40 and meistNeu <= 40 and doppel >= 20,
		string.format("%d Stücke, höchstens %d am Stück, %d-mal gefragt, %d davon Doppelgänger; %d von %d Tafeln mit Bauzeit", neuGesamt, meistNeu, fragen, doppel, mitBauzeit, alleGemalt))
	platte2:Destroy()

	-- Ventilatoren hinter der Kamera
	local function dreht(ort: any, ziel: any): number
		cam.CFrame = CFr.lookAt(ort, ziel)
		MW.bild(1)
		return (zaehle(function() for _ = 1, 20 do MW.bild(1 / 60) end end, function(s: any, k: any): boolean return k == "CFrame" end))
	end
	local meist, hinten = 0, 0
	for _, o in workspace.Mauerwerk:GetChildren() do
		if o.ClassName == "Part" then
			meist = math.max(meist, dreht(V3(0, 9, 0), V3(o.Position.X, 9, o.Position.Z)))
			break
		end
	end
	for i = 0, 7 do
		local w = i / 8 * 2 * math.pi
		local hin = V3(math.cos(w), 0, math.sin(w))
		meist = math.max(meist, dreht(V3(0, 9, 0), hin * 40 + V3(0, 9, 0)))
	end
	-- am Rand der Karte nach draußen schauen: Alles liegt im Rücken
	hinten = dreht(V3(0, 60, 0), V3(0, 160, 0.1))
	pruefe("Ventilatoren: Was hinter der Kamera liegt, dreht sich nicht", meist > 0 and hinten == 0, meist .. " vorn, " .. hinten .. " im Rücken")

	if daK then
		-- Kleinkram: nur bei Entlastung, nur Fernes, höchstens 60 Teile je Bild, danach ist alles wieder da
		local m = Karten.aktuell
		cam.CFrame = CFr.lookAt(V3(-m.w / 2 + 6, 9, -m.h / 2 + 6), V3(0, 6, 0))
		local wer = function(_: any, k: any): boolean return k == "LocalTransparencyModifier" end
		local function lauf(sek: number): number -- meiste Änderungen in einem Bild
			local viel = 0
			M.lauf(sek, function() viel = math.max(viel, (zaehle(function() Klein.schritt() end, wer))) end)
			return viel
		end
		M.lauf(3, bild)
		local ohne = Klein.aus
		local function fern(): (number, number, number) -- ausgeblendet, davon zu nah, zu groß
			local a, nah, gross = 0, 0, 0
			for _, name in { "Mauerwerk", "Zierwerk", "Karte" } do
				for _, t in workspace[name]:GetDescendants() do
					if t:IsA("BasePart") and t.LocalTransparencyModifier == 1 and (name ~= "Karte" or t.Name == "Detail") then
						a += 1
						local s = math.max(t.Size.X, t.Size.Y, t.Size.Z)
						local d = V3(t.Position.X - cam.CFrame.Position.X, 0, t.Position.Z - cam.CFrame.Position.Z).Magnitude
						if d < 45 then nah += 1 end
						if s >= 1.3 and t.Name ~= "Zierwerk" then gross += 1 end
					end
				end
			end
			return a, nah, gross
		end
		local vorher = fern()
		Lei.sparen = 3
		M.lauf(4, bild)
		local viel = lauf(3)
		local weg, nah, gross = fern()
		local kleine = Klein.zahl
		cam.CFrame = CFr.lookAt(V3(m.w / 2 - 6, 9, m.h / 2 - 6), V3(0, 6, 0)) -- auf die andere Seite der Karte: Dort ist wieder alles da
		viel = math.max(viel, lauf(6))
		local _, nah2 = fern()
		Lei.sparen = 0
		viel = math.max(viel, lauf(6))
		local danach = fern()
		pruefe("Kleinkram: Ohne Entlastung fehlt nichts; mit ihr verschwinden viele winzige Teile in der Ferne, keins in der Nähe und kein großes", ohne == 0 and weg - vorher > 300 and nah == 0 and nah2 == 0 and gross == 0,
			string.format("%d ausgeblendet von %d kleinen, %d/%d zu nah, %d zu groß", weg - vorher, kleine, nah, nah2, gross))
		pruefe("Kleinkram: höchstens 60 Änderungen je Bild; ist die Entlastung vorbei, ist alles wieder da", viel > 0 and viel <= 60 and danach == vorher, string.format("höchstens %d je Bild, danach fehlen %d", viel, danach - vorher))
	else
		pruefe("Kleinkram: winzige Zierde in der Ferne wird bei Entlastung ausgeblendet", false, "gibt es nicht")
	end
	Tafel.haengen = haengen
end

-- ---------- 4. Leben: Neues nach und nach, Fernes seltener ----------
do
	local Leben = holen("client/Leben")
	Lei.stufe = 3
	Karten.bauen(1)
	local function neue(): number -- so viele Dinge nimmt der erste Durchgang auf
		Leben.suchen(24)
		return #Leben.dinge
	end
	local erst = neue()
	local runden = 1
	while Leben.offen and runden < 200 do
		Leben.suchen(24)
		runden += 1
	end
	local alle = #Leben.dinge
	-- Vierzig Modelle ohne bewegliche Teile (so sehen sie auf „Niedrig“ aus): Die Suche muss trotzdem fertig werden und nicht in jedem Bild von vorn anfangen
	local leere = {}
	for i = 1, 40 do
		local m = M.Instance.new("Model")
		m:SetAttribute("Leben", "fan")
		m.Parent = workspace.Karte.Zierde
		leere[i] = m
	end
	local mitLeeren = 0
	repeat
		Leben.suchen(24)
		mitLeeren += 1
	until not Leben.offen or mitLeeren >= 50
	pruefe("Leben: Auch mit Modellen ohne bewegliche Teile („Niedrig“) wird die Suche fertig", not Leben.offen and mitLeeren <= 4 and #Leben.dinge == alle, mitLeeren .. " Durchgänge, " .. #Leben.dinge .. " Dinge")
	for _, m in leere do m:Destroy() end
	Leben.suchen()
	pruefe("Leben: Eine neue Karte wird in Portionen aufgenommen, am Ende fehlt nichts", erst <= 24 and alle > 60 and #Leben.dinge == alle and runden >= 3, string.format("erst %d, nach %d Bildern %d", erst, runden, alle))
	local summe, meist = 0, 0
	for i = 1, 120 do
		cam.CFrame = CFr.lookAt(V3(0, 5, 0), V3(math.cos(i / 20) * 40, 9, math.sin(i / 20) * 40))
		Leben.schritt(i / 60)
		summe += Leben.bewegt
		meist = math.max(meist, Leben.bewegt)
	end
	Lei.sparen = 3
	local wenig = 0
	for i = 1, 120 do
		cam.CFrame = CFr.lookAt(V3(0, 5, 0), V3(math.cos(i / 20) * 40, 9, math.sin(i / 20) * 40))
		Leben.schritt(3 + i / 60)
		wenig = math.max(wenig, Leben.bewegt)
	end
	Lei.sparen = 0
	pruefe("Leben: Ferne Zuschauer bewegen sich seltener; mit Entlastung bewegt sich höchstens gut ein Drittel", summe / 120 < 150 and wenig <= Leben.HOECHSTENS * 0.35 + 10, string.format("Mittel %.0f, höchstens %d, entlastet %d Teile je Bild", summe / 120, meist, wenig))
end

-- ---------- 5. Schwebende Worte aus dem Vorrat ----------
do
	local W = holen("client/Waffe")
	W.wort(V3(0, 5, 0), "Schild")
	M.lauf(1.2)
	local _, neu = zaehle(function()
		for _ = 1, 20 do
			W.wort(V3(0, 5, 0), "Schild")
			M.lauf(1.2)
		end
	end)
	pruefe("Schwebende Worte: Zwanzig nacheinander bauen nichts Neues", neu == 0, neu .. " neue Dinge")
end

-- ---------- 6. Fadenkreuz auf eigener Oberfläche ----------
do
	local Gui = holen("client/Gui")
	local g = Gui.kreuz:FindFirstAncestorOfClass("ScreenGui")
	local im = zaehle(function() for i = 1, 40 do Gui.streuung(5 + i % 7) end end, function(s: any): boolean return not s:IsDescendantOf(g) end)
	pruefe("Fadenkreuz: Beim Schießen ändert sich nur seine eigene kleine Oberfläche, nicht die ganze Anzeige", g ~= nil and g.Name ~= "Blechduell" and im == 0 and #g:GetDescendants() < 15, g and g.Name .. ", " .. #g:GetDescendants() .. " Teile")
end

-- ---------- 7. Wegsuche der Bots: nur so weit rechnen wie nötig, gleiche Wege ----------
do
	local anders, faelle, ganz, halb, meist = 0, 0, 0, 0, 0
	for _, wo in { 2, 15, 0 } do
		if wo > 0 then Karten.bauen(wo) else Karten.bauen(1, D.RAKETENKARTE) end
		for _ = 1, 25 do
			local a, b = Karten.startpunkt(), Karten.startpunkt()
			Karten.netz.felder, Karten.netz.zahl = {}, 0
			local g0 = Karten.gerechnet or 0
			local p1, l1 = Karten.wegpunkt(Karten.feld(b), a)
			local g1 = Karten.gerechnet or 0
			Karten.netz.felder, Karten.netz.zahl = {}, 0
			local p2, l2 = Karten.wegpunkt(Karten.feld(b, a), a)
			local g2 = Karten.gerechnet or 0
			faelle += 1
			ganz += g1 - g0
			halb += g2 - g1
			if l1 ~= l2 or (p1 == nil) ~= (p2 == nil) or p1 and (p1 - p2).Magnitude > 1e-6 then anders += 1 end
		end
	end
	pruefe("Wegsuche: Derselbe Weg wie mit der ganzen Karte, aber viel weniger gerechnet", anders == 0 and ganz > 0 and halb < ganz * 0.75, string.format("%d Fälle, %d anders, %.0f %% der Felder", faelle, anders, 100 * halb / math.max(1, ganz)))
end

do -- Raketenfeld im Match: Ein Bauwerk entsteht (Netz und Hauptgebiet ändern sich), acht Bots fragen zugleich nach weiten Wegen
	Karten.bauen(1, D.RAKETENKARTE)
	local l = {}
	for i = 1, 8 do l[i] = { von = Karten.startpunkt(), nach = Karten.startpunkt(), takt = 0 } end
	Karten.erreichbar(0, 0)
	local meist, laengster, anders = 0, 0, 0
	local takten = Karten.takt or function() end
	-- Gerechnete Felder. Ohne eigenen Zähler (ältere Fassung): die Felder jedes neu entstandenen Abstandsfeldes, das Hauptgebiet fehlt dann noch
	local gezaehlt: { [any]: boolean }, summe = {}, 0
	local function gerechnet(): number
		if Karten.gerechnet then return Karten.gerechnet end
		for _, f in Karten.netz.felder do
			if gezaehlt[f] then continue end
			gezaehlt[f] = true
			for _, d in f.d do if d >= 0 then summe += 1 end end
		end
		return summe
	end
	for runde = 1, 4 do
		takten()
		local sperre = Karten.sperren(-3 + runde * 6, 3 + runde * 6, -3, 3)
		for _, e in l do e.takt, e.punkt = 0, nil end
		for takt = 1, 80 do
			local g0 = gerechnet()
			takten()
			for _, e in l do
				Karten.erreichbar(e.nach.X, e.nach.Z)
				if e.punkt then continue end
				local p = Karten.wegpunkt(Karten.feld(e.nach, e.von), e.von, 1.3, true)
				if p then e.punkt, e.takt = p, takt end
			end
			meist = math.max(meist, gerechnet() - g0)
			M.lauf(0.03)
		end
		for _, e in l do
			laengster = math.max(laengster, e.takt)
			Karten.netz.felder, Karten.netz.zahl = {}, 0
			local p = Karten.wegpunkt(Karten.feld(e.nach), e.von, 1.3)
			if not e.punkt or not p or (p - e.punkt).Magnitude > 1e-6 then anders += 1 end
		end
		Karten.freigeben(sperre)
	end
	pruefe("Wegsuche im Match: Kein Takt rechnet mehr als 8.500 Felder, jeder Bot hat binnen 2 Sekunden denselben Weg wie bei voller Rechnung", meist <= 8500 and anders == 0 and laengster <= 66 and Karten.netz ~= nil,
		string.format("höchstens %.0f Felder je Takt, längstes Warten %d Takte bei acht weiten Wegen zugleich, %d anders", meist, laengster, anders))
end

for i = 1, math.min(5, #M.fehler) do print("  Fehler: " .. string.sub(M.fehler[i], 1, 400)) end
pruefe("Kein Fehler in einem Faden", #M.fehler == 0, #M.fehler)
pruefe("Nichts benutzt, was echtes Roblox ablehnt (Eigenschaft, Wert, Klasse, Enum)", #M.verboten == 0, if #M.verboten > 0 then #M.verboten .. "x, z. B. " .. table.concat(M.verboten, " | ", 1, math.min(3, #M.verboten)) else "")
print(gut .. " Ruckel-Prüfungen bestanden, " .. schlecht .. " fehlgeschlagen")
if schlecht > 0 then error("FEHLER in der Ruckel-Prüfung") end
