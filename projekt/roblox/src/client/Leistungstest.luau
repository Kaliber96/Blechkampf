--!strict
-- Leistungstest (Besitzer-Menü): fährt rund 60 Sekunden lang immer denselben Weg über eine Karte, mit kämpfenden Bots und Explosionen an festen Stellen,
-- und zeigt danach eine Tafel zum Abfotografieren. So lassen sich echte Geräte vergleichen, die der Entwickler nicht vor sich hat.
--   * Läuft nur auf dem Gerät des Besitzers. Solange er nicht läuft, ruft niemand dieses Modul auf: Er kostet dann nichts.
--   * Gleiche Karte = gleicher Weg: Er wird aus dem Boden und den festen Körpern der Karte gerechnet, ohne Zufall.
--   * Was Roblox auf einem Gerät nicht hergibt (0 oder Fehler), steht nicht auf der Tafel. Geschätzt wird nichts.
-- Der Server (Besitzer.luau, Main.server.luau) startet das Match nur mit Bots und setzt das Merkmal „Messen“ am Spieler.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Stats = game:GetService("Stats")
local ZK: any = require(game:GetService("ReplicatedStorage").Shared.ZmKarte)
local Leistung = require(script.Parent.Leistung)
local Effekte = require(script.Parent.Effekte)
local Werk: any = require(script.Parent.Werk)

local LT = {}
LT.SEK = 60 -- so lange wird gemessen
LT.VORLAUF = 8 -- so lange nach dem Start der Runde wird noch gebaut und geladen: zählt nicht
LT.VORLAUF_ZM = 32 -- Zombies: Die ersten 20 Sekunden kommt keiner (Wellen.VORSPRUNG), dann füllen sie erst die Räume
LT.KNALL = 3 -- alle so viele Sekunden eine Explosion, immer an derselben Stelle des Wegs
LT.PUNKTE = 240 -- Stützpunkte des Wegs
LT.laeuft = false
LT.fertig = nil :: (() -> ())? -- Rückruf: Tafel geschlossen

export type Werte = {
	bilder: number, mittel: number, schlecht: number, laengstes: number, ueber50: number, ueber100: number,
	speicher: number?, speicherVor: number?, ping: number?, aufrufe: number?, dreiecke: number?, grafik: number?, rechner: number?, teile: number?,
}

-- ---------- Rechnen ----------
-- Aus den Bilddauern (Sekunden): Durchschnitt, die schlechtesten 1 % (Durchschnitt der längsten Bilder), der längste Hänger
function LT.auswerten(dauern: { number }): Werte
	local n, summe = #dauern, 0
	local l = table.clone(dauern)
	table.sort(l, function(a: number, b: number): boolean return a > b end)
	local ueber50, ueber100 = 0, 0
	for _, d in l do
		summe += d
		if d > 0.05 then ueber50 += 1 end
		if d > 0.1 then ueber100 += 1 end
	end
	local k = math.max(1, math.floor(n / 100 + 0.5))
	local lang = 0
	for i = 1, math.min(k, n) do lang += l[i] end
	return {
		bilder = n, mittel = if summe > 0 then n / summe else 0, schlecht = if lang > 0 then math.min(k, n) / lang else 0,
		laengstes = (l[1] or 0) * 1000, ueber50 = ueber50, ueber100 = ueber100,
	}
end

-- Der Weg: einmal außen herum, dann als Acht durch die Mitte. Über Hindernisse steigt die Kamera hinweg (die Oberkante der festen Körper, geglättet)
function LT.weg(k: Instance, feld: { number }): { Vector3 }
	local breit, tief = feld[1] * 0.39, feld[2] * 0.39 -- (die Mitte jeder Karte liegt im Ursprung)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { k }
	local fuehler = { Vector3.zero, Vector3.new(1.5, 0, 0), Vector3.new(-1.5, 0, 0), Vector3.new(0, 0, 1.5), Vector3.new(0, 0, -1.5) }
	local n = LT.PUNKTE
	local flach: { Vector3 }, hoch: { number } = {}, {}
	for i = 1, n do
		local t = (i - 1) / (n - 1)
		local x, z
		if t < 0.5 then
			local w = t * 2 * math.pi * 2
			x, z = math.cos(w) * breit, math.sin(w) * tief
		else
			local w = (t - 0.5) * 2 * math.pi * 2
			x, z = math.cos(w) * breit, math.sin(w * 2) * tief * 0.62
		end
		local p = Vector3.new(x, 0, z)
		flach[i] = p
		local oben = 0
		for _, f in fuehler do
			local r = workspace:Raycast(p + f + Vector3.new(0, 120, 0), Vector3.new(0, -130, 0), params)
			if r then oben = math.max(oben, r.Position.Y) end
		end
		hoch[i] = math.clamp(oben + 4, 6.5, 100)
	end
	local weg: { Vector3 } = {}
	local spitze: { number } = {}
	for i = 1, n do
		local m = 0
		for j = math.max(1, i - 4), math.min(n, i + 4) do m = math.max(m, hoch[j]) end
		spitze[i] = m
	end
	for i = 1, n do
		local s, z = 0, 0
		for j = math.max(1, i - 4), math.min(n, i + 4) do
			s += spitze[j]
			z += 1
		end
		weg[i] = flach[i] + Vector3.new(0, s / z, 0)
	end
	return weg
end
-- Die Zombie-Karte hat Decken: Dort geht es in Augenhöhe von Raum zu Raum (immer zum nächsten, den die Fahrt noch nicht hatte). Durch Wände dazwischen
-- schwebt die Kamera hindurch – so sieht sie jeden Raum von innen, wie ein Spieler.
function LT.raumweg(): { Vector3 }
	local offen: { Vector3 } = {}
	for _, r: any in ZK.RAEUME do table.insert(offen, Vector3.new((r.x0 + r.x1) / 2, r.y + 6, (r.z0 + r.z1) / 2)) end
	table.sort(offen, function(a: Vector3, b: Vector3): boolean
		if a.Y ~= b.Y then return a.Y < b.Y end
		if a.X ~= b.X then return a.X < b.X end
		return a.Z < b.Z
	end)
	local weg = { table.remove(offen, 1) :: Vector3 }
	while #offen > 0 do
		local da, best, nr = weg[#weg], math.huge, 1
		for i, p in offen do
			local weit = ((p - da) * Vector3.new(1, 4, 1)).Magnitude -- erst ein Stockwerk fertig
			if weit < best then best, nr = weit, i end
		end
		table.insert(weg, table.remove(offen, nr) :: Vector3)
	end
	return weg
end
-- Ort auf dem Weg zum Anteil a (0 bis 1), weich zwischen den Stützpunkten
function LT.ort(weg: { Vector3 }, a: number): Vector3
	local f = math.clamp(a, 0, 1) * (#weg - 1) + 1
	local i = math.min(math.floor(f), #weg - 1)
	local t = f - i
	return weg[i]:Lerp(weg[i + 1], t)
end

-- ---------- Was Roblox über das Gerät hergibt ----------
local function wert(f: () -> any): number?
	local ok, w = pcall(f)
	return if ok and type(w) == "number" and w == w and w > 0 then w else nil
end
function LT.geraet(): string
	local art = "PC"
	local ok, fern = pcall(function() return GuiService:IsTenFootInterface() end)
	local cam = workspace.CurrentCamera
	local g = if cam then cam.ViewportSize else Vector2.new(0, 0)
	if ok and fern then
		art = "Konsole oder Fernseher"
	elseif UIS.TouchEnabled and not UIS.MouseEnabled then
		art = if math.min(g.X, g.Y) >= 600 then "Tablet" else "Handy"
	end
	return string.format("%s, Bildschirm %d × %d", art, g.X, g.Y)
end
function LT.roblox(): string? -- die eigene Grafik-Einstellung von Roblox (Esc-Menü)
	local ok, q = pcall(function() return (UserSettings() :: any):GetService("UserGameSettings").SavedQualityLevel end)
	if not ok or q == nil then return nil end
	local z = string.match(tostring(q), "QualityLevel(%d+)")
	return if z then "Roblox-Grafik " .. z .. " von 10" else "Roblox-Grafik automatisch"
end

-- ---------- Lauf ----------
type Lauf = {
	karte: string, weg: { Vector3 }, t: number, vor: number, dauern: { number }, knall: number, probe: number,
	summen: { [string]: { s: number, n: number } }, speicherVor: number?, stufen: { [string]: boolean },
}
local lauf: Lauf? = nil
local tafel: ScreenGui? = nil
local geschlossen = false -- Tafel zu, der Server weiß es noch nicht: keine zweite Fahrt anfangen

local function proben(l: Lauf)
	local st: any = Stats
	local function dazu(name: string, w: number?)
		if not w then return end
		local e = l.summen[name] or { s = 0, n = 0 }
		e.s += w
		e.n += 1
		l.summen[name] = e
	end
	dazu("aufrufe", wert(function() return st.SceneDrawcallCount end))
	dazu("dreiecke", wert(function() return st.SceneTriangleCount end))
	dazu("grafik", wert(function() return st.RenderGPUFrameTime end))
	dazu("rechner", wert(function() return st.RenderCPUFrameTime end))
	dazu("teile", wert(function() return st.PrimitivesCount end))
	dazu("ping", wert(function() return Players.LocalPlayer:GetNetworkPing() end))
	l.stufen[Leistung.name()] = true
end
local function speicher(): number? return wert(function() return Stats:GetTotalMemoryUsageMb() end) end

local function zahl(n: number): string -- 12345 → 12.345
	local s = tostring(math.floor(n + 0.5))
	local aus = s
	while true do
		local neu, k = string.gsub(aus, "^(%d+)(%d%d%d)", "%1.%2")
		aus = neu
		if k == 0 then return aus end
	end
end
local function komma(n: number): string return (string.gsub(string.format("%.1f", n), "%.", ",")) end

function LT.zeilen(karte: string, w: Werte, stufen: { string }): { { string } }
	local z: { { string } } = {
		{ "Gerät", LT.geraet() },
		{ "Karte", karte },
		{ "Grafik-Stufe", table.concat(stufen, ", dann ") },
	}
	local r = LT.roblox()
	if r then table.insert(z, { "Roblox-Menü", r }) end
	table.insert(z, { "Bilder je Sekunde im Schnitt", komma(w.mittel) })
	table.insert(z, { "… in den schlechtesten 1 %", komma(w.schlecht) })
	table.insert(z, { "Längster Hänger", zahl(w.laengstes) .. " Millisekunden" })
	table.insert(z, { "Hänger über 50 / über 100 ms", w.ueber50 .. " / " .. w.ueber100 })
	if w.speicher then table.insert(z, { "Speicher", zahl(w.speicher) .. " MB" .. (if w.speicherVor then " (am Anfang " .. zahl(w.speicherVor) .. ")" else "") }) end
	if w.ping then table.insert(z, { "Ping", zahl(w.ping * 1000) .. " Millisekunden" }) end
	if w.aufrufe then table.insert(z, { "Zeichenaufrufe je Bild", zahl(w.aufrufe) }) end
	if w.dreiecke then table.insert(z, { "Dreiecke je Bild", zahl(w.dreiecke) }) end
	if w.rechner then table.insert(z, { "Zeichnen: Prozessor", komma(w.rechner * 1000) .. " Millisekunden je Bild" }) end
	if w.grafik then table.insert(z, { "Zeichnen: Grafikkarte", komma(w.grafik * 1000) .. " Millisekunden je Bild" }) end
	return z
end

local function tafelZu()
	if tafel then tafel:Destroy() end
	tafel = nil
	geschlossen = true
	if LT.fertig and Players.LocalPlayer:GetAttribute("Messen") ~= nil then LT.fertig() end -- (ist das Match schon zu Ende, hat der Server selbst aufgeräumt)
end
local function tafelBauen(karte: string, w: Werte, stufen: { string })
	local neu = Werk.neu
	local g: ScreenGui = neu("ScreenGui", { AutoLocalize = false, Name = "LeistungsTafel", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 90 })
	local grund = neu("TextButton", { Name = "Grund", Text = "", AutoButtonColor = false, Modal = true, BackgroundColor3 = Color3.fromRGB(10, 13, 21), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Selectable = false }, g)
	local zeilen = LT.zeilen(karte, w, stufen)
	local function schrift(t: string, x: number, y: number, b: number, h: number, farbe: Color3, font: Enum.Font, rechts: boolean?)
		local l = neu("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(b, h), Text = "", TextScaled = true, Font = font, TextColor3 = farbe,
			TextXAlignment = if rechts then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left })
		l:SetAttribute("Fest", true)
		l.Text = t
		neu("UITextSizeConstraint", { MaxTextSize = 34, MinTextSize = 8 }, l)
		l.Parent = grund
	end
	schrift("Leistungstest – bitte abfotografieren", 0.06, 0.03, 0.7, 0.08, Werk.AKZENT, Werk.FETT)
	local h = 0.84 / #zeilen
	for i, z in zeilen do
		local y = 0.13 + (i - 1) * h
		if i % 2 == 1 then neu("Frame", { BackgroundColor3 = Color3.fromRGB(26, 33, 50), BorderSizePixel = 0, Position = UDim2.fromScale(0.05, y), Size = UDim2.fromScale(0.9, h) }, grund) end
		schrift(z[1], 0.06, y + h * 0.14, 0.38, h * 0.72, Color3.fromRGB(190, 202, 224), Werk.NORMAL)
		schrift(z[2], 0.45, y + h * 0.14, 0.49, h * 0.72, Color3.fromRGB(246, 249, 255), Werk.FETT)
	end
	local zu: TextButton = neu("TextButton", { Name = "Schliessen", BackgroundColor3 = Werk.AKZENT, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(0.95, 0.03),
		Size = UDim2.fromScale(0.17, 0.08), Text = "", TextScaled = true, Font = Werk.FETT, TextColor3 = Color3.new(1, 1, 1) })
	zu:SetAttribute("Fest", true)
	zu.Text = "Schließen"
	neu("UITextSizeConstraint", { MaxTextSize = 26, MinTextSize = 8 }, zu)
	neu("UIPadding", { PaddingTop = UDim.new(0.12, 0), PaddingBottom = UDim.new(0.12, 0) }, zu)
	Werk.rund(zu, 10)
	zu.Activated:Connect(tafelZu)
	zu.Parent = grund
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	tafel = g
	if UIS.GamepadEnabled then GuiService.SelectedObject = zu end
end

function LT.start(fertig: () -> ())
	LT.fertig, geschlossen = fertig, false
end
function LT.abbrechen()
	lauf = nil
	LT.laeuft = false
end
-- Jedes Bild, solange das Merkmal „Messen“ am Spieler steht (Main.client.luau). Gibt true zurück, wenn die Kamera dem Test gehört.
function LT.bild(cam: Camera, dt: number, stand: any): boolean
	if tafel or geschlossen then return true end
	local k = workspace:FindFirstChild("Karte")
	if not stand or stand.phase ~= "spiel" or not k then
		if lauf then LT.abbrechen() end
		return false
	end
	local l = lauf
	if not l then
		l = {
			karte = tostring(Players.LocalPlayer:GetAttribute("Messen") or ""), weg = if stand.modus == "zm" then LT.raumweg() else LT.weg(k, stand.mitte), t = 0, vor = 0, dauern = {}, knall = 1, probe = 0, summen = {}, speicherVor = nil, stufen = {},
		} :: Lauf
		lauf = l
		LT.laeuft = true
	end
	local L: Lauf = l :: Lauf
	if L.vor < (if stand.modus == "zm" then LT.VORLAUF_ZM else LT.VORLAUF) then
		L.vor += dt
		L.speicherVor = speicher()
	else
		L.t += dt
		table.insert(L.dauern, dt)
		L.probe -= dt
		if L.probe <= 0 then
			L.probe = 0.5
			proben(L)
		end
	end
	-- immer dieselbe Fahrt: Ort und Blick hängen nur von der Zeit ab, nicht von der Zahl der Bilder
	local a = L.t / LT.SEK
	local ort, vorn = LT.ort(L.weg, a), LT.ort(L.weg, a + 0.05)
	local ziel = Vector3.new(vorn.X, math.max(2, vorn.Y - 4), vorn.Z)
	if (ziel - ort).Magnitude < 1 then ziel = ort + (ort - LT.ort(L.weg, a - 0.05)) end
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt(ort, ziel)
	if L.t >= L.knall * LT.KNALL then
		L.knall += 1
		local p = LT.ort(L.weg, a + 0.07)
		Effekte.explosion(Vector3.new(p.X, 1, p.Z), 9.4)
	end
	if L.t < LT.SEK then return true end
	local w = LT.auswerten(L.dauern)
	local function schnitt(name: string): number?
		local e = L.summen[name]
		return if e then e.s / e.n else nil
	end
	w.aufrufe, w.dreiecke, w.grafik, w.rechner, w.teile, w.ping = schnitt("aufrufe"), schnitt("dreiecke"), schnitt("grafik"), schnitt("rechner"), schnitt("teile"), schnitt("ping")
	w.speicher, w.speicherVor = speicher(), L.speicherVor
	local stufen: { string } = {}
	for s in L.stufen do table.insert(stufen, s) end
	LT.letzte = w
	LT.abbrechen()
	tafelBauen(L.karte, w, stufen)
	return true
end
LT.letzte = nil :: Werte?

return LT
