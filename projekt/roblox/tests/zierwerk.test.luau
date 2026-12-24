-- ===== Zierwerk-Prüfungen =====
-- Was hier geprüft wird, baut allein der Rechner des Spielers (src/client): Der Server weiß nichts davon. Darum gilt überall: niemand stößt daran, kein Schuss
-- trifft es, auf „Niedrig“ ist es weg, und nach jeder Karte bleibt nichts liegen.
-- Uhr, die auf Wunsch auch beim Rechnen läuft (UHR_SCHRITT > 0): Nur dann macht weiter() in der Nachbildung Pausen wie im Spiel. Steht vor den holen-Zeilen, denn jedes Modul merkt sich os.clock.
local echteUhr, uhrPlus, UHR_SCHRITT = M.os.clock, 0, 0
M.os.clock = function() uhrPlus += UHR_SCHRITT return echteUhr() + uhrPlus end
local Karten, D = holen("server/Karten"), holen("shared/Daten")
local Lei, Zier, Boden, MB, Tafel, Ferne, Leben, Fern = holen("client/Leistung"), holen("client/Zierwerk"), holen("client/Bodenlicht"), holen("client/Mittelbild"), holen("client/Leuchttafel"), holen("client/Ferne"), holen("client/Leben"), holen("client/Fernleben")
local RunService, UIS = game:GetService("RunService"), game:GetService("UserInputService")
local gut, schlecht = 0, 0
local function pruefe(was: string, ok: boolean, mehr: string?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. was .. (if mehr and mehr ~= "" then "  (" .. mehr .. ")" else ""))
end
local function kurz(l: { string }): string
	return #l .. ": " .. table.concat(l, "; ", 1, math.min(6, #l))
end
local function fertig(): boolean -- warten, bis alles steht (höchstens 20 s der Nachbildung)
	for _ = 1, 700 do
		if Zier.fertig and Ferne.fertig then return true end
		M.lauf(0.03)
	end
	return false
end

-- TEIL 1 = alle Karten, TEIL 2 = alles andere, 0 = beides (zierwerk.sh lässt beide Teile nebeneinander laufen)
if TEIL ~= 1 then -- muss vor dem ersten Kartenbau stehen (gleich nach fertig())
	local Gel = holen("client/Gelaende")
	for _ = 1, 3 do collectgarbage("collect") end
	local vor = collectgarbage("count")
	Gel.bauen(Gel.land("temple", 228, 146), 228, 146, function() return true end)
	Gel.weg()
	for _ = 1, 3 do collectgarbage("collect") end
	local bleibt = (collectgarbage("count") - vor) / 1024
	pruefe("Landschaft: Nach dem Bau bleibt kein Zwischenspeicher liegen", bleibt < 8, string.format("%.1f MB", bleibt))
end
-- ---------- 1. Der Wächter der Grafik-Stufe „Auto“ ----------
if TEIL ~= 1 then
	local function bilder(sek: number, dt: number)
		for _ = 1, math.ceil(sek / dt) do RunService.Heartbeat:Fire(dt) end
	end
	local function neueKarte()
		local alt = workspace:FindFirstChild("Karte")
		if alt then alt:Destroy() end
		local k = M.inst("Model", "Karte")
		k.Parent = workspace
	end
	local gemeldet = 0
	Lei.geaendert = function() gemeldet += 1 end
	Lei.start()
	bilder(30, 1 / 60)
	local a = Lei.stufe
	-- Hänger: in jedem Fenster ein Bild, das drei Sekunden dauert, sonst flüssig (Durchschnitt unter 40)
	for _ = 1, 6 do
		bilder(1.4, 1 / 60)
		RunService.Heartbeat:Fire(3)
	end
	pruefe("Auto: Einzelne lange Hänger (neue Karte, Fenster verschoben) senken die Grafik nicht, obwohl der Durchschnitt unter 40 fällt", a == 3 and Lei.stufe == 3 and Lei.bilder < 40, string.format("Stufe %d, Durchschnitt %.0f", Lei.stufe, Lei.bilder))
	UIS.WindowFocusReleased:Fire()
	bilder(60, 1 / 8)
	local h = Lei.stufe
	UIS.WindowFocused:Fire()
	bilder(20, 1 / 60)
	pruefe("Auto: Steht das Spiel im Hintergrund, zählt die Messung nicht", h == 3 and Lei.stufe == 3)
	local t = 0
	while Lei.stufe == 3 and t < 60 do bilder(1, 1 / 30) t += 1 end
	pruefe("Auto: Bei dauerhaft 30 Bildern geht es nach wenigen Sekunden eine Stufe hinunter", Lei.stufe == 2 and t >= 8 and t <= 14 and gemeldet == 1, "nach " .. t .. " s, Meldungen " .. gemeldet)
	bilder(70, 1 / 60)
	local vor = Lei.stufe
	neueKarte()
	local hoch = Lei.stufe
	pruefe("Auto: Läuft es wieder flüssig, geht es mit der nächsten Karte eine Stufe hinauf (nicht mitten im Match)", vor == 2 and hoch == 3 and gemeldet == 1)
	bilder(8, 1 / 60) -- die ersten Sekunden einer Karte zählen nicht
	bilder(16, 1 / 30)
	local wieder = Lei.stufe
	bilder(120, 1 / 60)
	neueKarte()
	local bleibt = Lei.stufe
	bilder(120, 1 / 60)
	neueKarte()
	pruefe("Auto: War der Versuch zu viel, bleibt es unten – kein Hin und Her", wieder == 2 and bleibt == 2 and Lei.stufe == 2)
	Lei.setze(1)
	bilder(60, 1 / 15)
	neueKarte()
	local fest = Lei.stufe
	Lei.setze(3)
	bilder(120, 1 / 60)
	neueKarte()
	pruefe("Auto: Wer eine Stufe selbst wählt, behält sie", fest == 3 and Lei.stufe == 1)
	UIS.TouchEnabled, UIS.MouseEnabled = true, false
	Lei.setze(0)
	local handy = Lei.stufe
	bilder(120, 1 / 60)
	neueKarte()
	pruefe("Auto: Am Handy beginnt es bei Mittel und geht nie darüber", handy == 2 and Lei.stufe == 2)
	UIS.TouchEnabled, UIS.MouseEnabled = false, true
	Lei.setze(1)
	local k = workspace:FindFirstChild("Karte")
	if k then k:Destroy() end
end

-- ---------- 2. Alle Karten ----------
local LEIN = { Zierwerk = true, Ferne = true }
local fehler: { [string]: { string } } = { bau = {}, fest = {}, lage = {}, zahl = {}, mitte = {}, tafel = {}, land = {}, rest = {}, mittel = {}, niedrig = {}, vogel = {} }
local function f(art: string, s: string) table.insert(fehler[art], s) end
local meist = { zier = 0, schatten = 0, bild = 0, tafel = 0, ferne = 0, mittel = 0, ferneM = 0 }
local summe = { schatten = 0, schein = 0, kacheln = 0, voegel = 0 }
local welten: { [string]: boolean } = {}
Zier.start()
local cam = workspace.CurrentCamera

local function eigene(): { any }
	local l = {}
	for _, o in workspace:GetChildren() do
		if LEIN[o.Name] then
			for _, t in o:GetDescendants() do table.insert(l, t) end
		end
	end
	return l
end
local function versteckte(): number
	local n = 0
	for _, t in Karten.ordner:GetDescendants() do
		if t:IsA("BasePart") and (t.LocalTransparencyModifier or 0) > 0 then n += 1 end
	end
	return n
end
-- Wie weit reicht ein Feld (mit Drehung) von der Mitte aus? Alles in Studs: der größte Abstand (für den Kreis) und der größte Abstand entlang der Seiten (für die Fläche)
local function reicht(e: any): (number, number)
	local p, g = e.Position, e.Size
	local x, y = p.X.Offset / MB.PUNKTE - MB.FLAECHE / 2, p.Y.Offset / MB.PUNKTE - MB.FLAECHE / 2
	local hx, hy = g.X.Offset / MB.PUNKTE / 2, g.Y.Offset / MB.PUNKTE / 2
	if e:FindFirstChildOfClass("UICorner") then
		local strich = e:FindFirstChildOfClass("UIStroke")
		local r = hx + (if strich then strich.Thickness / MB.PUNKTE else 0)
		return math.sqrt(x * x + y * y) + r, math.max(math.abs(x), math.abs(y)) + r
	end
	local w, rund, eckig = math.rad(e.Rotation or 0), 0, 0
	for _, sx in { -1, 1 } do
		for _, sy in { -1, 1 } do
			local dx, dy = sx * hx, sy * hy
			local ex, ey = x + dx * math.cos(w) - dy * math.sin(w), y + dx * math.sin(w) + dy * math.cos(w)
			rund = math.max(rund, math.sqrt(ex * ex + ey * ey))
			eckig = math.max(eckig, math.abs(ex), math.abs(ey))
		end
	end
	return rund, eckig
end

if TEIL ~= 2 then
for nr = 1, 21 do
	if NUR_KARTEN ~= "" and not string.find("," .. NUR_KARTEN .. ",", "," .. nr .. ",", 1, true) then continue end
	local m
	if nr <= 20 then m = Karten.bauen(nr) else m = Karten.bauen(1, D.RAKETENKARTE) end
	local name = m.n .. (if nr == 21 then " (Raketenfeld)" else "")
	local o = Karten.ordner
	local welt, W, H = o:GetAttribute("Welt"), o:GetAttribute("Breite"), o:GetAttribute("Tiefe")
	welten[welt] = true
	cam.CFrame = M.CFrame.lookAt(M.Vector3.new(-6, 7, 22), M.Vector3.new(-60, 8, -120))
	cam.Focus = M.CFrame.new(-6, 7, 22)
	Lei.stufe = 3
	M.gelaendeTabu = { W / 2 + 4, H / 2 + 4, -1, 30 } -- Mauern 14 hoch, darüber die Rundflüge der Vögel
	local vorFehler = #M.fehler
	Zier.pruefen()
	Ferne.pruefen()
	if not fertig() then f("bau", name .. " wird nicht fertig (Zierwerk " .. tostring(Zier.fertig) .. ", Ferne " .. tostring(Ferne.fertig) .. ")") end
	for i = vorFehler + 1, #M.fehler do f("bau", name .. ": " .. string.sub(M.fehler[i], 1, 200)) end
	local ordner = workspace:FindFirstChild("Zierwerk")
	local schatten, bild, teile = nil :: any, nil :: any, 0
	for _, t in eigene() do
		if t:IsA("BasePart") then
			if t.CanCollide ~= false or t.CanQuery ~= false or t.CanTouch ~= false or t.Anchored ~= true then f("fest", name .. " " .. t.Name) end
			if t.Name == "Bodenlicht" then schatten = t elseif t.Name == "Mittelbild" then bild = t elseif t.Name == "Zierwerk" then
				teile += 1
				local p, g = t.Position, t.Size
				if math.abs(p.X) > W / 2 + 1.5 or math.abs(p.Z) > H / 2 + 1.5 or p.Y < 0 or p.Y > 26 or math.max(g.X, g.Y, g.Z) > 12 or math.min(g.X, g.Y, g.Z) < 0.01 then
					f("lage", string.format("%s %.1f/%.1f/%.1f Größe %.2f×%.2f×%.2f", name, p.X, p.Y, p.Z, g.X, g.Y, g.Z))
				end
			end
		end
	end
	if teile ~= Zier.teile or teile > Zier.FENSTERTEILE[3] + Zier.NETZTEILE[3] + Zier.PAPIERTEILE[3] + 60 then f("zahl", name .. " " .. teile .. " Teile") end
	meist.zier = math.max(meist.zier, teile)
	-- Schatten: ein Teil über dem ganzen Boden, die Flecken liegen innerhalb und tragen einen weichen Schatten
	if not schatten then f("lage", name .. " ohne Bodenlicht") else
		local g = schatten:FindFirstChildOfClass("SurfaceGui")
		local n = 0
		for _, e in g:GetChildren() do
			n += 1
			local x, y = e.Position.X.Scale, e.Position.Y.Scale
			if x < 0 or x > 1 or y < 0 or y > 1 or not e:FindFirstChildOfClass("UIShadow") or e.BackgroundTransparency ~= 1 then f("lage", name .. string.format(" Fleck bei %.2f/%.2f", x, y)) end
		end
		if n ~= Boden.zahl or n < 8 or n > 700 then f("zahl", name .. " " .. n .. " Schatten") end
		summe.schatten += n
		summe.schein += Boden.schein
		meist.schatten = math.max(meist.schatten, n)
	end
	-- Mittelbild: genau dann, wenn die Karte einen Ring in der Mitte hat. Eine Bestie, zweimal der Name, und nichts wird am Rand der Fläche abgeschnitten
	local feld = nil
	for _, t in o:GetDescendants() do if t.Name == "Mittelfeld" then feld = t end end
	if (bild ~= nil) ~= (feld ~= nil) then f("mitte", name .. ": Bild " .. tostring(bild ~= nil) .. ", Feld " .. tostring(feld ~= nil)) end
	if bild then
		local g = bild:FindFirstChildOfClass("SurfaceGui")
		if math.abs(bild.Size.X - MB.FLAECHE) > 0.01 or math.abs(bild.Size.Z - MB.FLAECHE) > 0.01 or g.PixelsPerStud ~= MB.PUNKTE then f("mitte", name .. ": Fläche und Bild passen nicht zusammen") end
		local buchstaben, bestien = {}, 0
		for _, e in g:GetChildren() do
			if e:IsA("GuiObject") then
				local r, seite = reicht(e)
				if e.Name == "Bestie" then
					bestien += 1
					if #e:GetDescendants() < 100 then f("mitte", name .. ": Bestie aus nur " .. #e:GetDescendants() .. " Teilen") end
				end
				if e.ClassName == "TextLabel" then
					table.insert(buchstaben, e.Text)
					if e:GetAttribute("Fest") ~= true then f("mitte", name .. ": Buchstabe ohne „Fest“") end
					if r > 13.1 then f("mitte", string.format("%s: Buchstabe reicht bis %.1f, der Ring endet bei 12,6", name, r)) end
				elseif seite > MB.FLAECHE / 2 + 0.01 then
					f("mitte", string.format("%s: %s reicht bis %.1f, die Fläche endet bei %.1f", name, e.Name, seite, MB.FLAECHE / 2))
				end
			end
		end
		if bestien ~= 1 then f("mitte", name .. ": " .. bestien .. " Bestien") end
		local text = table.concat(buchstaben)
		if text ~= "BLECHDUELLBLECHDUELL" then f("mitte", name .. ": Schrift „" .. text .. "“") end
		meist.bild = math.max(meist.bild, MB.zahl)
	end
	-- Leuchttafeln: nie mehr als erlaubt gleichzeitig an
	for _ = 1, 60 do RunService.Heartbeat:Fire(0.4) end
	local an = 0
	for _, t in o:GetDescendants() do
		if t.ClassName == "SurfaceGui" and t.Name == "Leuchttafel" and t.Enabled ~= false then an += 1 end
	end
	if an > (if welt == "neon" then Zier.TAFELN[3] else 0) then f("tafel", name .. " " .. an .. " an") end
	meist.tafel = math.max(meist.tafel, an)
	-- Landschaft: nichts wächst in die Arena hinein
	summe.kacheln += M.gelaende.kacheln
	for _, wo in M.gelaende.tabu do f("land", name .. " " .. wo) end
	meist.ferne = math.max(meist.ferne, Ferne.teile)
	-- Vögel: aus drei Klötzen werden richtige Vögel; ein zweiter Durchgang hängt nichts doppelt an
	Leben.suchen()
	Fern.bild(0.03)
	local vorher = 0
	for _, t in o:GetDescendants() do if t.Name == "Feder" then vorher += 1 end end
	Leben.suchen()
	M.lauf(1.2)
	Fern.bild(0.03)
	local nachher, leiber = 0, 0
	for _, t in o:GetDescendants() do
		if t.Name == "Feder" then
			nachher += 1
			local w = t:FindFirstChildOfClass("Weld")
			if t.Anchored or t.CanQuery or t.CanCollide or not w or not w.Part0 or w.Part1 ~= t then f("vogel", name .. ": Feder hängt nicht") end
		elseif t.Name == "Vogel" or t.Name == "Leib" and t.Parent:GetAttribute("Leben") == "vogel" then
			leiber += 1
			local k = 0
			for _, e in t:GetDescendants() do if e.Name == "Feder" then k += 1 end end
			if k ~= 6 then f("vogel", name .. ": Leib mit " .. k .. " Teilen") end
		end
	end
	if vorher ~= nachher or nachher ~= leiber * 6 then f("vogel", name .. ": " .. vorher .. " → " .. nachher .. " Teile an " .. leiber .. " Vögeln") end
	summe.voegel += leiber
	-- „Mittel“: weniger, „Niedrig“: nichts – und alles, was versteckt war, ist wieder zu sehen
	Lei.stufe = 2
	Zier.pruefen()
	Ferne.pruefen()
	fertig()
	meist.mittel, meist.ferneM = math.max(meist.mittel, Zier.teile), math.max(meist.ferneM, Ferne.teile)
	if Zier.teile > teile or Zier.teile > Zier.FENSTERTEILE[2] + Zier.NETZTEILE[2] + Zier.PAPIERTEILE[2] + 60 then f("mittel", name .. " " .. Zier.teile .. " statt " .. teile) end
	local z = 0
	for _, k in workspace:GetChildren() do if k.Name == "Zierwerk" then z += 1 end end
	if z ~= 1 then f("rest", name .. ": " .. z .. " Zierwerk-Ordner") end
	Lei.stufe = 1
	Zier.pruefen()
	Ferne.pruefen()
	M.lauf(1)
	local rest = 0
	for _, t in eigene() do if t:IsA("BasePart") then rest += 1 end end
	local v = versteckte()
	if rest > 0 or v > 0 or M.gelaende.kacheln > 0 then f("niedrig", string.format("%s: %d eigene Teile, %d versteckt, %d Kacheln", name, rest, v, M.gelaende.kacheln)) end
	-- Karte weg: nichts bleibt liegen
	Lei.stufe = 3
	Zier.pruefen()
	Ferne.pruefen()
	M.lauf(0.3) -- mitten im Bau
	Karten.abbauen()
	Zier.pruefen()
	Ferne.pruefen()
	M.lauf(1.5)
	rest = #eigene()
	for _, k in workspace:GetChildren() do if k.Name == "Fussschatten" then rest += 1 end end
	if rest > 0 or M.gelaende.kacheln > 0 then f("rest", name .. ": " .. rest .. " Teile, " .. M.gelaende.kacheln .. " Kacheln nach dem Abbau") end
end
local nW = 0
for _ in welten do nW += 1 end
pruefe("Alle 20 Karten und das Raketenfeld bekommen ihr Zierwerk und ihre Landschaft ohne Fehler", #fehler.bau == 0 and nW >= 11, if #fehler.bau > 0 then kurz(fehler.bau) else nW .. " Welten, " .. summe.kacheln .. " Kacheln Gelände")
pruefe("Niemand stößt daran, kein Schuss trifft es: jedes eigene Teil steht fest und ist durchlässig", #fehler.fest == 0, if #fehler.fest > 0 then kurz(fehler.fest) else "")
pruefe("Schatten und Fenster-Schmuck liegen auf dem Spielfeld und an seinen Wänden", #fehler.lage == 0, if #fehler.lage > 0 then kurz(fehler.lage) else summe.schatten .. " Schatten, davon " .. summe.schein .. " farbig")
pruefe("Zahl der Teile bleibt im Rahmen", #fehler.zahl == 0 and meist.ferne <= 900, if #fehler.zahl > 0 then kurz(fehler.zahl) else string.format("höchstens %d am Zierwerk, %d Schatten, %d in der Ferne", meist.zier, meist.schatten, meist.ferne))
pruefe("Mittelbild: jede Welt mit Bestie und Schriftzug, nichts ist am Rand abgeschnitten", #fehler.mitte == 0, if #fehler.mitte > 0 then kurz(fehler.mitte) else "höchstens " .. meist.bild .. " Flächen")
pruefe("Leuchttafeln: nie mehr als erlaubt gleichzeitig an", #fehler.tafel == 0 and meist.tafel > 4, if #fehler.tafel > 0 then kurz(fehler.tafel) else "höchstens " .. meist.tafel)
pruefe("Landschaft: Fels, Schnee und Wasser wachsen nirgends in die Arena", #fehler.land == 0 and summe.kacheln > 1000, if #fehler.land > 0 then kurz(fehler.land) else "")
pruefe("Vögel bekommen Kopf, Schnabel, Schwanz und Flügelspitzen – einmal, nicht bei jedem Nachsehen", #fehler.vogel == 0 and summe.voegel > 60, if #fehler.vogel > 0 then kurz(fehler.vogel) else summe.voegel .. " Vögel")
pruefe("„Mittel“ baut weniger als „Hoch“", #fehler.mittel == 0 and meist.mittel < meist.zier and meist.ferneM < meist.ferne, if #fehler.mittel > 0 then kurz(fehler.mittel) else string.format("höchstens %d statt %d, Ferne %d statt %d", meist.mittel, meist.zier, meist.ferneM, meist.ferne))
pruefe("„Niedrig“: nichts davon steht, und die einfachen Teile der Karte sind wieder zu sehen", #fehler.niedrig == 0, if #fehler.niedrig > 0 then kurz(fehler.niedrig) else "")
pruefe("Nach jeder Karte ist alles weg, auch wenn sie mitten im Bau verschwindet", #fehler.rest == 0, if #fehler.rest > 0 then kurz(fehler.rest) else "")
end
-- ---------- 3. Schatten unter den Robotern ----------
if TEIL ~= 1 then
	Karten.bauen(3)
	Lei.stufe = 3
	Zier.pruefen()
	fertig()
	local V = M.Vector3
	local function roboter(x: number, y: number, z: number): any
		local m = M.inst("Model", "Roboter")
		local w = M.inst("Part", "HumanoidRootPart")
		w.Size, w.CFrame = V.new(2, 2, 1), M.CFrame.new(x, y, z)
		w.Parent = m
		local h = M.inst("Humanoid", "Humanoid")
		h.HipHeight = 1
		h.Parent = m
		m.Parent = workspace
		return m
	end
	cam.Focus = M.CFrame.new(0, 5, 0)
	local liste = { roboter(3, 2, 4), roboter(-20, 9, 10), roboter(200, 2, 0) } -- einer steht, einer springt, einer ist zu weit weg
	for _ = 1, 30 do RunService.RenderStepped:Fire(1 / 60) end
	local p = workspace:FindFirstChild("Fussschatten")
	local function sichtbar(): { any }
		local l = {}
		local g = p and p:FindFirstChildOfClass("SurfaceGui")
		for _, e in if g then g:GetChildren() else {} do if e.Visible then table.insert(l, e) end end
		return l
	end
	local l = sichtbar()
	local nah, hoch = l[1], l[2]
	local breiter = nah ~= nil and hoch ~= nil and hoch.Size.X.Offset > nah.Size.X.Offset
	local durch = {}
	for i, e in l do durch[i] = e:FindFirstChildOfClass("UIShadow").Transparency end
	-- Ort zurückrechnen: Bildpunkte → Studs
	local ort = if nah then V.new(p.Position.X + (nah.Position.X.Offset / Boden.PUNKTE - 100), 0, p.Position.Z + (nah.Position.Y.Offset / Boden.PUNKTE - 100)) else V.new()
	liste[1]:Destroy()
	for _ = 1, 30 do RunService.RenderStepped:Fire(1 / 60) end
	local danach = #sichtbar()
	Lei.stufe = 1
	RunService.RenderStepped:Fire(1 / 60)
	local weg = workspace:FindFirstChild("Fussschatten") == nil
	pruefe("Jeder Roboter in der Nähe hat seinen Schatten am Boden; springt er, wird der blasser; auf „Niedrig“ gibt es keinen", #l == 2 and math.abs(ort.X - 3) < 0.1 and math.abs(ort.Z - 4) < 0.1 and durch[2] > durch[1] + 0.2 and breiter and danach == 1 and weg,
		string.format("%d Schatten, erster bei %.1f/%.1f, Durchsicht %.2f und %.2f, danach %d", #l, ort.X, ort.Z, durch[1] or -1, durch[2] or -1, danach))
end
if TEIL ~= 1 then -- Bauen in Häppchen (Leistung.bauzeit): Wer zugleich baut, teilt sich die Zeit; ist das Bild zu lang, werden die Häppchen kleiner
	Lei.setze(1)
	local arbeit = 0
	local an = true
	local function baustelle()
		M.task.spawn(function()
			local zeit = Lei.bauzeit(function() return an end)
			repeat
				uhrPlus += 0.0002 -- so lange dauert ein Stück
				arbeit += 0.0002
			until not zeit.weiter()
		end)
	end
	local function jeBild(n: number, dt: number): number -- Rechenzeit je Bild, am Ende dieser Bilder
		local letzte = 0
		for i = 1, n do
			arbeit = 0
			RunService.Heartbeat:Fire(dt)
			M.lauf(0.03)
			if i > n - 10 then letzte = math.max(letzte, arbeit) end
		end
		return letzte
	end
	baustelle()
	local eine = jeBild(60, 1 / 60)
	baustelle()
	baustelle()
	local drei = jeBild(60, 1 / 60)
	local eng = jeBild(20, 1 / 30) -- das Bild passt nicht mehr: kleiner
	local breit = jeBild(200, 1 / 30) -- es hilft nichts, das Spiel selbst braucht so lange: Im langen Bild ist Platz
	an = false
	jeBild(3, 1 / 60)
	local aus = jeBild(5, 1 / 60)
	pruefe("Bauen in Häppchen: Drei Baustellen zusammen rechnen je Bild nicht länger als eine", eine > 0.0035 and eine < 0.0046 and drei > 0.003 and drei < 0.0052, string.format("eine %.1f ms, drei %.1f ms", eine * 1000, drei * 1000))
	pruefe("Bauen in Häppchen: Reicht das Bild nicht, wird weniger gebaut – und mehr, wenn das Spiel ohnehin bei 30 Bildern läuft", eng < 0.0022 and breit > 0.006 and breit < 0.0105 and aus == 0,
		string.format("eng %.1f ms, breit %.1f ms, danach %.1f ms", eng * 1000, breit * 1000, aus * 1000))
end
if TEIL ~= 1 then -- Der Bau der Landschaft macht auch mitten in einer Kachel Pause, und der Wächter rechnet ihn nicht dem Gerät an
	local Gel, n = holen("client/Gelaende"), 0
	Gel.bauen(Gel.land("temple", 228, 146), 228, 146, function() n += 1 return true end)
	local kacheln = Gel.kacheln
	Gel.weg()
	pruefe("Landschaft: Auch mitten in einer Kachel wird gefragt, ob das Bild voll ist", n >= kacheln * 20, n .. " Fragen bei " .. kacheln .. " Kacheln")
	Lei.setze(0)
	for _ = 1, 1200 do RunService.Heartbeat:Fire(1 / 60) end
	for _ = 1, 600 do -- das Spiel braucht 1/60 s je Bild, dazu kommen 20 ms eigener Bau
		Lei.bau = 0.02
		RunService.Heartbeat:Fire(1 / 60 + 0.02)
	end
	pruefe("Auto: Der eigene Bau der Landschaft senkt die Stufe nicht", Lei.stufe == 3, "Stufe " .. Lei.stufe)
	Lei.bau = 0
	Lei.setze(1)
end
if TEIL ~= 1 then -- Dieselbe Stufe zweimal zu viel, jedes Mal erst spät im Match (nach Ablauf von L.PROBE)
	local function bilder(sek: number, dt: number) for _ = 1, math.ceil(sek / dt) do RunService.Heartbeat:Fire(dt) end end
	Lei.setze(0)
	bilder(20, 1 / 60)
	for _ = 1, 2 do
		bilder(120, 1 / 60)
		bilder(16, 1 / 32)
		bilder(80, 1 / 60)
		local k = M.inst("Model", "Karte")
		k.Parent = workspace
		k:Destroy()
	end
	pruefe("Auto: War dieselbe Stufe zweimal zu viel, bleibt es unten – auch wenn es erst spät im Match zu viel wurde", Lei.stufe == 2, "Stufe " .. Lei.stufe)
	Lei.setze(1)
end
if TEIL ~= 1 then -- 30-Hz-Bildschirm: jedes Bild dauert 1/30 s, auf jeder Stufe
	local function bilder(sek: number) for _ = 1, sek * 30 do RunService.Heartbeat:Fire(1 / 30) end end
	Lei.setze(0)
	bilder(60)
	local unten = Lei.stufe
	for _ = 1, 2 do
		bilder(120)
		local k = M.inst("Model", "Karte")
		k.Parent = workspace
		k:Destroy()
	end
	pruefe("Auto: Am 30-Hz-Bildschirm hilft Senken nichts – mit den nächsten Karten geht es wieder hinauf", unten == 1 and Lei.stufe == 3, "erst Stufe " .. unten .. ", dann " .. Lei.stufe)
	Lei.setze(1)
end
if TEIL ~= 1 then -- Die Lobby kommt in Häppchen an: erst 3 von 12 Hochhäusern, der Rest ein paar Bilder später
	Karten.abbauen()
	Lei.stufe = 3
	local lob, tuerme = M.inst("Model", "Lobby"), {}
	local function turm(i: number)
		local t = M.inst("Part", "Hochhaus")
		t.Size, t.CFrame, t.Anchored, t.Parent = M.Vector3.new(24, 70, 24), M.CFrame.new(4000 + (i - 6) * 40, 35, -300), true, lob
		table.insert(tuerme, t)
	end
	for i = 1, 3 do turm(i) end
	lob.Parent = workspace
	Ferne.pruefen()
	M.lauf(0.25)
	for i = 4, 12 do turm(i) end
	for _ = 1, 8 do
		Ferne.pruefen()
		M.lauf(0.25)
	end
	local mit, o = 0, workspace:FindFirstChild("LobbyFerne")
	for _, t in tuerme do
		for _, p in if o then o:GetDescendants() else {} do
			if p.Name == "Turmfenster" and math.abs(p.Position.X - t.Position.X) < 13 then mit += 1 break end
		end
	end
	lob:Destroy()
	Ferne.pruefen()
	pruefe("Lobby: Auch Hochhäuser, die ein paar Bilder später ankommen, bekommen ihre Fenster", mit == 12, mit .. " von 12")
end
if TEIL ~= 1 then -- Hoch → Mittel mitten im Match
	Lei.stufe = 3
	Karten.bauen(13)
	Zier.pruefen()
	Ferne.pruefen()
	fertig()
	local geraeumt, kacheln = M.gelaende.geraeumt, M.gelaende.kacheln
	Lei.stufe = 2
	Zier.pruefen()
	Ferne.pruefen()
	fertig()
	pruefe("Landschaft: Beim Umschalten von „Hoch“ auf „Mittel“ bleibt das Gelände stehen", kacheln > 0 and M.gelaende.geraeumt == geraeumt and M.gelaende.kacheln == kacheln, (M.gelaende.geraeumt - geraeumt) .. "-mal geräumt")
end
if TEIL ~= 1 then -- 40 % der Zierde sind da, dann stockt die Übertragung anderthalb Sekunden
	local function fenster(): number
		local n = 0
		for _, t in workspace:FindFirstChild("Ferne"):GetDescendants() do if t.Name == "Turmfenster" then n += 1 end end
		return n
	end
	Lei.stufe = 3
	Karten.bauen(2)
	Zier.pruefen()
	Ferne.pruefen()
	fertig()
	local soll = fenster()
	Karten.bauen(2)
	local zier = Karten.ordner:FindFirstChild("Zierde")
	local l, lager = zier:GetChildren(), M.inst("Model", "Lager")
	for i, t in l do if i > #l * 0.4 then t.Parent = lager end end
	Zier.pruefen()
	Ferne.pruefen()
	M.lauf(1.5)
	for _, t in lager:GetChildren() do t.Parent = zier end
	fertig()
	pruefe("Stockt die Übertragung der Karte 1,5 Sekunden, bekommen die Türme trotzdem ihre Fenster", soll > 0 and fenster() == soll, fenster() .. " von " .. soll)
end
if TEIL ~= 1 then -- Raketenkrieg: Ein Bauwerk (Attribut „Team“) steht schon, wenn der Rechner die Schatten baut
	local function schatten(mitBau: boolean): number
		Karten.bauen(1, D.RAKETENKARTE)
		if mitBau then
			local t = M.inst("Part", "Bau")
			t.Size, t.CFrame, t.Anchored, t.CanCollide = M.Vector3.new(9, 10, 9), M.CFrame.new(30, 5, 30), true, true
			t:SetAttribute("Team", 0)
			t.Parent = Karten.ordner
		end
		Lei.stufe = 3
		Zier.pruefen()
		Ferne.pruefen()
		fertig()
		return Boden.zahl
	end
	local ohne, mit = schatten(false), schatten(true)
	pruefe("Raketenkrieg: Bauwerke, die fallen können, bekommen keinen festen Schatten", mit == ohne, ohne .. " Schatten ohne, " .. mit .. " mit Bauwerk")
end
if TEIL ~= 1 then -- wie Zuschauen.luau: CameraType Scriptable, nur CFrame wird gesetzt; Focus bleibt am Ort des Todes stehen
	Lei.stufe = 2
	local m, w, h = M.inst("Model", "Roboter"), M.inst("Part", "HumanoidRootPart"), M.inst("Humanoid", "Humanoid")
	w.Size, w.CFrame, h.HipHeight = M.Vector3.new(2, 2, 1), M.CFrame.new(80, 2, 40), 1
	w.Parent, h.Parent, m.Parent = m, m, workspace
	cam.CameraType, cam.Focus, cam.CFrame = M.Enum.CameraType.Scriptable, M.CFrame.new(-90, 5, -45), M.CFrame.new(71, 8, 40)
	for _ = 1, 40 do RunService.RenderStepped:Fire(1 / 60) end
	local n, p = 0, workspace:FindFirstChild("Fussschatten")
	for _, e in if p then p:FindFirstChildOfClass("SurfaceGui"):GetChildren() else {} do
		if e.Visible and math.abs(p.Position.X + e.Position.X.Offset / Boden.PUNKTE - 100 - 80) < 0.2 then n += 1 end
	end
	m:Destroy()
	pruefe("Beim Zuschauen haben die Roboter vor der Kamera ihren Schatten", n == 1, n .. " Schatten")
end
if TEIL ~= 1 then -- UHR_SCHRITT: siehe Kopf der Datei
	local neuAlt, zahl, meist, wo = M.Instance.new, 0, 0, ""
	M.Instance.new = function(k, e) zahl += 1 return neuAlt(k, e) end
	UHR_SCHRITT = 0.0015
	for _, nr in { 13, 10 } do
		Lei.stufe = 3
		local m = Karten.bauen(nr)
		zahl = 0
		Zier.pruefen()
		Ferne.pruefen()
		for _ = 1, 3000 do
			if zahl > meist then meist, wo = zahl, m.th end
			zahl = 0
			if Zier.fertig and Ferne.fertig then break end
			M.lauf(0.03)
		end
	end
	UHR_SCHRITT = 0
	M.Instance.new = neuAlt
	pruefe("In keinem Bild entstehen mehr als 350 Instanzen auf einmal (Bäume, Mittelbild)", meist <= 350, meist .. " (" .. wo .. ")")
end
if TEIL ~= 1 then -- Dachtafeln der Neonstadt stehen frei: Von beiden Seiten leuchtet das Bild, ohne die einfachen Leuchtstriche davor
	Lei.stufe = 3
	Karten.bauen(2)
	Zier.pruefen()
	fertig()
	local bretter, striche = {}, {}
	for _, t in Karten.ordner:GetDescendants() do
		if t.Name == "Dachbild" then table.insert(bretter, t) elseif t.Name == "Dachschrift" then table.insert(striche, t) end
	end
	local an, davor = 0, 0
	for _, p in bretter do
		for _, s in { 1, -1, 1 } do -- einmal herum und zurück
			cam.CFrame = M.CFrame.lookAt((p.CFrame * M.CFrame.new(0, 1, s * 14)).Position, p.Position)
			for _ = 1, 40 do RunService.Heartbeat:Fire(0.4) end
			local seite = if s > 0 then M.Enum.NormalId.Back else M.Enum.NormalId.Front
			local g = nil
			for _, k in p:GetChildren() do if k.ClassName == "SurfaceGui" and k.Face == seite and k.Enabled ~= false then g = k end end
			if g then an += 1 end
			for _, x in striche do
				local o = p.CFrame:PointToObjectSpace(x.Position)
				if g and math.abs(o.X) < p.Size.X / 2 and math.abs(o.Y) < p.Size.Y / 2 and math.abs(o.Z) < 0.6 and x.LocalTransparencyModifier < 1 then davor += 1 end
			end
		end
	end
	pruefe("Leuchttafeln auf den Dächern: Von beiden Seiten hängt kein einfacher Leuchtstrich vor dem Bild", #bretter >= 6 and an == #bretter * 3 and davor == 0, #bretter .. " Tafeln, " .. an .. " Blicke, " .. davor .. " Striche davor")
end
if TEIL ~= 1 then -- Portale der Lobby: der Energie-Strudel (client/Portalbild.luau)
	local PO, Lob = holen("client/Portalbild"), holen("server/Lobby")
	Karten.abbauen()
	Lei.stufe = 3
	Lob.bauen()
	M.lauf(3)
	local lobby = workspace:FindFirstChild("Lobby")
	local function bild(): any return workspace:FindFirstChild("Portalbild") end
	local function zaehlen(klasse: string): number
		local n = 0
		for _, d in if bild() then bild():GetDescendants() else {} do if d.ClassName == klasse then n += 1 end end
		return n
	end
	local bahnen, fest = {}, 0
	for _, s in { 1, 2, 3 } do
		Lei.stufe = s
		PO.pruefen()
		bahnen[s] = zaehlen("Beam")
		for _, d in bild():GetDescendants() do if d.ClassName == "Part" and (d.CanCollide or d.CanQuery or d.CanTouch) then fest += 1 end end
	end
	pruefe("Portale: In allen dreien dreht sich ein Strudel, je Portal höchstens 90 Lichtbahnen, auf „Mittel“ und „Niedrig“ weniger; niemand stößt daran", #PO.portale == 3 and bahnen[3] <= 270 and bahnen[2] < bahnen[3] and bahnen[1] < bahnen[2] and bahnen[1] > 0 and fest == 0,
		bahnen[1] .. "/" .. bahnen[2] .. "/" .. bahnen[3] .. " Bahnen, " .. fest .. " feste Teile")
	-- Weich: Kein Punkt springt, auch nicht nach einem Hänger von drei Sekunden; nichts ragt in den Rahmen (innen 17,4 x 23,5)
	local p = PO.portale[2]
	local function orte(): { any }
		local l = {}
		for _, a in p.arme do for _, q in a.punkte do table.insert(l, q.a.Position) end end
		for _, r in p.rand do for _, q in r.punkte do table.insert(l, q.a.Position) end end
		return l
	end
	local ruck, draussen, mitten = 0, 0, {}
	for nr, lage in { M.Vector3.new(-30, 2, 14), M.Vector3.new(30, 2, 14), M.Vector3.new(0, -8, 5), M.Vector3.new(60, 20, 2) } do
		local auge = p.basis * lage
		for i = 1, 200 do PO.bewegen(p, 1 / 60, auge, p.basis * M.Vector3.new(0, -9, 6)) end
		local vor = orte()
		for i = 1, 240 do
			if i == 120 then PO.schlag(2) end
			PO.bewegen(p, if i == 60 then 3 else 1 / 60, auge, p.basis * M.Vector3.new(0, -9, 6))
			local jetzt = orte()
			for k, o in jetzt do
				if i ~= 60 then ruck = math.max(ruck, (o - vor[k]).Magnitude) elseif (o - vor[k]).Magnitude > 2.5 then ruck = 99 end
				if math.abs(o.X) > 8.7 or math.abs(o.Y) > 11.75 then draussen += 1 end
			end
			vor = jetzt
		end
		mitten[nr] = p.kernbild.Position.X.Scale
	end
	pruefe("Portale: Der Strudel läuft weich (je Bild höchstens 1 Stud, auch nach einem Hänger kein Sprung) und bleibt im Rahmen", ruck <= 1 and draussen == 0, string.format("größter Schritt %.2f Studs, %d Punkte draußen", ruck, draussen))
	pruefe("Portale: Die Tiefe wandert mit dem Betrachter – von links und von rechts gesehen liegt die Mitte auf verschiedenen Seiten", (mitten[1] - 0.5) * (mitten[2] - 0.5) < 0 and math.abs(mitten[1] - mitten[2]) > 0.2 and math.abs(mitten[4] - 0.5) < 0.4,
		string.format("%.2f und %.2f", mitten[1], mitten[2]))
	-- Druckwelle nur bei einer neuen eigenen Stimme
	local wellen = {}
	for i, q in PO.portale do q.schub = 0 end
	local function stand(phase: string, stimme: number?): string
		for _, q in PO.portale do q.schub = 0 end
		PO.stand({ phase = phase, meineStimme = stimme })
		local t = ""
		for _, q in PO.portale do if q.schub > 0 then t ..= q.nr end end
		return if t == "" then "-" else t
	end
	for _, w in { { "pause", nil }, { "pause", 3 }, { "pause", 3 }, { "pause", 1 }, { "spiel", 1 }, { "pause", 1 } } do table.insert(wellen, stand(w[1] :: any, w[2] :: any)) end
	pruefe("Portale: Die Druckwelle kommt genau einmal je neuer eigener Stimme, und nur im gewählten Portal", table.concat(wellen, " ") == "- 3 - 1 - 1", table.concat(wellen, " "))
	-- ---- Zweite Fassung (24.12. abends): Teilchen je Spielart, Klauen und Zahnkette, Antwort auf Stimmen, Führung, Hineinlaufen und Matchstart ----
	local MODI7 = { "dm", "tdm", "gg", "bz", "kl", "rk", "zm" }
	local vorn = p.basis * M.Vector3.new(0, -4, 28)
	local function lage(modus: string?, st: { number }?, mein: number?, rest: number?): any
		return { phase = "pause", wartet = rest == nil, rest = rest or 0, stimmen = st or { 0, 0, 0 }, meineStimme = mein, wahl = if modus then { { modus = modus }, { modus = modus }, { modus = modus } } else {} }
	end
	local function laufen(sek: number, figur: any?, jeBild: (() -> ())?)
		for _ = 1, math.ceil(sek * 60) do
			if PO.takt then PO.takt(1 / 60, vorn, nil, figur) end
			for _, q in PO.portale do PO.bewegen(q, 1 / 60, vorn, figur) end
			if jeBild then jeBild() end
		end
	end
	-- Teilchen, die der Dauerlauf in der Luft hält
	local function fliegt(): number
		local n = 0
		for _, e in bild():GetDescendants() do if e.ClassName == "ParticleEmitter" and e.Enabled then n += e.Rate * (e.Lifetime.a[1] + (e.Lifetime.a[2] or e.Lifetime.a[1])) / 2 end end
		return n
	end
	local emit, schwaelle, zeitpunkt = M.meta.METH.Emit, {} :: { any }, 0
	M.meta.METH.Emit = function(e: any, n: number?) table.insert(schwaelle, { e = e, n = n or 16, t = zeitpunkt }) end
	local spitzen, ruhig, arten, fremdBild, hoch = { 0, 0, 0 }, { 1e9, 1e9, 1e9 }, {} :: { [string]: string }, 0, -99
	for s = 1, 3 do
		Lei.stufe = s
		PO.pruefen()
		for _, m in MODI7 do
			PO.stand(lage(m))
			laufen(0.6)
			ruhig[s] = math.min(ruhig[s], fliegt())
			-- Stimmenregen: jede Zehntelsekunde eine neue Stimme, dazu läuft die eigene Figur ein und aus
			local n, da = { 0, 0, 0 }, 0
			table.clear(schwaelle)
			for i = 1, 40 do
				n[i % 3 + 1] += 1
				PO.stand(lage(m, table.clone(n), i // 8 % 3 + 1))
				laufen(0.1, PO.portale[i // 10 % 3 + 1].basis * M.Vector3.new(if i % 10 < 5 then 0 else 25, -9, 6.6), function() zeitpunkt += 1 / 60 end)
				da = fliegt()
				for _, w in schwaelle do if zeitpunkt - w.t < (w.e.Lifetime.a[2] or w.e.Lifetime.a[1]) then da += w.n end end
				spitzen[s] = math.max(spitzen[s], da)
			end
			if s == 3 then
				local z = {}
				for _, w in PO.portale[2].stoffe or {} do
					local e = w.e
					table.insert(z, e.Name)
					if not string.find(e.Texture, "^rbxasset://textures/particles/") then fremdBild += 1 end
					-- höchster Punkt über dem Boden der Halle, im ungünstigsten Fall gerade noch schräg nach oben geworfen
					local t = e.Parent
					local y = if t.ClassName == "Attachment" then (t.Parent.CFrame * t.CFrame).p.Y else t.Position.Y + t.Size.Y / 2
					local v = (e.Speed.a[2] or e.Speed.a[1]) * math.sin(math.rad(e.SpreadAngle.Y))
					for _ = 1, math.ceil((e.Lifetime.a[2] or e.Lifetime.a[1]) * 60) do
						v = (v + e.Acceleration.Y / 60) * 0.5 ^ ((e.Drag or 0) / 60)
						y += v / 60
						hoch = math.max(hoch, y - (PO.portale[2].basis.Position.Y - 12))
					end
				end
				table.sort(z)
				arten[m] = table.concat(z, "+")
			end
		end
	end
	M.meta.METH.Emit = emit
	pruefe("Portale: Gleichzeitig fliegen über alle drei höchstens 450 Teilchen („Hoch“), 200 („Mittel“), 60 („Niedrig“) – auch wenn alle auf einmal abstimmen; in Ruhe sind es überall einige", spitzen[1] <= 60 and spitzen[2] <= 200 and spitzen[3] <= 450 and ruhig[1] >= 20 and ruhig[2] >= 80 and ruhig[3] >= 200,
		string.format("Spitze %.0f/%.0f/%.0f, Ruhe %.0f/%.0f/%.0f", spitzen[1], spitzen[2], spitzen[3], ruhig[1], ruhig[2], ruhig[3]))
	local gleich, zeug = 0, {}
	for _, m in MODI7 do
		local a = arten[m] or ""
		if a == "" or zeug[a] then gleich += 1 end
		zeug[a] = true
	end
	pruefe("Portale: Jede der sieben Spielarten wirft ihr eigenes Zeug heraus, nur mit Bildern, die Roblox mitbringt", gleich == 0 and fremdBild == 0, gleich .. " ohne eigenes, " .. (arten.dm or "-") .. " | " .. (arten.zm or "-"))
	pruefe("Portale: Nichts davon fliegt vor das Schild mit Spielart, Karte und Stimmen (ab 26,7 Studs)", hoch > 0 and hoch < 26.7, string.format("höchstens %.1f Studs", hoch))
	-- Wer führt? Wo kommt eine Stimme dazu? Was passiert vor dem Start und beim Hineinlaufen?
	Lei.stufe = 3
	PO.stand({ phase = "spiel" })
	PO.pruefen()
	PO.stand(lage("dm"))
	laufen(1)
	local q1, q2, q3 = PO.portale[1], PO.portale[2], PO.portale[3]
	for _, q in PO.portale do q.schub = 0 end
	PO.stand(lage("dm", { 0, 0, 1 }))
	local fremd = q1.schub == 0 and q2.schub == 0 and q3.schub > 0.3 and q3.schub < 1
	laufen(3)
	local fuehrt = (q3.fuehrung or 0) > 0.9 and (q1.fuehrung or 1) < 0.1
	PO.stand(lage("dm", { 0, 0, 1 }, nil, 2))
	laufen(0.9)
	PO.stand(lage("dm", { 0, 0, 1 }, nil, 1))
	local flamme = q3.schub
	laufen(0.5)
	local start = flamme == 1 and (q3.laden or 0) > 0.5 and (q1.ruhe or 0) > 0.5 and (q1.ruhe or 0) > (q3.ruhe or 0) + 0.4
	PO.stand(lage("dm", { 0, 0, 0 }))
	laufen(4)
	local risse, draussenVor = 0, 0
	M.meta.METH.Emit = function(e: any) if e.Name == "Riss" then risse += 1 end end
	laufen(1, q2.basis * M.Vector3.new(0, -9, 25))
	draussenVor = risse
	laufen(2, q2.basis * M.Vector3.new(0, -9, 12)) -- hinein und stehen bleiben
	M.meta.METH.Emit = emit
	pruefe("Portale: Eine fremde Stimme schlägt nur in ihrem Portal und schwächer als die eigene; wer führt, glüht; kurz vor dem Start flammt es auf und die anderen treten zurück; Hineinlaufen zählt genau einmal", fremd and fuehrt and start and draussenVor == 0 and risse == 1,
		"fremd " .. tostring(fremd) .. ", führt " .. tostring(fuehrt) .. ", Start " .. tostring(start) .. ", Durchgang " .. draussenVor .. "/" .. risse)
	-- Kein Flackern: Egal in welchem Takt Stimmen ankommen, das Licht wechselt höchstens dreimal je Sekunde zwischen hell und dunkel (gefährlich ist nicht der Dauerregen, sondern etwa jede halbe Sekunde)
	local wechselMax, beiTakt, n = 0, 0, 0
	for _, ab in { 0.05, 0.2, 0.3, 0.4, 0.5, 0.6, 0.8 } do
		PO.stand(lage("dm", { 0, n, 0 }))
		laufen(3)
		local kurve = {}
		for i = 1, math.ceil(5 / ab) do
			n += 1
			PO.stand(lage("dm", { 0, n, 0 }, 1))
			PO.stand(lage("dm", { 0, n, 0 }, 2))
			laufen(ab, nil, function() table.insert(kurve, q2.blitz.Brightness) end)
		end
		local wechsel, hell, dunkel, rauf = 0, kurve[1], kurve[1], true
		for _, h in kurve do
			if rauf then
				hell = math.max(hell, h)
				if h < hell * 0.85 then rauf, dunkel, wechsel = false, h, wechsel + 1 end
			else
				dunkel = math.min(dunkel, h)
				if h > dunkel * 1.15 then rauf, hell, wechsel = true, h, wechsel + 1 end
			end
		end
		local je = wechsel / (#kurve / 60)
		if je > wechselMax then wechselMax, beiTakt = je, ab end
	end
	pruefe("Portale: In keinem Takt der Stimmen flackert es (höchstens 3 Wechsel je Sekunde)", wechselMax > 0 and wechselMax <= 3, string.format("schlimmstens %.1f je Sekunde, bei einer Stimme alle %.2f s", wechselMax, beiTakt))
	-- Weich: Keine Schicht springt sichtbar an den Anfang zurück, kein Zahn und keine Klaue macht einen Satz; Verläufe bleiben unberührt, und es wird wenig gesetzt
	local alt: any, gesetzt, verlauf = M.meta.I.__newindex, 0, 0
	M.meta.I.__newindex = function(s: any, k: any, v: any)
		gesetzt += 1
		if type(v) == "table" and (v._t == "ColorSequence" or v._t == "NumberSequence") then verlauf += 1 end
		return alt(s, k, v)
	end
	laufen(10)
	M.meta.I.__newindex = alt
	local jeBild = gesetzt / 600
	local vorB, vorT, sprung, satz, neustart, zugeschlagen = {}, {}, 0, 0, 0, 0
	local eisen = {}
	for _, t in bild():GetDescendants() do if t.ClassName == "Part" and t.Transparency < 1 then table.insert(eisen, t) end end
	for i = 1, 1200 do
		if i == 500 then PO.schlag(2) end
		PO.bewegen(q2, if i == 700 then 3 else 1 / 60, vorn, nil)
		for _, s in q2.schichten or {} do
			local g, d = s.bild.Size.X.Scale, s.bild.ImageTransparency
			local a = vorB[s]
			if a and g > a[1] * 1.2 then
				neustart += 1
				if a[2] < 0.85 or d < 0.85 then sprung += 1 end
			end
			vorB[s] = { g, d }
		end
		for _, t in eisen do
			local o = t.Position
			if vorT[t] then satz = math.max(satz, (o - vorT[t]).Magnitude * (if i == 700 then 0.4 else 1)) end -- Bild 700: Hänger von drei Sekunden
			vorT[t] = o
		end
		for _, k in q2.klauen or {} do if k.hub <= -0.2 then zugeschlagen += 1 end end
	end
	pruefe("Portale: Die Schleife hat keine sichtbare Naht, Zähne und Klauen bewegen sich ohne Satz, und die Klauen schlagen wirklich zu", neustart > 10 and sprung == 0 and satz < 1.2 and satz > 0.02 and zugeschlagen > 0, neustart .. " Neuanfänge, " .. sprung .. " sichtbar, größter Schritt " .. string.format("%.2f", satz))
	pruefe("Portale: Je Bild werden für alle drei zusammen höchstens 600 Eigenschaften gesetzt, nie ein Farb- oder Größenverlauf", jeBild <= 600 and verlauf == 0, string.format("%.0f je Bild, %d Verläufe", jeBild, verlauf))
	-- Jede Lichtbahn fängt ihr Bild von vorn an. Passt nicht genau eine ganze Zahl Bilder hinein, reißt die Flamme an der Nahtstelle zur nächsten Bahn hart ab.
	local rest, flammen = 0, 0
	for _ = 1, 40 do
		PO.bewegen(q2, 0.1, vorn, q2.basis * M.Vector3.new(0, -9, 12))
		for _, d in q2.ordner:GetDescendants() do
			if d.ClassName ~= "Beam" or not string.find(d.Texture or "", "fire_main", 1, true) then continue end
			local a, b, lang = d.Attachment0.CFrame, d.Attachment1.CFrame, 0
			local vor = a.Position
			for i = 1, d.Segments do -- so lang, wie Roblox die Bahn aus geraden Stücken legt
				local u = i / d.Segments
				local o = a.Position * (1 - u) ^ 3 + (a.Position + a.RightVector * d.CurveSize0) * (3 * u * (1 - u) ^ 2) + (b.Position - b.RightVector * d.CurveSize1) * (3 * u * u * (1 - u)) + b.Position * u ^ 3
				lang += (o - vor).Magnitude
				vor = o
			end
			local bilder = if d.TextureMode == M.Enum.TextureMode.Stretch then d.TextureLength else lang / d.TextureLength
			flammen += 1
			rest = math.max(rest, math.abs(bilder - math.round(bilder)))
		end
	end
	pruefe("Portale: Die Flammen laufen ohne harte Kante von einer Lichtbahn in die nächste", flammen > 0 and rest < 0.02, string.format("%d Bahnen, größter Versatz %.2f Bildlängen", flammen, rest))
	-- Schichten: Was tiefer steckt (kleiner ist), liegt gleich nach dem Bauen über dem Größeren. Auf „Niedrig“ bleibt dieses Bild stehen
	local paare, verkehrt = 0, 0
	for s = 1, 3 do
		Lei.stufe = s
		PO.pruefen()
		for _, q in PO.portale do
			for _, a in q.schichten or {} do
				for _, b in q.schichten do
					if a.bild.Size.X.Scale < b.bild.Size.X.Scale * 0.95 then
						paare += 1
						if a.bild.ZIndex <= b.bild.ZIndex then verkehrt += 1 end
					end
				end
			end
		end
	end
	pruefe("Portale: Im Schlund liegt von Anfang an das Tiefe über dem Vorderen, auf jeder Stufe", paare > 0 and verkehrt == 0, paare .. " Paare, " .. verkehrt .. " verkehrt")
	-- Nachgezählt: jedes Teilchen einzeln von der Geburt bis zum Ende. Heikel sind die letzten Sekunden vor dem Start – die Portale fahren herunter, das Alte fliegt noch,
	-- und zugleich kommen überall noch Stimmen an
	local voll = { 0, 0, 0 }
	for s = 1, 3 do
		Lei.stufe = s
		PO.stand({ phase = "pause", stimmen = { 0, 0, 0 } })
		PO.pruefen()
		for nr = 1, 7 do
			local bild30, ende, da, uebrig = 0, {} :: { [number]: number }, 0, {} :: { [any]: number }
			local function geburt(e: any, n: number)
				local von, bis = e.Lifetime.a[1], e.Lifetime.a[2] or e.Lifetime.a[1]
				for k = 1, n do
					local t = bild30 + math.max(1, math.ceil((von + (bis - von) * (k - 0.5) / n) * 30))
					ende[t] = (ende[t] or 0) + 1
				end
				da += n
			end
			M.meta.METH.Emit = function(e: any, n: number?) geburt(e, n or 16) end
			local n = { 0, 0, 0 }
			for i = 1, 12 * 30 do
				bild30 = i
				da -= ende[i] or 0
				local sek = i / 30
				if i % 8 == 1 then -- der Server prüft alle Viertelsekunde
					if sek > 4 then for _ = 1, 2 do local k = math.random(1, 3) n[k] += 1 end end -- die Führung springt hin und her
					PO.stand(lage(MODI7[nr], table.clone(n), if sek > 4 then math.random(1, 3) else nil, if sek > 4 then math.max(0, math.ceil(12 - sek)) else nil))
				end
				if PO.takt then PO.takt(1 / 30, vorn, nil, nil) end
				local figur = PO.portale[i // 40 % 3 + 1].basis * M.Vector3.new(if i % 40 < 20 then 0 else 25, -9, 6.6) -- läuft überall ein und aus
				for _, q in PO.portale do
					if s > 1 then PO.bewegen(q, 1 / 30, vorn, figur) end
					for _, l in { q.quellen or {}, q.stoffe or {} } do
						for _, w in l do
							local neu = (uebrig[w] or 0.5) + w.e.Rate / 30
							uebrig[w] = neu % 1
							for _ = 1, math.floor(neu) do
								local von, bis = w.e.Lifetime.a[1], w.e.Lifetime.a[2] or w.e.Lifetime.a[1]
								local t = i + math.max(1, math.ceil((von + (bis - von) * math.random()) * 30))
								ende[t] = (ende[t] or 0) + 1
								da += 1
							end
						end
					end
				end
				voll[s] = math.max(voll[s], da)
			end
		end
	end
	M.meta.METH.Emit = emit
	PO.stand({ phase = "pause", stimmen = { 0, 0, 0 } })
	pruefe("Portale: Einzeln nachgezählt bleibt es auch in den letzten Sekunden vor dem Start mit Luft unter 450/200/60 Teilchen (hier höchstens 405/190/60)", voll[1] > 20 and voll[1] <= 60 and voll[2] > 80 and voll[2] <= 190 and voll[3] > 200 and voll[3] <= 405, string.format("Spitze %d/%d/%d", voll[1], voll[2], voll[3]))
	laufen(4)
	-- Sparen: weit weg und hinter dem Rücken weniger Teilchen, außer Sicht gar keine; kommt man zurück, sind alle wieder da
	local menge = {}
	for i, w in { { 45, -1 }, { 100, -1 }, { 45, 1 }, { 400, -1 }, { 45, -1 } } do
		local auge = PO.portale[2].basis * M.Vector3.new(0, 0, w[1])
		if PO.takt then PO.takt(0.3, auge, PO.portale[2].basis:VectorToWorldSpace(M.Vector3.new(0, 0, w[2])), nil) end
		menge[i] = fliegt()
	end
	pruefe("Portale: Fern und hinter dem Rücken fliegen weniger Teilchen, ganz weit weg keine, danach wieder alle", menge[2] < menge[1] * 0.85 and menge[3] < menge[1] * 0.5 and menge[4] == 0 and menge[5] == menge[1] and menge[1] > 200,
		string.format("nah %.0f, fern %.0f, im Rücken %.0f, weit weg %.0f, zurück %.0f", menge[1], menge[2], menge[3], menge[4], menge[5]))
	PO.stand({ phase = "pause", stimmen = { 0, 0, 0 } })
	-- „Niedrig“ steht still; ist die Lobby weg, ist auch der Strudel weg
	PO.start()
	local function bilder60() for _ = 1, 60 do RunService.RenderStepped:Fire(1 / 60) end end -- eine Sekunde
	cam.CFrame = M.CFrame.lookAt(p.basis * M.Vector3.new(0, 0, 40), p.basis.Position)
	Lei.stufe = 1
	bilder60()
	local vorher = PO.schritte
	bilder60()
	local still = PO.schritte - vorher
	Lei.stufe = 3
	bilder60()
	vorher = PO.schritte
	bilder60()
	local laeuft = PO.schritte - vorher
	lobby:Destroy()
	PO.stand({ phase = "spiel" }) -- Matchstart
	local gleichWeg = bild() == nil
	bilder60()
	pruefe("Portale: Mit dem Matchstart ist im selben Augenblick alles abgeräumt", gleichWeg)
	pruefe("Portale: Auf „Niedrig“ bewegt sich nichts, auf „Hoch“ jedes Bild; ohne Lobby bleibt nichts liegen", still == 0 and laeuft >= 60 and bild() == nil and #PO.portale == 0, still .. " / " .. laeuft .. " Schritte, danach " .. #PO.portale .. " Portale")
end
pruefe("Nichts benutzt, was echtes Roblox ablehnt (Eigenschaft, Wert, Klasse, Enum)", #M.verboten == 0, if #M.verboten > 0 then #M.verboten .. "x, z. B. " .. table.concat(M.verboten, " | ", 1, math.min(3, #M.verboten)) else "")
print(gut .. " Zierwerk-Prüfungen bestanden, " .. schlecht .. " fehlgeschlagen")
if schlecht > 0 then error("FEHLER in der Zierwerk-Prüfung") end
