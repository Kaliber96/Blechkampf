-- ===== Vorausbau-Prüfungen =====
-- Bis R-4.11 entstand die Karte beim Start in einem Rutsch: In echtem Studio stand dabei alles 0,9 Sekunden still.
if not game:GetService("Players").LocalPlayer then M.spieler("Probe", 1, true) end
local Karten, D, Lobby, Takt = holen("server/Karten"), holen("shared/Daten"), holen("server/Lobby"), holen("shared/Takt")
local ZK = holen("shared/ZmKarte")
local gut, schlecht = 0, 0
local function pruefe(was: string, ok: boolean, mehr: any?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. was .. (if mehr ~= nil and mehr ~= "" then "  (" .. tostring(mehr) .. ")" else ""))
end
if not workspace:FindFirstChild("Effekte") then
	local e = M.inst("Folder", "Effekte")
	e.Parent = workspace
end
holen("server/Spielereien").karte = function() end -- kommen erst beim Start dazu
local function bild(o: any): { string }
	local l = {}
	for _, t in o:GetDescendants() do
		if t:IsA("BasePart") then
			local p, r, s = t.Position, t.CFrame.RightVector, t.Size
			table.insert(l, string.format("%s %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f %s %s %.2f %s", t.Name, p.X, p.Y, p.Z, r.X, r.Z, s.X, s.Y, s.Z, t.Color:ToHex(), tostring(t.Material), t.Transparency, tostring(t.CanCollide)))
		else
			table.insert(l, t.ClassName .. " " .. t.Name)
		end
	end
	table.sort(l)
	return l
end
local function anders(a: { string }, b: { string }): string
	for i = 1, math.max(#a, #b) do if a[i] ~= b[i] then return #a .. "/" .. #b .. " ab " .. i .. ": " .. tostring(a[i]) .. " | " .. tostring(b[i]) end end
	return ""
end
local function netz(): string
	local n = Karten.netz
	if type(n) ~= "table" or not n.zu then return "ohne" end
	local z = 0
	for _, x in n.zu do if x then z += 1 end end
	return n.nx .. "x" .. n.nz .. " zu " .. z .. " hind " .. #n.hind
end
local proben: { { any } } = {}
for nr, m in D.KARTEN do table.insert(proben, { m.n, nr, nil }) end
table.insert(proben, { "Raketenfeld", 1, D.RAKETENKARTE })
table.insert(proben, { "Sperrwerk", 1, ZK.PLAN })
local ungleich, spruenge, frueh, nichtFertig, bilderMax, zahl = {}, {}, {}, {}, 0, 0
for _, q in proben do
	local name, nr, plan = q[1], q[2], q[3]
	if NUR_KARTEN ~= "" and not string.find("," .. NUR_KARTEN .. ",", "," .. name .. ",", 1, true) then continue end
	zahl += 1
	Karten.abbauen()
	Karten.bauen(nr, plan, false)
	local a, na = bild(workspace.Karte), netz()
	local hell = game:GetService("Lighting").Ambient:ToHex()
	Karten.abbauen()
	game:GetService("Lighting").Ambient = M.Color3.new(0, 0, 0)
	-- so fein wie möglich zerteilt: nach jedem einzelnen Teil ist ein Bild zu Ende
	Karten.JE_BILD = -1
	Karten.vorbereiten(nr, plan)
	local vorher, groesst, bilder = 0, 0, 0
	while not Karten.bereit(nr, plan) and bilder < 200000 do
		M.lauf(0.016)
		bilder += 1
		local v = workspace:FindFirstChild("Vorkarte")
		local n = if v then #v:GetDescendants() else 0
		groesst, vorher = math.max(groesst, n - vorher), n
	end
	bilderMax = math.max(bilderMax, bilder)
	if not Karten.bereit(nr, plan) then table.insert(nichtFertig, name) end
	if workspace:FindFirstChild("Karte") or Karten.aktuell or game:GetService("Lighting").Ambient:ToHex() ~= "000000" then table.insert(frueh, name) end
	if groesst > 400 then table.insert(spruenge, name .. " " .. groesst) end
	local da = workspace:FindFirstChild("Vorkarte")
	local m = Karten.bauen(nr, plan, true)
	if workspace:FindFirstChild("Karte") ~= da or m ~= Karten.aktuell or m == nil or Karten.ordner ~= da or game:GetService("Lighting").Ambient:ToHex() ~= hell then table.insert(ungleich, name .. " nicht umgeschaltet") end
	local d = anders(a, bild(workspace.Karte))
	if d ~= "" then table.insert(ungleich, name .. " " .. d) end
	if netz() ~= na then table.insert(ungleich, name .. " Netz " .. na .. " / " .. netz()) end
end
local function kurz(l: { string }): string return table.concat(l, "; ", 1, math.min(4, #l)) end
pruefe("Jede Karte wird vor dem Start fertig (" .. zahl .. " Karten)", #nichtFertig == 0 and zahl > 0, kurz(nichtFertig) .. " bis zu " .. bilderMax .. " Schritte")
pruefe("Vorausgebaut ist sie genau dieselbe wie in einem Rutsch gebaut, mit demselben Wegenetz und Licht", #ungleich == 0, kurz(ungleich))
pruefe("Bis zum Start gilt sie noch nicht als Karte, das Licht der Halle bleibt", #frueh == 0, kurz(frueh))
pruefe("Kein Bild bekommt mehr als 400 neue Teile auf einmal", #spruenge == 0, kurz(spruenge))

-- Umentscheiden, mittendrin starten
Karten.abbauen()
Karten.vorbereiten(1)
M.lauf(0.5)
Karten.vorbereiten(2)
M.lauf(0.5)
Karten.bauen(2, nil, true)
M.lauf(2)
local a = bild(workspace.Karte)
Karten.abbauen()
Karten.bauen(2, nil, false)
pruefe("Umentschieden und mitten im Bau gestartet: Die Karte ist trotzdem vollständig", anders(a, bild(workspace.Karte)) == "", anders(a, bild(workspace.Karte)))
Karten.abbauen()
Karten.vorbereiten(1)
M.lauf(0.5)
Karten.bauen(3, nil, true)
M.lauf(2)
local zahlK = 0
for _, k in workspace:GetChildren() do if k.Name == "Karte" or k.Name == "Vorkarte" then zahlK += 1 end end
pruefe("Eine andere Karte gewinnt: Die vorbereitete ist weg, es steht nur eine", zahlK == 1 and Karten.aktuell.n == D.KARTEN[3].n, zahlK .. " " .. tostring(Karten.aktuell.n))
-- Abreißen in Häppchen
local function weg(name: string, tun: () -> (), alt: any): (number, number)
	local n0 = #alt:GetDescendants()
	tun()
	local vor, groesst = n0, n0 - #alt:GetDescendants()
	vor = n0 - groesst
	for _ = 1, 4000 do
		M.lauf(0.016)
		local n = #alt:GetDescendants()
		groesst, vor = math.max(groesst, vor - n), n
		if not workspace:FindFirstChild(name) then break end
	end
	return groesst, if workspace:FindFirstChild(name) then 1 else 0
end
local g1, r1 = weg("KarteAlt", function() Karten.abbauen(true) end, workspace.Karte)
pruefe("Die alte Karte verschwindet nach dem Match in Häppchen (höchstens 120 Teile je Bild) und ganz", g1 <= 120 and r1 == 0 and Karten.ordner == nil, g1)
Lobby.sofort = false
Lobby.bauen()
for _ = 1, 3000 do
	M.lauf(0.016)
	if Lobby.steht() then break end
end
pruefe("Die Halle meldet, wenn sie ganz steht", Lobby.steht())
local g2, r2 = weg("HalleAlt", function() Lobby.abbauen() end, workspace.Lobby)
pruefe("Die Halle verschwindet beim Start in Häppchen (höchstens 120 Teile je Bild) und ganz", g2 <= 120 and r2 == 0 and not workspace:FindFirstChild("Lobby") and not Lobby.steht(), g2)
pruefe("Keine Fehler", #M.fehler == 0, M.fehler[1])
print(if schlecht == 0 then "vorbau: alle " .. gut .. " Prüfungen bestanden" else "vorbau: FEHLER")
if schlecht > 0 then error("vorbau: nicht alle Prüfungen bestanden", 0) end
