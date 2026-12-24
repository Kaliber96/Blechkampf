-- Karten-Prüfungen (siehe details.sh): Details (server/Detail.luau) und ihre Bewegung beim Spieler (client/Leben.luau).
local Karten, DT, D, Leben, Leistung = holen("server/Karten"), holen("server/Detail"), holen("shared/Daten"), holen("client/Leben"), holen("client/Leistung")
local RD = holen("shared/RaketenDaten")
local V, C = M.Vector3.new, M.CFrame
local gut, schlecht = 0, 0
local function pruefe(name: string, ok: boolean, info: string?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. name .. (if info then "  (" .. info .. ")" else ""))
end

-- Abstand eines Punktes zum nächsten Wandteil, das hier mindestens so hoch steht (0 = darüber oder darin)
local function zurWand(m: any, x: number, z: number): number
	local nah = 1e9
	for _, p in m.parts do
		if p[5] < 1 then
			local l, o = p[1] - m.w / 2, p[2] - m.h / 2
			local dx, dz = math.max(l - x, 0, x - (l + p[3])), math.max(o - z, 0, z - (o + p[4]))
			nah = math.min(nah, math.sqrt(dx * dx + dz * dz))
		end
	end
	return nah
end
-- halbe Ausdehnung eines Teils entlang der Weltachsen
local function halb(t: any): (number, number, number)
	local c, g = t.CFrame, t.Size
	local r, u, b = c.RightVector, c.UpVector, c.LookVector
	return (math.abs(r.X) * g.X + math.abs(u.X) * g.Y + math.abs(b.X) * g.Z) / 2, (math.abs(r.Y) * g.X + math.abs(u.Y) * g.Y + math.abs(b.Y) * g.Z) / 2,
		(math.abs(r.Z) * g.X + math.abs(u.Z) * g.Y + math.abs(b.Z) * g.Z) / 2
end

local fehler: { string } = {}
local function melde(s: string) if #fehler < 12 then table.insert(fehler, s) end end
local summe, vorherSumme = 0, 0
local zahlen: { string } = {}
local wenig: { string } = {}
local waende: { string }, kahl: { string } = {}, {}
local leer: { string } = {}
local FAbau = geladen["server/Fassade"]
local gleich = true
for nr = 1, #D.KARTEN do
	DT.merken = {}
	local m = Karten.bauen(nr)
	local neu = DT.merken
	local z = Karten.nurKarte()[1]:FindFirstChild("Zierde")
	local tafeln = 0
	for _, k in z:GetChildren() do if k.Name == "Leinwand" then tafeln += 1 end end
	if tafeln ~= 2 then melde(tafeln .. " Anzeigetafeln auf " .. m.n) end
	local alle = #Karten.nurKarte()[1]:GetDescendants()
	summe += #neu
	vorherSumme += alle
	local s = DT.stand
	table.insert(zahlen, string.format("%s %d/%d (%d Fuß, %d Leinen, %d Dach, %d Fans, %d Flieger)", m.n, #neu, alle, s.fuss, s.leinen, s.dach, s.fans, s.flieger))
	table.insert(waende, string.format("%s %d/%d", m.n, s.fassaden or 0, s.waende or 0))
	if (s.fassaden or 0) < math.max(1, s.waende or 1) * 0.6 then table.insert(kahl, m.n .. " " .. (s.fassaden or 0) .. "/" .. (s.waende or 0)) end
	if FAbau.leer > 0 then table.insert(leer, m.n .. " " .. FAbau.leer) end
	if s.fuss < 8 or s.leinen < 3 or s.fans < 16 or s.flieger < 4 then table.insert(wenig, m.n .. " " .. s.fuss .. "/" .. s.leinen .. "/" .. s.dach .. "/" .. s.fans) end
	for _, t in neu do
		if not t.Parent then continue end -- Raum.luau hat es weggenommen, weil es vor einem Fenster lag
		if t.CanCollide or t.CanQuery or t.CanTouch or t.CastShadow or not t.Anchored then melde("stört auf " .. m.n) end
		local lebt = t.Parent ~= z
		local hx, hy, hz = halb(t)
		local p = t.Position
		local unten = p.Y - hy
		if unten < DT.UNTEN - 0.05 and math.abs(p.X) < m.w / 2 and math.abs(p.Z) < m.h / 2 then
			-- niedrig: muss an einer Wand stehen oder oben auf ihr
			local weit = zurWand(m, p.X, p.Z)
			local tief = math.min(hx, hz)
			local rand = math.min(m.w / 2 - math.abs(p.X), m.h / 2 - math.abs(p.Z)) -- Abstand zur Arenamauer
			if weit + tief > DT.TIEFE + 0.55 and rand + tief > DT.TIEFE + 1 then melde(string.format("ragt %.1f ins Feld auf %s bei %.0f/%.1f/%.0f (%s)", weit + tief, m.n, p.X, p.Y, p.Z, t.Name)) end
			if lebt and t.Parent.Name ~= "Luefterrad" and t.Parent.Name ~= "Fahne" and t.Parent.Name ~= "Flamme" then melde("Lebendes steht im Feld auf " .. m.n) end
		end
		if p.X ~= p.X or p.Y ~= p.Y or p.Z ~= p.Z then melde("ohne Ort auf " .. m.n) end
	end
	-- zweimal bauen = zweimal dasselbe
	if nr % 7 == 1 then
		local a = neu
		DT.merken = {}
		Karten.bauen(nr)
		local b = DT.merken
		if #a ~= #b then gleich = false else
			for i = 1, #a, 9 do
				if (a[i].Position - b[i].Position).Magnitude > 0.01 then gleich = false end
			end
		end
	end
end
DT.merken = nil
for _, zeile in zahlen do print("      " .. zeile) end
pruefe("Details: nichts stößt an, nichts ragt weiter als erlaubt ins Feld, frei hängt nichts unter 8 Studs", #fehler == 0, if #fehler == 0 then summe .. " Teile auf 20 Karten, zusammen " .. vorherSumme else table.concat(fehler, "\n        "))
pruefe("Details: jede Karte hat Dinge am Wandfuß, Leinen, Zuschauer und Fliegendes", #wenig == 0, table.concat(wenig, ", "))
pruefe("Fassaden: Auf jeder Karte trägt mindestens 60 % der großen Wandflächen ein Bild (Fenster, Tor, Maske, Schild …)", #kahl == 0, if #kahl == 0 then table.concat(waende, ", ") else "zu kahl: " .. table.concat(kahl, ", "))
pruefe("Fassaden: Kein Bildplatz bleibt leer, auch wenn die Karte ihre sieben Schriften schon hat", #leer == 0 and #waende == 20, table.concat(leer, ", "))
pruefe("Details: dieselbe Karte sieht beim nächsten Mal gleich aus", gleich)

-- Leben beim Spieler
local cam = M.workspace.CurrentCamera
local kaputt = 0
local meist, amRand, tief, still = 0, 0, 0, 0
for _, nr in { 1, 3, 9, 16 } do
	local m = Karten.bauen(nr)
	Leben.suchen()
	Leistung.stufe = 3
	local anfang = {}
	for _, d in Leben.dinge do anfang[d] = d.teile[1].Position end
	local war = {}
	for i = 1, 400 do
		cam.CFrame = C.lookAt(V(0, 5, 0), V(math.cos(i / 20) * 40, 9, math.sin(i / 20) * 40))
		Leben.schritt(i * 0.05)
		meist = math.max(meist, Leben.bewegt)
		for _, d in Leben.dinge do
			local p = d.teile[1].Position
			if p.X ~= p.X or p.Y ~= p.Y or p.Z ~= p.Z then kaputt += 1 end
			if (p - anfang[d]).Magnitude > 0.02 or d.art == "dreh" then war[d] = true end
			if d.art == "fan" and ((p - anfang[d]).Magnitude > 3 or p.Y < DT.MAUER) then amRand += 1 end
			if d.bahn and (p.Y < 16 or math.abs(p.X) > m.w or math.abs(p.Z) > m.h) then tief += 1 end
		end
	end
	for _, d in Leben.dinge do
		if not war[d] and d.basis.Position.Magnitude < 80 then still += 1 end
	end
end
pruefe("Leben: Zuschauer hüpfen auf der Mauer und bleiben oben, Vögel und Drohnen bleiben über der Karte", kaputt == 0 and amRand == 0 and tief == 0 and still == 0,
	string.format("%d kaputt, %d neben der Mauer, %d zu tief, %d still", kaputt, amRand, tief, still))
pruefe("Leben: höchstens " .. (Leben.HOECHSTENS + 10) .. " Teile bewegen sich je Bild", meist > 20 and meist <= Leben.HOECHSTENS + 10, tostring(meist))
do
	-- Vier Karten nacheinander: Von den alten darf nichts übrig bleiben, die Tafeln der jetzigen gehören dazu
	local tot, lebt, tafeln = 0, 0, 0
	for m in Leben.alt do
		if m:IsDescendantOf(M.workspace) then lebt += 1 else tot += 1 end
	end
	for l in Leben.tafeln do
		if l:IsDescendantOf(M.workspace) then tafeln += 1 else tot += 1 end
	end
	pruefe("Leben: Abgebaute Karten werden vergessen (kein wachsender Speicher)", tot == 0 and lebt == #Leben.dinge and tafeln >= 1 and getmetatable(Leben.tafeln) == nil,
		string.format("%d alte, %d lebende, %d Tafeln", tot, lebt, tafeln))
end
do
	-- Jubel nach einem Abschuss: Zuschauer springen höher (in einer Sekunde ohne Welle gemessen)
	Karten.bauen(3)
	Leben.suchen()
	local function hoch(): number
		local h = 0
		for i = 1, 60 do
			Leben.schritt(14 * 40 + 7 + i * 0.02)
			for _, d in Leben.dinge do
				if d.art == "fan" and d.basis.Position.X > 0 and math.abs(d.basis.Position.Z) < 30 then h = math.max(h, d.teile[1].Position.Y - DT.MAUER) end
			end
		end
		return h
	end
	cam.CFrame = C.lookAt(V(0, 5, 0), V(40, 12, 0))
	local ruhig = hoch()
	Leben.jubel(1000)
	local laut = hoch()
	pruefe("Leben: Nach einem Abschuss jubelt die Menge", laut > ruhig + 0.3, string.format("%.2f → %.2f Studs", ruhig, laut))
	Leistung.stufe = 1
	Leben.schritt(900)
	local aus = Leben.bewegt == 0
	Leistung.stufe = 2
	local n = 0
	for i = 1, 40 do
		Leben.schritt(901 + i * 0.03)
		if Leben.bewegt > 0 then n += 1 end
	end
	Leistung.stufe = 3
	pruefe("Leben: auf „Niedrig“ steht alles still, auf „Mittel“ bewegt sich jedes zweite Bild", aus and n == 20, tostring(aus) .. ", " .. n .. " von 40")
end
pruefe("Nichts benutzt, was echtes Roblox ablehnt (Eigenschaft, Wert, Klasse, Enum)", #M.verboten == 0, if #M.verboten > 0 then #M.verboten .. "x, z. B. " .. table.concat(M.verboten, " | ", 1, math.min(3, #M.verboten)) else "")
print(gut .. " Karten-Prüfungen bestanden, " .. schlecht .. " fehlgeschlagen")
if schlecht > 0 then error("FEHLER in der Karten-Prüfung") end
