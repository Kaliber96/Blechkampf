-- Teile-Liste für tools/bilder/bild.py. Wird von tools/bilder/teile.sh hinter den Anfang des Ablauf-Tests gehängt (WAS, holen, M, game, workspace kommen von dort).
-- Zeilen:  P|Marke|Name|Form|Material|Größe x|y|z|Ort x|y|z|Achse rechts x|y|z|Achse oben x|y|z|Achse hinten x|y|z|Farbe r|g|b|Durchsicht
--          M|Nr|Name|Welt|Breite|Tiefe|Uhrzeit|Helligkeit|Umgebungslicht
-- Marken:  m1 … m20 Karten, m99 Raketenfeld, m100 Lobby, r1 … r6 Roboter (Hut 0, 7, 12, 16, 21, 27), w1 … w11 Waffen
local Karten, Bau, D = holen("server/Karten"), holen("shared/Bau"), holen("shared/Daten")
local Licht = game:GetService("Lighting")
local function f(x: number): string return string.format("%.4f", x) end
local function zeile(marke: string, p: any, versatz: any?)
	local c = p.CFrame
	local o = versatz or { X = 0, Y = 0, Z = 0 }
	local farbe = p.Color or { R = .6, G = .6, B = .6 }
	print(table.concat({ "P", marke, p.Name, tostring(p.Shape or "Block"), tostring(p.Material or "Plastic"), f(p.Size.X), f(p.Size.Y), f(p.Size.Z),
		f(c.p.X + o.X), f(c.p.Y + o.Y), f(c.p.Z + o.Z), f(c.r.X), f(c.r.Y), f(c.r.Z), f(c.u.X), f(c.u.Y), f(c.u.Z), f(c.b.X), f(c.b.Y), f(c.b.Z),
		f(farbe.R), f(farbe.G), f(farbe.B), f(p.Transparency or 0) }, "|"))
end
local function alle(marke: string, wurzel: any, versatz: any?)
	for _, t in wurzel:GetDescendants() do
		if t:IsA("BasePart") then zeile(marke, t, versatz) end
	end
end
local function karte(nr: number, name: string, plan: any, eigene: any?)
	local ok, e = pcall(function() Karten.bauen(if eigene then 1 else nr, eigene) end)
	if not ok then print("FEHLER Karte " .. nr .. " " .. tostring(e)) end
	local a = Karten.aktuell or plan
	print(string.format("M|%d|%s|%s|%s|%s|%.2f|%.2f|%s", nr, name, plan.th, tostring(a.w), tostring(a.h), Licht.ClockTime, Licht.Brightness, tostring(Licht.Ambient)))
	if Karten.ordner then alle("m" .. nr, Karten.ordner) end
	Karten.abbauen()
end
local function will(n: string): boolean return WAS == "alles" or WAS == n end

if will("karten") then
	for i = 1, #D.KARTEN do karte(i, D.KARTEN[i].n, D.KARTEN[i]) end
	karte(99, "Raketenfeld", D.RAKETENKARTE, D.RAKETENKARTE)
end
if will("lobby") then
	local Lobby = holen("server/Lobby")
	Karten.stimmungSetzen("roof")
	Lobby.sofort = true -- sonst kommt die Zierde erst nach und nach
	local ok, e = pcall(Lobby.bauen)
	if not ok then print("FEHLER Lobby " .. tostring(e)) end
	local halle = workspace:FindFirstChild("Lobby")
	print(string.format("M|%d|%s|%s|%s|%s|%.2f|%.2f|%s", 100, "Lobby", "roof", "156", "156", Licht.ClockTime, Licht.Brightness, tostring(Licht.Ambient)))
	-- Die Halle steht 4000 Studs neben den Karten – fürs Bild in die Mitte rücken
	if halle then alle("m100", halle, { X = -4000, Y = 0, Z = 0 }) else print("FEHLER Lobby: Ordner fehlt") end
end
if will("roboter") then
	for k, hut in { 0, 7, 12, 16, 21, 27 } do
		local r = Bau.roboter({ name = "R" .. k, farbe = M.Color3.fromRGB(60, 120, 220), akzent = M.Color3.fromRGB(61, 252, 255), hut = hut, waffe = (k % 11) + 1 })
		print("R|" .. k .. "|" .. hut)
		alle("r" .. k, r)
	end
end
if will("waffen") then
	for w = 1, #D.WAFFEN do
		local m = Bau.waffe(w)
		print("W|" .. w .. "|" .. tostring(D.WAFFEN[w].n))
		alle("w" .. w, m)
	end
end
print("ENDE")
