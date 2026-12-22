--!strict
-- Inszenierung des Ablaufs: Countdown und Startkarte, Ansagen im Match, Siegerehrung (Sieger.luau) und Rangliste mit Podest am Ende, Blende zwischen Lobby und Match.
-- Rein für das Auge: Alles wird aus dem Stand abgelesen, den der Server ohnehin schickt – nichts hier verzögert oder entscheidet etwas.
-- Der Countdown 3-2-1 zählt die letzten Sekunden der Lobby-Pause; mit dem Matchstart kommt „LOS!“.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Text = require(script.Parent.Text)
local Hud = require(script.Parent.Hud)

local A = {}
local neu, rund = Hud.neu, Hud.rund
local BG, BG2, GELB, WEISS, GRAU, ROT, GRUEN = Hud.BG, Hud.BG2, Hud.GELB, Hud.WEISS, Hud.GRAU, Hud.ROT, Hud.GRUEN
local TITEL, FETT = Enum.Font.FredokaOne, Enum.Font.GothamBold
local GOLD, SILBER, BRONZE = Color3.fromRGB(255, 205, 70), Color3.fromRGB(205, 216, 232), Color3.fromRGB(214, 140, 84)

A.ton = nil :: ((string, number?, number?) -> any)? -- Main.client hängt hier die Töne ein
A.leise = nil :: (() -> boolean)? -- true = gerade keine Ansagen (Menü offen)
A.RANG_SEK = 5.5 -- so lange steht die Rangliste (das Match-Ende dauert 12 s: danach bleibt Zeit für die Belohnung)
-- Siegerehrung vor der Rangliste (Sieger.luau, hängt Main.client.luau ein). Sie nimmt sich ihre Zeit aus denselben 12 s: Nach einer ganzen Ehrung steht
-- die Rangliste nur bis RANG_BIS (Sekunden ab Matchende; auf sie wartet Lohn.luau höchstens 9 s). Wer die Ehrung überspringt, behält die vollen 5,5 s.
A.RANG_BIS = 8.6
A.ehrung = nil :: ((any) -> boolean)? -- startet die Ehrung; false = es gibt keine
A.ehrungZu = nil :: (() -> ())? -- räumt sie sofort ab
A.verdeckt = nil :: (() -> boolean)? -- true = die Belohnung füllt den Bildschirm: dann braucht der Wechsel in die Lobby keine Blende
local function ton(name: string, tempo: number?, laut: number?)
	if A.ton then A.ton(name, tempo, laut) end
end
local function tween(o: Instance, sek: number, ziel: { [string]: any }, stil: Enum.EasingStyle?, warte: number?)
	TweenService:Create(o, TweenInfo.new(sek, stil or Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, warte or 0), ziel):Play()
end
local function schrift(eltern: Instance, name: string, groesse: number, farbe: Color3, mehr: { [string]: any }): TextLabel
	local l: any = neu("TextLabel", { Name = name, BackgroundTransparency = 1, Text = "", TextSize = groesse, Font = FETT, TextColor3 = farbe, TextStrokeTransparency = 0.5 })
	for k, v in mehr do l[k] = v end
	l.Parent = eltern
	return l
end
local function passend(l: TextLabel, gross: number)
	l.TextScaled = true
	neu("UITextSizeConstraint", { MaxTextSize = gross, MinTextSize = 9 }, l)
end

-- ---------- Aufbau ----------
local gui: ScreenGui = neu("ScreenGui", { Name = "BlechduellAnsage", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 8 })
local blendeGui: ScreenGui = neu("ScreenGui", { Name = "BlechduellBlende", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 7 })
local blende: Frame = neu("Frame", { Name = "Blende", BackgroundColor3 = Color3.fromRGB(9, 12, 20), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Active = false }, blendeGui)
A.blende = blende

-- Große Zahl (3, 2, 1, LOS!) und kleine Ansage unter dem Punkteband
local gross: TextLabel = schrift(gui, "Countdown", 100, GELB, { Font = TITEL, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(500, 130), TextTransparency = 1, TextStrokeTransparency = 1 })
local grossMass: UIScale = neu("UIScale", { Scale = 1 }, gross)
A.countdownText = gross

local slot: Frame = neu("Frame", { Name = "Ansage", BackgroundColor3 = BG, BackgroundTransparency = 0.15, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Visible = false }, gui)
-- der dunkle Streifen läuft zu beiden Seiten weich aus
neu("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.1), NumberSequenceKeypoint.new(0.75, 0.1), NumberSequenceKeypoint.new(1, 1) }) }, slot)
local slotMass: UIScale = neu("UIScale", { Scale = 1 }, slot)
local slotTitel: TextLabel = schrift(slot, "Titel", 30, GELB, { Font = TITEL, Size = UDim2.new(1, 0, 0.62, 0) })
local slotUnter: TextLabel = schrift(slot, "Unter", 14, WEISS, { Position = UDim2.fromScale(0, 0.62), Size = UDim2.new(1, 0, 0.32, 0) })
passend(slotTitel, 30)
passend(slotUnter, 14)
A.slot, A.slotTitel, A.slotUnter = slot, slotTitel, slotUnter

-- Startkarte: Spielart, Karte, Team, Ziel
local karte: Frame = neu("Frame", { Name = "Startkarte", BackgroundColor3 = BG, BackgroundTransparency = 0.12, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Visible = false }, gui)
rund(karte, 12)
local karteRand: UIStroke = neu("UIStroke", { Color = GELB, Thickness = 2, Transparency = 0.25, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, karte)
local karteMass: UIScale = neu("UIScale", { Scale = 1 }, karte)
local karteModus: TextLabel = schrift(karte, "Modus", 34, GELB, { Font = TITEL, Position = UDim2.new(0, 12, 0.04, 0), Size = UDim2.new(1, -24, 0.38, 0) })
local karteOrt: TextLabel = schrift(karte, "Karte", 15, GRAU, { Position = UDim2.new(0, 12, 0.41, 0), Size = UDim2.new(1, -24, 0.16, 0) })
local karteTeam: TextLabel = schrift(karte, "Team", 18, WEISS, { Position = UDim2.new(0, 12, 0.57, 0), Size = UDim2.new(1, -24, 0.19, 0) })
local karteZiel: TextLabel = schrift(karte, "Ziel", 15, WEISS, { Position = UDim2.new(0, 12, 0.77, 0), Size = UDim2.new(1, -24, 0.18, 0) })
passend(karteModus, 34)
passend(karteOrt, 15)
passend(karteTeam, 19)
passend(karteZiel, 16)
A.karte = karte
A.karteTexte = { modus = karteModus, ort = karteOrt, team = karteTeam, ziel = karteZiel }

local function bild(): (number, number)
	local c = workspace.CurrentCamera
	local v = c and c.ViewportSize
	if v and v.X > 1 then return v.X, v.Y end
	return 1280, 720
end
function A.anordnen()
	local b = bild()
	local klein = Hud.klein
	slot.Position = UDim2.new(0.5, 0, 0, (if klein then 58 else 84) + (if Hud.bossDa then 44 else 0))
	slot.Size = UDim2.fromOffset(math.min(if klein then 420 else 620, b - 40), if klein then 48 else 66)
	karte.Position = UDim2.new(0.5, 0, 0, if klein then 58 else 84)
	karte.Size = UDim2.fromOffset(math.min(if klein then 400 else 520, b - 40), if klein then 104 else 150)
end

-- ---------- Blende ----------
local blendeNr = 0
A.zuBis = 0 -- so lange ist die Blende höchstens zu (Sicherung: nie im Schwarzen hängen bleiben)
function A.auf(sek: number, warte: number?)
	blendeNr += 1
	A.zuBis = 0
	tween(blende, sek, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, warte)
end
function A.zu(sek: number)
	blendeNr += 1
	local nr = blendeNr
	A.zuBis = os.clock() + 2.5
	if sek <= 0 then blende.BackgroundTransparency = 0 else tween(blende, sek, { BackgroundTransparency = 0 }) end
	task.delay(2.5, function()
		if nr == blendeNr then A.auf(0.4) end
	end)
end

-- ---------- Große Zahl ----------
local grossNr = 0
function A.zahl(t: string, farbe: Color3, leicht: boolean?)
	grossNr += 1
	local nr = grossNr
	gross.Text = t
	gross.TextColor3 = farbe
	gross.TextTransparency = if leicht then 0.35 else 0
	gross.TextStrokeTransparency = if leicht then 0.75 else 0.35
	grossMass.Scale = if leicht then 0.75 else 1.9
	tween(grossMass, 0.28, { Scale = if leicht then 0.55 else 1 }, Enum.EasingStyle.Back)
	task.delay(0.6, function()
		if nr == grossNr then tween(gross, 0.25, { TextTransparency = 1, TextStrokeTransparency = 1 }) end
	end)
end

-- ---------- Ansagen ----------
type Meldung = { t: string, u: string?, farbe: Color3, ton: string?, tempo: number?, ab: number }
local schlange: { Meldung } = {}
local laeuft = false
local frei = 0 -- ab dann ist der Platz unter dem Band wieder frei (vorher steht dort die Startkarte)
local function abspielen()
	if laeuft then return end
	laeuft = true
	task.spawn(function()
		while #schlange > 0 do
			if os.clock() < frei then
				task.wait(frei - os.clock())
			else
				local m = table.remove(schlange, 1) :: Meldung
				local leise = A.leise
				if os.clock() - m.ab < 6 and not (leise and leise()) then -- Altes nicht nachreichen
					slotTitel.Text, slotUnter.Text = m.t, m.u or ""
					slotTitel.TextColor3 = m.farbe
					slot.Visible = true
					slotMass.Scale = 1.35
					tween(slotMass, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
					if m.ton then ton(m.ton, m.tempo, 0.45) end
					task.wait(if #schlange > 0 then 1.1 else 1.9)
					slot.Visible = false
				end
			end
		end
		laeuft = false
	end)
end
-- Eine Ansage unter dem Punkteband; höchstens drei warten, die älteste fällt weg
function A.sagen(t: string, unter: string?, farbe: Color3?, tonName: string?, tempo: number?)
	table.insert(schlange, { t = t, u = unter, farbe = farbe or GELB, ton = tonName, tempo = tempo, ab = os.clock() })
	while #schlange > 3 do table.remove(schlange, 1) end
	abspielen()
end
function A.boss(name: string?)
	A.sagen("BOSS KOMMT!", name, Color3.fromRGB(255, 110, 80), "rk_alarm", 0.8)
end

-- Mehrere Abschüsse kurz hintereinander (je höchstens 4,5 s Abstand)
local folge, folgeZeit = 0, -99
A.FOLGE = { [2] = "DOPPELSCHLAG", [3] = "DREIFACHSCHLAG", [4] = "VIERFACHSCHLAG", [5] = "BLECHGEWITTER" }
function A.abschuss()
	local jetzt = os.clock()
	folge = if jetzt - folgeZeit <= 4.5 then folge + 1 else 1
	folgeZeit = jetzt
	if folge >= 2 then A.sagen(A.FOLGE[math.min(folge, 5)], folge .. " Abschüsse kurz hintereinander", if folge >= 4 then ROT elseif folge == 3 then Color3.fromRGB(255, 150, 60) else GELB, "level", 1 + folge * 0.06) end
end
function A.gestorben() folge = 0 end

-- Kurzer Satz je Spielart
function A.ziel(s: any, team: number?): string
	local m = s.modus
	if m == "dm" then return "Dein Ziel: Als Erster " .. s.ziel .. " Abschüsse schaffen" end
	if m == "tdm" then return "Dein Ziel: Mit deinem Team " .. s.ziel .. " Abschüsse schaffen" end
	if m == "gg" then return "Dein Ziel: Mit jedem Abschuss eine Stufe höher – bis Stufe " .. s.stufen end
	if m == "bz" then return "Dein Ziel: Als Erster " .. s.ziel .. " Punkte – ein Treffer reicht" end
	if m == "kl" then return "Dein Ziel: Als Letzter stehen – " .. s.ziel .. " Rundensiege gewinnen" end
	if m == "rk" then return if team == 1 then "Dein Ziel: Den Kern von Team Rot zerstören" elseif team == 0 then "Dein Ziel: Den Kern von Team Blau zerstören" else "Dein Ziel: Den Kern des Gegners zerstören" end
	if m == "zm" then return "Dein Ziel: Gemeinsam möglichst viele Wellen überstehen" end
	return tostring(s.modusText or "")
end

local karteNr = 0
function A.start(s: any, uid: number, los: boolean)
	local _, ich = Hud.platz(s, uid)
	local team: number? = if ich and (s.modus == "tdm" or s.modus == "rk") then ich.team else nil
	karteModus.Text = tostring(s.modusName)
	karteOrt.Text = "Karte: " .. tostring(s.karte)
	karteTeam.Text = if team == 0 then "Dein Team: Rot" elseif team == 1 then "Dein Team: Blau" elseif s.modus == "zm" then "Alle gemeinsam" else "Jeder gegen jeden"
	local farbe = if team then Hud.TEAM[team + 1] else GELB
	karteTeam.TextColor3 = if team then farbe else WEISS
	karteRand.Color = farbe
	karteZiel.Text = A.ziel(s, team)
	A.anordnen()
	karteNr += 1
	local nr = karteNr
	karte.Visible = true
	karteMass.Scale = 0.6
	tween(karteMass, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	frei = os.clock() + 4
	Hud.toasts(true)
	if los then A.zahl("LOS!", GRUEN) end
	task.delay(3.7, function()
		if nr ~= karteNr then return end
		tween(karteMass, 0.2, { Scale = 0.01 })
		task.wait(0.2)
		if nr ~= karteNr then return end
		karte.Visible = false
		Hud.toasts(false)
	end)
end
local function karteWeg()
	karteNr += 1
	karte.Visible = false
	Hud.toasts(false)
end

-- Führung: 1 = man führt allein (oder das eigene Team), 0 = Gleichstand an der Spitze, -1 = jemand ist weiter
function A.fuehrung(s: any, uid: number): number?
	local _, ich = Hud.platz(s, uid)
	if not ich or s.modus == "zm" or s.modus == "rk" then return nil end
	local mein, best = 0, 0
	if s.modus == "tdm" then
		if ich.team == nil then return nil end
		mein, best = s.teams[ich.team + 1], s.teams[2 - ich.team]
	else
		local function wert(e: any): number
			return if s.modus == "gg" then e.stufe elseif s.modus == "dm" then e.k else e.punkte
		end
		mein, best = wert(ich), -1
		for _, e in s.tafel do
			if e ~= ich then best = math.max(best, wert(e)) end
		end
	end
	return if mein > best then 1 elseif mein == best then 0 else -1
end

local fuehrt, letzteStufe = false, false
local fuehrungZeit = -99
local function vergleichen(vor: any, s: any, uid: number)
	local jetzt = os.clock()
	local f = A.fuehrung(s, uid)
	if f == 1 and not fuehrt then
		fuehrt = true
		if jetzt - fuehrungZeit > 5 then
			fuehrungZeit = jetzt
			A.sagen(if s.modus == "tdm" then "DEIN TEAM FÜHRT" else "DU FÜHRST", nil, GRUEN, "level", 1.2)
		end
	elseif f == -1 and fuehrt then
		fuehrt = false
		if jetzt - fuehrungZeit > 5 then
			fuehrungZeit = jetzt
			A.sagen("FÜHRUNG VERLOREN", nil, ROT, "leer", 0.8)
		end
	end
	-- die letzten Sekunden (nicht bei Zombies und nicht in Klassik: dort läuft keine Match-Uhr); „NOCH 1 MINUTE“ meldet Gui.schluss
	local a, b = tonumber(vor.rest), tonumber(s.rest)
	if a and b and b < a and not s.ohneUhr and s.modus ~= "kl" then
		if a > 10 and b <= 10 and b > 5 then A.sagen("LETZTE 10 SEKUNDEN", nil, ROT) end
		if b <= 5 and b >= 1 then A.zahl(tostring(b), ROT, true) end
	end
	if s.modus == "zm" and (s.runde or 0) > (vor.runde or 0) then
		A.sagen("WELLE " .. s.runde, if (s.zombies or 0) > 0 then s.zombies .. " Zombies kommen" else nil, Color3.fromRGB(170, 230, 90), "rk_alarm", 1.1)
	end
	if s.modus == "kl" and s.klPhase == "kampf" and vor.klPhase ~= "kampf" then
		local e = s.tafel[1]
		if e and e.punkte >= (tonumber(s.ziel) or 5) - 1 then
			A.sagen("ENTSCHEIDENDE RUNDE", if e.uid == uid then "Dir fehlt nur noch ein Sieg" else e.name .. " fehlt nur noch ein Sieg", ROT, "los")
		else
			A.sagen("RUNDE " .. s.runde, "Wer als Letzter steht, gewinnt", GELB, "los")
		end
	end
	if s.modus == "gg" and not letzteStufe and s.tafel[1] and s.tafel[1].stufe >= s.stufen then
		letzteStufe = true
		A.sagen("LETZTE STUFE", if s.tafel[1].uid == uid then "Dir fehlt nur noch ein Abschuss" else s.tafel[1].name .. " fehlt nur noch ein Abschuss", ROT, "los")
	end
	-- Boss: der Server meldet ihn im Stand (s.boss = { name, leben, max }), solange er da ist
	if s.boss and not vor.boss then A.boss(if type(s.boss) == "table" and type(s.boss.name) == "string" then s.boss.name else nil) end
end

-- ---------- Rangliste am Matchende ----------
export type Ende = { titel: string, unter: string, farbe: Color3, platz: number?, sieg: boolean? }
function A.endeBild(s: any, uid: number): Ende
	local platz, ich = Hud.platz(s, uid)
	local platzText = if platz then "Platz " .. platz .. " von " .. #s.tafel else ""
	if s.modus == "zm" then return { titel = "WELLE " .. s.runde .. " ERREICHT", unter = "Gemeinsam gekämpft", farbe = GELB, platz = platz } end
	if s.sieger == "Unentschieden" then return { titel = "UNENTSCHIEDEN", unter = platzText, farbe = SILBER, platz = platz } end
	local sieg: boolean? = nil
	if s.ergebnis and s.ergebnis.sieg ~= nil then
		sieg = s.ergebnis.sieg == true
	elseif ich and (s.modus == "tdm" or s.modus == "rk") then
		sieg = s.siegerTeam ~= nil and ich.team == s.siegerTeam
	elseif ich then
		sieg = platz == 1
	end
	local wer = tostring(s.sieger or "") .. " gewinnt"
	return { titel = if sieg == nil then "MATCH VORBEI" elseif sieg then "SIEG!" else "NIEDERLAGE", unter = if sieg and s.siegerTeam == nil then platzText elseif platzText == "" then wer else wer .. "  ·  " .. platzText,
		farbe = if sieg == nil then GELB elseif sieg then GOLD else Color3.fromRGB(255, 120, 105), platz = platz, sieg = sieg }
end
local function leistung(s: any, e: any): string
	local k = e.k .. (if e.k == 1 then " Abschuss" else " Abschüsse")
	if s.modus == "gg" then return "Stufe " .. math.min(e.stufe, s.stufen) .. "  ·  " .. k end
	if s.modus == "kl" then return e.punkte .. (if e.punkte == 1 then " Runde  ·  " else " Runden  ·  ") .. k end
	if s.modus == "zm" or s.modus == "bz" or s.modus == "rk" then return Hud.zahl(e.punkte) .. " Punkte  ·  " .. k end
	return k
end

local danach: { (any) -> () } = {}
-- Einhängepunkt für die Belohnung (XP-Balken, Münzen …): fn(stand) läuft genau einmal je Match, sobald die Rangliste ausgeblendet wird.
-- Dann liegt das Ergebnis-Menü frei. stand.ergebnis enthält die Abrechnung des Servers (nil, wenn man nicht mitgespielt hat).
function A.nachRangliste(fn: (any) -> ())
	table.insert(danach, fn)
end

A.rang = nil :: Frame? -- die gerade sichtbare Rangliste
local rangStand: any = nil
local rangEnde: number? = nil -- nach einer Siegerehrung: dann muss die Rangliste fertig sein
local function rangZu(sofort: boolean?)
	local r = A.rang
	if not r then return end
	A.rang = nil
	local s = rangStand
	rangStand = nil
	if sofort then
		r:Destroy()
	else
		-- weich wegblenden: das Bild rutscht nach oben, der dunkle Grund löst sich auf
		tween(r, 0.35, { BackgroundTransparency = 1 })
		local p = r:FindFirstChild("Blatt")
		if p then tween(p, 0.35, { Position = UDim2.new(0.5, 0, -0.6, 0) }, Enum.EasingStyle.Quint) end
		task.delay(0.36, function() r:Destroy() end)
	end
	Hud.chat("rangliste", false)
	for _, fn in danach do task.spawn(fn, s) end
end
A.rangZu = rangZu

function A.rangliste(s: any, uid: number)
	rangZu(true)
	local e = A.endeBild(s, uid)
	local b, h = bild()
	local r: Frame = neu("Frame", { Name = "Rangliste", BackgroundColor3 = Color3.fromRGB(9, 12, 20), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 20, Active = true })
	-- Gezeichnet auf ein Blatt von 640×375 (Handy quer) und als Ganzes auf den Bildschirm vergrößert
	local blatt: Frame = neu("Frame", { Name = "Blatt", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(640, 375), ZIndex = 21 }, r)
	neu("UIScale", { Name = "Mass", Scale = math.clamp(math.min(b / 660, h / 375), 0.5, 1.9) }, blatt)
	local titel = schrift(blatt, "Titel", 44, e.farbe, { Font = TITEL, Text = e.titel, Position = UDim2.fromOffset(20, 8), Size = UDim2.fromOffset(600, 46), ZIndex = 22 })
	passend(titel, 44)
	local tm: UIScale = neu("UIScale", { Scale = 2 }, titel)
	tween(tm, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
	passend(schrift(blatt, "Unter", 15, WEISS, { Text = e.unter, Position = UDim2.fromOffset(20, 54), Size = UDim2.fromOffset(600, 18), ZIndex = 22 }), 15)
	-- Podest: 2 – 1 – 3
	local GRUND = 238
	for i, x in { { mitte = 320, hoch = 92, farbe = GOLD }, { mitte = 160, hoch = 68, farbe = SILBER }, { mitte = 480, hoch = 52, farbe = BRONZE } } do
		local k = s.tafel[i]
		if k then
			local meins = k.uid == uid
			local warte = (3 - i) * 0.25 + 0.15
			local turm: Frame = neu("Frame", { Name = "Podest" .. i, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(x.mitte, GRUND + 40), Size = UDim2.fromOffset(152, x.hoch + 56), ZIndex = 22 }, blatt)
			local block: Frame = neu("Frame", { BackgroundColor3 = x.farbe:Lerp(BG2, 0.55), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, x.hoch), ZIndex = 22 }, turm)
			rund(block, 8)
			neu("UIGradient", { Color = ColorSequence.new(WEISS, Color3.fromRGB(140, 150, 175)), Rotation = 90 }, block)
			neu("UIStroke", { Color = if meins then GELB else x.farbe, Thickness = if meins then 3 else 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, block)
			local medaille: Frame = neu("Frame", { Name = "Medaille", BackgroundColor3 = x.farbe, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(32, 32), ZIndex = 24 }, turm)
			neu("UICorner", { CornerRadius = UDim.new(0.5, 0) }, medaille)
			neu("UIStroke", { Color = x.farbe:Lerp(Color3.new(0, 0, 0), 0.45), Thickness = 3 }, medaille)
			schrift(medaille, "Nr", 19, BG, { Text = tostring(i), Size = UDim2.fromScale(1, 1), TextStrokeTransparency = 1, ZIndex = 25 })
			local eigen: Color3 = k.farbe or WEISS
			local name = schrift(turm, "Name", 16, eigen:Lerp(WEISS, 0.3), { Text = tostring(k.name), Position = UDim2.fromOffset(2, 34), Size = UDim2.new(1, -4, 0, 20), ZIndex = 24 })
			passend(name, 16)
			passend(schrift(block, "Leistung", 14, WEISS, { Text = leistung(s, k), Position = UDim2.fromOffset(5, 8), Size = UDim2.new(1, -10, 0, 18), ZIndex = 23 }), 14)
			if meins then schrift(block, "Du", 15, GELB, { Text = "DU", Position = UDim2.fromOffset(5, 27), Size = UDim2.new(1, -10, 0, 18), ZIndex = 23 }) end
			tween(turm, 0.45, { Position = UDim2.fromOffset(x.mitte, GRUND) }, Enum.EasingStyle.Back, warte)
			local gm: UIScale = neu("UIScale", { Scale = 0.01 }, turm)
			tween(gm, 0.4, { Scale = 1 }, Enum.EasingStyle.Back, warte)
		end
	end
	-- Alle anderen in zwei Spalten; der eigene Platz ist immer dabei
	local rest: { number } = {}
	for i = 4, #s.tafel do table.insert(rest, i) end
	while #rest > 6 do
		local weg = #rest
		if rest[weg] == e.platz then weg -= 1 end
		table.remove(rest, weg)
	end
	for n, i in rest do
		local k = s.tafel[i]
		local meins = k.uid == uid
		local spalte, reihe = (n - 1) % 2, (n - 1) // 2
		local z: Frame = neu("Frame", { Name = "Rang" .. i, BackgroundColor3 = if meins then Color3.fromRGB(92, 72, 24) else BG2, BackgroundTransparency = if meins then 0.05 else 0.35, BorderSizePixel = 0, Position = UDim2.fromOffset(24 + spalte * 300, 248 + reihe * 25), Size = UDim2.fromOffset(292, 22), ZIndex = 22 }, blatt)
		rund(z, 5)
		if meins then neu("UIStroke", { Color = GELB, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, z) end
		local eigen: Color3 = k.farbe or WEISS
		schrift(z, "Name", 13, eigen:Lerp(WEISS, 0.3), { Text = i .. ".  " .. tostring(k.name) .. (if meins then "  (du)" else ""), Position = UDim2.fromOffset(8, 0), Size = UDim2.new(0.55, -8, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 23 })
		passend(schrift(z, "Leistung", 12, WEISS, { Text = leistung(s, k), Position = UDim2.new(0.55, 0, 0, 3), Size = UDim2.new(0.45, -8, 1, -6), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 23 }), 12)
	end
	local weiter: TextButton = neu("TextButton", { Name = "Weiter", Text = "Weiter zur Belohnung", TextSize = 15, Font = FETT, TextColor3 = BG, BackgroundColor3 = GELB, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(320, 371), Size = UDim2.fromOffset(230, 44), Modal = true, ZIndex = 24 }, blatt)
	rund(weiter, 8)
	local seit = os.clock()
	weiter.Activated:Connect(function()
		if A.rang == r and os.clock() - seit > 0.6 then rangZu() end -- nicht versehentlich wegtippen, wer gerade noch schießt
	end)
	r.Parent = gui
	A.rang, rangStand = r, s
	Hud.chat("rangliste", true)
	tween(r, 0.45, { BackgroundTransparency = 0.12 })
	if A.waehlen then A.waehlen(weiter) end
	task.delay(if rangEnde then math.clamp(rangEnde - seit, 2.3, A.RANG_SEK) else A.RANG_SEK, function()
		if A.rang == r then rangZu() end
	end)
end
A.waehlen = nil :: ((GuiObject) -> ())? -- Controller: diesen Knopf vorwählen

-- Match vorbei: erst die Siegerehrung, dann die Rangliste. Ohne Angaben vom Server (oder wenn etwas fehlt) kommt gleich die Rangliste.
local function vorbei(s: any, uid: number)
	local ab = os.clock()
	local ehrung = A.ehrung
	if ehrung and type(s.podest) == "table" then
		local laeuft = ehrung({
			podest = s.podest, tafel = s.tafel, uid = uid, modus = s.modus, ende = A.endeBild(s, uid), leistung = function(e: any): string return leistung(s, e) end,
			zu = A.zu, auf = A.auf, ton = A.ton,
			danach = function()
				rangEnde = ab + A.RANG_BIS
				A.rangliste(s, uid)
				rangEnde = nil
			end,
		})
		if laeuft then return end
	end
	A.rangliste(s, uid)
end

-- 3 – 2 – 1 läuft hier selbst weiter: Der Stand kommt nur etwa jede Sekunde, manchmal überspringt er eine Zahl.
-- „3“ heißt: noch 2 bis 3 Sekunden. Darum etwas schneller als im Sekundentakt, dann ist die 1 sicher vor dem Start zu sehen.
local zaehlNr, zaehlt = 0, false
local function herunterzaehlen(von: number)
	zaehlNr += 1
	local nr = zaehlNr
	task.spawn(function()
		for i = von, 1, -1 do
			A.zahl(tostring(i), GELB)
			ton("zaehler", 1, 0.5)
			task.wait(if i > 1 then 0.9 else 0.3)
			if nr ~= zaehlNr then return end
		end
		A.zu(0.5) -- dahinter wechselt der Server die Welt
	end)
end

-- ---------- Einhängepunkt: jeder neue Stand vom Server ----------
function A.stand(vor: any, s: any)
	if type(s) ~= "table" or type(s.tafel) ~= "table" then return end
	local uid = Players.LocalPlayer.UserId
	local phaseVor: string? = if vor then vor.phase else nil
	if (s.boss ~= nil) ~= Hud.bossDa then
		Hud.bossDa = s.boss ~= nil
		Hud.toasts()
		A.anordnen()
	end
	local neueSek = vor ~= nil and phaseVor == s.phase and vor.rest ~= s.rest
	if s.phase ~= phaseVor then
		zaehlNr += 1
		zaehlt = false
		if s.phase ~= "ende" and A.ehrungZu then A.ehrungZu() end
		if s.phase == "spiel" then
			fuehrt, letzteStufe, folge, fuehrungZeit = false, false, 0, -99
			table.clear(schlange)
			rangZu(true)
			if phaseVor then
				A.zu(0)
				A.auf(0.6, 0.3) -- die Karte und die eigene Figur brauchen einen Augenblick
			end
			A.start(s, uid, phaseVor ~= nil)
		elseif s.phase == "ende" then
			karteWeg()
			table.clear(schlange)
			slot.Visible = false
			if phaseVor == "spiel" then vorbei(s, uid) end
		elseif s.phase == "pause" and phaseVor then
			karteWeg()
			rangZu(true)
			if not (A.verdeckt and A.verdeckt()) then
				A.zu(0)
				A.auf(0.6, 0.3)
			end
		end
		return
	end
	if s.phase == "spiel" then
		vergleichen(vor, s, uid)
	elseif s.phase == "pause" then
		local r = tonumber(s.rest) or 99
		if s.wartet or r > 3 then
			zaehlNr += 1 -- doch noch Zeit: ein laufender Countdown endet
			zaehlt = false
		elseif not zaehlt and r >= 1 then
			zaehlt = true
			herunterzaehlen(r)
		end
	elseif neueSek and s.rest == 1 and not (A.verdeckt and A.verdeckt()) then
		A.zu(0.7) -- Matchende: in der letzten Sekunde zieht die Blende zu, dahinter wechselt der Server die Welt
	end
end

function A.los()
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	Text.beobachten(gui)
	blendeGui.Parent = pg
	gui.Parent = pg
	A.anordnen()
	local c = workspace.CurrentCamera
	if c then c:GetPropertyChangedSignal("ViewportSize"):Connect(function() A.anordnen() end) end
end

return A
