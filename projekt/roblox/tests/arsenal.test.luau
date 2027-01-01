-- Waffenbilder im Arsenal (siehe arsenal.sh)
M.spieler("Ich", 901)
game:GetService("Players").LocalPlayer = game:GetService("Players"):GetPlayers()[1]
local D, Leistung, B = holen("shared/Daten"), holen("client/Leistung"), holen("client/Buehne")
local gut, schlecht = 0, 0
local function pruefe(name: string, ok: boolean, info: any?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. name .. (if info ~= nil then "  (" .. tostring(info) .. ")" else ""))
end
Leistung.setze(1) -- „Hoch“
local V, TAN = M.Vector3.new, math.tan(math.rad(13))
-- Ecken aller Teile aus Sicht der Kamera: größte Ausdehnung zur Seite und nach oben (1 = Rand eines quadratischen Bilds)
local function mass(vp: any): (number, number, number)
	local kam, x0, y0, n = vp.CurrentCamera.CFrame:Inverse(), 0, 0, 0
	for _, t in vp:GetDescendants() do
		if not t:IsA("BasePart") or t.Transparency > 0.95 then continue end
		n += 1
		local lage, g = kam * t.CFrame, t.Size / 2
		for _, x in { -1, 1 } do for _, y in { -1, 1 } do for _, z in { -1, 1 } do
			local q = lage * V(g.X * x, g.Y * y, g.Z * z)
			x0, y0 = math.max(x0, math.abs(q.X / -q.Z / TAN)), math.max(y0, math.abs(q.Y / -q.Z / TAN))
		end end end
	end
	return x0, y0, n
end
local eltern = M.inst("Frame", "Kasten")
eltern.Size = M.UDim2.fromOffset(110, 74)
eltern.Parent = workspace
local klein, raus, flach, abgeschnitten, lauf = {}, {}, 0, {}, 0
for wi, w in D.WAFFEN do
	local k = M.inst("Frame", "Kachel")
	k.Size = M.UDim2.fromOffset(110, 74)
	k.Parent = eltern
	B.bild(k, "w", wi)
	M.lauf(0.6)
	local vp = k:FindFirstChildWhichIsA("ViewportFrame", true)
	assert(vp, "kein Bild: " .. w.n)
	local x, y = mass(vp) -- die Kachel ist breiter als hoch: zur Seite gehen gut 1,48
	if math.max(x / 1.48, y) < 0.72 then table.insert(klein, string.format("%s %.2f", w.n, math.max(x / 1.48, y))) end
	if x > 1.52 or y > 1.04 then table.insert(raus, string.format("%s %.2f/%.2f", w.n, x, y)) end
	if not vp:FindFirstChildOfClass("Sky") or vp.Ambient.R > 0.55 then flach += 1 end
	k:Destroy()
	-- Bühne: einmal ganz herum, das Bild ist 200 × 180
	local f = M.inst("Frame", "Buehne")
	f.Parent = eltern
	local b = B.buehne(f, 1, 1.2)
	b.rahmen.AbsoluteSize = M.Vector2.new(200, 180)
	b.setze("w", wi)
	local weit, hoch = 0, 0
	for _ = 1, 22 do
		M.lauf(0.25)
		local x1, y1 = mass(b.rahmen)
		weit, hoch = math.max(weit, x1), math.max(hoch, y1)
	end
	if weit > 200 / 180 * 1.02 or hoch > 1.03 then table.insert(abgeschnitten, string.format("%s %.2f/%.2f", w.n, weit, hoch)) end
	lauf += 1
	f:Destroy()
end
pruefe("Jede Waffe füllt ihre Kachel (mindestens 72 % der Breite oder Höhe)", #klein == 0, table.concat(klein, ", "))
pruefe("und ragt nicht hinaus", #raus == 0, table.concat(raus, ", "))
pruefe("Eigenes Licht: kühler Schatten, und das Metall spiegelt", flach == 0, flach .. " flach")
pruefe("Auf der Drehbühne ist keine Waffe abgeschnitten, weder seitlich noch unten", #abgeschnitten == 0 and lauf == #D.WAFFEN, table.concat(abgeschnitten, ", "))
-- Aufsätze und zurück zum Roboter
local f = M.inst("Frame", "Buehne")
f.Parent = eltern
local b = B.buehne(f, 1)
b.setze("w", 5)
local _, _, ohne = mass(b.rahmen)
b.setze("w", 5, { lack = 0, auf = { 1, 1, 1, 1 } })
local _, _, mit = mass(b.rahmen)
pruefe("Die Bühne zeigt die gekauften Aufsätze", mit > ohne, ohne .. " → " .. mit .. " Teile")
b.setze("r", 0, { skin = 0, hut = 0, waffe = 1 })
pruefe("Der Roboter danach steht wieder im hellen Licht der Skins", b.rahmen:FindFirstChildOfClass("Sky") == nil and b.rahmen.Ambient.R > 0.7)
print((if schlecht == 0 then "✓" else "✗") .. " arsenal: " .. (if schlecht == 0 then gut .. " Prüfungen" else "Fehler oben"))
if schlecht > 0 then error("arsenal") end
