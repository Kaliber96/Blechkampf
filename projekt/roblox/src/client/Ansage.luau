--!strict
-- Inszenierung des Ablaufs: Countdown und Startkarte, Ansagen im Match, Siegerehrung (Sieger.luau) und Rangliste mit Podest am Ende, Blende zwischen Lobby und Match.
-- Rein für das Auge: Alles wird aus dem Stand abgelesen, den der Server ohnehin schickt – nichts hier verzögert oder entscheidet etwas.
-- Der Countdown 3-2-1 zählt die letzten Sekunden der Lobby-Pause; mit dem Matchstart kommt „LOS!“.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Text = require(script.Parent.Text)
local Hud = require(script.Parent.Hud)
local Glas = require(script.Parent.Glas)
local Werk = require(script.Parent.Werk)
local Buehne = require(script.Parent.Buehne)
local Vollbild = require(script.Parent.Vollbild)
local Sprache = require(game:GetService("ReplicatedStorage").Shared.Sprache)

local A = {}
local neu, rund = Hud.neu, Hud.rund
local BG, BG2, AKZENT, WEISS, GRAU, ROT, GRUEN = Hud.BG, Hud.BG2, Hud.AKZENT, Hud.WEISS, Hud.GRAU, Hud.ROT, Hud.GRUEN
local TITEL, FETT = Enum.Font.FredokaOne, Enum.Font.GothamBold
local GOLD, SILBER, BRONZE = Color3.fromRGB(255, 205, 70), Color3.fromRGB(205, 216, 232), Color3.fromRGB(214, 140, 84)

A.ton = nil :: ((string, number?, number?) -> any)? -- Main.client hängt hier die Töne ein
A.leise = nil :: (() -> boolean)? -- true = gerade keine Ansagen (Menü offen)
A.RANG_SEK = 5.5 -- so lange steht die Rangliste, wenn man die Ehrung überspringt
-- Siegerehrung vor der Rangliste (Sieger.luau, hängt Main.client.luau ein). Nach einer ganzen Ehrung (6,6 s) steht die Rangliste bis RANG_BIS (Sekunden ab
-- Matchende; auf sie wartet Lohn.luau höchstens 11,5 s). Die Belohnung läuft danach über den Wechsel in die Lobby (nach 12 s) hinweg.
A.RANG_BIS = 10.6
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
local function passend(l: TextLabel, gross: number, klein: number?)
	l.TextScaled = true
	neu("UITextSizeConstraint", { MaxTextSize = gross, MinTextSize = klein or 9 }, l)
end

-- ---------- Aufbau ----------
local gui: ScreenGui = neu("ScreenGui", { AutoLocalize = false, Name = "BlechduellAnsage", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 8 })
local blendeGui: ScreenGui = neu("ScreenGui", { AutoLocalize = false, Name = "BlechduellBlende", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 7 })
local blende: Frame = neu("Frame", { Name = "Blende", BackgroundColor3 = Color3.fromRGB(9, 12, 20), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Active = false }, blendeGui)
A.blende = blende
Vollbild.saum(blende)

-- Große Zahl (3, 2, 1, LOS!) und kleine Ansage unter dem Punkteband
local gross: TextLabel = schrift(gui, "Countdown", 100, AKZENT, { Font = TITEL, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(500, 130), TextTransparency = 1, TextStrokeTransparency = 1 })
local grossMass: UIScale = neu("UIScale", { Scale = 1 }, gross)
A.countdownText = gross

local slot: Frame = neu("Frame", { Name = "Ansage", BackgroundColor3 = WEISS, BackgroundTransparency = Glas.KLAR, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Visible = false }, gui)
-- der klare Streifen läuft zu beiden Seiten weich aus
neu("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.1), NumberSequenceKeypoint.new(0.75, 0.1), NumberSequenceKeypoint.new(1, 1) }) }, slot)
-- oben und unten eine Lichtkante in der Farbe der Meldung
local kanten: { Frame } = {}
for i = 0, 1 do
	kanten[i + 1] = neu("Frame", { Name = "Kante", BackgroundColor3 = AKZENT, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, i), Position = UDim2.fromScale(0.5, i), Size = UDim2.new(0.8, 0, 0, 2) }, slot)
	neu("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }, kanten[i + 1])
end
local slotMass: UIScale = neu("UIScale", { Scale = 1 }, slot)
local slotTitel: TextLabel = schrift(slot, "Titel", 30, AKZENT, { Font = TITEL, Size = UDim2.new(1, 0, 0.62, 0) })
local slotUnter: TextLabel = schrift(slot, "Unter", 14, WEISS, { Position = UDim2.fromScale(0, 0.62), Size = UDim2.new(1, 0, 0.32, 0) })
passend(slotTitel, 30)
passend(slotUnter, 14)
Glas.umrisse(slot)
A.slot, A.slotTitel, A.slotUnter = slot, slotTitel, slotUnter

-- Startkarte: Spielart, Karte, Team, Ziel
local karte: Frame = neu("Frame", { Name = "Startkarte", BackgroundColor3 = BG, BackgroundTransparency = 0.12, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Visible = false }, gui)
local karteRand: UIStroke = Glas.tafel(karte, 20, AKZENT, 0.2)
karteRand.Thickness = 2
local karteMass: UIScale = neu("UIScale", { Scale = 1 }, karte)
local karteModus: TextLabel = schrift(karte, "Modus", 34, AKZENT, { Font = TITEL, Position = UDim2.new(0, 12, 0.04, 0), Size = UDim2.new(1, -24, 0.38, 0) })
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
	slotTitel.Size, slotUnter.Visible = UDim2.new(1, 0, 0.62, 0), true
	if Hud.handy then
		-- zwischen den Leisten links und den Knöpfen rechts; ist dort kein Platz (Basis-Menü offen), als eine Zeile unter dem Punktestand
		local oben = 57 + (if Hud.obenBelegt() > 0 then Hud.obenBelegt() + 6 else 0)
		local l, r = Hud.frei(oben, oben + 47, 2)
		local eng = r - l < 200
		if eng then
			slot.Position, slot.Size = Hud.zeileMass()
			slotTitel.Size, slotUnter.Visible = UDim2.fromScale(1, 1), false
		else
			local w = math.min(420, r - l)
			slot.Position, slot.Size = UDim2.fromOffset(Hud.mitteIn(l, r, w), oben), UDim2.fromOffset(w, 47)
		end
		Hud.zeile("ansage", eng and slot.Visible)
		-- Der Knopf für das Kommando (Rkmehrbild) und die Lohn-Kacheln (Tdmmehrbild) sind weg, solange die Startkarte da ist
		local l2, r2 = Hud.frei(58, 162, 2, true)
		local w2 = math.min(400, r2 - l2)
		karte.Position, karte.Size = UDim2.fromOffset(Hud.mitteIn(l2, r2, w2), 58), UDim2.fromOffset(w2, 104)
		return
	end
	Hud.zeile("ansage", false)
	slot.Position = UDim2.new(0.5, 0, 0, (if klein then 58 else 84) + Hud.obenBelegt())
	slot.Size = UDim2.fromOffset(math.min(if klein then 420 else 620, b - 40), if klein then 48 else 66)
	karte.Position = UDim2.new(0.5, 0, 0, if klein then 58 else 84)
	karte.Size = UDim2.fromOffset(math.min(if klein then 400 else 520, b - 40), if klein then 104 else 150)
end

table.insert(Hud.beiPlatz, A.anordnen)
Hud.imWeg.ansage = { rang = 2, o = slot }
Hud.imWeg.startkarte = { rang = 2, o = karte }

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
local zahlBis = 0 -- so lange weichen Meldungen der Zahl aus
Hud.imWeg.zahl = { rang = 4, o = function(): (number?, number, number, number)
	if os.clock() > zahlBis then return nil, 0, 0, 0 end
	local b, h = bild()
	return b / 2 - 36, h * 0.42 - 26, b / 2 + 36, h * 0.42 + 26
end }
function A.zahl(t: string, farbe: Color3, leicht: boolean?)
	grossNr += 1
	local nr = grossNr
	gross.Text = t
	gross.TextColor3 = farbe
	gross.TextTransparency = if leicht then 0.35 else 0
	gross.TextStrokeTransparency = if leicht then 0.5 else 0.35 -- Rot braucht einen dunklen Umriss, auch die blasse Zahl der letzten Sekunden
	local mal = 1
	gross.Position = UDim2.fromScale(0.5, 0.42)
	if Hud.handy then
		if leicht then
			zahlBis = os.clock() + 1.3
		elseif karte.Visible then -- „LOS!“ am Handy: im Streifen unter der Startkarte, nicht quer über ihren Sätzen
			local _, h = bild()
			local platz = h / 2 + 40 - 162
			mal = math.clamp(platz / 120, 0.28, 0.8)
			gross.Position = UDim2.fromOffset(karte.Position.X.Offset, 162 + platz / 2)
		end
	end
	grossMass.Scale = if leicht then 0.75 elseif mal < 1 then mal * 1.3 else 1.9
	tween(grossMass, 0.28, { Scale = if leicht then 0.55 else mal }, Enum.EasingStyle.Back)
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
					for _, k in kanten do k.BackgroundColor3 = m.farbe end
					slot.Visible = true
					A.anordnen()
					Hud.platzNeu()
					slotMass.Scale = if Hud.handy then 1 else 1.35 -- am Handy ist ringsum kein Platz zum Aufspringen
					tween(slotMass, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
					if m.ton then ton(m.ton, m.tempo, 0.45) end
					task.wait(if #schlange > 0 then 1.1 else 1.9)
					slot.Visible = false
					Hud.zeile("ansage", false)
					Hud.platzNeu()
				end
			end
		end
		laeuft = false
	end)
end
-- Eine Ansage unter dem Punkteband; höchstens drei warten, die älteste fällt weg
function A.sagen(t: string, unter: string?, farbe: Color3?, tonName: string?, tempo: number?)
	table.insert(schlange, { t = t, u = unter, farbe = farbe or AKZENT, ton = tonName, tempo = tempo, ab = os.clock() })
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
	if folge >= 2 then A.sagen(A.FOLGE[math.min(folge, 5)], folge .. " Abschüsse kurz hintereinander", if folge >= 4 then ROT elseif folge == 3 then Color3.fromRGB(255, 150, 60) else AKZENT, "level", 1 + folge * 0.06) end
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
	if m == "rk" and s.alle then return "Dein Ziel: Die meisten Punkte – triff fremde Kerne und schütze deinen" end
	if m == "rk" then return if team == 1 then "Dein Ziel: Den Kern von Team Rot zerstören" elseif team == 0 then "Dein Ziel: Den Kern von Team Blau zerstören" else "Dein Ziel: Den Kern des Gegners zerstören" end
	if m == "zm" then return "Dein Ziel: Gemeinsam möglichst viele Wellen überstehen" end
	return tostring(s.modusText or "")
end

local karteNr = 0
function A.start(s: any, uid: number, los: boolean)
	local _, ich = Hud.platz(s, uid)
	local team: number? = if ich and Hud.zweiTeams(s) then ich.team else nil
	karteModus.Text = tostring(s.modusName)
	karteOrt.Text = "Karte: " .. tostring(s.karte)
	karteTeam.Text = if team == 0 then "Dein Team: Rot" elseif team == 1 then "Dein Team: Blau" elseif s.modus == "zm" then "Alle gemeinsam" else "Jeder gegen jeden"
	local farbe = if team then Hud.TEAM[team + 1] else AKZENT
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
	if not ich or s.modus == "zm" or (s.modus == "rk" and not s.alle) then return nil end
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
			A.sagen("RUNDE " .. s.runde, "Wer als Letzter steht, gewinnt", AKZENT, "los")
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
	local platzText = if platz then Sprache.t("Platz " .. platz .. " von " .. #s.tafel) else ""
	local fl = s.modus == "zm" and s.zm and s.zm.entkommen or nil
	if fl and fl.ich then
		-- mit dem Hubschrauber entkommen: wer dabei war und was es extra gab
		local mehr = s.ergebnis and s.ergebnis.flucht
		return { titel = "ENTKOMMEN", unter = table.concat(fl.namen, ", ") .. (if mehr then "  ·  +" .. Hud.zahl(mehr.x) .. " XP  +" .. Hud.zahl(mehr.c) .. " " .. Sprache.t("Coins") else ""), farbe = AKZENT, platz = platz }
	end
	if s.modus == "zm" then return { titel = "WELLE " .. s.runde .. " ERREICHT", unter = Sprache.t(if s.zm and s.zm.neu then "Neuer Bestwert: Welle " .. s.zm.best elseif s.zm and s.zm.best > 0 then "Dein Bestwert: Welle " .. s.zm.best else "Gemeinsam gekämpft"), farbe = AKZENT, platz = platz } end
	if s.sieger == "Unentschieden" then return { titel = "UNENTSCHIEDEN", unter = platzText, farbe = SILBER, platz = platz } end
	local sieg: boolean? = nil
	if s.ergebnis and s.ergebnis.sieg ~= nil then
		sieg = s.ergebnis.sieg == true
	elseif ich and Hud.zweiTeams(s) then
		sieg = s.siegerTeam ~= nil and ich.team == s.siegerTeam
	elseif ich then
		sieg = platz == 1
	end
	-- Die Zeile ist schon übersetzt und „Fest“: Heißt der Sieger „Kaktus“, bleibt er auch im Englischen „Kaktus“
	local wer = tostring(s.sieger or "")
	if s.siegerTeam ~= nil or wer == "Niemand" then wer = Sprache.t(wer) end
	wer ..= " " .. Sprache.t("gewinnt")
	return { titel = if sieg == nil then "MATCH VORBEI" elseif sieg then "SIEG!" else "NIEDERLAGE", unter = if sieg and s.siegerTeam == nil then platzText elseif platzText == "" then wer else wer .. "  ·  " .. platzText,
		farbe = if sieg == nil then WEISS elseif sieg then AKZENT else GRAU, platz = platz, sieg = sieg }
end
-- „1 Punkt“, „2 Punkte“. In der Übersetzung heißt „Punkt“ das Fadenkreuz („Dot“), darum hier gleich auf Englisch
local function punkteWort(n: number): string
	return if n ~= 1 then "Punkte" elseif Sprache.sprache == "en" then "Point" else "Punkt"
end
local function leistung(s: any, e: any): string
	local k = e.k .. (if e.k == 1 then " Abschuss" else " Abschüsse")
	if s.modus == "gg" then return "Stufe " .. math.min(e.stufe, s.stufen) .. "  ·  " .. k end
	if s.modus == "kl" then return e.punkte .. (if e.punkte == 1 then " Runde  ·  " else " Runden  ·  ") .. k end
	if s.modus == "zm" or s.modus == "bz" or s.modus == "rk" then return Hud.zahl(e.punkte) .. " " .. punkteWort(e.punkte) .. "  ·  " .. k end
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
	if A.deckt then A.deckt(false) end
	local s = rangStand
	rangStand = nil
	if sofort then
		r:Destroy()
	else
		-- weich wegblenden: das Bild rutscht nach oben, der dunkle Grund löst sich auf
		tween(r, 0.35, { BackgroundTransparency = 1 })
		local p, licht = r:FindFirstChild("Blatt"), r:FindFirstChild("Hintergrund")
		if p then tween(p, 0.35, { Position = UDim2.new(0.5, 0, -0.6, 0) }, Enum.EasingStyle.Quint) end
		if licht then licht:Destroy() end
		task.delay(0.36, function() r:Destroy() end)
	end
	Hud.chat("rangliste", false)
	for _, fn in danach do task.spawn(fn, s) end
end
A.rangZu = rangZu
A.deckt = nil :: ((boolean) -> ())? -- sagt Bescheid, dass die Rangliste über allem liegt (Main.client: Menü dahinter weg, Spielwelt unscharf)

-- Was steht groß auf der Karte, was klein darunter? mehr = { hs = Kopfschüsse, d = Schaden } aus der Endmeldung (fehlt es, bleiben die Zeilen weg)
function A.werte(s: any, e: any, mehr: any): (number, string, { { string } })
	local gross: number, einheit = e.k, if e.k == 1 then "Abschuss" else "Abschüsse"
	local z: { { string } } = {}
	if s.modus == "gg" then
		gross, einheit = math.min(e.stufe, s.stufen), "Stufe"
	elseif s.modus == "kl" then
		gross, einheit = e.punkte, if e.punkte == 1 then "Runde" else "Runden"
	elseif s.modus == "zm" or s.modus == "bz" or s.modus == "rk" then
		gross, einheit = e.punkte, punkteWort(e.punkte)
	end
	if gross ~= e.k or einheit ~= "Abschuss" and einheit ~= "Abschüsse" then table.insert(z, { "Abschüsse", tostring(e.k) }) end
	local kopf, schaden = mehr and tonumber(mehr.hs), mehr and tonumber(mehr.d)
	if kopf then table.insert(z, { "Kopfschüsse", Hud.zahl(kopf) }) end
	if schaden and #z < 2 then table.insert(z, { "Schaden", Hud.zahl(math.floor(schaden + 0.5)) }) end
	if #z < 2 and tonumber(e.t) then table.insert(z, { "Tode", tostring(e.t) }) end
	return gross, einheit, z
end

local HELL, SCHWARZ = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local RANGFARBE = { GOLD, SILBER, BRONZE }
-- Rand wie poliertes Metall: Ein heller Streif läuft rundherum (macht Roblox selbst, kostet keine Rechenzeit im Spiel)
local function metall(rand: any, farbe: Color3, sek: number)
	rand.Color = HELL
	local dunkel, hell = farbe:Lerp(SCHWARZ, 0.5), farbe:Lerp(HELL, 0.75)
	local g = neu("UIGradient", { Name = "Lauf", Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, dunkel), ColorSequenceKeypoint.new(0.32, farbe), ColorSequenceKeypoint.new(0.5, hell), ColorSequenceKeypoint.new(0.68, farbe), ColorSequenceKeypoint.new(1, dunkel) }) }, rand)
	TweenService:Create(g, TweenInfo.new(sek, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 }):Play()
end
local function verlauf(f: any, winkel: number, farben: ColorSequence, durch: NumberSequence?): any
	return neu("UIGradient", { Rotation = winkel, Color = farben, Transparency = durch or NumberSequence.new(0) }, f)
end
local function kurve(...: number): NumberSequence
	local a, k = { ... }, {}
	for i = 1, #a, 2 do table.insert(k, NumberSequenceKeypoint.new(a[i], a[i + 1])) end
	return NumberSequence.new(k)
end

-- Medaille: Band (nach oben, als hinge sie um den Hals), dicker Rand, geprägte Scheibe, Zahl. gr = Vergrößerung des Blatts
local function medaille(eltern: Instance, nr: number, farbe: Color3, seite: number, z: number, gr: number): Frame
	local hell, tief = farbe:Lerp(HELL, 0.6), farbe:Lerp(SCHWARZ, 0.42)
	local m: Frame = neu("Frame", { Name = "Medaille", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(seite, seite), ZIndex = z }, eltern)
	for _, x in { -1, 1 } do
		local band = neu("Frame", { Name = "Band", BackgroundColor3 = HELL, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5 + 0.34 * x, 0.3), Size = UDim2.fromScale(0.34, 0.8), Rotation = 24 * x, ZIndex = 1 }, m)
		verlauf(band, 90, ColorSequence.new(AKZENT:Lerp(HELL, 0.1), AKZENT:Lerp(SCHWARZ, 0.35)))
	end
	local function scheibe(name: string, g: number, a: Color3, b: Color3, winkel: number, zi: number): Frame
		local f: Frame = neu("Frame", { Name = name, BackgroundColor3 = HELL, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(g, g), ZIndex = zi }, m)
		neu("UICorner", { CornerRadius = UDim.new(0.5, 0) }, f)
		verlauf(f, winkel, ColorSequence.new(a, b))
		return f
	end
	neu("UIStroke", { Color = Color3.fromRGB(10, 12, 22), Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, scheibe("Rand", 1, hell, tief, 55, 2))
	scheibe("Rille", 0.8, tief, farbe, 55, 3)
	scheibe("Scheibe", 0.72, farbe:Lerp(HELL, 0.35), farbe:Lerp(SCHWARZ, 0.12), 55, 4)
	local n = schrift(m, "Nr", 40, farbe:Lerp(SCHWARZ, 0.72), { Font = TITEL, Text = tostring(nr), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.66, 0.66), TextStrokeTransparency = 1, ZIndex = 5 })
	passend(n, 40 * gr)
	n:SetAttribute("Fest", true)
	return m
end

-- Zwei Anordnungen: breite Bildschirme (Handy quer, PC) mit der Liste rechts daneben, schmale (Tablet, hochkant) mit der Liste darunter.
-- karten = Mitte, Breite, Höhe für Platz 1, 2, 3; sie stehen alle auf der Linie `unten`
type Blatt = { b: number, h: number, titel: number, unten: number, karten: { { number } }, lx: number, ly: number, lb: number, lh: number, luecke: number, spalten: number, reihen: number, knopf: number }
local QUER: Blatt = { b = 764, h = 375, titel = 40, unten = 319, karten = { { 257, 170, 232 }, { 90, 150, 206 }, { 424, 150, 196 } }, lx = 514, ly = 88, lb = 238, lh = 42, luecke = 5, spalten = 1, reihen = 5, knopf = 332 }
local HOCH: Blatt = { b = 600, h = 470, titel = 48, unten = 334, karten = { { 300, 188, 240 }, { 112, 164, 212 }, { 488, 164, 202 } }, lx = 22, ly = 346, lb = 274, lh = 24, luecke = 4, spalten = 2, reihen = 3, knopf = 432 }

-- gr = Vergrößerung des Blatts (UITextSizeConstraint zählt Bildpunkte des Bildschirms, nicht die des Blatts)
type Karte = { rahmen: Frame, mass: UIScale, i: number, x: number, roboter: () -> (), zeigen: () -> () }
-- Eine Karte: Roboter vor drehenden Strahlen, sein Kopf ragt oben heraus; darunter Medaille, Name, große Zahl und zwei Zeilen Leistung
local function rangKarte(r: Frame, blatt: Frame, s: any, uid: number, i: number, k: any, e: any, breit: number, hoch: number, unten: number, bx: number, gr: number): Karte
	local farbe = RANGFARBE[i]
	local erster = i == 1
	local meins = k.uid == uid
	local PLATTE = 104
	local bildH = hoch - PLATTE
	local kf: Frame = neu("Frame", { Name = "Podest" .. i, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(bx, unten), Size = UDim2.fromOffset(breit, hoch), Visible = false, ZIndex = if erster then 24 else 23 }, blatt)
	local mass: UIScale = neu("UIScale", { Scale = 1 }, kf)
	local schein = Werk.licht(kf, { farbe }, UDim2.fromScale(0.5, 0.42), UDim2.fromScale(1.35, 1.1), 1, if erster then 0.45 else 0.68)
	-- Fläche in der Farbe des Platzes, unten dunkel
	local flaeche: Frame = neu("Frame", { Name = "Flaeche", BackgroundColor3 = HELL, BackgroundTransparency = 0.03, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2 }, kf)
	rund(flaeche, 16)
	verlauf(flaeche, 90, ColorSequence.new({ ColorSequenceKeypoint.new(0, farbe:Lerp(BG, 0.3)), ColorSequenceKeypoint.new(0.5, farbe:Lerp(BG, 0.66)), ColorSequenceKeypoint.new(1, farbe:Lerp(BG, 0.9)) }))
	metall(neu("UIStroke", { Thickness = if erster then 3.5 else 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, flaeche), farbe, if erster then 2.4 else 4)
	-- dahinter: Strahlen, Lichtscheibe und blass die große Zahl
	local fenster: Frame = neu("Frame", { Name = "Fenster", BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 0, bildH), ZIndex = 3 }, kf)
	Werk.strahlen(fenster, UDim2.fromScale(0.5, 0.62), farbe:Lerp(HELL, 0.45), hoch * 1.25, 1, if erster then 0.72 else 0.82)
	Werk.licht(fenster, { farbe:Lerp(HELL, 0.55), farbe }, UDim2.fromScale(0.5, 0.6), UDim2.fromOffset(bildH * 0.95, bildH * 0.95), 1, 0.35)
	local gross = schrift(fenster, "Zahl", 36, farbe:Lerp(HELL, 0.7), { Font = TITEL, Text = tostring(i), Position = UDim2.fromOffset(4, 2), Size = UDim2.fromOffset(34, 40), TextTransparency = 0.45, TextStrokeTransparency = 1, ZIndex = 2 })
	gross:SetAttribute("Fest", true)
	-- der Roboter
	local bild: Frame = neu("Frame", { Name = "Bild", BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.new(0, -24, 0, -30), Size = UDim2.new(1, 48, 0, bildH + 34), ZIndex = 4 }, kf)
	local setzen: () -> (), geste: (string) -> () = function() end, function() end
	local function roboter() -- erst später, je Bild einer: Alle drei auf einmal (rund 1200 Teile) gäben einen Ruck
		if type(e) ~= "table" then return end
		local wahl = { skin = tonumber(e.skin) or 0, hut = tonumber(e.hut) or 0, waffe = e.wi, lack = e.lack, aura = tonumber(e.au) or 0, farbe = e.farbe, arm = e.arm, akzent = k.farbe, team = Hud.zweiTeams(s), karte = true, krone = erster and s.modus ~= "zm" }
		local ok, f = pcall(function()
			local b = Buehne.buehne(bild, 2)
			b.setze("r", 1, wahl)
			b.rahmen.Active = false -- man soll ihn hier nicht drehen, sondern weitertippen
			setzen, geste = function() b.setze("r", 1, wahl) end, b.geste
			-- Die Aura bleibt im Fenster der Karte, nur der Roboter ragt oben heraus
			for n, name in { "AuraHinten", "AuraVorn" } do
				local zi = 1 + 2 * n
				local fl: any = bild:FindFirstChild(name)
				if fl then
					local aus: Frame = neu("Frame", { Name = name .. "Fenster", BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 0, bildH), ZIndex = zi }, kf)
					fl.Position, fl.Size = UDim2.fromOffset(-29, -35), UDim2.fromOffset(breit + 48, bildH + 34)
					fl.Parent = aus
				end
			end
		end)
		if not ok then warn("[Blechduell] Bild auf der Rangkarte:", f) end
	end
	-- Textfeld
	local platte: Frame = neu("Frame", { Name = "Platte", BackgroundColor3 = HELL, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 3, 1, -3), Size = UDim2.new(1, -6, 0, PLATTE), ZIndex = 6 }, kf)
	rund(platte, 13)
	verlauf(platte, 90, ColorSequence.new(farbe:Lerp(Color3.fromRGB(10, 13, 24), 0.8), Color3.fromRGB(10, 13, 24)), kurve(0, 0.12, 0.25, 0.03, 1, 0.03))
	local linie: Frame = neu("Frame", { Name = "Linie", BackgroundColor3 = farbe, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 2), ZIndex = 1 }, platte)
	verlauf(linie, 0, ColorSequence.new(farbe:Lerp(HELL, 0.3)), kurve(0, 1, 0.2, 0, 0.8, 0, 1, 1))
	local med = medaille(kf, i, farbe, if erster then 42 else 35, 7, gr)
	med.Position = UDim2.new(0.5, 0, 1, -PLATTE - 4)
	local eigen: Color3 = k.farbe or WEISS
	local name = schrift(platte, "Name", 17, if meins then Color3.fromRGB(255, 160, 150) else eigen:Lerp(HELL, 0.68), { Position = UDim2.fromOffset(6, 19), Size = UDim2.new(1, -12, 0, 19), TextStrokeTransparency = 0.7, ZIndex = 2 })
	passend(name, 17 * gr)
	name:SetAttribute("Fest", true)
	name.Text = tostring(k.name) -- erst jetzt: Das Blatt hängt schon im Bild, sonst machte die Übersetzung aus „Kaktus“ schon „Cactus“
	local ziel, einheit, zeilen = A.werte(s, k, e)
	local mitte: Frame = neu("Frame", { Name = "Leistung", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 37), Size = UDim2.new(1, -8, 0, 32), ZIndex = 2 }, platte)
	neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, mitte)
	local zahl = schrift(mitte, "Wert", 31, HELL, { Font = TITEL, Text = "0", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 32), TextStrokeTransparency = 1, LayoutOrder = 1 })
	local gezeigt = 0 -- beim Hochzählen
	Text.fest(zahl, function() return Sprache.t(Hud.zahl(gezeigt)) end)
	verlauf(zahl, 90, ColorSequence.new(HELL, farbe))
	schrift(mitte, "Einheit", 14, farbe:Lerp(HELL, 0.4), { Text = einheit, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 24), TextStrokeTransparency = 1, LayoutOrder = if s.modus == "gg" then 0 else 2 }) -- „Stufe 11“, aber „11 Abschüsse“
	for n, z in zeilen do
		if n > 2 then break end
		local y = 69 + (n - 1) * 16
		local was = schrift(platte, "Was" .. n, 14, GRAU, { Text = z[1], Position = UDim2.fromOffset(10, y), Size = UDim2.new(0.66, -10, 0, 16), TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 1, ZIndex = 2 })
		passend(was, 14, 7) -- „Kopfschüsse“ heißt auf Spanisch „Tiros a la cabeza“
		schrift(platte, "Wieviel" .. n, 14, WEISS, { Text = z[2], AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, y), Size = UDim2.new(0.34, 0, 0, 16), TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 1, ZIndex = 2 })
	end
	if meins then
		local du = schrift(kf, "Du", 13, HELL, { Text = "DU", BackgroundTransparency = 0, BackgroundColor3 = AKZENT, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.fromOffset(42, 21), TextStrokeTransparency = 1, ZIndex = 8 })
		neu("UICorner", { CornerRadius = UDim.new(0.5, 0) }, du)
		neu("UIStroke", { Color = HELL, Thickness = 1.2, Transparency = 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, du)
		Werk.puls(du)
	end
	Werk.glanz(kf, 9)
	local blitz: Frame = neu("Frame", { Name = "Blitz", BackgroundColor3 = farbe:Lerp(HELL, 0.75), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 10 }, kf)
	rund(blitz, 16)

	local function gilt(): boolean return A.rang == r end
	return { rahmen = kf, mass = mass, i = i, x = bx, roboter = roboter, zeigen = function()
		-- fliegt von unten herein, landet mit Blitz und Druckwelle
		kf.Visible = true
		setzen() -- jetzt ist sie zu sehen: Die Bild-Schleife läuft an
		kf.Position = UDim2.fromOffset(bx + (if i == 2 then -40 elseif i == 3 then 40 else 0), unten + 240)
		kf.Rotation = if i == 2 then -14 elseif i == 3 then 14 else 0
		mass.Scale = if erster then 0.55 else 0.7
		tween(kf, 0.42, { Position = UDim2.fromOffset(bx, unten), Rotation = 0 }, Enum.EasingStyle.Back)
		tween(mass, 0.42, { Scale = 1 }, Enum.EasingStyle.Back)
		task.wait(0.26)
		if not gilt() then return end
		local ruhig = false
		pcall(function() ruhig = game:GetService("GuiService").ReducedMotionEnabled == true end) -- „weniger Bewegung“: kein Blitz, wie auf dem Treppchen
		blitz.BackgroundTransparency = if ruhig then 1 elseif erster then 0.05 else 0.35
		tween(blitz, 0.45, { BackgroundTransparency = 1 })
		local welle: Frame = neu("Frame", { Name = "Welle", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 1 }, kf)
		rund(welle, 18)
		local wr = neu("UIStroke", { Color = farbe:Lerp(HELL, 0.4), Thickness = 5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, welle)
		tween(welle, 0.55, { Size = UDim2.fromScale(1.45, 1.35) })
		tween(wr, 0.55, { Transparency = 1, Thickness = 1 })
		ton("medaille", 1.3 - i * 0.14, 0.45)
		geste(if erster or i == 3 then "jubel" else "winken")
		if erster then
			ton("level", 1.15, 0.35)
			local px, py = kf.AbsolutePosition, r.AbsoluteSize
			local x = if px and py and py.X > 1 then (px.X - r.AbsolutePosition.X + kf.AbsoluteSize.X / 2) / py.X else 0.5
			Werk.konfetti(r, x, 0.42, 34, { GOLD, HELL, AKZENT, Color3.fromRGB(61, 214, 255), farbe }, 22)
			-- pulsierender Schein, nur beim Ersten
			TweenService:Create(schein, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.72 }):Play()
			task.delay(1.35, function()
				if gilt() and type(e) == "table" and type(e.g) == "string" then geste(e.g) end
			end)
		end
		task.spawn(function()
			-- die Zahl zählt hoch
			local ab, dauer = os.clock(), if erster then 0.8 else 0.55
			local letzte = -1
			while gilt() do
				local u = math.min(1, (os.clock() - ab) / dauer)
				local x = math.floor(ziel * (1 - (1 - u) ^ 2.5) + 0.5)
				if x ~= letzte then
					letzte, gezeigt = x, x
					zahl.Text = Sprache.t(Hud.zahl(x))
					if erster and u < 1 then ton("zaehler", 0.9 + u * 0.7, 0.08) end
				end
				if u >= 1 then break end
				task.wait(0.04)
			end
			if gilt() then
				local g: UIScale = neu("UIScale", { Scale = 1.4 }, zahl)
				tween(g, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
			end
		end)
	end }
end

-- Zeile für Platz 4 und folgende: Platz im Kreis, Farbstreifen des Spielers, Name, Leistung; die eigene leuchtet rot
local function rangZeile(blatt: Frame, s: any, uid: number, i: number, k: any, p: UDim2, b: number, h: number, gr: number): Frame
	local meins = k.uid == uid
	local eigen: Color3 = k.farbe or WEISS
	local z: Frame = neu("Frame", { Name = "Rang" .. i, BackgroundColor3 = HELL, BackgroundTransparency = 0.1, BorderSizePixel = 0, Position = p, Size = UDim2.fromOffset(b, h), ZIndex = 22 }, blatt)
	rund(z, 10)
	verlauf(z, 0, if meins then ColorSequence.new(AKZENT:Lerp(BG, 0.25), AKZENT:Lerp(BG, 0.7)) else ColorSequence.new(BG2:Lerp(HELL, 0.04), BG), kurve(0, 0, 1, if meins then 0.15 else 0.4))
	neu("UIStroke", { Color = if meins then AKZENT:Lerp(HELL, 0.25) else HELL, Thickness = if meins then 2 else 1, Transparency = if meins then 0 else 0.86, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, z)
	local streif: Frame = neu("Frame", { Name = "Streif", BackgroundColor3 = eigen, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.new(0, 4, 1, -10), ZIndex = 2 }, z)
	neu("UICorner", { CornerRadius = UDim.new(0.5, 0) }, streif)
	local kreis: number = math.min(26, h - 5)
	local nr = schrift(z, "Nr", math.floor(kreis * 0.56), WEISS, { Font = TITEL, Text = tostring(i), BackgroundTransparency = 0.25, BackgroundColor3 = Color3.fromRGB(12, 15, 27), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 13, 0.5, 0), Size = UDim2.fromOffset(kreis, kreis), TextStrokeTransparency = 1, ZIndex = 2 })
	neu("UICorner", { CornerRadius = UDim.new(0.5, 0) }, nr)
	nr:SetAttribute("Fest", true)
	local x = 13 + kreis + 8
	local wert, einheit = A.werte(s, k, nil)
	-- So weit darf der Name reichen: „10.714 Punkte“ brauchen mehr Platz als „17 Abschüsse“ (in der hohen Anordnung ist immer genug da)
	local bis = if h > 30 then 0.61 - 0.03 * math.max(0, #Hud.zahl(wert) - 4) else 0.62
	local name = schrift(z, "Name", if h > 30 then 15 else 13, if meins then HELL else eigen:Lerp(HELL, 0.68), { Text = "", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, x, 0.5, 0), Size = UDim2.new(bis, -x, if meins or h <= 30 then 1 else 0, if meins or h <= 30 then 0 else math.max(22, 18.5 / gr)), TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.8, ZIndex = 2 })
	passend(name, (if h > 30 then 16 else 13) * gr)
	Text.fest(name, function() return tostring(k.name) .. (if meins then "  " .. Sprache.t("(du)") else "") end)
	local rechts: Frame = neu("Frame", { Name = "Leistung", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.new(0.4, -10, 1, 0), ZIndex = 2 }, z)
	neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, rechts)
	local w = schrift(rechts, "Wert", if h > 30 then 19 else 15, HELL, { Font = TITEL, Text = "", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), TextStrokeTransparency = 1, LayoutOrder = 1 })
	Text.fest(w, function() return Sprache.t(Hud.zahl(wert)) end)
	schrift(rechts, "Einheit", if h > 30 then 12 else 11, if meins then HELL else GRAU, { Text = einheit, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), TextStrokeTransparency = 1, LayoutOrder = if s.modus == "gg" then 0 else 2 })
	return z
end

-- Wie sieht einer der ersten drei aus? Der Server schickt es mit der Endmeldung (s.top, sonst s.podest)
local function aussehen(s: any, id: any): any
	for _, l in { s.top, s.podest } do
		for _, e in if type(l) == "table" then l else {} do
			if type(e) == "table" and e.id == id and id ~= nil then return e end
		end
	end
	return nil
end

function A.rangliste(s: any, uid: number)
	rangZu(true)
	local e = A.endeBild(s, uid)
	local b, h = bild()
	local M = if b / h >= 1.55 then QUER else HOCH
	local seit = os.clock()
	local dauer = if rangEnde then math.clamp(rangEnde - seit, 2.6, A.RANG_SEK) else A.RANG_SEK
	local r: Frame = neu("Frame", { Name = "Rangliste", BackgroundColor3 = Color3.fromRGB(8, 10, 19), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 20, Active = true })
	-- Gezeichnet auf ein Blatt in der Größe eines Handys und als Ganzes auf den Bildschirm vergrößert
	local mass = math.clamp(math.min(b / (M.b + 12), h / (M.h + 4)), 0.4, 2.6)
	local luft = math.clamp(h / mass - M.h - 14, 0, 64) -- bleibt oben und unten Platz, werden die Karten höher
	local blatt: Frame = neu("Frame", { Name = "Blatt", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(M.b, M.h + luft), ZIndex = 21 }, r)
	neu("UIScale", { Name = "Mass", Scale = mass }, blatt)
	-- Alle anderen; der eigene Platz ist immer dabei
	local rest: { number } = {}
	for i = 4, #s.tafel do table.insert(rest, i) end
	while #rest > M.spalten * M.reihen do
		local weg = #rest
		if rest[weg] == e.platz then weg -= 1 end
		table.remove(rest, weg)
	end
	local schub = if #rest == 0 then M.b / 2 - M.karten[1][1] else 0 -- niemand sonst da: Die Karten rücken in die Mitte
	local tief = M.unten + luft * 0.85
	-- Licht hinter allem: warmer Schein und große, langsam drehende Strahlen hinter der ersten Karte
	local mitteX = 0.5 + (M.karten[1][1] + schub - M.b / 2) * mass / b
	local hinten: Frame = neu("Frame", { Name = "Hintergrund", BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.fromScale(1, 1), ZIndex = 20 }, r)
	local farbeE = if e.sieg then GOLD else GOLD:Lerp(SILBER, 0.5)
	local grund = Werk.licht(hinten, { farbeE }, UDim2.fromScale(mitteX, 0.52), UDim2.fromOffset(620 * mass, 470 * mass), 1, 1)
	tween(grund, 0.8, { BackgroundTransparency = 0.72 }, Enum.EasingStyle.Quad, 0.5)
	Werk.strahlen(hinten, UDim2.fromScale(mitteX, 0.52), farbeE:Lerp(HELL, 0.3), 1500 * mass, 1, 0.94)

	-- Überschrift: Schrift mit Lichtstreif, links und rechts auslaufende Linien
	local ty = 3 + luft * 0.08
	local titel = schrift(blatt, "Titel", M.titel, HELL, { Font = TITEL, Text = e.titel, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(M.b / 2, ty + M.titel / 2), Size = UDim2.fromOffset(M.b - 40, M.titel + 4), TextStrokeTransparency = 1, ZIndex = 22 })
	passend(titel, (M.titel + 4) * mass)
	neu("UIStroke", { Color = e.farbe:Lerp(Color3.fromRGB(8, 9, 18), 0.78), Thickness = 2.5, Transparency = 0.15 }, titel)
	local glanz = verlauf(titel, 20, ColorSequence.new({ ColorSequenceKeypoint.new(0, e.farbe), ColorSequenceKeypoint.new(0.42, e.farbe), ColorSequenceKeypoint.new(0.5, HELL), ColorSequenceKeypoint.new(0.58, e.farbe), ColorSequenceKeypoint.new(1, e.farbe) }))
	glanz.Offset = Vector2.new(-1, 0)
	TweenService:Create(glanz, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, false, 1.4), { Offset = Vector2.new(1, 0) }):Play()
	local tm: UIScale = neu("UIScale", { Scale = 2 }, titel)
	tween(tm, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	local zeile: Frame = neu("Frame", { Name = "Zeile", BackgroundTransparency = 1, Position = UDim2.fromOffset(20, ty + M.titel + 4), Size = UDim2.fromOffset(M.b - 40, 18), ZIndex = 22 }, blatt)
	neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, zeile)
	schrift(zeile, "Unter", 15, WEISS, { Text = e.unter, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 18), LayoutOrder = 2 }):SetAttribute("Fest", true)
	for _, x in { -1, 1 } do
		local l: Frame = neu("Frame", { Name = "Zierlinie", BackgroundColor3 = HELL, BorderSizePixel = 0, Size = UDim2.fromOffset(0, 2), LayoutOrder = 2 + x }, zeile)
		verlauf(l, if x < 0 then 180 else 0, ColorSequence.new(e.farbe), kurve(0, 0.1, 1, 1))
		tween(l, 0.6, { Size = UDim2.fromOffset(150, 2) }, Enum.EasingStyle.Quint, 0.15)
	end

	-- Die anderen gleiten von rechts herein. Neben den Karten: je weniger, desto größer die Zeilen, zusammen auf halber Höhe der Karten
	local quer = M.spalten == 1
	local zh, lu = M.lh, M.luecke
	if quer and #rest > 0 then
		local platz = tief - M.ly
		lu = math.clamp(platz / #rest * 0.12, M.luecke, 9)
		zh = math.clamp(platz / #rest - lu, M.lh, 54)
	end
	local ly = if quer then tief - M.karten[1][3] / 2 - luft * 0.35 - (#rest * (zh + lu) - lu) / 2 else M.ly + luft * 0.85
	for n, i in rest do
		local spalte, reihe = (n - 1) % M.spalten, (n - 1) // M.spalten
		local ziel = UDim2.fromOffset(M.lx + spalte * (M.lb + 8), ly + reihe * (zh + lu))
		local z = rangZeile(blatt, s, uid, i, s.tafel[i], UDim2.fromOffset(M.b + 420, ziel.Y.Offset), M.lb, zh, mass)
		tween(z, 0.4, { Position = ziel }, Enum.EasingStyle.Quint, 0.55 + n * 0.07)
	end

	-- die Schrift liegt in einem eigenen Feld: Der Verlauf des Knopfs färbte sie sonst mit
	local weiter: TextButton = neu("TextButton", { Name = "Weiter", Text = "", BackgroundColor3 = HELL, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(M.b / 2, M.knopf + luft * 0.95), Size = UDim2.fromOffset(250, 36), Modal = true, ZIndex = 24 }, blatt)
	rund(weiter, 12)
	schrift(weiter, "Schrift", 16, HELL, { Text = "Weiter zur Belohnung", Position = UDim2.fromOffset(6, 0), Size = UDim2.new(1, -12, 1, -4), TextStrokeTransparency = 0.75, ZIndex = 2 })
	verlauf(weiter, 90, ColorSequence.new(AKZENT:Lerp(HELL, 0.18), AKZENT:Lerp(SCHWARZ, 0.22)))
	neu("UIStroke", { Color = AKZENT:Lerp(HELL, 0.55), Thickness = 1.5, Transparency = 0.25, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, weiter)
	-- läuft ab: So sieht man, dass es gleich von selbst weitergeht
	local zeit: Frame = neu("Frame", { Name = "Zeit", BackgroundColor3 = HELL, BackgroundTransparency = 0.25, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3), Size = UDim2.new(1, -24, 0, 3), ZIndex = 2 }, weiter)
	rund(zeit, 2)
	tween(zeit, dauer, { Size = UDim2.fromOffset(0, 3) }, Enum.EasingStyle.Linear)
	weiter.Activated:Connect(function()
		if A.rang == r and os.clock() - seit > 0.6 then rangZu() end -- nicht versehentlich wegtippen, wer gerade noch schießt
	end)

	r.Parent = gui
	Vollbild.saum(r)
	A.rang, rangStand = r, s
	if A.deckt then A.deckt(true) end
	Hud.chat("rangliste", true)
	tween(r, 0.4, { BackgroundTransparency = 0.24 })
	if A.waehlen then A.waehlen(weiter) end
	-- Karten: erst alle bauen (je Bild eine, kein Ruckler), dann fliegt der Dritte herein, der Zweite, zuletzt der Erste
	local karten: { Karte } = {}
	for i = 1, 3 do
		local k = s.tafel[i]
		if k then karten[i] = rangKarte(r, blatt, s, uid, i, k, aussehen(s, k.id), M.karten[i][2], M.karten[i][3] + luft * 0.7, tief, M.karten[i][1] + schub, mass) end
	end
	task.spawn(function()
		for i = 3, 1, -1 do
			local k = karten[i]
			if k then
				task.wait()
				if A.rang ~= r then return end
				k.roboter()
			end
		end
	end)
	for i, warte in { 0.62, 0.34, 0.08 } do
		local k = karten[i]
		if k then
			task.delay(if #s.tafel >= 3 then warte else 0.1 + (2 - i) * 0.3, function()
				if A.rang == r then k.zeigen() end
			end)
		end
	end
	task.delay(dauer, function()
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
			A.zahl(tostring(i), AKZENT)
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
	local bosse = if s.boss then tonumber(s.boss.zahl) or 1 else 1
	if (s.boss ~= nil) ~= Hud.bossDa or bosse ~= Hud.bossZahl then
		Hud.bossDa, Hud.bossZahl = s.boss ~= nil, bosse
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
