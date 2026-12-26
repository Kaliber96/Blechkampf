--!strict
-- Das Match antwortet: Jede eigene Kugel klingt nach dem Stoff, den sie trifft, die Waffe rastet beim Ziehen und Zielen ein, die letzten Patronen ticken,
-- der Wiedereinstieg rauscht herein, ein Schild zerspringt sichtbar, Wracks knistern nach, nach einer Explosion prasselt es herunter.
-- Nur Darstellung auf dem eigenen Rechner. Regeln: nichts liegt vor einem Gegner (Teilchen klein und kurz, Licht nur am Bildrand), alles ist leiser als
-- Schüsse und fällt im dichten Gefecht als Erstes weg (Ton.NEBEN), jede Stelle hat ihre Wiederholsperre.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Netz = require(game:GetService("ReplicatedStorage").Shared.Netz)
local Leistung = require(script.Parent.Leistung)
local Effekte = require(script.Parent.Effekte)
local Waffe = require(script.Parent.Waffe)
local K = require(script.Parent.Effektkasten)

local G = {}
local rgb = Color3.fromRGB
local EIS, GOLD, ROT, GLUT = rgb(110, 214, 255), rgb(255, 204, 92), rgb(255, 64, 56), rgb(255, 140, 48)
local HOCH = Vector3.yAxis
local ich = Players.LocalPlayer

local function ohr(): Vector3?
	local cam = workspace.CurrentCamera
	return if cam then cam.CFrame.Position else nil
end

-- ---------- Kugeln an Metall, Holz, Stein, Schnee, Glas, Erde ----------
G.STOFF = {
	metall = { "fx_aufMetall", 0.24 }, holz = { "fx_aufHolz", 0.3 }, stein = { "fx_aufStein", 0.24 }, schnee = { "fx_aufSchnee", 0.26 }, sand = { "fx_aufSchnee", 0.26 },
	erde = { "fx_aufErde", 0.28 }, glas = { "fx_aufGlas", 0.22 },
} :: { [string]: { any } }
G.EINSCHLAG_WEIT = 70
-- eigen: die eigene Kugel. Fremde klingen leiser dazu (ihren kurzen Einschlag spielt Main.client weiter wie bisher)
function G.einschlag(pos: Vector3, normale: Vector3, stoff: any, flug: Vector3?, eigen: boolean)
	local art = Effekte.materialArt(stoff)
	local e = G.STOFF[art]
	if not e or not K.darf(if eigen then "kugel" else "fremdkugel", if eigen then 0.075 else 0.3) then return end
	local laut = e[2] * (if eigen then 1 else 0.6)
	-- Metall und Stein, flach getroffen: Die Kugel prallt ab und singt davon, dazu ein paar Funken in ihre neue Richtung
	if flug and eigen and (art == "metall" or art == "stein") and flug:Dot(normale) > -0.45 and K.darf("abprall", 0.45) then
		local ab = flug - normale * (2 * flug:Dot(normale))
		K.ton("fx_abpraller", K.streu(0.14), 0.3, pos, G.EINSCHLAG_WEIT)
		K.funken(pos + normale * 0.1, ab, 8, GLUT)
		return
	end
	K.ton(e[1], K.streu(0.1), laut, pos, if eigen then G.EINSCHLAG_WEIT else 34)
end

-- ---------- Waffe ziehen, zielen, letzte Patronen ----------
local letzteWi: number?, letztesLeben: Model? = nil, nil
function G.gezogen(neuesLeben: boolean)
	if not K.darf("ziehen", 0.35) then return end
	K.ton("fx_ziehen", K.streu(0.04), if neuesLeben then 0.22 else 0.34)
	local cam = workspace.CurrentCamera
	if cam and not neuesLeben then K.licht(cam.CFrame * Vector3.new(0.6, -0.5, -1.6), rgb(255, 236, 206), 5, 1.1, 0.35) end -- Licht streift über das Blech der neuen Waffe
end
G.KNAPP = 0.25 -- das letzte Viertel des Magazins tickt mit
local munition, zielte = 0, false
local imSpiel = false -- steht man gerade in einem Match? (Die letzte Waffe bleibt in Waffe.w auch in der Lobby stehen)
local ups, anderenVor = -1, 99
local function waffeSehen()
	local w = Waffe.w
	if not w or not Waffe.figur() then
		munition, zielte = 0, false
		return
	end
	if Waffe.zielt ~= zielte then
		zielte = Waffe.zielt
		if K.darf("anlegen", 0.18) then K.ton("fx_anlegen", if zielte then 1 else 0.86, 0.1) end
	end
	local n = Waffe.ammo
	if n < munition and w.mag >= 6 and n > 0 and n <= math.max(2, math.floor(w.mag * G.KNAPP)) and K.darf("knapp", 0.07) then
		K.ton("fx_knapp", 1 + 0.5 * (1 - n / math.max(2, w.mag * G.KNAPP)), 0.16) -- je leerer, desto heller
	end
	munition = n
end

-- ---------- Der eigene Roboter: wieder da, schwere Landung, wenig Leben, neue Kraft ----------
local function fuss(w: BasePart): Vector3 return w.Position - Vector3.new(0, 2.05, 0) end
function G.wiederDa(w: BasePart)
	if not K.darf("wieder", 1) then return end
	K.ton("fx_kehrt", K.streu(0.05), 0.3)
	K.saum(EIS, 0.34, 0.7)
	K.ring(fuss(w), EIS, 12, 0.55)
	K.glut(fuss(w), 14, EIS, 5)
	K.licht(w.Position, EIS, 14, 1.6, 0.8)
end
G.FALL = 52 -- so schnell (Studs je Sekunde) muss er unten ankommen; ein gewöhnlicher Sprung landet mit 39
local fall = 0
function G.aufschlag(w: BasePart, v: number)
	if not K.darf("aufschlag", 0.6) then return end
	local stark = math.clamp((v - G.FALL) / 60, 0, 1)
	K.ton("fx_schwer", 1.05 - 0.2 * stark, 0.22 + 0.2 * stark)
	K.ring(fuss(w), rgb(214, 206, 190), 9 + 6 * stark, 0.4)
	K.splitter(fuss(w), HOCH, 6, rgb(120, 114, 104))
	Effekte.beben = math.max(Effekte.beben, 0.16 + 0.2 * stark)
end
local notAb = 0
local function koerper(jetzt: number)
	local _, h, w = Waffe.figur()
	if not h or not w or not Waffe.w then
		fall = 0
		return
	end
	local v = w.AssemblyLinearVelocity.Y
	if h.FloorMaterial == Enum.Material.Air then
		fall = math.min(fall, v)
	else
		if fall < -G.FALL then G.aufschlag(w, -fall) end
		fall = 0
	end
	-- wenig Leben: Kabel knistern, ein paar Funken fallen zu Boden (unterhalb des Blicks)
	if jetzt >= notAb then
		notAb = jetzt + 1.3 + math.random() * 1.6
		if h.MaxHealth > 0 and h.Health / h.MaxHealth < 0.3 then
			K.ton("fx_funke", K.streu(0.15), 0.16)
			K.funken(w.Position - Vector3.new(0, 0.9, 0), nil, 6, GLUT)
		end
	end
end
function G.kraft()
	local _, _, w = Waffe.figur()
	if not K.darf("kraft", 0.8) then return end
	K.ton("fx_kraft", 1, 0.36)
	K.saum(GOLD, 0.34, 0.9)
	if w then
		K.ring(fuss(w), GOLD, 12, 0.6)
		K.glut(fuss(w), 14, GOLD, 5)
	end
end

-- ---------- Schild bricht, Wrack knistert nach, Trümmer prasseln ----------
function G.schildBruch(pos: Vector3, eigen: boolean)
	if not K.darf("schildbruch", 0.12) then return end
	K.splitter(pos, HOCH, 16, rgb(170, 236, 255))
	K.funken(pos, HOCH, 10, EIS)
	Effekte.funken(pos, EIS, 0.8)
	K.ton("fx_funke", 0.8 * K.streu(0.1), 0.3, pos, 60)
	if eigen then K.saum(EIS, 0.42, 0.6) end
end
function G.wrack(pos: Vector3)
	local o = ohr()
	if not o or (o - pos).Magnitude > 65 or not K.darf("wrack", 0.25) then return end
	task.delay(0.06, function() K.ton("fx_zerfall", K.streu(0.12), 0.34, pos, 65) end)
	-- zweimal schlägt noch ein Funke aus dem Haufen (dicht über dem Boden, dort steht niemand mehr)
	for i, t in { 0.5, 1.15 } do
		task.delay(t + math.random() * 0.2, function()
			if i == 1 then K.ton("fx_funke", K.streu(0.14), 0.18, pos, 40) end
			K.funken(pos - Vector3.new(0, 1.4, 0), HOCH, 12, GLUT)
		end)
	end
	if Leistung.stufe >= 3 then task.delay(0.7, function() K.glut(pos - Vector3.new(0, 1.8, 0), 10, GLUT, 3) end) end
end
function G.nachknall(pos: Vector3, radius: number)
	local o = ohr()
	if not o then return end
	local weg = (o - pos).Magnitude
	if weg > 90 then
		-- aus der Ferne kommt der tiefe Nachhall verzögert an (Schall: rund 520 Studs je Sekunde, wie im Raketenkrieg)
		if weg < 260 and K.darf("fernknall", 1.2) then task.delay(weg / 520, function() K.ton("fx_grollen", K.streu(0.08), 0.3, pos, 280) end) end
		return
	end
	if not K.darf("prasseln", 0.5) then return end
	task.delay(0.32, function() K.ton("fx_prasseln", K.streu(0.1), 0.34, pos, 80) end)
	task.delay(0.45, function() K.glut(pos - Vector3.new(0, 0.6, 0), 20, GLUT, math.min(radius, 9)) end)
end
function G.ausgraben(figur: Model)
	local w = figur.PrimaryPart
	local o = ohr()
	if not w or not o or (w.Position - o).Magnitude > 60 or not K.darf("graben", 0.35) then return end
	local p = Vector3.new(w.Position.X, w.Position.Y - 2, w.Position.Z)
	K.ton("fx_graben", K.streu(0.12), 0.3, p, 60)
	for i = 0, 1 do task.delay(i * 0.35, function() K.splitter(p, HOCH, 9, rgb(92, 76, 58)) end) end
end

-- ---------- Nachrichten vom Server ----------
local function zaehlen(t: any): number
	local n = 0
	for _, v in if type(t) == "table" then t else {} do n += tonumber(v) or 0 end
	return n
end
function G.stand(s: any)
	if type(s) ~= "table" then return end
	imSpiel = s.phase == "spiel" and not s.untaetig
	if s.phase ~= "spiel" then
		ups, anderenVor = -1, 99
		return
	end
	if s.modus ~= "kl" then return end
	local n = zaehlen(s.ups)
	if ups >= 0 and n > ups then G.kraft() end
	ups = n
	-- nur noch einer übrig, und man selbst steht noch
	local andere, lebe = 0, false
	for _, e in if type(s.tafel) == "table" then s.tafel else {} do
		if e.lebt then
			if e.uid == ich.UserId then lebe = true else andere += 1 end
		end
	end
	if s.klPhase ~= "kampf" then
		anderenVor = 99
		return
	end
	if lebe and andere == 1 and anderenVor > 1 and anderenVor < 99 then
		K.ton("fx_tief", 1.1, 0.4)
		K.saum(ROT, 0.4, 1.4)
	end
	anderenVor = andere
end
function G.effekt(art: any, e: any)
	if type(e) ~= "table" then return end
	if art == "kill" then
		if typeof(e.pos) == "Vector3" and not e.zombie then G.wrack(e.pos) end
	elseif art == "explosion" then
		if typeof(e.pos) == "Vector3" then G.nachknall(e.pos, tonumber(e.r) or 6) end
	elseif art == "wort" and e.ton == "schild" and typeof(e.pos) == "Vector3" then
		local _, _, w = Waffe.figur()
		if e.fern == true then G.schildBruch(e.pos, w ~= nil and (w.Position - e.pos).Magnitude < 4) elseif K.darf("schutz", 0.15) then K.funken(e.pos, HOCH, 5, EIS) end
	end
end

function G.bild()
	local c = ich.Character
	if c ~= letztesLeben then
		letztesLeben = c
		local w = c and c.PrimaryPart
		if w and Waffe.w and imSpiel then G.wiederDa(w) end
	end
	waffeSehen()
	koerper(os.clock())
end

function G.start()
	Waffe.nachEinschlag = G.einschlag
	Netz.holen("Stand").OnClientEvent:Connect(G.stand)
	Netz.holen("Effekt").OnClientEvent:Connect(G.effekt)
	Netz.holen("Waffe").OnClientEvent:Connect(function(d: any)
		if type(d) ~= "table" then return end
		if letzteWi ~= nil and d.wi ~= letzteWi then G.gezogen(ich.Character ~= letztesLeben) end
		letzteWi = d.wi
	end)
	workspace.ChildAdded:Connect(function(m)
		if not m:IsA("Model") then return end
		task.delay(0.12, function()
			if m.Parent and m:GetAttribute("Zombie") == true then G.ausgraben(m) end
		end)
	end)
	RunService.Heartbeat:Connect(G.bild)
end

return G
