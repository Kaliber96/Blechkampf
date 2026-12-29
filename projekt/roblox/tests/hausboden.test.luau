-- ===== Hausboden-Prüfungen =====
-- Auf sieben Karten steht ein begehbares Haus genau über dem großen Bild in der Kartenmitte. Bis R-4.9 lag das Bild (0,232 Studs) höher als der Fußboden (0,21):
-- Drinnen sah man ein abgeschnittenes Stück Bestie. Ebenso Pfützen, Gleise und Bordsteine, die der Rechner des Spielers auf den Boden legt.
if not game:GetService("Players").LocalPlayer then M.spieler("Probe", 1, true) end
local Karten, D = holen("server/Karten"), holen("shared/Daten")
local Lei, Zier, MW, Fe, An = holen("client/Leistung"), holen("client/Zierwerk"), holen("client/Mauerwerk"), holen("client/Ferne"), holen("client/Anbau")
local Bodenlicht = holen("client/Bodenlicht")
local gut, schlecht = 0, 0
local function pruefe(was: string, ok: boolean, mehr: string?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. was .. (if mehr and mehr ~= "" then "  (" .. mehr .. ")" else ""))
end
local function halb(o: any, g: any): (number, number, number)
	local r, u, l = o.RightVector, o.UpVector, o.LookVector
	return (math.abs(r.X) * g.X + math.abs(u.X) * g.Y + math.abs(l.X) * g.Z) / 2, (math.abs(r.Y) * g.X + math.abs(u.Y) * g.Y + math.abs(l.Y) * g.Z) / 2, (math.abs(r.Z) * g.X + math.abs(u.Z) * g.Y + math.abs(l.Z) * g.Z) / 2
end
local function fertig(): boolean
	for _ = 1, 2500 do
		Zier.pruefen() MW.pruefen() Fe.pruefen() An.pruefen()
		M.lauf(0.03)
		if Zier.fertig and MW.fertig and Fe.fertig and An.fertig then return true end
	end
	return false
end
holen("server/Spielereien").karte = function() end -- hängen an Wänden, nicht am Boden
local GRENZE = 0.008 -- weniger Abstand flackert aus der Ferne
local BILD = 0.0205 -- Bilder auf einer Fläche können etwas über ihr gezeichnet werden: Das eigene Malprogramm hebt sie 0,02 an, bei Roblox ist es nicht gemessen
local haeuser, imHaus, zuTief, zuNah, unfertig, mitte = 0, {}, {}, {}, {}, 0
for _, stufe in { 3, 2 } do
	Lei.stufe = stufe
	for nr, m in D.KARTEN do
		if nr == D.RAKETENKARTE or (NUR_KARTEN ~= "" and not string.find("," .. NUR_KARTEN .. ",", "," .. m.n .. ",", 1, true)) then continue end
		Karten.bauen(nr)
		if not fertig() then table.insert(unfertig, m.n) end
		local wo = m.n .. " Stufe " .. stufe .. ": "
		local boeden = {}
		for _, mo in workspace.Karte:GetDescendants() do
			if mo.Name ~= "Innenraum" then continue end
			local best, b = nil, 0
			for _, t in mo:GetDescendants() do
				if t:IsA("BasePart") and t.Size.Y < 0.4 and t.Position.Y < 0.4 and t.Size.X * t.Size.Z > b then best, b = t, t.Size.X * t.Size.Z end
			end
			if best and b > 200 then table.insert(boeden, best) end
		end
		haeuser += #boeden
		-- alles, was als Bild flach am Boden liegt (Mittelbild, Bestien vor den Mauern, Pfützen, Spiegelungen); die Schatten gehören obendrauf
		local bilder = {}
		for _, g in workspace:GetDescendants() do
			if g.ClassName == "SurfaceGui" and string.find(tostring(g.Face), "Top", 1, true) then
				local p = g.Adornee or g.Parent
				if p and p:IsA("BasePart") and p.Position.Y < 0.4 and p.Name ~= "Bodenlicht" and p.Name ~= "Fussschatten" then table.insert(bilder, p) end
			end
		end
		if #bilder == 0 then table.insert(unfertig, m.n .. " ohne Bild am Boden") end
		for _, h in boeden do
			local hx, _, hz = halb(h.CFrame, h.Size)
			local x, z, oben = h.Position.X, h.Position.Z, h.Position.Y + h.Size.Y / 2
			if math.abs(x) < 13 and math.abs(z) < 13 then mitte += 1 end
			for _, g in bilder do
				local p, gx, gy, gz = g.Position, halb(g.CFrame, g.Size)
				if math.abs(p.X - x) < hx + gx and math.abs(p.Z - z) < hz + gz and oben < p.Y + gy + BILD then table.insert(zuTief, wo .. string.format("%s %.3f, Fußboden %.3f", g.Name, p.Y + gy, oben)) end
			end
			-- alles Flache dieses Hauses (Teppich) gegen die Schatten am Boden
			for _, t in h.Parent:GetDescendants() do
				if t:IsA("BasePart") and t.CFrame.UpVector.Y > 0.99 and t.Size.X * t.Size.Z > 20 then
					local o = t.Position.Y + t.Size.Y / 2
					if math.abs(o - Bodenlicht.HOEHE) < GRENZE then table.insert(zuNah, wo .. string.format("%.3f", o)) end
				end
			end
			for _, name in { "Anbau", "Laubwerk" } do
				local f = workspace:FindFirstChild(name)
				for _, t in if f then f:GetDescendants() else {} do
					if t:IsA("BasePart") and t.Transparency < 1 then
						local tx, ty, tz = halb(t.CFrame, t.Size)
						local p = t.Position
						-- überdeckt den Fußboden mehr als einen Stud weit und schaut heraus, tiefer als die Fensterbank
						if math.abs(p.X - x) < hx + tx - 1.2 and math.abs(p.Z - z) < hz + tz - 1.2 and p.Y + ty > oben + 0.001 and p.Y - ty < 2 then
							table.insert(imHaus, wo .. string.format("%s %.1fx%.2fx%.1f bei %.1f/%.2f/%.1f (Haus %.0f/%.0f)", t.Material.Name, tx * 2, ty * 2, tz * 2, p.X, p.Y, p.Z, x, z))
						end
					end
				end
			end
		end
	end
end
local function kurz(l: { string }): string return #l .. (if #l > 0 then ": " .. table.concat(l, "; ", 1, math.min(200, #l)) else "") end
pruefe("Alle Karten wurden fertig, mit Häusern auf beiden Stufen", #unfertig == 0 and (NUR_KARTEN ~= "" or haeuser == 138), kurz(unfertig) .. " unfertig, " .. haeuser .. " Häuser, " .. mitte .. " davon über der Kartenmitte")
pruefe("Der Fußboden liegt über dem Bild der Kartenmitte und über Pfützen", #zuTief == 0, kurz(zuTief))
pruefe("Teppich und Boden liegen nicht auf einer Höhe mit den Schatten (sonst flackert es)", #zuNah == 0, kurz(zuNah))
pruefe("Was der Rechner des Spielers draußen auf den Boden legt, schaut in keinem Haus heraus", #imHaus == 0, kurz(imHaus))
print(if schlecht == 0 then "hausboden: alle " .. gut .. " Prüfungen bestanden" else "hausboden: FEHLER")
if schlecht > 0 then error("hausboden: nicht alle Prüfungen bestanden", 0) end
