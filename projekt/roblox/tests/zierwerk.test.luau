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
	local feld = Karten.aktuell.feld == true -- Raketenfeld: Gräben und Tunnel, darum weder Zierwerk noch Bodenlicht (eigene Zierde: client/RkZier.luau, tests/rkfeld.sh)
	if not schatten then if not feld then f("lage", name .. " ohne Bodenlicht") end else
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
	if z ~= (if Karten.aktuell.feld == true then 0 else 1) then f("rest", name .. ": " .. z .. " Zierwerk-Ordner") end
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
if TEIL ~= 1 then -- Portale der Lobby: der Riss (server/Portalbau.luau, client/Portalriss.luau, Portalbild.luau, Portalgang.luau)
	local PO, Lob = holen("client/Portalbild"), holen("server/Lobby")
	Karten.abbauen()
	Lei.stufe = 3
	Lob.bauen()
	M.lauf(3)
	local lobby = workspace:FindFirstChild("Lobby")
	local V = M.Vector3.new
	do -- Bildschirm: schreibt die Lobby vorn etwas um, steht es auch hinten
		Lob.anzeigen({ { modusName = "A", karteName = "B" }, { modusName = "C", karteName = "D" }, { modusName = "E", karteName = "F" } } :: any, { 0, 4, 0 }, 9, true)
		local seiten, ungleich, vier = 0, 0, false
		for _, b in lobby:GetChildren() do
			if b.Name ~= "Bildschirm" then continue end
			local texte = {}
			for _, g in b:GetChildren() do
				if g.ClassName ~= "SurfaceGui" then continue end
				local l = { if g.AutoLocalize == false then "" else "übersetzt sich selbst" }
				for _, k in g:GetChildren() do if k.ClassName == "TextLabel" then table.insert(l, k.Text) end end
				table.insert(texte, table.concat(l, "|"))
			end
			seiten += #texte
			if #texte ~= 2 or texte[1] ~= texte[2] or string.find(texte[1], "übersetzt") then ungleich += 1 end
			if string.find(texte[1] or "", "4", 1, true) then vier = true end
		end
		pruefe("Portale: Der Bildschirm hat zwei Gesichter und zeigt vorn und hinten immer dasselbe", seiten == 14 and ungleich == 0 and vier, seiten .. " Gesichter, " .. ungleich .. " ungleich")
	end
	-- Die sieben Portale der echten Halle (Nummer = Spielart)
	local MODI7 = { "dm", "tdm", "gg", "bz", "kl", "rk", "zm" }
	local function platz(nr: number): any return holen("shared/Hallenmass").portal(Lob.MITTE, nr) end
	do -- Farben: Weg, Schild und Kachel (Regeln.luau) haben dieselbe Farbe wie der Rand des Risses (Portalstoff.luau)
		local anders, da = {}, 0
		local Reg, ST = holen("shared/Regeln"), holen("client/Portalstoff").STOFFE
		local function gleich(a: any, hex: string): boolean
			local b = M.Color3.fromHex(hex)
			return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.03
		end
		for i, m in MODI7 do
			local st = ST[m]
			if Reg.PORTALE[i] ~= m or not gleich(st.kante2 or st.kante, Reg.PORTALFARBE[m]) or (Reg.PORTALFARBE2[m] ~= nil) ~= (st.kante2 ~= nil) or st.kante2 and not gleich(st.kante, Reg.PORTALFARBE2[m]) then table.insert(anders, m) end
			local h = holen("shared/Hallenmass").PORTALE[i] -- danach richten sich Wege, Schwellen und Schild in der Halle
			if h.art ~= m or not gleich(h.farbe, Reg.PORTALFARBE[m]) or not gleich(h.farbe2, Reg.PORTALFARBE2[m] or Reg.PORTALFARBE[m]) then table.insert(anders, m .. " in der Halle") end
			for _, a in lobby:GetChildren() do if a.Name == "PortalAnker" and a:GetAttribute("Nr") == i and not gleich(a:GetAttribute("Farbe"), Reg.PORTALFARBE[m]) then table.insert(anders, m .. " am Portal") end end
		end
		for _, a in lobby:GetChildren() do if a.Name == "PortalAnker" and (a.Position - platz(a:GetAttribute("Nr")).Position).Magnitude < 0.5 then da += 1 end end
		pruefe("Portale: Nummer, Ort und Farbe sind überall dieselben (Regeln, Halle, Riss)", #anders == 0 and da == 7, table.concat(anders, " ") .. " anders, " .. da .. " am Ort")
	end
	local function bild(): any return workspace:FindFirstChild("Portalbild") end
	local function zaehlen(klasse: string): number
		local n = 0
		for _, d in if bild() then bild():GetDescendants() else {} do if d.ClassName == klasse then n += 1 end end
		return n
	end
	-- Das Gestell des Servers: Wie viele Teile gehören zu einem Portal? (Boden und Wände der Halle nicht)
	local function gestell(basis: any): (number, number)
		local n, schirm = 0, 0
		for _, t in lobby:GetChildren() do
			if not t:IsA("BasePart") then continue end
			local o = basis:PointToObjectSpace(t.Position)
			if math.abs(o.X) > 21 or math.abs(o.Z) > 13 then continue end
			if string.find(t.Name, "^Portal") or t.Name == "Gehaeuse" or t.Name == "Bildschirm" or t.Name == "Schirmholm" then n += 1 end
			if t.Name == "Bildschirm" then for _, g in t:GetChildren() do if g.ClassName == "SurfaceGui" then schirm += 1 end end end
		end
		return n, schirm
	end
	local bahnen, bauteile, alle, fest, bilder, lichter = {}, {}, {}, 0, 0, 0
	for _, s in { 1, 2, 3 } do
		Lei.stufe = s
		PO.pruefen()
		bahnen[s], bauteile[s], alle[s] = zaehlen("Beam") / 7, 0, zaehlen("Part")
		for _, t in lobby:GetChildren() do if string.find(t.Name, "^Portal") or t.Name == "Gehaeuse" or t.Name == "Bildschirm" or t.Name == "Schirmholm" then alle[s] += 1 end end
		for _, q in PO.portale do
			local n = gestell(q.basis)
			for _, d in q.ordner:GetDescendants() do if d.ClassName == "Part" then n += 1 end end
			bauteile[s] = math.max(bauteile[s], n)
		end
		local l = zaehlen("PointLight")
		for _, t in lobby:GetDescendants() do if t.ClassName == "PointLight" and t.Parent and t.Parent.Name == "PortalLichtpunkt" then l += 1 end end
		lichter = math.max(lichter, l)
		for _, d in bild():GetDescendants() do if d.ClassName == "Part" and (d.CanCollide or d.CanQuery or d.CanTouch) then fest += 1 end end
		bilder += zaehlen("SurfaceGui") -- keine flache Drehscheibe mehr
	end
	pruefe("Portale: Sieben Risse stehen, zusammen höchstens 1300/800/450 Bauteile (Hoch/Mittel/Niedrig, Gestell mitgezählt), je Portal höchstens 186/114/64, höchstens zehn Lichter und 60 Lichtbahnen je Portal; niemand stößt an den Riss",
		#PO.portale == 7 and alle[3] <= 1300 and alle[2] <= 800 and alle[1] <= 450 and bauteile[3] <= 186 and bauteile[2] <= 114 and bauteile[1] <= 64 and bahnen[3] <= 60 and bahnen[2] <= bahnen[3] and bahnen[1] < bahnen[2] and bahnen[1] > 0 and lichter >= 7 and lichter <= 10 and fest == 0 and bilder == 0,
		string.format("%d Portale, zusammen %d/%d/%d, je Portal %d/%d/%d, Bahnen %.0f/%.0f/%.0f, %d Lichter, %d feste, %d Bilder", #PO.portale, alle[3] or 0, alle[2] or 0, alle[1] or 0, bauteile[3] or 0, bauteile[2] or 0, bauteile[1] or 0, bahnen[3], bahnen[2], bahnen[1], lichter, fest, bilder))
	-- Rundherum gleich gut: das Gestell steht vorn und hinten gleich weit vor, der Bildschirm hat zwei Gesichter mit demselben Text, der Weg hindurch ist frei
	do
		local q = PO.portale[2]
		local vornW, hintenW, imWeg, gesichter = 0, 0, 0, 0
		local spann = { 0, 0, 0 }
		for _, t in lobby:GetChildren() do
			if not t:IsA("BasePart") then continue end
			local o = q.basis:ToObjectSpace(t.CFrame)
			if math.abs(o.X) > 21 or math.abs(o.Z) > 13 then continue end
			if not (string.find(t.Name, "^Portal") or t.Name == "Gehaeuse" or t.Name == "Bildschirm" or t.Name == "Schirmholm") then continue end
			local g = t.Size
			local r, u, l = o.RightVector, o.UpVector, o.LookVector
			local hz = (math.abs(r.Z) * g.X + math.abs(u.Z) * g.Y + math.abs(l.Z) * g.Z) / 2
			local hx = (math.abs(r.X) * g.X + math.abs(u.X) * g.Y + math.abs(l.X) * g.Z) / 2
			local hy = (math.abs(r.Y) * g.X + math.abs(u.Y) * g.Y + math.abs(l.Y) * g.Z) / 2
			spann = { math.max(spann[1], math.abs(o.X) + hx), math.max(spann[2], o.Y + hy), math.max(spann[3], math.abs(o.Z) + hz) }
			if o.Y > 1.5 and math.abs(o.X) > 1 and t.Name ~= "PortalStein" then vornW, hintenW = math.max(vornW, hz - o.Z), math.max(hintenW, hz + o.Z) end
			-- ein Roboter ist 3 breit und 5 hoch: mitten hindurch darf nichts Festes stehen, was höher als 0,65 ist
			if t.CanCollide and math.abs(o.X) - hx < 2.6 and o.Y - hy < 6 and o.Y + hy > 0.65 then imWeg += 1 end
			if t.Name == "Bildschirm" then for _, s in t:GetChildren() do if s.ClassName == "SurfaceGui" then gesichter += 1 end end end
		end
		pruefe("Portale: Von hinten so gut wie von vorn – das Gestell steht auf beiden Seiten gleich weit vor, mitten hindurch ist frei, und es passt in den Platz, den die Halle lässt (34+ breit, 48 hoch, 14 tief)",
			vornW > 1 and math.abs(vornW - hintenW) < 0.05 and imWeg == 0 and gesichter == 2 and spann[1] < 20 and spann[2] < 48 and spann[3] < 14,
			string.format("vorn %.2f, hinten %.2f, im Weg %d, Gesichter %d, halbe Breite %.1f, Höhe %.1f, halbe Tiefe %.1f", vornW, hintenW, imWeg, gesichter, spann[1], spann[2], spann[3]))
	end
	-- Tiefe: Die Welt im Riss rutscht gegen den Blick, liegt immer hinter der Öffnung und bleibt hinter dem Rahmen; kein Stück springt
	local p = PO.portale[2]
	local ruck, falsch, draussen, mitten = 0, 0, 0, {}
	local function ferne(): number -- so weit ist die ferne Schicht gerade zur Seite gerückt
		local n, s = 0, 0
		for _, x in p.riss.schatten do
			if x.e ~= 1 or x.t.Transparency >= 1 then continue end
			local o = p.basis:PointToObjectSpace(x.t.Position)
			n += 1
			s += if o.Z > 0 then o.X - x.x else o.X + x.x
		end
		return if n > 0 then s / n else 0
	end
	for nr, lage in { V(-30, 6, -14), V(30, 6, -14), V(-30, 6, 14), V(0, 6, -40), V(60, 20, 3) } do
		local auge = p.basis * lage
		for _ = 1, 200 do PO.bewegen(p, 1 / 60, auge, p.basis * V(0, 2.4, -12)) end
		local vor = {}
		for i = 1, 240 do
			if i == 120 then PO.schlag(2) end
			if i % 40 == 0 then p.rang = i // 40 % 7 + 1 end -- der Rang wechselt mitten im Lauf: Auch das darf man nicht sehen
			PO.bewegen(p, if i == 60 then 3 else 1 / 60, auge, p.basis * V(0, 2.4, -12))
			for _, l in { p.riss.splitter, p.riss.kante, p.riss.krone } do
				for _, s in l do
					local o = s.t.Position
					if vor[s] then ruck = math.max(ruck, (o - vor[s]).Magnitude * (if i == 60 then 0.5 else 1)) end
					vor[s] = o
				end
			end
			for _, x in p.riss.schatten do
				if x.t.Transparency >= 1 then continue end
				local o = p.basis:PointToObjectSpace(x.t.Position)
				if o.Z * lage.Z >= 0 then falsch += 1 end
				if math.abs(o.X) > 9.5 or o.Y > 21 then draussen += 1 end
			end
			if p.basis:PointToObjectSpace(p.riss.himmelteil.Position).Z * lage.Z >= 0 then falsch += 1 end
		end
		mitten[nr] = ferne()
	end
	p.rang = 1
	pruefe("Portale: Rand, Krone und Splitter bewegen sich ohne Sprung (je Bild höchstens 1,2 Studs, auch nach einem Hänger und wenn der Rang wechselt)", ruck > 0.05 and ruck <= 1.2, string.format("größter Schritt %.2f Studs", ruck))
	pruefe("Portale: Der Riss hat Tiefe – die Welt dahinter wandert mit dem Betrachter, von vorn wie von hinten, und bleibt im Rahmen", mitten[1] < -0.8 and mitten[2] > 0.8 and mitten[3] < -0.8 and math.abs(mitten[4]) < 0.3 and falsch == 0 and draussen == 0,
		string.format("%.2f, %.2f, %.2f, %.2f; %d falsche Seite, %d draußen", mitten[1], mitten[2], mitten[3], mitten[4], falsch, draussen))
	-- Nie leer: jede Spielart, jede Kartenwelt, von vorn und von hinten – Himmel, Horizontlicht und Schattenrisse in allen drei Entfernungen, nirgends eine schwarze Fläche
	do
		local leer, dunkel, anders, welten = {}, 1, 0, 0
		local Welt = holen("client/Portalwelt")
		local Riss = holen("client/Portalriss")
		for _, m in MODI7 do
			local st = holen("client/Portalstoff").STOFFE[m]
			for th in Welt.SZENEN do
				welten += 1
				Riss.welt(p.riss, th, st)
				local bilder: { [number]: { any } } = { {}, {} }
				for seite = 1, 2 do
					local auge = p.basis * V(0, 6, if seite == 1 then -20 else 20)
					p.blickX = 99
					for _ = 1, 40 do PO.bewegen(p, 1 / 30, auge, nil) end
					local arten = { 0, 0, 0 }
					for i, x in p.riss.schatten do
						if x.t.Transparency >= 1 or x.t.LocalTransparencyModifier > 0.05 then continue end
						arten[x.e] += 1
						local o = p.basis:PointToObjectSpace(x.t.Position)
						bilder[seite][i] = V(if seite == 1 then o.X else -o.X, o.Y, 0)
					end
					local hell = 0
					for _, b in p.riss.himmel do
						if not b.Enabled or b.LocalTransparencyModifier > 0.05 then hell = -99 end
						local c: any = b.Color.a[1] -- (Nachbildung: ein Verlauf merkt sich, womit er gebaut wurde)
						while c and not c.R do c = if c.a then c.a[2] else c[2] end -- die Farbe in der Mitte
						hell += math.max(c.R, c.G, c.B) / #p.riss.himmel
					end
					dunkel = math.min(dunkel, hell)
					if math.min(arten[1], arten[2], arten[3]) < 1 then table.insert(leer, m .. "/" .. th) end
				end
				for i, o in bilder[1] do if not bilder[2][i] or (bilder[2][i] - o).Magnitude > 0.1 then anders += 1 end end
			end
		end
		PO.stand({ phase = "pause", wahl = {} })
		p.modus = nil
		PO.stand({ phase = "pause", wahl = { {}, { modus = "tdm" } } })
		pruefe("Portale: Vorn wie hinten nie leer – jede Welt hat Himmel, Licht am Horizont und Umrisse nah, mittel und fern, und von hinten sieht man dasselbe Bild", welten == 91 and #leer == 0 and dunkel > 0.35 and anders == 0,
			string.format("%d Welten, leer: %s, dunkelster Himmel %.2f, %d anders", welten, table.concat(leer, " ", 1, math.min(4, #leer)), dunkel, anders))
	end
	-- Kein Neonstrich, kein Tannenbaum: Das Licht steckt in ungleich dicken Stücken im Bruch, davor liegt fester Stoff in vielen Größen, links und rechts zackt der Rand nie
	-- auf derselben Höhe aus, und keine Lichtbahn ist ein dünner Strich
	do
		local r: any = p.riss
		local duenn, dick, klein, gross, strich, gleich, vor, zurueck = 99, 0, 99, 0, 0, 0, 0, 0
		for _, t in r.glut do duenn, dick = math.min(duenn, t.Size.X), math.max(dick, t.Size.X) end
		for _, x in r.kante do
			local g = x.t.Size.X * x.t.Size.Y * x.t.Size.Z
			klein, gross = math.min(klein, g), math.max(gross, g)
			local z = p.basis:PointToObjectSpace(x.t.Position).Z
			if z < -0.8 then vor += 1 elseif z > 0.8 then zurueck += 1 end
		end
		for _, b in p.ordner:GetDescendants() do if b.ClassName == "Beam" and math.max(b.Width0, b.Width1) < 1.5 then strich += 1 end end
		local u = holen("shared/Portalmass").UMRISS
		for i = 2, #u - 1 do
			local links = u[i][2] < u[i - 1][2] and u[i][2] < u[i + 1][2]
			local rechts = u[i][3] > u[i - 1][3] and u[i][3] > u[i + 1][3]
			if links and rechts then gleich += 1 end
		end
		pruefe("Portale: Die Kante ist gebrochener Stoff mit Glut im Spalt – Stücke in vielen Größen, vorn und hinten gleich viele, Glut mal breit, mal schmal, keine dünne Lichtlinie, keine Zacken nebeneinander",
			dick > duenn * 2 and gross > klein * 6 and vor >= 12 and math.abs(vor - zurueck) <= 3 and strich == 0 and gleich == 0 and #u > 5,
			string.format("Glut %.2f bis %.2f, Stücke %.1f bis %.1f Studs³, vorn %d, hinten %d, %d Striche, %d nebeneinander", duenn, dick, klein, gross, vor, zurueck, strich, gleich))
		-- Von der Seite sieht man in die glühende Fuge zwischen der vorderen und der hinteren Lage, keinen Strich
		local fuge, hoehe = 0, 0
		for _, t in r.glut do
			local o = p.basis:PointToObjectSpace(t.Position)
			if t.Size.Z >= 0.9 and math.abs(o.Z) < 0.5 then fuge += 1 hoehe += t.Size.Y end
		end
		pruefe("Portale: Von der Seite sieht man keinen Strich, sondern eine glühende Fuge zwischen zwei Lagen Bruchsteinen", fuge >= 14 and hoehe > 30 and vor >= 12 and zurueck >= 12, string.format("%d Stücke, zusammen %.0f Studs lang", fuge, hoehe))
	end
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
	-- ---- Teilchen je Spielart, Antwort auf Stimmen, Führung und Matchstart ----
	local vorn = p.basis * M.Vector3.new(0, 6, -28)
	local function lage(modus: string?, st: { number }?, mein: number?, rest: number?): any
		return { phase = "pause", wartet = rest == nil, rest = rest or 0, stimmen = st or { 0, 0, 0, 0, 0, 0, 0 }, meineStimme = mein, wahl = if modus then { { modus = modus }, { modus = modus }, { modus = modus }, { modus = modus }, { modus = modus }, { modus = modus }, { modus = modus } } else {} }
	end
	local bildnr = 0
	local function laufen(sek: number, figur: any?, jeBild: (() -> ())?)
		for _ = 1, math.ceil(sek * 60) do
			bildnr += 1
			PO.takt(1 / 60, vorn, nil, figur)
			PO.bild(1 / 60, vorn, nil, figur, bildnr)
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
			laufen(if m == MODI7[1] then 4 else 0.6) -- (nach einem Stufenwechsel füllt sich das Konto erst, wenn das Alte ausgeflogen ist)
			ruhig[s] = math.min(ruhig[s], fliegt())
			-- Stimmenregen: jede Zehntelsekunde eine neue Stimme, dazu läuft die eigene Figur ein und aus
			local n, da = { 0, 0, 0, 0, 0, 0, 0 }, 0
			table.clear(schwaelle)
			for i = 1, 40 do
				n[i % 7 + 1] += 1
				PO.stand(lage(m, table.clone(n), i // 6 % 7 + 1))
				laufen(0.1, PO.portale[i // 6 % 7 + 1].basis * M.Vector3.new(if i % 10 < 5 then 0 else 25, 2.4, -3), function() zeitpunkt += 1 / 60 end)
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
						hoch = math.max(hoch, y - PO.portale[2].basis.Position.Y)
					end
				end
				table.sort(z)
				arten[m] = table.concat(z, "+")
			end
		end
	end
	M.meta.METH.Emit = emit
	pruefe("Portale: Gleichzeitig fliegen über alle sieben höchstens 450 Teilchen („Hoch“), 200 („Mittel“), 60 („Niedrig“) – auch wenn alle auf einmal abstimmen; in Ruhe sind es überall einige", spitzen[1] <= 60 and spitzen[2] <= 200 and spitzen[3] <= 450 and ruhig[1] >= 20 and ruhig[2] >= 80 and ruhig[3] >= 200,
		string.format("Spitze %.0f/%.0f/%.0f, Ruhe %.0f/%.0f/%.0f", spitzen[1], spitzen[2], spitzen[3], ruhig[1], ruhig[2], ruhig[3]))
	local gleich, zeug = 0, {}
	for _, m in MODI7 do
		local a = arten[m] or ""
		if a == "" or zeug[a] then gleich += 1 end
		zeug[a] = true
	end
	pruefe("Portale: Jede der sieben Spielarten wirft ihr eigenes Zeug heraus, nur mit Bildern, die Roblox mitbringt", gleich == 0 and fremdBild == 0, gleich .. " ohne eigenes, " .. (arten.dm or "-") .. " | " .. (arten.zm or "-"))
	pruefe("Portale: Nichts davon fliegt vor das Schild mit Spielart, Karte und Stimmen (ab 25,2 Studs)", hoch > 0 and hoch < 25.2, string.format("höchstens %.1f Studs", hoch))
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
	pruefe("Portale: Eine fremde Stimme schlägt nur in ihrem Portal und schwächer als die eigene; wer führt, glüht; kurz vor dem Start flammt es auf und die anderen treten zurück", fremd and fuehrt and start,
		"fremd " .. tostring(fremd) .. ", führt " .. tostring(fuehrt) .. ", Start " .. tostring(start))
	-- Nähe öffnet die Splitter, die eigene Stimme rastet sie ein
	do
		local function offen(): number
			local n, s = 0, 0
			for _, x in q2.riss and q2.riss.splitter or {} do if x.kreis == 0 then n += 1 s += x.aus end end
			return if n > 0 then s / n else 0
		end
		PO.stand(lage("kl", { 0, 0, 0 }))
		laufen(4, q2.basis * M.Vector3.new(0, 2.4, -40))
		local weit = offen()
		laufen(4, q2.basis * M.Vector3.new(0, 2.4, -9))
		local nah = offen()
		PO.stand(lage("kl", { 0, 1, 0 }, 2))
		laufen(4, q2.basis * M.Vector3.new(0, 2.4, -7))
		local rast = offen()
		PO.stand(lage("kl", { 0, 0, 0 }))
		laufen(1)
		pruefe("Portale: Wer näher kommt, vor dem weichen die Splitter zurück; mit der eigenen Stimme rasten sie an der Naht ein", nah > weit + 0.4 and rast < nah - 0.4, string.format("fern %.2f, nah %.2f, eingerastet %.2f", weit, nah, rast))
	end
	-- Steht man hinter dem Riss, sieht die Kamera den eigenen Roboter hindurch; geht man weiter, schließt er sich wieder
	do
		local function dicht(hinter: number): number
			for _ = 1, 120 do PO.bewegen(q2, 1 / 60, q2.basis * V(0, 7, -8), q2.basis * V(0, 2.4, hinter)) end
			local n, s = 0, 0
			for _, x in q2.riss.schatten do if x.t.Transparency < 1 then n += 1 s += 1 - x.t.LocalTransparencyModifier end end
			for _, b in q2.riss.himmel do n += 1 s += 1 - b.LocalTransparencyModifier end
			return if n > 10 then s / n else -1
		end
		local vorher, durch, nachher = dicht(-4), dicht(4), dicht(-4)
		pruefe("Durchgang: Steht der Riss zwischen Kamera und eigenem Roboter, sieht man hindurch; sonst ist er dicht", vorher > 0.5 and durch >= 0 and durch < 0.15 and nachher > 0.5, string.format("dicht %.2f, offen %.2f, wieder dicht %.2f", vorher, durch, nachher))
	end
	-- Durchgang (Portalgang): zählt genau einmal, für einen selbst mit allem, für andere nur am Portal; danach haftet Energie rund drei Sekunden
	do
		local ok, GA = pcall(holen, "client/Portalgang")
		local Eff, To = holen("client/Effekte"), holen("client/Ton")
		if not ok then GA = { zahl = 0, fremd = 0, schleier = 0, fahrt = 0, ruck = 0, takt = function() end, tunnel = function() end } end
		local ich = game:GetService("Players").LocalPlayer or M.spieler("Probe", 1, true)
		if not ich:FindFirstChildOfClass("PlayerGui") then M.Instance.new("PlayerGui").Parent = ich end
		local toene, altTon = {}, To.ton
		To.ton = function(n: string) table.insert(toene, n) return nil end
		if ok and not GA.an then GA.an = true GA.start() end
		local function puppe(): any
			local m = M.Instance.new("Model")
			local w = M.Instance.new("Part")
			w.Name, w.Size = "HumanoidRootPart", V(2, 2, 1)
			w.Parent = m
			m.PrimaryPart = w
			m.Parent = workspace
			return m
		end
		local function gehen(wer: any, von: number, bis: number, tempo: number, seite: number?, jeBild: (() -> ())?)
			local w = wer.PrimaryPart
			local z = von
			while (bis - von) * (bis - z) > 0 do
				z += math.sign(bis - von) * tempo / 60
				w.CFrame = q2.basis * M.CFrame.new(seite or 0, 2.4, z)
				PO.takt(1 / 60, vorn, nil, if wer == ich.Character then w.Position else nil)
				PO.bewegen(q2, 1 / 60, vorn, if wer == ich.Character then w.Position else nil)
				cam.FieldOfView += (68 - cam.FieldOfView) * math.min(1, 10 / 60)
				GA.takt(1 / 60)
				if jeBild then jeBild() end
			end
		end
		local alterIch = ich.Character
		local f1, f2 = puppe(), puppe()
		ich.Character = f1
		cam.FieldOfView = 68
		Eff.beben = 0
		q2.reiss = 0
		gehen(f1, -40, -16, 22)
		local davor = GA.schleier
		gehen(f1, -16, -2, 22)
		local sog, nichts = GA.schleier, GA.zahl
		local mitSog = table.find(toene, "portal_sog") ~= nil
		local weitest, bebt, riss, streif = 0, 0, 0, 0
		gehen(f1, -2, 5, 22, nil, function()
			weitest, bebt, riss, streif = math.max(weitest, cam.FieldOfView), math.max(bebt, Eff.beben), math.max(riss, q2.reiss or 0), math.max(streif, GA.fahrt)
		end)
		local einmal = GA.zahl - nichts
		local energie = f1:FindFirstChild("PortalEnergie") ~= nil
		local schleierDa = GA.schleier
		gehen(f1, 5, 30, 22)
		M.lauf(1.2) -- das Gegenstück kommt erst, wenn der Schlag verklungen ist
		local aus = table.find(toene, "portal_aus") ~= nil
		local schichten = table.find(toene, "portal_schlag") ~= nil and table.find(toene, "portal_knistern") ~= nil
		for _ = 1, 240 do GA.takt(1 / 60) cam.FieldOfView += (68 - cam.FieldOfView) * math.min(1, 10 / 60) end
		M.lauf(5)
		local vorbei = f1:FindFirstChild("PortalEnergie") == nil and GA.schleier < 0.01 and GA.fahrt == 0 and math.abs(cam.FieldOfView - 68) < 0.5
		pruefe("Durchgang: Kurz davor zieht ein Sog, im Riss reißt die Naht auf, das Sichtfeld ruckt, es bebt sanft, Schlieren und Farbe am Bildrand, dazu Schlag und Knistern – genau einmal",
			davor < 0.02 and sog > 0.1 and mitSog and einmal == 1 and weitest > 74 and weitest < 95 and bebt > 0.1 and bebt < 0.5 and riss > 0.6 and streif > 0.5 and schleierDa > 0.2 and schleierDa <= 0.8 and schichten,
			string.format("Sog %.2f, %d-mal, Sicht bis %.0f, Beben %.2f, Naht %.2f, Schlieren %.2f, Farbe %.2f", sog, einmal, weitest, bebt, riss, streif, schleierDa))
		pruefe("Durchgang: Danach haftet Energie am Roboter; nach wenigen Sekunden ist alles wieder weg, und beim Hinausgehen klingt das kürzere Gegenstück", energie and vorbei and aus, string.format("haftet %s, vorbei %s (Farbe %.3f, Schlieren %.2f, Sicht %.2f), Gegenstück %s", tostring(energie), tostring(vorbei), GA.schleier, GA.fahrt, cam.FieldOfView, tostring(aus)))
		-- vorbeilaufen, umdrehen vor dem Riss, hingestellt werden: kein Durchgang
		local z0 = GA.zahl
		gehen(f1, -12, 12, 22, 7)
		gehen(f1, 12, 1.5, 22)
		gehen(f1, 1.5, 12, 22)
		f1.PrimaryPart.CFrame = q2.basis * M.CFrame.new(0, 2.4, -12)
		GA.takt(1 / 60)
		pruefe("Durchgang: Wer außen vorbeiläuft, vor dem Riss umkehrt oder versetzt wird, löst nichts aus", GA.zahl == z0 and einmal == 1, (GA.zahl - z0) .. " falsche")
		-- ein anderer Spieler
		f1.PrimaryPart.CFrame = q2.basis * M.CFrame.new(0, 2.4, -30)
		for _ = 1, 200 do GA.takt(1 / 60) end
		Eff.beben = 0
		local anderer = M.spieler("Probe2", 987, false)
		anderer.Character = f2
		table.clear(toene)
		q2.reiss = 0
		local e0, fremdRiss = GA.fremd, 0
		gehen(f2, -14, 14, 22, nil, function() fremdRiss = math.max(fremdRiss, q2.reiss or 0) end)
		pruefe("Durchgang: Läuft ein anderer hindurch, reißt das Portal auch bei mir auf und man hört es – aber mein Bild bleibt ruhig", GA.fremd == e0 + 1 and fremdRiss > 0.4 and table.find(toene, "portal_schlag") ~= nil and GA.schleier < 0.01 and Eff.beben == 0 and math.abs(cam.FieldOfView - 68) < 0.5,
			string.format("%d, Naht %.2f, Farbe %.2f, Beben %.2f", GA.fremd - e0, fremdRiss, GA.schleier, Eff.beben))
		-- mitten im Riss stehen bleiben und zappeln: kein Dauerfeuer, weder bei mir noch bei anderen
		do
			local a0, b0 = GA.zahl, GA.fremd
			gehen(f1, -14, -0.02, 22)
			gehen(f2, 14, 0.02, 22)
			for i = 1, 600 do
				f1.PrimaryPart.CFrame = q2.basis * M.CFrame.new(math.sin(i) * 0.3, 2.4, math.sin(i * 0.7) * 0.5)
				f2.PrimaryPart.CFrame = q2.basis * M.CFrame.new(math.cos(i) * 0.3, 2.4, math.cos(i * 0.31) * 0.6)
				GA.takt(1 / 60)
			end
			local a, b = GA.zahl - a0, GA.fremd - b0
			gehen(f1, 0.5, -30, 22)
			gehen(f2, 0.5, -30, 22)
			pruefe("Durchgang: Wer mitten im Riss stehen bleibt und zappelt, löst höchstens einmal aus, bei sich wie bei anderen", a <= 1 and b <= 1 and a + b > 0, a .. " eigene, " .. b .. " fremde in zehn Sekunden")
			-- jedes der sieben Portale, hin und zurück: jedes Mal genau einmal, und nur das eigene Portal reißt
			local falschZahl, falschRiss = 0, 0
			local alt = q2
			for _, q in PO.portale do
				q2 = q
				f2.PrimaryPart.CFrame = platz(1) * M.CFrame.new(0, 2.4, -60)
				for _, x in PO.portale do x.reiss = 0 end
				local z1, y1 = GA.zahl, GA.fremd
				gehen(f1, -12, 12, 22)
				gehen(f1, 12, -12, 22)
				gehen(f2, -12, 12, 22)
				if GA.zahl ~= z1 + 2 or GA.fremd ~= y1 + 1 then falschZahl += 1 end
				for _, x in PO.portale do if x ~= q and x.reiss > 0.01 then falschRiss += 1 end end
				f1.PrimaryPart.CFrame, f2.PrimaryPart.CFrame = platz(1) * M.CFrame.new(0, 2.4, -60), platz(1) * M.CFrame.new(5, 2.4, -60)
				GA.takt(1 / 60)
				for _ = 1, 90 do GA.takt(1 / 60) end
			end
			q2 = alt
			pruefe("Durchgang: An jedem der sieben Portale löst der Durchgang genau einmal aus, hin wie zurück, eigen wie fremd, und nur dort", falschZahl == 0 and falschRiss == 0 and #PO.portale == 7, falschZahl .. " falsch gezählt, " .. falschRiss .. " mitgerissen")
			for _ = 1, 300 do GA.takt(1 / 60) end
			Eff.beben = 0
			M.lauf(5)
		end
		-- weniger Bewegung
		local GS = game:GetService("GuiService")
		local vorherR = GS.ReducedMotionEnabled
		pcall(function() (GS :: any)._p.ReducedMotionEnabled = true end)
		cam.FieldOfView = 68
		local r0, rWeit = GA.zahl, 0
		gehen(f1, -14, 14, 22, nil, function() rWeit = math.max(rWeit, math.abs(cam.FieldOfView - 68)) end)
		pruefe("Durchgang: Mit „weniger Bewegung“ bleibt das Sichtfeld stehen, nichts bebt, keine Schlieren", GA.zahl == r0 + 1 and rWeit < 0.01 and Eff.beben == 0 and GA.fahrt == 0, string.format("Sicht %.2f, Beben %.2f, Schlieren %.2f", rWeit, Eff.beben, GA.fahrt))
		pcall(function() (GS :: any)._p.ReducedMotionEnabled = vorherR end)
		for _ = 1, 300 do GA.takt(1 / 60) end
		-- Matchstart: Tunnel in der Farbe des Siegers, liegt nur darüber und ist nach gut einer Sekunde weg
		GA.tunnel(M.Color3.new(1, 0, 0))
		GA.takt(1 / 60)
		local da, dauer = GA.schleier > 0.3 and GA.fahrt > 0.5, 0
		while (GA.schleier > 0.01 or GA.fahrt > 0) and dauer < 5 do GA.takt(1 / 60) dauer += 1 / 60 end
		pruefe("Matchstart: Ein kurzer Tunnel, höchstens anderthalb Sekunden, dann ist das Bild frei", da and dauer <= 1.5, string.format("%.2f s", dauer))
		To.ton = altTon
		ich.Character = alterIch
		anderer:Destroy() f1:Destroy() f2:Destroy()
		M.lauf(5)
	end
	laufen(3)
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
			laufen(ab, nil, function() table.insert(kurve, q2.lampe.Brightness) end)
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
	-- Verläufe bleiben unberührt, und es wird wenig gesetzt
	local alt: any, gesetzt, verlauf = M.meta.I.__newindex, 0, 0
	M.meta.I.__newindex = function(s: any, k: any, v: any)
		gesetzt += 1
		if type(v) == "table" and (v._t == "ColorSequence" or v._t == "NumberSequence") then verlauf += 1 end
		return alt(s, k, v)
	end
	bewegt = 3 -- zwei ganz, fünf mal ein Fünftel
	laufen(10)
	bewegt = 7
	M.meta.I.__newindex = alt
	local jeBild = gesetzt / 600
	pruefe("Portale: Je Bild werden für alle sieben zusammen höchstens 200 Eigenschaften gesetzt, nie ein Farb- oder Größenverlauf", jeBild <= 200 and verlauf == 0, string.format("%.0f je Bild, %d Verläufe", jeBild, verlauf))
	-- Jede Spielart erkennt man an den Splittern: eigene Farbe der Naht, eigener Stoff oder eigene Form, eigene Gangart
	do
		local kleid, doppelt, gaenge = {}, 0, {}
		for _, m in MODI7 do
			PO.stand(lage(m))
			local s = q2.riss and q2.riss.splitter[2]
			local st = q2.st
			local k = if s and st then st.gang else "-"
			if gaenge[k] then doppelt += 1 end
			gaenge[k] = true
			if s then
				local l = {}
				for i = 1, 12 do local t = q2.riss.splitter[i].t table.insert(l, tostring(t.Material) .. string.format("%.2f %.2f %.2f %.1f", t.Color.R, t.Color.G, t.Color.B, t.Transparency) .. tostring(t.Shape)) end
				local a = table.concat(l, ";")
				if kleid[a] then doppelt += 1 end
				kleid[a] = true
				local c = q2.riss.hof[1].Color
				local n = tostring(c.a[1].R) .. tostring(c.a[1].G)
				if kleid[n] then doppelt += 1 end
				kleid[n] = true
			else doppelt += 1 end
		end
		pruefe("Portale: Jede der sieben Spielarten hat eigene Splitter, eine eigene Farbe der Naht und eine eigene Gangart", doppelt == 0, doppelt .. " doppelt")
	end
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
			local n = { 0, 0, 0, 0, 0, 0, 0 }
			for i = 1, 12 * 30 do
				bild30 = i
				da -= ende[i] or 0
				local sek = i / 30
				if i % 8 == 1 then -- der Server prüft alle Viertelsekunde
					if sek > 4 then for _ = 1, 2 do local k = math.random(1, 7) n[k] += 1 end end -- die Führung springt hin und her
					PO.stand(lage(MODI7[nr], table.clone(n), if sek > 4 then math.random(1, 7) else nil, if sek > 4 then math.max(0, math.ceil(12 - sek)) else nil))
				end
				if PO.takt then PO.takt(1 / 30, vorn, nil, nil) end
				local figur = PO.portale[i // 40 % 7 + 1].basis * M.Vector3.new(if i % 40 < 20 then 0 else 25, 2.4, -3) -- läuft überall ein und aus
				if s > 1 then PO.bild(1 / 30, vorn, nil, figur, i) end
				for _, q in PO.portale do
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
		local auge = PO.portale[2].basis * M.Vector3.new(0, 6, -w[1])
		if PO.takt then PO.takt(0.3, auge, PO.portale[2].basis:VectorToWorldSpace(M.Vector3.new(0, 0, -w[2])), nil) end
		menge[i] = fliegt()
	end
	pruefe("Portale: Fern und hinter dem Rücken fliegen weniger Teilchen, ganz weit weg keine, danach wieder alle", menge[2] < menge[1] * 0.85 and menge[3] < menge[1] * 0.5 and menge[4] == 0 and math.abs(menge[5] - menge[1]) < menge[1] * 0.06 and menge[1] > 190,
		string.format("nah %.0f, fern %.0f, im Rücken %.0f, weit weg %.0f, zurück %.0f", menge[1], menge[2], menge[3], menge[4], menge[5]))
	PO.stand({ phase = "pause", stimmen = { 0, 0, 0 } })
	-- Immer da: Egal was der Server sagt oder nicht sagt – sieben Portale, jedes mit seiner Spielart, seiner Welt und offen
	do
		local fehlt = {}
		local function schau(was: string)
			laufen(0.5)
			if #PO.portale ~= 7 then table.insert(fehlt, was .. ": " .. #PO.portale) end
			for nr, q in PO.portale do
				local auf = q.nr == nr and q.modus == MODI7[nr] and q.th ~= nil and #q.stoffe > 0 and q.fliegen > 0 and q.riss.himmel[1].Enabled
				local n = 0
				for _, x in q.riss.schatten do if x.t.Transparency < 1 and x.t.LocalTransparencyModifier < 0.1 then n += 1 end end
				if not auf or n < 8 then table.insert(fehlt, was .. " Nr. " .. nr .. " (" .. tostring(q.modus) .. ")") end
			end
		end
		-- frisch gebaut, der Server hat noch nichts gesagt
		Lob.abbauen()
		Lob.bauen()
		M.lauf(3)
		lobby = workspace:FindFirstChild("Lobby")
		lobby.Parent = nil
		PO.pruefen()
		lobby.Parent = workspace
		PO.stand({ phase = "pause", wahl = (function() local w = {} for i, m in MODI7 do w[i] = { modus = m, karte = i } end return w end)(), stimmen = { 0, 0, 0, 0, 0, 0, 0 } })
		PO.pruefen()
		schau("volle Wahl")
		local welt1 = PO.portale[1].th
		PO.stand({ phase = "pause", stimmen = { 0, 0, 0, 0, 0, 0, 0 } })
		schau("ohne Wahl")
		PO.stand({ phase = "pause", wahl = { { modus = "dm", karte = 2 } }, stimmen = { 1 } })
		schau("nur eine Wahl")
		PO.stand({ phase = "pause", wartet = true, wahl = {} })
		schau("wartet")
		pruefe("Portale: Alle sieben sind immer da und offen, jedes mit fester Nummer, Spielart und Welt – auch ohne oder mit halber Wahl", #fehlt == 0 and welt1 ~= nil, table.concat(fehlt, "; ", 1, math.min(5, #fehlt)))
	end
	-- Rang: Nur die nächsten rechnen jedes Bild; die übrigen sind ruhiger, aber keines ist tot. Höchstens zwei summen, auch beim Herumlaufen
	do
		local tote, mal, toene, laut = 0, 0, {}, 0
		for _, t in lobby:GetChildren() do
			if t.Name == "PortalScheibe" then
				local s = M.Instance.new("Sound")
				s.Name, s.Volume, s.Parent = "PortalSummen", 0.25, t
				table.insert(toene, s)
			end
		end
		for _, q in PO.portale do q.suche, q.summen, q.scheibe = 0, nil, nil end
		laufen(8)
		local lauf = {}
		for _, q in PO.portale do lauf[q] = { q.bild, {} } for i, x in q.riss.splitter do lauf[q][2][i] = x.t.Position end end
		local s0 = PO.schritte
		laufen(3)
		mal = (PO.schritte - s0) / 180
		for q, l in lauf do
			local weg = 0
			for i, x in q.riss.splitter do weg = math.max(weg, (x.t.Position - l[2][i]).Magnitude) end
			if weg < 0.05 or q.bild == l[1] then tote += 1 end
		end
		pruefe("Portale: Nur die nächsten rechnen jedes Bild (zusammen höchstens dreieinhalb Portale je Bild), aber keines der sieben steht still", mal >= 2 and mal <= 3.5 and tote == 0, string.format("%.2f je Bild, %d tot", mal, tote))
		local hoerbar = 0
		for i = 1, 40 * 30 do -- einmal an allen sieben vorbei
			local q = platz((i // 170) % 7 + 1)
			local figur = q * V(math.sin(i / 30) * 14, 2.4, -6)
			PO.takt(1 / 30, figur + V(0, 5, 0), nil, figur)
			local n = 0
			for _, s in toene do if s.Volume > 0.001 then n += 1 end end
			if i > 60 then laut = math.max(laut, n) hoerbar = math.max(hoerbar, n) end
		end
		pruefe("Portale: Höchstens zwei Portale summen zugleich hörbar, auch wenn man an allen vorbeiläuft", laut <= 2 and hoerbar >= 1 and #toene == 7, laut .. " zugleich")
		-- Zwei, die man zusammen hören kann (Hörweiten überschneiden sich), stehen in einem reinen Verhältnis: Terz, Quarte oder Quinte. Gegenprobe: die alte Reihe im Halbtonabstand
		local function verstimmt(ton: (number) -> number): (number, number)
			local n, paare = 0, 0
			for i = 1, 7 do for k = i + 1, 7 do
				if (PO.portale[i].basis.Position - PO.portale[k].basis.Position).Magnitude < 2 * holen("client/Ton").SUMMWEIT then
					paare += 1
					local v = math.max(ton(i), ton(k)) / math.min(ton(i), ton(k))
					local rein = false
					for _, r in { 6 / 5, 5 / 4, 4 / 3, 3 / 2 } do if math.abs(v - r) < 0.005 then rein = true end end
					if not rein then n += 1 end
				end
			end end
			return n, paare
		end
		local T7 = PO.TON or {}
		local n1, paare = verstimmt(function(i) return T7[i] or 1 end)
		local n2 = verstimmt(function(i) return 0.72 + i * 0.045 end)
		pruefe("Portale: Zwei Nachbarn summen nie verstimmt gegeneinander (Terz, Quarte oder Quinte)", n1 == 0 and paare >= 8 and n2 > 5, string.format("%d Paare, %d verstimmt; Gegenprobe alte Reihe %d", paare, n1, n2))
	end
	-- Mitten aus dem Durchgang ins Match: Schleier, Schlieren, Energie, Ruck – alles weg
	do
		local GA, sp = holen("client/Portalgang"), game:GetService("Players").LocalPlayer
		local f = M.Instance.new("Model")
		local w = M.Instance.new("Part")
		w.Size, w.Parent = V(2, 2, 1), f
		f.PrimaryPart, f.Parent = w, workspace
		local alt = sp.Character
		sp.Character = f
		cam.FieldOfView = 68
		local q = PO.portale[4]
		for z = -12, 3, 0.4 do w.CFrame = q.basis * M.CFrame.new(0, 2.4, z) GA.takt(1 / 60) end
		local da = f:FindFirstChild("PortalEnergie") ~= nil and GA.schleier > 0.2 and GA.fahrt > 0.3
		lobby.Parent = nil
		PO.stand({ phase = "spiel" })
		for _ = 1, 120 do GA.takt(1 / 60) cam.FieldOfView += (68 - cam.FieldOfView) * math.min(1, 10 / 60) end
		M.lauf(3)
		local g = sp:FindFirstChildOfClass("PlayerGui")
		local s = g and g:FindFirstChild("PortalSchleier")
		local rest = 0
		for _, d in workspace:GetDescendants() do if string.find(d.Name, "^Portal") and d.Name ~= "Portalschlieren" then rest += 1 end end
		pruefe("Matchstart: Wer gerade durchläuft, nimmt nichts mit ins Match – nach zwei Sekunden sind Schleier, Schlieren, Energie, Ruck und alle Portale weg", da and GA.schleier < 0.01 and GA.fahrt == 0 and (not s or not s.Enabled) and rest == 0 and math.abs(cam.FieldOfView - 68) < 0.5,
			string.format("vorher %s, Farbe %.2f, Schlieren %.2f, %d übrig, Sicht %.1f", tostring(da), GA.schleier, GA.fahrt, rest, cam.FieldOfView))
		lobby.Parent = workspace
		sp.Character = alt
		f:Destroy()
		PO.stand({ phase = "pause", stimmen = { 0, 0, 0 } })
		PO.pruefen()
		p = PO.portale[2]
	end
	-- „Niedrig“ steht still; ist die Lobby weg, ist auch der Riss weg
	PO.start()
	local function bilder60() for _ = 1, 60 do RunService.RenderStepped:Fire(1 / 60) end end -- eine Sekunde
	cam.CFrame = M.CFrame.lookAt(p.basis * M.Vector3.new(0, 6, -40), p.basis.Position)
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
	M.lauf(2)
	pruefe("Portale: Mit dem Matchstart gilt im selben Augenblick keines mehr, und die Teile sind kurz danach in Häppchen abgeräumt", gleichWeg and workspace:FindFirstChild("PortalbildAlt", true) == nil)
	pruefe("Portale: Auf „Niedrig“ bewegt sich nichts, auf „Hoch“ jedes Bild, aber sieben machen nie mehr Arbeit als früher drei (180 Schritte je Sekunde); ohne Lobby bleibt nichts liegen", still == 0 and laeuft >= 60 and laeuft <= 180 and bild() == nil and #PO.portale == 0, still .. " / " .. laeuft .. " Schritte, danach " .. #PO.portale .. " Portale")
end
pruefe("Nichts benutzt, was echtes Roblox ablehnt (Eigenschaft, Wert, Klasse, Enum)", #M.verboten == 0, if #M.verboten > 0 then #M.verboten .. "x, z. B. " .. table.concat(M.verboten, " | ", 1, math.min(3, #M.verboten)) else "")
print(gut .. " Zierwerk-Prüfungen bestanden, " .. schlecht .. " fehlgeschlagen")
if schlecht > 0 then error("FEHLER in der Zierwerk-Prüfung") end
