--!strict
-- Anzeige im Match (Leben, Munition, Fadenkreuz, Punkte, Abschuss-Liste) und das Menü (Spielen, Arsenal, Skins, Fortschritt, Code).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local D: any = require(RS.Shared.Daten)
local R = require(RS.Shared.Regeln)
local Bau = require(RS.Shared.Bau)
local Netz = require(RS.Shared.Netz)
local P: any = require(RS.Shared.PerkDaten)
local RD: any = require(RS.Shared.RaketenDaten)
local F = require(RS.Shared.Fortschritt)
local Text = require(script.Parent.Text)
local Leistung = require(script.Parent.Leistung)
local Sprache = require(RS.Shared.Sprache)
local Z = require(RS.Shared.Ziele)
local Werk = require(script.Parent.Werk)
local Seiten = require(script.Parent.Seiten)
local Lohn = require(script.Parent.Lohn)
local Kiste = require(script.Parent.Kiste)
local Rang = require(script.Parent.Rang)
local FD: any = F.D

local G = {}
-- string.upper kennt keine Umlaute: die Seltenheiten der Fähigkeiten deshalb von Hand
local SELTEN_GROSS: { [string]: string } = { ["Gewöhnlich"] = "GEWÖHNLICH", ["Ungewöhnlich"] = "UNGEWÖHNLICH", ["Legendär"] = "LEGENDÄR" }
local Aktion = Netz.holen("Aktion")
local spieler = Players.LocalPlayer

local BG = Color3.fromRGB(18, 23, 34)
local BG2 = Color3.fromRGB(32, 40, 58)
local GELB = Color3.fromRGB(255, 194, 58)
local WEISS = Color3.fromRGB(240, 244, 252)
local GRAU = Color3.fromRGB(154, 166, 191)
local ROT = Color3.fromRGB(255, 90, 78)
local GRUEN = Color3.fromRGB(110, 226, 110)
local FETT = Enum.Font.GothamBold
local NORMAL = Enum.Font.GothamMedium

G.profil = nil :: any
G.lohn = nil :: any -- Belohnungs-Anzeigen (Lohn.luau), am Ende dieser Datei eingehängt
G.klickZeit = -1 -- wann zuletzt ein Menü-Knopf gedrückt wurde (Schutz gegen Doppeltipps)
G.kisteLetzte = nil :: any
G.prestigeFrage = false :: boolean
G.stand = nil :: any
G.waffe = nil :: any
G.menuOffen = true
G.ladezeit = 2 :: number? -- Dauer des Nachladens der gehaltenen Waffe (für den Balken)
G.rkKnoepfe = {} :: { TextButton }
G.reiter = "spielen"

local function neu(klasse: string, eigenschaften: { [string]: any }, eltern: Instance?): any
	local i: any = Instance.new(klasse)
	for k, v in eigenschaften do
		i[k] = v
	end
	if eltern then i.Parent = eltern end
	return i
end

local function text(eltern: Instance, t: string, groesse: number, farbe: Color3?, fett: boolean?): TextLabel
	return neu("TextLabel", {
		BackgroundTransparency = 1, Text = t, TextSize = groesse, TextColor3 = farbe or WEISS, Font = if fett == false then NORMAL else FETT,
		Size = UDim2.new(1, 0, 0, groesse + 8), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y,
	}, eltern)
end

local function rund(i: Instance, r: number?)
	neu("UICorner", { CornerRadius = UDim.new(0, r or 8) }, i)
end

-- Glasoptik: dezenter Farbverlauf von oben nach unten und eine feine, helle Randlinie (Akzentfarbe)
local function glas(i: Instance, akzent: Color3?, rand: number?)
	neu("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(176, 184, 204)), Rotation = 90 }, i)
	neu("UIStroke", { Color = akzent or WEISS, Thickness = 1.4, Transparency = rand or 0.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, i)
end

local function knopf(eltern: Instance, t: string, farbe: Color3?, klick: () -> ()): TextButton
	local b: TextButton = neu("TextButton", {
		Text = t, TextSize = 16, Font = FETT, TextColor3 = if farbe == GELB or farbe == GRUEN then BG else WEISS, BackgroundColor3 = farbe or BG2,
		Size = UDim2.new(0, 150, 0, 34), AutoButtonColor = true, BorderSizePixel = 0,
	}, eltern)
	rund(b, 8)
	glas(b, if farbe then farbe:Lerp(WEISS, 0.5) else GRAU, 0.55)
	b.Activated:Connect(function()
		-- Schutz gegen Doppeltipps: Nach einem Tipp nimmt das Menü 0,3 s lang keinen weiteren an. Sonst kauft ein doppelter Tipp
		-- zweimal (das Menü baut sich nach dem Kauf neu auf, der zweite Tipp träfe den neuen Knopf an derselben Stelle).
		local jetzt = os.clock()
		if jetzt - G.klickZeit < 0.3 then return end
		G.klickZeit = jetzt
		klick()
	end)
	return b
end

local function zahl(n: number): string
	local s = tostring(math.floor(n + 0.5))
	local aus = string.gsub(string.reverse(s), "(%d%d%d)", "%1.")
	aus = string.reverse(aus)
	return (string.gsub(aus, "^%.", ""))
end
G.zahl = zahl

local function zeit(sek: number): string
	return string.format("%d:%02d", math.floor(sek / 60), sek % 60)
end

-- ---------- Aufbau ----------
local gui: ScreenGui = neu("ScreenGui", { Name = "Blechduell", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 5 })
local hud: Frame = neu("Frame", { Name = "Hud", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)

-- Fadenkreuz
local kreuz: Frame = neu("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(60, 60) }, hud)
local striche: { Frame } = {}
for i, v in { { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } } do
	striche[i] = neu("Frame", { BackgroundColor3 = WEISS, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
		Size = if v[1] == 0 then UDim2.fromOffset(2, 9) else UDim2.fromOffset(9, 2), Position = UDim2.new(0.5, v[1] * 12, 0.5, v[2] * 12) }, kreuz)
end
neu("Frame", { BackgroundColor3 = WEISS, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(2, 2), Position = UDim2.fromScale(0.5, 0.5) }, kreuz)
local marker: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Text = "✕", TextSize = 30, Font = FETT, TextColor3 = WEISS, TextTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 40) }, hud)

local STRICH_RICHTUNG = { { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } }
local strichZuletzt = -1
function G.streuung(px: number)
	local r = math.floor(px + 0.5)
	if r == strichZuletzt then return end -- nur neu setzen, wenn sich das Fadenkreuz wirklich bewegt
	strichZuletzt = r
	for i, v in STRICH_RICHTUNG do
		striche[i].Position = UDim2.new(0.5, v[1] * (8 + r), 0.5, v[2] * (8 + r))
	end
end

-- Text nur setzen, wenn er sich ändert. Wichtig auf Englisch: Die Anzeige zeigt dort die Übersetzung, der deutsche Text steht im Merkmal
-- „TextDe“. Ohne diesen Vergleich würde jedes Bild der deutsche Text gesetzt und gleich wieder übersetzt (zwei Textwechsel pro Bild).
local function setze(l: TextLabel, t: string)
	if l.Text == t or l:GetAttribute("TextDe") == t then return end
	l.Text = t
end

-- Leben
local lebenKasten: Frame = neu("Frame", { BackgroundColor3 = BG, BackgroundTransparency = 0.25, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 24, 1, -24), Size = UDim2.fromOffset(280, 30) }, hud)
rund(lebenKasten, 6)
local lebenBalken: Frame = neu("Frame", { BackgroundColor3 = GRUEN, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, lebenKasten)
rund(lebenBalken, 6)
local lebenText: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "100", TextSize = 18, Font = FETT, TextColor3 = WEISS, TextStrokeTransparency = 0.5 }, lebenKasten)
glas(lebenKasten, GRUEN, 0.45)
neu("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 170, 150)), Rotation = 90 }, lebenBalken)
for _, f in { 0.25, 0.5, 0.75 } do
	neu("Frame", { BackgroundColor3 = BG, BackgroundTransparency = 0.35, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(f, 0), Size = UDim2.new(0, 2, 1, 0), ZIndex = 2 }, lebenKasten)
end
neu("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 0), Size = UDim2.new(0, 22, 1, 0), Text = "♥", TextSize = 18, Font = FETT, TextColor3 = WEISS, TextTransparency = 0.15, TextStrokeTransparency = 0.6, ZIndex = 3 }, lebenKasten)
lebenText.ZIndex = 3

-- Wenig Leben (ein Viertel oder weniger): Das ganze Bild pulsiert leicht rot, bis man wieder mehr hat oder zerstört ist –
-- der Balken unten links allein geht im Gefecht unter.
local knappBild: Frame = neu("Frame", { Name = "WenigLeben", BackgroundColor3 = Color3.fromRGB(200, 20, 20), BackgroundTransparency = 1, BorderSizePixel = 0,
	Size = UDim2.fromScale(1, 1), ZIndex = 2, Active = false }, gui)
G.knappBild = knappBild
local knappPuls: Tween? = nil
local function knapp(an: boolean)
	if an == (knappPuls ~= nil) then return end
	if knappPuls then
		knappPuls:Cancel()
		knappPuls = nil
		knappBild.BackgroundTransparency = 1
	else
		knappBild.BackgroundTransparency = 0.93
		local puls = TweenService:Create(knappBild, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.84 })
		knappPuls = puls
		puls:Play()
	end
end

local lebenHp, lebenMax, lebenPhase = -1, -1, nil :: string?
function G.leben(hp: number, max: number)
	local s = G.stand
	local phase: string? = if s then s.phase else nil
	if hp == lebenHp and max == lebenMax and phase == lebenPhase then return end -- läuft jedes Bild: nur neu setzen, wenn sich etwas geändert hat
	lebenHp, lebenMax, lebenPhase = hp, max, phase
	local f = math.clamp(hp / math.max(1, max), 0, 1)
	knapp(f > 0 and f <= 0.25 and phase == "spiel") -- nur im laufenden Match, nicht in Lobby oder Ergebnis-Bild
	lebenBalken.Size = UDim2.fromScale(f, 1)
	lebenBalken.BackgroundColor3 = if f > 0.5 then GRUEN elseif f > 0.25 then GELB else ROT
	lebenText.Text = tostring(math.ceil(hp))
end

-- Munition und Waffe
local muniKarte: Frame = neu("Frame", { Name = "MunitionKarte", BackgroundColor3 = BG, BackgroundTransparency = 0.35, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -14),
	Size = UDim2.fromOffset(250, 90), ZIndex = 0 }, hud)
rund(muniKarte, 10)
glas(muniKarte, GELB, 0.55)
neu("Frame", { BackgroundColor3 = GELB, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 12), Size = UDim2.fromOffset(4, 66) }, muniKarte)
local ladeBalken: Frame = neu("Frame", { BackgroundColor3 = BG2, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -8), Size = UDim2.new(1, -24, 0, 4), Visible = false }, muniKarte)
local ladeFuellung: Frame = neu("Frame", { BackgroundColor3 = GELB, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1) }, ladeBalken)
rund(ladeBalken, 2)
rund(ladeFuellung, 2)
local muni: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -44), Size = UDim2.fromOffset(300, 48),
	Text = "", TextSize = 44, Font = FETT, TextColor3 = WEISS, TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 0.6 }, hud)
local waffenName: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -22), Size = UDim2.fromOffset(400, 22),
	Text = "", TextSize = 16, Font = FETT, TextColor3 = GELB, TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 0.6 }, hud)
local hinweis: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 70), Size = UDim2.fromOffset(400, 26),
	Text = "", TextSize = 18, Font = FETT, TextColor3 = GELB, TextStrokeTransparency = 0.5 }, hud)

-- Ohne Figur (zerstört): Lebensanzeige leer und ein Hinweis, damit es nicht wie ein Hänger wirkt
G.touch = false -- Handy/Tablet ohne Maus: Hinweise nennen Knöpfe statt Tasten
local UIS = game:GetService("UserInputService")
-- Womit spielt man gerade? „tastatur“, „pad“ (Controller) oder „touch“ – Hinweise nennen die passende Taste
function G.eingabe(): string
	if G.touch then return "touch" end
	local ok, art = pcall(function() return UIS:GetLastInputType().Name end)
	if ok and type(art) == "string" and string.find(art, "Gamepad", 1, true) then return "pad" end
	return "tastatur"
end
G.figurZeit = 0 -- wann der Spieler zuletzt eine Figur hatte (Main.client setzt es jedes Bild)
G.totText = hinweis
-- Main.client meldet den eigenen Abschuss: wer es war (nil = man selbst oder niemand), Kopfschuss, Sekunden bis zum Wiederkommen (nil = nächste Welle/Runde)
local totWer, totKopf, totBis, totModus, totSeit = nil :: string?, false, nil :: number?, "", -99
local totGezeigt = false
function G.totVon(wer: string?, kopf: boolean, sek: number?, modus: string)
	totWer, totKopf, totModus, totSeit = wer, kopf, modus, os.clock()
	totBis = if sek and sek == sek and sek > 0 and sek < 60 then totSeit + sek else nil
end
function G.tot()
	-- zerstört: kein rotes Pulsieren mehr; die Anzeige rechnet beim nächsten Leben neu
	knapp(false)
	local s = G.stand
	if not s or s.phase ~= "spiel" or (s.modus == "kl" and s.klPhase ~= "kampf") then
		lebenHp = -1
		-- Match oder Runde vorbei, während man zerstört war: Der Hinweis bliebe sonst mit stehendem Countdown im Bild
		if totGezeigt then
			totGezeigt = false
			setze(hinweis, "")
		end
		return
	end
	if os.clock() - G.figurZeit > 12 then
		lebenHp = -1
		return
	end
	G.leben(0, 1) -- läuft jedes Bild, setzt die Anzeige aber nur beim ersten Mal (danach ist der Stand schon „0 von 1“)
	totGezeigt = true
	-- Gehört die letzte Abschuss-Meldung zu diesem Tod? (Sie kommt im selben Augenblick wie das Verschwinden der Figur, höchstens ein paar Bilder davor.)
	-- Sonst – z. B. gerade erst beigetreten – der allgemeine Hinweis. Die Regel hängt an figurZeit, das sich bis zur neuen Figur nicht ändert: kein Umkippen.
	if totSeit < G.figurZeit - 1.5 then
		setze(hinweis, "ZERSTÖRT – gleich geht es weiter")
		return
	end
	-- Alles in einer Zeile (darunter liegt das Banner). Die Zahl springt erst um, wenn die Sekunde fast voll ist: Blitz (1,1 s) zeigt gleich „1“.
	local rest = if totBis then totBis - os.clock() else nil
	setze(hinweis, (if totWer then "ZERSTÖRT von " .. totWer .. (if totKopf then " · Kopfschuss" else "") else "ZERSTÖRT") .. " – "
		.. (if rest and rest > 0.15 then "weiter in " .. math.ceil(rest - 0.15)
			elseif rest then "gleich geht es weiter"
			elseif totModus == "zm" then "weiter mit der nächsten Welle"
			elseif totModus == "kl" then "weiter in der nächsten Runde"
			else "gleich geht es weiter"))
end

local ladeStart = 0
local muniAmmo, muniMag = -1, -1
function G.munition(ammo: number, mag: number, laedt: boolean, name: string, zusatz: string?)
	muniKarte.Visible = true
	if ammo ~= muniAmmo or mag ~= muniMag then -- läuft jedes Bild: Text nur neu bauen, wenn sich die Zahl ändert
		muniAmmo, muniMag = ammo, mag
		muni.Text = ammo .. " / " .. mag
		muni.TextColor3 = if ammo == 0 then ROT else WEISS
	end
	ladeBalken.Visible = laedt
	if laedt then
		if ladeStart == 0 then ladeStart = os.clock() end
		ladeFuellung.Size = UDim2.fromScale(math.clamp((os.clock() - ladeStart) / math.max(0.3, G.ladezeit or 2), 0, 1), 1)
	else
		ladeStart = 0
	end
	setze(waffenName, name .. (if zusatz then "   " .. zusatz else ""))
	setze(hinweis, if laedt then "Nachladen …" elseif ammo == 0 then (if G.touch then "Leer – LADEN tippen" else "Leer – R zum Nachladen") else "")
end

-- Keine Waffe (Lobby, nach dem Match): Munitionskarte und Nachladebalken verschwinden
function G.keineWaffe()
	muniKarte.Visible = false
	ladeBalken.Visible = false
	ladeStart = 0
	muniAmmo, muniMag = -1, -1
	muni.Text = ""
	waffenName.Text = ""
	hinweis.Text = ""
end

-- Oben: Spielart, Uhr, Punkte
local oben: Frame = neu("Frame", { BackgroundColor3 = BG, BackgroundTransparency = 0.3, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.fromOffset(420, 52) }, hud)
rund(oben, 12)
glas(oben, GELB, 0.6)
local obenUhr: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 28), Text = "", TextSize = 22, Font = FETT, TextColor3 = WEISS }, oben)
local obenZeile: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 22), Text = "", TextSize = 15, Font = FETT, TextColor3 = GELB, RichText = true, TextTruncate = Enum.TextTruncate.AtEnd }, oben)

-- Abschuss-Liste
local feed: Frame = neu("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 16), Size = UDim2.fromOffset(380, 200) }, hud)
neu("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Right }, feed)
local feedNr = 0

local function hex(c: Color3?): string
	return "#" .. (c or WEISS):ToHex()
end

function G.abschuss(e: any)
	if G.lohn then G.lohn.kill(e) end -- Sofort-Punkte neben dem Fadenkreuz
	feedNr += 1
	local t = if e.taeter then string.format('<font color="%s">%s</font>  %s  <font color="%s">%s</font>', hex(e.tf), e.taeter, if e.kopf then "◎" else "▸", hex(e.of), e.opfer)
		else string.format('<font color="%s">%s</font> ist zerstört', hex(e.of), e.opfer)
	local z: TextLabel = neu("TextLabel", { BackgroundColor3 = BG, BackgroundTransparency = 0.35, BorderSizePixel = 0, Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, RichText = true,
		Text = "  " .. t .. "  ", TextSize = 15, Font = FETT, TextColor3 = WEISS, LayoutOrder = feedNr }, feed)
	rund(z, 5)
	neu("UIStroke", { Color = if e.taeter and e.kopf then GELB else WEISS, Thickness = 1.2, Transparency = if e.kopf then 0.35 else 0.78, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, z)
	task.delay(5, function() z:Destroy() end)
	local kinder = feed:GetChildren()
	if #kinder > 7 then
		for _, k in kinder do
			if k:IsA("TextLabel") and k.LayoutOrder <= feedNr - 6 then k:Destroy() end
		end
	end
end

-- Meldungen (Mitte oben)
local meldungen: Frame = neu("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 76), Size = UDim2.fromOffset(600, 200), ZIndex = 20 }, gui)
neu("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 5), HorizontalAlignment = Enum.HorizontalAlignment.Center }, meldungen)
local meldNr = 0
function G.meldung(t: string, gut: boolean?)
	meldNr += 1
	local z: TextLabel = neu("TextLabel", { BackgroundColor3 = if gut == false then Color3.fromRGB(90, 30, 30) else BG2, BackgroundTransparency = 0.1, BorderSizePixel = 0, Size = UDim2.fromOffset(0, 32),
		AutomaticSize = Enum.AutomaticSize.X, Text = "   " .. t .. "   ", TextSize = 17, Font = FETT, TextColor3 = if gut == false then Color3.fromRGB(255, 180, 170) else GELB, LayoutOrder = meldNr, ZIndex = 20, TextTruncate = Enum.TextTruncate.AtEnd }, meldungen)
	rund(z, 6)
	neu("UIStroke", { Color = if gut == false then Color3.fromRGB(255, 120, 110) else GELB, Thickness = 1.4, Transparency = 0.45, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, z)
	-- nie breiter als der Bildschirm (lange Texte auf kleinen Handys)
	local cam = workspace.CurrentCamera
	neu("UISizeConstraint", { MaxSize = Vector2.new(if cam and cam.ViewportSize then math.max(280, cam.ViewportSize.X - 40) else 600, 32) }, z)
	task.delay(3.5, function() z:Destroy() end)
end

-- Treffer und Schaden
-- Treffer-Summe neben dem Fadenkreuz: zählt den Schaden zusammen, solange man weiter trifft (wie im Browser-Spiel 1,4 s)
local summe: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Text = "", TextSize = 22, Font = FETT, TextColor3 = WEISS, TextStrokeTransparency = 0.4, TextTransparency = 1,
	AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5, 34, 0.5, -18), Size = UDim2.fromOffset(120, 26), TextXAlignment = Enum.TextXAlignment.Left }, hud)
-- Große Meldung unter dem Fadenkreuz: „KOPFSCHUSS“, „… zerstört“
local banner: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Text = "", TextSize = 26, Font = FETT, TextColor3 = GELB, TextStrokeTransparency = 0.3, TextTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 96), Size = UDim2.fromOffset(600, 32) }, hud)
local summeWert, summeBis, summeKrit, bannerNr = 0, 0, false, 0
G.summeText = summe
G.bannerText = banner

local bannerAus: Tween? = nil
local summeAus: Tween? = nil
function G.banner(t: string, farbe: Color3?)
	bannerNr += 1
	if bannerAus then
		bannerAus:Cancel()
		bannerAus = nil
	end
	local nr = bannerNr
	banner.Text = t
	banner.TextColor3 = farbe or GELB
	banner.TextTransparency = 0
	banner.TextSize = 32
	TweenService:Create(banner, TweenInfo.new(0.18), { TextSize = 26 }):Play()
	task.delay(1.1, function()
		if nr == bannerNr then
			bannerAus = TweenService:Create(banner, TweenInfo.new(0.4), { TextTransparency = 1 })
			bannerAus:Play()
		end
	end)
end

-- dicht = weitere Kugel desselben Schusses im selben Augenblick: zählt in der Summe mit, blitzt aber nicht noch einmal auf
function G.treffer(e: any, dicht: boolean?)
	if G.lohn then G.lohn.treffer(tonumber(e.dmg) or 0) end
	if not dicht then
		marker.TextColor3 = if e.tot then ROT elseif e.kopf then GELB else WEISS
		marker.TextTransparency = 0
		marker.TextSize = if e.tot then 40 else 30
		TweenService:Create(marker, TweenInfo.new(0.18), { TextTransparency = 1 }):Play()
	end
	local jetzt = os.clock()
	if jetzt > summeBis then
		summeWert, summeKrit = 0, false
	end
	summeWert += tonumber(e.dmg) or 0
	summeKrit = summeKrit or e.kopf == true
	summeBis = jetzt + 1.4
	local bis = summeBis
	summe.Text = tostring(math.floor(summeWert + 0.5)) .. (if summeKrit then "!" else "")
	summe.TextColor3 = if summeKrit then GELB else WEISS
	if summeAus then
		summeAus:Cancel()
		summeAus = nil
	end
	summe.TextTransparency = 0
	if not dicht then
		summe.TextSize = 28
		TweenService:Create(summe, TweenInfo.new(0.15), { TextSize = 22 }):Play()
	end
	task.delay(1.4, function()
		if bis == summeBis then
			summeAus = TweenService:Create(summe, TweenInfo.new(0.3), { TextTransparency = 1 })
			summeAus:Play()
		end
	end)
	if e.kopf and not dicht then G.banner("KOPFSCHUSS", GELB) end
end

-- Kleine Anzeige unter dem Fadenkreuz: Startschutz, geduckt
-- Rache: wer einen zuletzt zerstört hat (höchstens 2 Minuten her, nur im selben Match). Erwischt man ihn in dieser Zeit selbst
-- (auch nach anderen Abschüssen dazwischen), steht „RACHE“ im Banner.
-- Spieler werden an ihrer Kennung erkannt, Bots am Namen.
local rachId: any, rachName: string?, rachZeit = nil, nil, -999
function G.racheMerken(id: any, name: string?)
	rachId, rachName, rachZeit = id, name, os.clock()
end
function G.racheNehmen(id: any, name: string?): boolean
	local passt = os.clock() - rachZeit < 120
		and ((rachId ~= nil and id == rachId) or (rachId == nil and id == nil and rachName ~= nil and name == rachName))
	if passt then rachId, rachName = nil, nil end
	return passt
end

local zustand: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Text = "", TextSize = 15, Font = FETT, TextColor3 = Color3.fromRGB(127, 231, 255), TextStrokeTransparency = 0.5,
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 44), Size = UDim2.fromOffset(400, 20) }, hud)
G.zustandText = zustand
function G.zustand(schutz: boolean, geduckt: boolean, schild: boolean?)
	setze(zustand, if schutz then "STARTSCHUTZ – endet beim ersten Schuss" elseif schild then "Schild bereit" .. (if geduckt then " · geduckt" else "") elseif geduckt then "geduckt" else "")
end

-- Klassik: eigene Fähigkeiten (unten links) und das Fenster mit den Karten zur Auswahl
local eigene: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Text = "", TextSize = 13, Font = FETT, TextColor3 = WEISS, TextStrokeTransparency = 0.5, TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Bottom, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, -86), Size = UDim2.new(0.34, 0, 0, 80) }, hud)
G.eigeneText = eigene
-- Raketenkrieg: eigener Schrott (unten links über dem Leben) und der Hinweis zur Taste E (Mitte unten)
local schrott: TextLabel = neu("TextLabel", { Name = "Schrott", BackgroundTransparency = 1, Text = "", TextSize = 20, Font = FETT, TextColor3 = GELB, TextStrokeTransparency = 0.4, RichText = true,
	TextXAlignment = Enum.TextXAlignment.Left, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 24, 1, -62), Size = UDim2.fromOffset(420, 26) }, hud)
G.schrottText = schrott
local eHinweis: TextLabel = neu("TextLabel", { Name = "Hinweis", BackgroundTransparency = 1, Text = "", TextSize = 18, Font = FETT, TextColor3 = WEISS, TextStrokeTransparency = 0.3,
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -120), Size = UDim2.fromOffset(520, 26) }, hud)
G.hinweisText = eHinweis
function G.rkHinweis(t: string)
	if eHinweis.Text ~= t then eHinweis.Text = t end
end
local wahl: Frame = neu("Frame", { Name = "Wahl", Visible = false, BackgroundColor3 = BG, BackgroundTransparency = 0.08, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(0.92, 0, 0, 250), ZIndex = 20 }, gui)
neu("UISizeConstraint", { MaxSize = Vector2.new(820, 250) }, wahl)
rund(wahl, 12)
neu("TextButton", { Name = "MausFrei", Modal = true, Selectable = false, Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 20, AutoButtonColor = false }, wahl)
local wahlTitel: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 26), Text = "", TextSize = 18, Font = FETT, TextColor3 = GELB, ZIndex = 21 }, wahl)
local wahlReihe: Frame = neu("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 42), Size = UDim2.new(1, -24, 1, -54), ZIndex = 21 }, wahl)
neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, wahlReihe)

local rotBild: Frame = neu("Frame", { BackgroundColor3 = Color3.fromRGB(200, 20, 20), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2, Active = false }, gui)
-- Richtungsanzeige: roter Strich am Kreis um die Bildmitte zeigt, woher der Treffer kam
local woher: Frame = neu("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(240, 240), Rotation = 0 }, hud)
local woherStrich: Frame = neu("Frame", { BackgroundColor3 = ROT, BackgroundTransparency = 1, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(46, 7) }, woher)
rund(woherStrich, 3)
G.woher = woher
-- winkel: Grad im Uhrzeigersinn von „vorne“ (0 = von vorn, 90 = von rechts); nil = Richtung unbekannt
function G.schaden(winkel: number?)
	rotBild.BackgroundTransparency = 0.72
	TweenService:Create(rotBild, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
	if winkel then
		woher.Rotation = winkel
		woherStrich.BackgroundTransparency = 0.1
		TweenService:Create(woherStrich, TweenInfo.new(0.9), { BackgroundTransparency = 1 }):Play()
	end
end

-- Zielfernrohr (Scharfschützengewehr, Jagdgewehr): quadratisches Sichtfenster, schwarzer Rand, Ring, Fadenkreuz mit Punkten, Dunkelrand
local rohr: Frame = neu("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 0 }, gui) -- unter Anzeige und Schadensblitz
local SCHWARZ = Color3.new(0, 0, 0)
local fenster: Frame = neu("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 3 }, rohr)
neu("UIAspectRatioConstraint", { AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height }, fenster)
-- Seiten links und rechts vom quadratischen Fenster (füllen den Rest der Breite)
for _, l in { true, false } do
	neu("Frame", { BackgroundColor3 = SCHWARZ, BorderSizePixel = 0, AnchorPoint = Vector2.new(if l then 1 else 0, 0), Position = UDim2.new(if l then 0 else 1, 0, 0, 0), Size = UDim2.new(5, 0, 1, 0), ZIndex = 3 }, fenster)
end
-- Rundung: Ring aus dicker Linie um das Fenster (UIStroke an einem kreisrunden, durchsichtigen Rahmen)
local kreis: Frame = neu("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.98, 0.98), ZIndex = 4 }, fenster)
neu("UICorner", { CornerRadius = UDim.new(0.5, 0) }, kreis)
neu("UIStroke", { Color = SCHWARZ, Thickness = 5, Transparency = 0.05 }, kreis)
-- vier Eckstücke, die die Ecken des Quadrats außerhalb des Kreises abdunkeln (grob, aber ohne Bilddatei)
for _, e in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
	local ecke = neu("Frame", { BackgroundColor3 = SCHWARZ, BorderSizePixel = 0, AnchorPoint = Vector2.new(e[1], e[2]), Position = UDim2.fromScale(e[1], e[2]), Size = UDim2.fromScale(0.17, 0.17), BackgroundTransparency = 0.25, ZIndex = 3, Rotation = 0 }, fenster)
	neu("UICorner", { CornerRadius = UDim.new(0, 0) }, ecke)
end
-- Fadenkreuz: feine Linien mit Lücke in der Mitte, Punkte als Entfernungsmarken
for _, v in { { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } } do
	local lang = v[1] == 0
	neu("Frame", { BackgroundColor3 = SCHWARZ, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + v[1] * 0.25, 0.5 + v[2] * 0.25),
		Size = if lang then UDim2.new(0, 2, 0.46, 0) else UDim2.new(0.46, 0, 0, 2), ZIndex = 5 }, fenster)
	for k = 1, 4 do
		neu("Frame", { BackgroundColor3 = SCHWARZ, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + v[1] * k * 0.07, 0.5 + v[2] * k * 0.07), Size = UDim2.fromOffset(5, 5), ZIndex = 5 }, fenster)
	end
end
neu("Frame", { BackgroundColor3 = Color3.fromRGB(255, 70, 50), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(3, 3), ZIndex = 6 }, fenster)
-- Zielen: t = wie weit die Waffe oben ist (0 … 1); Fernrohr = Sichtfenster; sonst blendet sich das Fadenkreuz aus, der Punkt des Visiers zeigt das Ziel
function G.zielen(t: number, fernrohr: boolean)
	rohr.Visible = fernrohr
	kreuz.Visible = not fernrohr and t < 0.3
end
function G.zielfernrohr(an: boolean)
	G.zielen(if an then 1 else 0, an)
end

-- Punktetafel (Tab)
local tafel: Frame = neu("Frame", { BackgroundColor3 = BG, BackgroundTransparency = 0.12, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(460, 360), Visible = false, ZIndex = 8 }, gui)
rund(tafel)
glas(tafel, GELB, 0.5)
neu("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, tafel)
neu("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) }, tafel)

local function tafelFuellen(ziel: Frame, s: any)
	for _, k in ziel:GetChildren() do
		if k:IsA("TextLabel") then k:Destroy() end
	end
	local kopf = text(ziel, s.modusName .. " · " .. s.karte, 18, GELB)
	kopf.LayoutOrder = 0
	for i, e in s.tafel do
		local rechts = if s.modus == "gg" then "Stufe " .. math.min(e.stufe, s.stufen) .. "/" .. s.stufen elseif s.modus == "zm" then zahl(e.punkte) .. " Punkte · " .. e.k .. " Abschüsse" elseif s.modus == "kl" then e.punkte .. " Runden  (" .. e.k .. " Abschüsse)" elseif s.modus == "rk" then e.punkte .. " Punkte  (" .. e.k .. " : " .. e.t .. ")" elseif s.modus == "bz" then e.punkte .. " Punkte  (" .. e.k .. " : " .. e.t .. ")" else e.k .. " : " .. e.t
		local z = text(ziel, string.format('%d.  <font color="%s">%s</font>%s', i, hex(e.farbe), e.name, Rang.zusatz(e.uid) .. (if e.uid == spieler.UserId then "  (du)" else "")), 16, WEISS)
		z.RichText = true
		z.LayoutOrder = i
		z.ZIndex = 9
		local r: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = rechts, TextSize = 16, Font = FETT, TextColor3 = WEISS, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 9 }, z)
		r.TextTransparency = if e.lebt or s.phase ~= "spiel" then 0 else 0.5
	end
end

function G.tafelZeigen(an: boolean)
	tafel.Visible = an and G.stand ~= nil and not G.menuOffen
end

-- ---------- Menü ----------
local menu: Frame = neu("Frame", { Name = "Menue", BackgroundColor3 = BG, BackgroundTransparency = 0.04, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 18), -- etwas tiefer: Roblox-Symbole oben links (Menü, Chat) sollen den Titel nicht überdecken
	Size = UDim2.new(0.92, 0, 0.86, -12), ZIndex = 10 }, gui)
neu("UISizeConstraint", { MaxSize = Vector2.new(860, 560) }, menu)
rund(menu, 12)
neu("UIStroke", { Color = GELB, Thickness = 2, Transparency = 0.4 }, menu)
neu("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 160, 185)), Rotation = 90 }, menu)
-- Unsichtbarer Knopf: Solange das Menü offen ist, gibt Roblox den Mauszeiger frei
neu("TextButton", { Name = "MausFrei", Modal = true, Selectable = false, Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 10, AutoButtonColor = false }, menu)
local titel: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 10), Size = UDim2.new(1, -40, 0, 34), Text = "BLECHDUELL", TextSize = 28, Font = Enum.Font.FredokaOne, TextColor3 = GELB,
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 11 }, menu)
local geld: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 10), Size = UDim2.new(1, -40, 0, 34), Text = "", TextSize = 17, Font = FETT, TextColor3 = WEISS,
	TextXAlignment = Enum.TextXAlignment.Right, RichText = true, ZIndex = 11 }, menu)
local leiste: Frame = neu("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 52), Size = UDim2.new(1, -32, 0, 36), ZIndex = 11 }, menu)
neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, leiste)
local inhalt: ScrollingFrame = neu("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(16, 96), Size = UDim2.new(1, -32, 1, -112), CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 11 }, menu)
neu("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, inhalt)
neu("UIPadding", { PaddingRight = UDim.new(0, 10) }, inhalt)

local REITER = { { "spielen", "Spielen" }, { "arsenal", "Arsenal" }, { "skins", "Skins" }, { "aufgaben", "Aufgaben" }, { "pass", "Pass" }, { "kisten", "Kisten" }, { "fortschritt", "Profil" }, { "code", "Code" } }
local reiterKnopf: { [string]: TextButton } = {}
local zeichnen: () -> ()
local letzterSchluessel = ""

local function ordnung(i: Instance, nr: number)
	(i :: any).LayoutOrder = nr
	for _, k in i:GetDescendants() do
		if k:IsA("GuiObject") then k.ZIndex = 12 end
	end
	if i:IsA("GuiObject") then i.ZIndex = 12 end
end

local function zeile(nr: number, hoehe: number?): Frame
	local z: Frame = neu("Frame", { BackgroundColor3 = BG2, BackgroundTransparency = 0.2, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, hoehe or 52), LayoutOrder = nr, ZIndex = 12 }, inhalt)
	rund(z, 6)
	neu("UIStroke", { Color = WEISS, Thickness = 1, Transparency = 0.82, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, z)
	neu("Frame", { BackgroundColor3 = GELB, BackgroundTransparency = 0.35, BorderSizePixel = 0, Size = UDim2.new(0, 3, 1, -14), Position = UDim2.fromOffset(3, 7), ZIndex = 12 }, z)
	return z
end

local function eintrag(nr: number, kopf: string, unter: string, knopfText: string?, farbe: Color3?, klick: (() -> ())?, punkt: Color3?): Frame
	local z = zeile(nr)
	local x = 12
	if punkt then
		local p: Frame = neu("Frame", { BackgroundColor3 = punkt, BorderSizePixel = 0, Position = UDim2.new(0, 12, 0.5, -14), Size = UDim2.fromOffset(28, 28), ZIndex = 12 }, z)
		rund(p, 14)
		x = 50
	end
	neu("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(x, 5), Size = UDim2.new(1, -190 - x, 0, 22), Text = kopf, TextSize = 17, Font = FETT, TextColor3 = WEISS, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12, TextTruncate = Enum.TextTruncate.AtEnd }, z)
	neu("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(x, 27), Size = UDim2.new(1, -190 - x, 0, 20), Text = unter, TextSize = 13, Font = NORMAL, TextColor3 = GRAU, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12, TextTruncate = Enum.TextTruncate.AtEnd }, z)
	if knopfText then
		local b = knopf(z, knopfText, farbe, klick or function() end)
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.new(1, -10, 0.5, 0)
		b.Size = UDim2.fromOffset(160, 34)
		b.ZIndex = 13
		if not klick then
			b.AutoButtonColor = false
			b.Active = false
		end
	end
	return z
end

local function ueberschrift(nr: number, t: string): TextLabel
	local l = text(inhalt, t, 18, GELB)
	ordnung(l, nr)
	return l
end

-- Beschriftungen, die der Server jede Sekunde ändert (Restzeit, Schrott, Punkte): sie werden an Ort und Stelle aktualisiert,
-- damit das Menü nicht jede Sekunde neu gebaut wird (sonst gehen Klicks verloren)
local live: { [string]: TextLabel } = {}

local function absatz(nr: number, t: string, farbe: Color3?): TextLabel
	local l = text(inhalt, t, 15, farbe or GRAU, false)
	ordnung(l, nr)
	return l
end

local seiten: { [string]: () -> () } = {}

local bilderSeiten: any -- Seiten mit Bildern (Seiten.luau)
function seiten.spielen()
	local s = G.stand
	if not s then
		absatz(1, "Verbinde mit dem Server …")
		return
	end
	bilderSeiten.ziele(0) -- „Als Nächstes“: Freischaltung, Aufgabe, was bereitliegt
	if s.phase == "spiel" then
		ueberschrift(1, s.modusName .. " auf " .. s.karte)
		absatz(2, s.modusText)
		absatz(3, if G.touch then "Das Match läuft. Schließe das Menü mit dem Knopf unten.\nSteuerung: linker Daumen laufen · rechter Daumen schauen · FEUER, ZIELEN, LADEN und DUCKEN rechts unten" .. (if s.modus == "zm" then " · SHOP: Waffen kaufen" else "")
			else "Das Match läuft. Schließe das Menü mit M oder dem Knopf unten.\nSteuerung: WASD laufen · Maus zielen · Linksklick schießen · Rechtsklick zielen · R nachladen · Leertaste springen · Umschalt sprinten · Tab Punktetafel" .. (if s.modus == "zm" then " · B Waffen kaufen" else ""), WEISS)
		local z = zeile(4, 46)
		local b = knopf(z, "Zurück ins Match", GELB, function() G.menu(false) end)
		b.Position = UDim2.fromOffset(8, 6)
		b.Size = UDim2.fromOffset(220, 34)
		b.ZIndex = 13
		return
	end
	local e = s.ergebnis
	if s.phase == "ende" or (e and s.phase == "pause") then
		ueberschrift(1, if s.sieger then "Match vorbei – " .. s.sieger .. (if s.modus == "zm" or s.sieger == "Unentschieden" then "" else " gewinnt") else "Match vorbei")
		if e then
			local teile = {}
			for _, t in e.teile do table.insert(teile, t[1] .. "  +" .. t[2]) end
			absatz(2, table.concat(teile, "   ·   "), WEISS)
			absatz(3, if e.zaehlt then string.format("Belohnung: +%s XP   ·   +%s Coins   ·   +%s Pass-Punkte%s%s", zahl(e.xp), zahl(e.coins), zahl(e.punkte or 0),
					if (e.medaille or 0) > 0 then "   ·   Medaille: " .. FD.MEDAILLE.name[e.medaille] else "", if e.levelNach > e.levelVor then "   ·   Level " .. e.levelNach .. "!" else "")
				else "Dieses Match war zu kurz oder ohne Beteiligung – es gibt XP (+" .. zahl(e.xp) .. "), aber keine Coins.", GELB)
			local mehr = {}
			if e.kiste then table.insert(mehr, "Kiste gewonnen: " .. FD.KISTEN[e.kiste].n) end
			if (e.passStufen or 0) > 0 then table.insert(mehr, "Blech-Pass: Stufe " .. e.passStufe .. " erreicht") end
			for _, x in e.aufgaben or {} do table.insert(mehr, "Aufgabe erledigt: " .. x) end
			for _, x in e.extras or {} do table.insert(mehr, x) end
			if #mehr > 0 then absatz(4, table.concat(mehr, "\n"), GRUEN) end
		end
		-- Von der Belohnung zur Kiste: was die Coins gerade wert sind und was noch ungeöffnet herumliegt
		local p = G.profil
		if p and p.boxes and type(p.coins) == "number" then
			local offen = (p.boxes.b or 0) + (p.boxes.g or 0) + (p.boxes.m or 0) + (p.boxes.t or 0)
			local beste: string? = nil
			for _, art in { "b", "g", "m" } do
				if p.coins >= (F.kistenPreis(art, 1) or math.huge) then beste = art end
			end
			local leiste = zahl(p.coins) .. " Coins   ·   Glücksleiste " .. (tonumber(p.glueck) or 0) .. " / " .. F.GLUECK.voll
			local hin = function() G.menu(true, "kisten") end
			local z: Frame
			local gs = p.geschenk
			if type(gs) == "table" and gs.da and FD.KISTEN[gs.art] then
				z = eintrag(5, "Dein Tagesgeschenk wartet: " .. FD.KISTEN[gs.art].n, leiste, "Abholen", GELB, function()
					Aktion:FireServer("geschenk")
					hin()
				end, Bau.farbe(FD.KISTEN[gs.art].c1))
			elseif offen > 0 then
				z = eintrag(5, "Ungeöffnete Kisten: " .. offen, leiste, "Kisten öffnen", GELB, hin, GELB)
			elseif beste then
				z = eintrag(5, "Deine Coins reichen für: " .. FD.KISTEN[beste].n, leiste, "Zu den Kisten", GELB, hin, Bau.farbe(FD.KISTEN[beste].c1))
			else
				z = eintrag(5, "Bis zur Blechkiste fehlen noch Coins: " .. zahl((F.kistenPreis("b", 1) or 0) - p.coins), leiste, "Zu den Kisten", BG, hin, Bau.farbe(FD.KISTEN.b.c1))
			end
			z.Name = "KistenHinweis"
		end
	end
	if s.phase == "pause" then
		live.pause = ueberschrift(6, if s.wartet then "Stimm ab – kurz nach der ersten Stimme startet das Match:" else "Nächstes Match in " .. s.rest .. " s – stimm ab:")
		for i, w in s.wahl do
			local meine = s.meineStimme == i
			eintrag(6 + i, w.modusName .. " · " .. w.karteName, w.text, (if meine then "✓ " else "") .. (s.stimmen[i] or 0) .. " Stimme" .. (if (s.stimmen[i] or 0) == 1 then "" else "n"), if meine then GRUEN else BG, function()
				Aktion:FireServer("stimme", i)
			end)
		end
	else
		absatz(6, "Gleich geht es weiter mit der Abstimmung …")
	end
	absatz(19, if G.touch then "Steuerung: linker Daumen laufen · rechter Daumen schauen · FEUER, ZIELEN, LADEN und DUCKEN rechts unten"
		else "Steuerung: WASD laufen · Maus zielen · Linksklick schießen · Rechtsklick zielen · R nachladen · Leertaste springen · Umschalt sprinten · Tab Punktetafel · M Menü", WEISS)
	absatz(20, s.version, GRAU)
end

function seiten.fortschritt()
	local p = G.profil
	if not p then return end
	ueberschrift(1, "Level " .. p.level .. " · " .. p.rang)
	local z = zeile(2, 26)
	local f = if p.need > 0 then math.clamp(p.cur / p.need, 0, 1) else 1
	local balken: Frame = neu("Frame", { BackgroundColor3 = GELB, BorderSizePixel = 0, Size = UDim2.fromScale(f, 1), ZIndex = 12 }, z)
	rund(balken, 6)
	neu("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = if p.need > 0 then zahl(p.cur) .. " / " .. zahl(p.need) .. " XP" else "Höchstes Level", TextSize = 14, Font = FETT, TextColor3 = WEISS, TextStrokeTransparency = 0.4, ZIndex = 13 }, z)
	local st = p.st
	if (p.pr or 0) > 0 or p.prestigeGeht then
		local naechste = (p.pr or 0) + 1
		if p.prestigeGeht then
			local W = F.prestigeLohn(naechste)
			eintrag(3, "Prestige " .. naechste .. " von " .. FD.PRESTIGE.max, "Zurück auf Level 1. Dafür: " .. W.g .. " Juwelen, " .. FD.KISTEN[W.b].n .. " und ein eigener Skin. Waffen, Coins und Rang bleiben.",
				if G.prestigeFrage then "Wirklich? Nochmal" else "Prestige starten", GELB, function()
					if G.prestigeFrage then
						G.prestigeFrage = false
						Aktion:FireServer("prestige")
					else
						G.prestigeFrage = true
						zeichnen()
					end
				end)
		else
			eintrag(3, "Prestige " .. p.pr .. " von " .. FD.PRESTIGE.max, "Gesamtlevel " .. (p.gesamt or p.level) .. ". Das nächste Prestige gibt es auf Level " .. R.MAXLEVEL .. ".", nil)
		end
	end
	absatz(4, string.format("Abschüsse %s · Kopfschüsse %s · Siege %s · Matches %s · Beste Serie %s\nSchaden %s · Zombie-Abschüsse %s · Beste Zombie-Welle %s", zahl(st.kills), zahl(st.hs), zahl(st.wins), zahl(st.matches), zahl(st.bestS), zahl(st.dmg), zahl(st.zmK), zahl(st.zmBest)), WEISS)
	local fertig = 0
	for _, a in D.ERFOLGE do
		if p.ach[a.id] then fertig += 1 end
	end
	eintrag(5, "Grafik: " .. Leistung.name(), "Ruckelt es? Dann niedriger stellen. „Auto“ schaltet von selbst herunter, wenn zu wenige Bilder pro Sekunde kommen (zuletzt " .. math.floor(Leistung.bilder + 0.5) .. ").", "Ändern", BG2, function()
		Leistung.weiter()
		zeichnen()
	end)
	ueberschrift(6, "Erfolge  " .. fertig .. " / " .. #D.ERFOLGE)
	local wert = { lvl = p.gesamt or p.level }
	for i, a in D.ERFOLGE do
		local hat = p.ach[a.id] == true
		local ist = wert[a.k] or st[a.k] or 0
		eintrag(6 + i, a.n, a.d .. "   (" .. zahl(math.min(ist, a.v)) .. " / " .. zahl(a.v) .. ")", if hat then "✓ geschafft" else "+" .. zahl(a.c) .. " Coins", if hat then GRUEN else BG, nil)
	end
end

-- Tages- und Wochenaufgaben: gezählt wird am Matchende
function seiten.aufgaben()
	local p = G.profil
	if not p or not p.aufgaben then return end
	local STUFE = { "Leicht", "Mittel", "Schwer" }
	local nr = 1
	for _, woche in { false, true } do
		ueberschrift(nr, if woche then "Wochenaufgaben – neue am Montag" else "Tagesaufgaben – neue um 0 Uhr (Weltzeit)")
		for _, a in p.aufgaben do
			if a.woche == woche then
				nr += 1
				eintrag(nr, a.n, STUFE[(a.stufe or 0) + 1] .. "  ·  Belohnung: " .. a.lohn .. " + " .. zahl(a.punkte) .. " Pass-Punkte",
					if a.fertig then "✓ erledigt" else zahl(a.ist) .. " / " .. zahl(a.v), if a.fertig then GRUEN else BG, nil)
			end
		end
		nr += 1
	end
	absatz(nr + 1, "Gezählt wird am Ende eines Matches. Ein Match zählt ab " .. FD.MIN_SEK .. " Sekunden Spielzeit mit Beteiligung.")
end

-- Blech-Pass: 50 Stufen je Saison (Kalendermonat), 1.000 Pass-Punkte je Stufe. Pass-Punkte gibt es für XP, Aufgaben und aus Kisten.
function seiten.pass()
	local p = G.profil
	if not p or not p.pass then return end
	local B = p.pass
	local P0 = FD.PASS
	ueberschrift(1, "Blech-Pass · Saison " .. B.s .. " · Stufe " .. B.stufe .. " von " .. P0.stufen)
	local z = zeile(2, 26)
	local anteil = if B.stufe >= P0.stufen then 1 else (B.tok % P0.punkte) / P0.punkte
	local balken: Frame = neu("Frame", { BackgroundColor3 = GELB, BorderSizePixel = 0, Size = UDim2.fromScale(anteil, 1), ZIndex = 12 }, z)
	rund(balken, 6)
	neu("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = if B.stufe >= P0.stufen then "Höchste Stufe erreicht" else zahl(B.tok % P0.punkte) .. " / " .. zahl(P0.punkte) .. " Pass-Punkte bis Stufe " .. (B.stufe + 1),
		TextSize = 14, Font = FETT, TextColor3 = WEISS, TextStrokeTransparency = 0.4, ZIndex = 13 }, z)
	-- was bereitliegt
	local bereit = {}
	for n = 1, B.stufe do
		if not B.cf[tostring(n)] then table.insert(bereit, { "f", n }) end
		if B.own and not B.cp[tostring(n)] then table.insert(bereit, { "p", n }) end
	end
	local nr = 3
	if #bereit > 0 then
		eintrag(nr, #bereit .. " Belohnungen liegen bereit", "Mit einem Klick alles abholen", "Alles abholen", GELB, function() Aktion:FireServer("pass", "f", 0) end)
		for i, x in bereit do
			if i > 12 then break end
			nr += 1
			local r = F.passLohn(x[1], x[2])
			eintrag(nr, "Stufe " .. x[2] .. (if x[1] == "p" then " · Pass+" else " · Frei"), F.lohnText(r), "Abholen", GRUEN, function() Aktion:FireServer("pass", x[1], x[2]) end)
		end
	else
		absatz(nr, "Gerade liegt nichts bereit. Spiel Matches und erledige Aufgaben, um aufzusteigen.")
	end
	nr += 1
	ueberschrift(nr, "Die nächsten Stufen")
	for n = B.stufe + 1, math.min(P0.stufen, B.stufe + 8) do
		nr += 1
		eintrag(nr, "Stufe " .. n, "Frei: " .. F.lohnText(F.passLohn("f", n)) .. "   ·   Pass+: " .. F.lohnText(F.passLohn("p", n)), nil)
	end
	nr += 1
	ueberschrift(nr, "Schneller voran")
	if not B.own then
		eintrag(nr + 1, "Pass+ freischalten", "Zweite Reihe mit größeren Belohnungen, gilt für diese Saison", zahl(P0.preis) .. " Coins", GELB, function() Aktion:FireServer("passPlus", "coin") end)
		eintrag(nr + 2, "Pass+ freischalten", "Dasselbe mit Juwelen bezahlen", zahl(P0.juwelen) .. " Juwelen", GELB, function() Aktion:FireServer("passPlus", "gem") end)
	else
		eintrag(nr + 1, "Pass+", "Für diese Saison freigeschaltet", "✓ aktiv", GRUEN, nil)
	end
	if B.stufe < P0.stufen then
		eintrag(nr + 3, "Eine Stufe kaufen", "Springt sofort auf Stufe " .. (B.stufe + 1), zahl(P0.stufePreis) .. " Coins", BG, function() Aktion:FireServer("passStufe", "coin") end)
		eintrag(nr + 4, "Eine Stufe kaufen", "Dasselbe mit Juwelen bezahlen", zahl(P0.stufeJuwelen) .. " Juwelen", BG, function() Aktion:FireServer("passStufe", "gem") end)
	end
	absatz(nr + 5, "Bezahlt wird nur mit Coins und Juwelen, die man im Spiel verdient – nie mit echtem Geld.")
end

-- Kisten: Glücksleiste, eigene Kisten öffnen, Kisten mit Coins kaufen (einzeln, Fünferpack), Titan-Kiste, Angebote des Tages
function seiten.kisten()
	local p = G.profil
	if not p or not p.boxes then return end
	-- Tagesgeschenk: sieben Felder (eine Serie), das heutige ist hervorgehoben, abgeholte tragen einen Haken
	local gs = p.geschenk
	if type(gs) == "table" and type(gs.tag) == "number" then
		local tage = #F.TAGESKISTE
		local tag = math.clamp(gs.tag, 1, tage)
		ueberschrift(-5, "Tagesgeschenk – Tag " .. tag .. " von " .. tage)
		local zg = zeile(-4, 60)
		zg.Name = "Geschenk"
		local reihe: Frame = neu("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -20, 1, -12), ZIndex = 12 }, zg)
		neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, reihe)
		for i, art in F.TAGESKISTE do
			local T = FD.KISTEN[art]
			local fertig = i < tag or (i == tag and not gs.da)
			local heute = i == tag and gs.da
			local feld: Frame = neu("Frame", { Name = "Tag" .. i, BackgroundColor3 = Bau.farbe(T.c1), BackgroundTransparency = if heute then 0.1 elseif fertig then 0.8 else 0.55, BorderSizePixel = 0,
				Size = UDim2.new(1 / tage, -6, 1, 0), LayoutOrder = i, ZIndex = 12 }, reihe)
			rund(feld, 6)
			if heute then neu("UIStroke", { Color = GELB, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, feld) end
			neu("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 3), Size = UDim2.new(1, 0, 0, 16), Text = if fertig then "✓" else tostring(i), TextSize = 13, Font = FETT,
				TextColor3 = if fertig then GRUEN else WEISS, ZIndex = 13 }, feld):SetAttribute("Fest", true)
			local nameL: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 3, 0, 20), Size = UDim2.new(1, -6, 1, -24), Text = T.n, TextScaled = true, Font = FETT,
				TextColor3 = if fertig then GRAU else WEISS, TextTransparency = if fertig then 0.3 else 0, ZIndex = 13 }, feld)
			neu("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 7 }, nameL)
		end
		local regel = "Jeden Tag eine Kiste gratis – an Tag " .. tage .. ": " .. FD.KISTEN[F.TAGESKISTE[tage]].n .. ". Ein Tag Pause, und die Serie beginnt von vorn."
		local zeileG: Frame
		if gs.da then
			zeileG = eintrag(-3, "Heute gratis: " .. FD.KISTEN[F.TAGESKISTE[tag]].n, regel, "Abholen", GELB, function() Aktion:FireServer("geschenk") end, Bau.farbe(FD.KISTEN[F.TAGESKISTE[tag]].c1))
		else
			local morgen = F.TAGESKISTE[tag % tage + 1]
			local rest = math.max(0, tonumber(gs.rest) or 0)
			zeileG = eintrag(-3, "Morgen gratis: " .. FD.KISTEN[morgen].n, "Nächstes Geschenk in " .. math.floor(rest / 3600) .. " h " .. math.floor(rest % 3600 / 60) .. " min", "Abgeholt ✓", GRUEN, nil, Bau.farbe(FD.KISTEN[morgen].c1))
		end
		zeileG.Name = "GeschenkZeile"
	end
	-- Sammlung: wie viele Skins und Hüte aus den Kisten man schon hat, je Seltenheit (das Ziel hinter dem Kisten-Öffnen)
	if type(p.skins) == "table" then
		local folge = { "c", "u", "r", "e", "l" }
		local hatAlle, alleAlle, hat, alle = F.sammlung(function(i: number) return p.skins[tostring(i)] == true end,
			function(i: number) return type(p.huete) == "table" and p.huete[tostring(i)] == true end)
		ueberschrift(-2, if hatAlle >= alleAlle then "Sammlung vollständig – alle " .. alleAlle .. " Skins und Hüte" else "Sammlung – " .. hatAlle .. " von " .. alleAlle .. " Skins und Hüten")
		local zs = zeile(-1, 40)
		zs.Name = "Sammlung"
		local reihe: Frame = neu("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -20, 1, -12), ZIndex = 12 }, zs)
		neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, reihe)
		for nr, ra in folge do
			local S0 = P.SELTEN[ra]
			local n, von = hat[ra] or 0, alle[ra] or 0
			local farbe = Bau.farbe(S0.farbe)
			local feld: Frame = neu("Frame", { Name = "Selten_" .. ra, BackgroundColor3 = BG, BackgroundTransparency = 0.3, BorderSizePixel = 0, Size = UDim2.new(1 / #folge, -6, 1, 0), LayoutOrder = nr, ClipsDescendants = true, ZIndex = 12 }, reihe)
			rund(feld, 6)
			-- Füllung von links: Anteil der gesammelten Skins dieser Seltenheit
			local fuell: Frame = neu("Frame", { BackgroundColor3 = farbe, BackgroundTransparency = 0.45, BorderSizePixel = 0, Size = UDim2.fromScale(if von > 0 then n / von else 0, 1), ZIndex = 12 }, feld)
			rund(fuell, 6)
			local l: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 2), Size = UDim2.new(1, -8, 1, -4), Text = S0.n .. "  " .. n .. " / " .. von, TextScaled = true, Font = FETT,
				TextColor3 = WEISS, TextStrokeTransparency = 0.6, ZIndex = 13 }, feld)
			neu("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 7 }, l)
		end
		-- Sammler-Stufe: die nächste Belohnung für die Sammlung (jede genau einmal)
		local st = F.sammlerStufe(hatAlle, alleAlle, tonumber(p.sammler) or 0)
		local zeileS: Frame
		if not st then
			zeileS = eintrag(0, "Sammler-Belohnungen", #F.SAMMLER .. " von " .. #F.SAMMLER .. " Stufen abgeholt", "Fertig ✓", GRUEN, nil)
		elseif st.da then
			zeileS = eintrag(0, "Sammler-Stufe " .. st.nr .. " von " .. #F.SAMMLER .. ": " .. FD.KISTEN[st.art].n, st.ab .. " Teile gesammelt – die Belohnung wartet", "Abholen", GELB, function() Aktion:FireServer("sammler") end, Bau.farbe(FD.KISTEN[st.art].c1))
		else
			zeileS = eintrag(0, "Sammler-Stufe " .. st.nr .. " von " .. #F.SAMMLER .. ": " .. FD.KISTEN[st.art].n, "Noch " .. (st.ab - hatAlle) .. " Teile bis zur Belohnung (" .. hatAlle .. " / " .. st.ab .. ")", "Noch nicht", BG, nil, Bau.farbe(FD.KISTEN[st.art].c1))
		end
		zeileS.Name = "SammlerZeile"
	end
	local GL = F.GLUECK
	local gl = math.clamp(tonumber(p.glueck) or 0, 0, GL.voll)
	ueberschrift(1, "Glücksleiste  " .. gl .. " / " .. GL.voll)
	local z = zeile(2, 22)
	local balken: Frame = neu("Frame", { Name = "Glueck", BackgroundColor3 = Bau.farbe(P.SELTEN.e.farbe), BorderSizePixel = 0, Size = UDim2.fromScale(gl / GL.voll, 1), ZIndex = 12 }, z)
	rund(balken, 6)
	absatz(3, "Jede geöffnete Kiste füllt die Leiste (Blechkiste +" .. GL.punkte.b .. ", Große +" .. GL.punkte.g .. ", Mega +" .. GL.punkte.m .. ", Titan +" .. GL.punkte.t .. "). Ist sie voll, steckt in der Kiste zusätzlich ein episches oder legendäres Teil.", WEISS)
	ueberschrift(4, "Deine Kisten")
	local nr = 4
	for _, art in { "b", "g", "m", "t" } do
		nr += 1
		local T = FD.KISTEN[art]
		local n = p.boxes[art] or 0
		eintrag(nr, T.n, "Du hast " .. n .. "   ·   " .. T.drops .. " Plätze, " .. math.floor(T.item * 100 + 0.5) .. " % Chance auf ein Teil je Platz", if n > 0 then "Öffnen" else "Keine da", if n > 0 then GELB else BG,
			if n > 0 then function() Aktion:FireServer("kiste", art) end else nil, Bau.farbe(T.c1))
		nr += 1
		bilderSeiten.chancen(nr, art) -- die Chancen stehen immer schon vor dem Öffnen da
	end
	nr += 1
	ueberschrift(nr, "Kisten kaufen – mit Coins aus deinen Matches")
	for _, art in { "b", "g", "m" } do
		local T = FD.KISTEN[art]
		local einzel, pack = F.kistenPreis(art, 1) or 0, F.kistenPreis(art, F.PACK.n) or 0
		nr += 1
		eintrag(nr, T.n .. " kaufen und öffnen", T.drops .. " Plätze, " .. math.floor(T.item * 100 + 0.5) .. " % Chance auf ein Teil je Platz", zahl(einzel) .. " Coins", if p.coins >= einzel then GELB else BG,
			function() Aktion:FireServer("kisteJetzt", art) end, Bau.farbe(T.c1))
		nr += 1
		eintrag(nr, F.PACK.n .. " × " .. T.n, "Fünferpack: " .. math.floor(F.PACK.rabatt * 100 + 0.5) .. " % billiger (statt " .. zahl(einzel * F.PACK.n) .. ")", zahl(pack) .. " Coins", if p.coins >= pack then GELB else BG,
			function() Aktion:FireServer("kisteKauf", art, F.PACK.n) end, Bau.farbe(T.c1))
	end
	eintrag(nr + 1, FD.KISTEN.t.n, "10 Plätze, ein legendäres Teil und Juwelen sicher", zahl(FD.TITAN.gem) .. " Juwelen", GELB, function() Aktion:FireServer("titan", "gem") end, Bau.farbe(FD.KISTEN.t.c1))
	eintrag(nr + 2, FD.KISTEN.t.n, "Dasselbe mit Coins bezahlen", zahl(FD.TITAN.coin) .. " Coins", GELB, function() Aktion:FireServer("titan", "coin") end, Bau.farbe(FD.KISTEN.t.c1))
	nr += 3
	local K = G.kisteLetzte
	if K then
		ueberschrift(nr, "Aus der " .. K.name .. ":")
		for _, x in K.inhalt do
			nr += 1
			local selten = P.SELTEN[x.selten]
			absatz(nr, "•  " .. x.text .. (if selten and x.selten ~= "c" then "   (" .. selten.n .. ")" else ""), if selten and x.selten ~= "c" then Bau.farbe(selten.farbe) else WEISS)
		end
		nr += 1
	end
	ueberschrift(nr, "Angebote heute – jedes einmal pro Tag")
	for _, o in p.angebote or {} do
		nr += 1
		local preis = zahl(o.cost[2]) .. (if o.cost[1] == "gem" then " Juwelen" else " Coins")
		eintrag(nr, o.n .. "  ·  " .. o.tag, o.d .. (if o.old then "   (statt " .. zahl(o.old) .. ")" else ""), if o.gekauft then "Gekauft ✓" else preis, if o.gekauft then GRUEN else GELB,
			if o.gekauft then nil else function() Aktion:FireServer("angebot", o.id) end)
	end
	absatz(nr + 1, "In den Kisten stecken Skins und Hüte, die du noch nicht hast. Kisten gibt es auch am Matchende, im Blech-Pass, für Aufgaben und beim Aufstieg. Bezahlt wird nur mit Coins und Juwelen aus dem Spiel – nie mit echtem Geld.")
end
-- Kisten-Film: steht in Kiste.luau
G.ton = nil :: ((string, number?, number?) -> any)? -- Main.client hängt hier die Töne ein
Werk.ton = function(name: string, tempo: number?, laut: number?): any
	return if G.ton then G.ton(name, tempo, laut) else nil
end
local film: Frame, kisteFilm: (any) -> (), filmZu: () -> () = Kiste.bauen(G, gui, knopf, function(...: any) Aktion:FireServer(...) end)
G.kistenFilm = film
G.kistenTempo = 1 -- nur für Tests: kleiner = schneller
function G.kisteNeu(k: any)
	G.kisteLetzte = k
	if G.menuOffen then zeichnen() end
	kisteFilm(k)
end

function seiten.code()
	local p = G.profil
	if not p then return end
	ueberschrift(1, "Daily-Code")
	if p.level < R.DAILY_LEVEL then
		absatz(2, "Den Daily-Code gibt es ab Level " .. R.DAILY_LEVEL .. ". Er bringt jeden Tag " .. zahl(R.DAILY_COINS) .. " Coins.")
		return
	end
	if p.dailyDa then
		absatz(2, "Daily-Code eingelöst ✓  Morgen gibt es einen neuen.", GRUEN)
		return
	end
	-- Das Code-Wort selbst darf nie übersetzt werden (man tippt es ab): fester Text, nur der Rest in der gewählten Sprache
	local zeileCode = absatz(2, "", WEISS)
	zeileCode:SetAttribute("Fest", true)
	zeileCode.Text = Sprache.t("Daily-Code heute: ") .. tostring(p.daily) .. Sprache.t("   (einmal pro Tag, " .. zahl(R.DAILY_COINS) .. " Coins)")
	local z = zeile(3, 48)
	local feld: TextBox = neu("TextBox", { BackgroundColor3 = BG, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 7), Size = UDim2.new(1, -190, 0, 34), Text = "", PlaceholderText = Sprache.t("Code eingeben"), TextSize = 17, Font = FETT,
		TextColor3 = WEISS, ClearTextOnFocus = false, ZIndex = 13 }, z)
	rund(feld, 6)
	local b = knopf(z, "Einlösen", GELB, function() Aktion:FireServer("code", feld.Text) end)
	b.AnchorPoint = Vector2.new(1, 0)
	b.Position = UDim2.new(1, -8, 0, 7)
	b.Size = UDim2.fromOffset(160, 34)
	b.ZIndex = 13
end

-- Raketenkrieg, Basis-Menü (Taste B): Verteidigung, Ausbau, Raketen. Bezahlt wird mit Schrott; der Server entscheidet.
local RK_GRUND: { [string]: string } = { geld = "zu teuer", voll = "voll", platz = "kein Platz", warte = "wartet", keins = "erst bauen", aus = "–" }
function seiten.rkshop()
	local s = G.stand
	local rk = s and s.rk
	if not rk or not rk.seiten or rk.team == nil then
		ueberschrift(1, "Basis-Menü")
		absatz(2, "Nur im Raketenkrieg.")
		return
	end
	local my = rk.seiten[rk.team + 1]
	live.rk1 = ueberschrift(1, "Deine Basis – " .. zahl(rk.schrott) .. " Schrott (+" .. rk.plus .. " pro Sekunde)" .. (if rk.endspurt then " · ENDSPURT: doppelter Schrott" else ""))
	live.rk2 = absatz(2, "Kern: " .. zahl(my.hp) .. " / " .. zahl(my.mhp) .. (if my.sh > 0 then " · Schild " .. zahl(my.sh) else "") .. (if my.emp > 0 then " · EMP! Abwehr liegt " .. my.emp .. " s lahm" else ""))
	local nr = 2
	local function zeileKauf(was: number, kopf: string, unter: string, preis: number)
		nr += 1
		local grund = rk.warum[tostring(was)] or "aus"
		eintrag(nr, kopf, unter, if grund == "" or grund == "geld" then zahl(preis) .. " Schrott" else RK_GRUND[grund] or grund, if grund == "" then GELB else BG, function()
			Aktion:FireServer("rkKauf", was)
		end)
	end
	nr += 1
	ueberschrift(nr, "Verteidigung")
	for i = 1, 4 do
		local B = RD.BAUWERKE[i]
		zeileKauf(i - 1, B.n .. "  (" .. my.bau[i].n .. " von " .. B.max .. ", Stufe " .. my.bau[i].lv .. ")", B.d, B.p)
		if my.bau[i].n > 0 and my.bau[i].lv < 3 then zeileKauf(19 + i, "   ↑ " .. B.n .. " auf Stufe " .. (my.bau[i].lv + 1), "Gilt für alle Bauwerke dieser Art, auch für später gebaute.", RD.STUFEN[i].p[my.bau[i].lv]) end
	end
	zeileKauf(4, RD.BAUWERKE[5].n .. (if my.rep > 0 then "  (wieder in " .. my.rep .. " s)" else ""), RD.BAUWERKE[5].d, RD.BAUWERKE[5].p)
	nr += 1
	ueberschrift(nr, "Raketen – Ziel: Basis von Team " .. (if rk.team == 0 then "Blau" else "Rot"))
	for i, Rk in RD.RAKETEN do
		if not Rk.rb then zeileKauf(4 + i, Rk.n, Rk.d .. "  ·  Schaden " .. Rk.dmg .. ", Flugzeit " .. Rk.T .. " s", Rk.p) end
	end
end

-- Zombie-Shop (Taste B): eigenes kleines Menü über denselben Kasten
function seiten.zmshop()
	local s = G.stand
	local punkte = 0
	if s then
		for _, e in s.tafel do
			if e.uid == spieler.UserId then punkte = e.punkte end
		end
	end
	live.zm1 = ueberschrift(1, "Waffen kaufen – du hast " .. zahl(punkte) .. " Punkte")
	absatz(2, "Treffer geben 10 Punkte, Abschüsse 60 (Kopfschuss 100).")
	local preise = { glock = 500, mp5 = 1000, pump = 1250, deagle = 1500, ak47 = 1750, m4 = 2000, sniper = 2750, jagd = 3000, lmg = 3500, rpg = 5000 }
	local nr = 2
	for i, x in D.WAFFEN do
		local preis = preise[x.id]
		if preis then
			nr += 1
			eintrag(nr, x.n, x.info, zahl(preis) .. " Punkte", if punkte >= preis then GELB else BG, function()
				Aktion:FireServer("zmKauf", i)
				G.menu(false)
			end)
		end
	end
end

local letzteSeite = ""
-- Pulsierende Marke an einem Reiter: hier wartet etwas (Pass-Belohnungen, Waffe zum Leisten)
local function marke(reiter: string, t: string)
	local b = reiterKnopf[reiter]
	if not b then return end
	local m = b:FindFirstChild("Hinweis") :: TextLabel?
	if not m then
		if t == "" then return end
		local neuM: TextLabel = neu("TextLabel", { Name = "Hinweis", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 8, 0, -12), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = GRUEN,
			BorderSizePixel = 0, TextColor3 = Color3.fromRGB(20, 22, 30), TextSize = 11, Font = FETT, Text = "", ZIndex = 14 }, b)
		neuM:SetAttribute("Fest", true)
		rund(neuM, 9)
		Werk.puls(neuM)
		m = neuM
	end
	(m :: TextLabel).Visible = t ~= ""
	if t ~= "" then (m :: TextLabel).Text = t end
end
-- Kleine Marke am Reiter „Kisten“: so viele Kisten warten ungeöffnet (damit man nach dem Match sieht, dass etwas zu holen ist)
local function reiterMarke()
	if G.profil then
		local pass = Z.bereit(G.profil).pass
		marke("pass", if pass > 99 then "99+" elseif pass > 0 then tostring(pass) else "")
		local kauf = Z.kauf(G.profil)
		marke("arsenal", if kauf and kauf.jetzt then "!" else "")
	end
	local b = reiterKnopf.kisten
	if not b then return end
	local p = G.profil
	local n = 0
	if p and p.boxes then n = (p.boxes.b or 0) + (p.boxes.g or 0) + (p.boxes.m or 0) + (p.boxes.t or 0) end
	if p and type(p.geschenk) == "table" and p.geschenk.da then n += 1 end -- das Tagesgeschenk zählt wie eine wartende Kiste
	if p and type(p.skins) == "table" and type(p.sammler) == "number" then
		-- eine abholbare Sammler-Stufe ebenso
		local hat, alle = F.sammlung(function(i: number) return p.skins[tostring(i)] == true end,
			function(i: number) return type(p.huete) == "table" and p.huete[tostring(i)] == true end)
		local st = F.sammlerStufe(hat, alle, p.sammler)
		if st and st.da then n += 1 end
	end
	local m = b:FindFirstChild("Marke") :: TextLabel?
	if not m then
		if n <= 0 then return end
		local neuM: TextLabel = neu("TextLabel", { Name = "Marke", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 8, 0, -12), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = GELB,
			BorderSizePixel = 0, TextColor3 = Color3.fromRGB(20, 22, 30), TextSize = 11, Font = FETT, Text = "", ZIndex = 14 }, b)
		neuM:SetAttribute("Fest", true)
		rund(neuM, 9)
		Werk.puls(neuM)
		m = neuM
	end
	local m1 = m :: TextLabel
	m1.Visible = n > 0
	local t = if n > 99 then "99+" else tostring(n)
	if m1.Text ~= t then m1.Text = t end
end

bilderSeiten = Seiten.bauen({ G = G, menu = menu, inhalt = inhalt, senden = function(...: any) Aktion:FireServer(...) end, knopf = knopf, eintrag = eintrag, ueberschrift = ueberschrift, absatz = absatz, zeile = zeile, zahl = zahl })
seiten.arsenal, seiten.skins = bilderSeiten.arsenal, bilderSeiten.skins
G.seiten = bilderSeiten
G.lohn = Lohn.bauen(G, gui, hud, knopf)
Rang.eigen = function(): any return G.profil end
zeichnen = function()
	local p = G.profil
	if p then
		geld.Text = string.format('%sLevel %d   <font color="#ffc23a">● %s Coins</font>   <font color="#3dfcff">◆ %s</font>', if (p.pr or 0) > 0 then "Prestige " .. p.pr .. " · " else "", p.level, zahl(p.coins), zahl(p.gems))
	end
	for id, b in reiterKnopf do
		b.BackgroundColor3 = if id == G.reiter then GELB else BG2
		b.TextColor3 = if id == G.reiter then BG else WEISS
		local st = b:FindFirstChildOfClass("UIStroke")
		if st then
			st.Color = if id == G.reiter then WEISS else GRAU
			st.Transparency = if id == G.reiter then 0.1 else 0.55
			st.Thickness = if id == G.reiter then 2.2 else 1.4
		end
	end
	local y = if letzteSeite == G.reiter then inhalt.CanvasPosition else Vector2.zero
	letzteSeite = G.reiter
	bilderSeiten.vorher(G.reiter)
	for _, k in inhalt:GetChildren() do
		if k:IsA("GuiObject") then k:Destroy() end
	end
	table.clear(live)
	letzterSchluessel = ""
	local f = seiten[G.reiter]
	if f then f() end
	inhalt.CanvasPosition = y
	titel.Text = if G.reiter == "zmshop" then "ZOMBIE-SHOP" elseif G.reiter == "rkshop" then "BASIS-MENÜ (B)" else "BLECHDUELL"
	reiterMarke()
end

for i, r in REITER do
	local b = knopf(leiste, r[2], BG2, function()
		Werk.klang("klick")
		G.reiter = r[1]
		zeichnen()
	end)
	-- Acht Reiter, die Sprache und „Schließen“ teilen sich die Breite; die Schrift wird kleiner, wenn der Platz knapp ist (Handy)
	b.Size = UDim2.new(1 / (#REITER + 2), -6, 0, 34)
	b.TextScaled = true
	neu("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 8 }, b)
	neu("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, b)
	b.LayoutOrder = i
	b.ZIndex = 12
	reiterKnopf[r[1]] = b
end
-- Sprache umschalten (Deutsch ⇄ Englisch); der Knopf zeigt immer die gerade gewählte Sprache und wird selbst nie übersetzt
local sprachKnopf: TextButton
sprachKnopf = knopf(leiste, "Deutsch", BG2, function()
	G.sprache(if Text.welche() == "de" then "en" else "de", true)
end)
sprachKnopf:SetAttribute("Fest", true)
sprachKnopf.Size = UDim2.new(1 / (#REITER + 2), -6, 0, 34)
sprachKnopf.TextScaled = true
neu("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 8 }, sprachKnopf)
neu("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, sprachKnopf)
sprachKnopf.LayoutOrder = 98
sprachKnopf.ZIndex = 12
function G.sprache(s: string, merken: boolean?)
	Text.sprache(s)
	sprachKnopf.Text = if Text.welche() == "en" then "English" else "Deutsch"
	if merken then Aktion:FireServer("sprache", Text.welche()) end
	if G.menuOffen then zeichnen() end
end
Text.beobachten(gui)
Text.beobachtenKind(workspace, "Lobby") -- Schilder gibt es nur in der Lobby; schwebende Wörter im Match übersetzt Waffe.luau selbst
local zu = knopf(leiste, "× (M)", BG2, function() G.menu(false) end)
zu.Size = UDim2.new(1 / (#REITER + 2), -6, 0, 34)
zu.LayoutOrder = 99
zu.ZIndex = 12

function G.menu(an: boolean, reiter: string?)
	-- Nach dem Match bleibt das Ergebnis-Menü offen; in der Lobby (Pause) darf man es schließen und herumlaufen
	if not an and G.stand and G.stand.phase == "ende" then an = true end
	G.menuOffen = an
	if not an then filmZu() end -- die Kisten-Animation gehört zum Menü (ihr Knopf gibt die Maus frei)
	if reiter then G.reiter = reiter elseif G.reiter == "zmshop" or G.reiter == "rkshop" then G.reiter = "spielen" end
	menu.Visible = an
	hud.Visible = not an
	Werk.chat("menue", an) -- der Chat läge sonst über dem Menü
	if an then zeichnen() else bilderSeiten.zu() end
end

function G.profilNeu(p: any)
	local alt = G.profil
	G.profil = p
	G.lohn.profil(alt, p)
	if G.menuOffen then zeichnen() else reiterMarke() end
end

-- Alles, was das Menü außer den "live"-Beschriftungen aus dem Stand zeigt. Ändert sich der Schlüssel nicht, bleibt das Menü unberührt.
local function menuSchluessel(s: any, reiter: string): string
	local t: { string } = { reiter, s.phase, tostring(s.meineStimme), tostring(s.sieger), tostring(s.ergebnis ~= nil), s.version or "" }
	if reiter == "spielen" then
		for i, w in s.wahl or {} do table.insert(t, w.modusName .. w.karteName .. (s.stimmen[i] or 0)) end
	elseif reiter == "zmshop" then
		for _, e in s.tafel do
			if e.uid == spieler.UserId then table.insert(t, tostring(e.punkte >= 500) .. tostring(e.punkte >= 1000) .. tostring(e.punkte >= 1250) .. tostring(e.punkte >= 1500) .. tostring(e.punkte >= 1750) .. tostring(e.punkte >= 2000) .. tostring(e.punkte >= 2750) .. tostring(e.punkte >= 3000) .. tostring(e.punkte >= 3500) .. tostring(e.punkte >= 5000)) end
		end
	elseif reiter == "rkshop" and s.rk and s.rk.seiten and s.rk.team then
		local my = s.rk.seiten[s.rk.team + 1]
		for k, v in s.rk.warum do table.insert(t, k .. v) end
		for i = 1, 4 do table.insert(t, my.bau[i].n .. ":" .. my.bau[i].lv) end
		table.insert(t, tostring(my.rep > 0) .. tostring(my.sh > 0) .. tostring(my.emp > 0))
	end
	table.sort(t)
	return table.concat(t, "|")
end

local function liveAktualisieren(s: any)
	if live.pause then live.pause.Text = if s.wartet then "Stimm ab – kurz nach der ersten Stimme startet das Match:" else "Nächstes Match in " .. s.rest .. " s – stimm ab:" end
	local rk = s.rk
	if live.rk1 and rk and rk.seiten and rk.team then
		local my = rk.seiten[rk.team + 1]
		live.rk1.Text = "Deine Basis – " .. zahl(rk.schrott) .. " Schrott (+" .. rk.plus .. " pro Sekunde)" .. (if rk.endspurt then " · ENDSPURT: doppelter Schrott" else "")
		if live.rk2 then live.rk2.Text = "Kern: " .. zahl(my.hp) .. " / " .. zahl(my.mhp) .. (if my.sh > 0 then " · Schild " .. zahl(my.sh) else "") .. (if my.emp > 0 then " · EMP! Abwehr liegt " .. my.emp .. " s lahm" else "") end
	end
	if live.zm1 then
		for _, e in s.tafel do
			if e.uid == spieler.UserId then live.zm1.Text = "Waffen kaufen – du hast " .. zahl(e.punkte) .. " Punkte" end
		end
	end
end

-- Schlussminute: Was ist beim neuen Stand zu melden? "minute" (einmal, wenn die Uhr unter 1:00 fällt), "tick" (jede der letzten
-- 10 Sekunden) oder nichts. Nicht bei Zombies (keine Uhr) und nicht in Klassik (dort läuft die Uhr je Runde, nicht fürs Match).
function G.schluss(vor: any, s: any): string?
	if type(s) ~= "table" or type(vor) ~= "table" or s.phase ~= "spiel" or vor.phase ~= "spiel" or s.ohneUhr or s.modus == "kl" then return nil end
	local a, b = tonumber(vor.rest), tonumber(s.rest)
	if not a or not b or b >= a then return nil end
	if a > 60 and b <= 60 and b > 50 then return "minute" end
	if b <= 10 and b >= 1 then return "tick" end
	return nil
end
G.uhrText = obenUhr
local letztePhase = ""
function G.standNeu(s: any)
	local vorher = G.stand
	G.stand = s
	G.lohn.stand(vorher, s)
	-- Anzeige oben
	obenUhr.Text = if s.phase == "spiel" then (if s.ohneUhr then "Welle " .. s.runde elseif s.modus == "kl" and s.klPhase ~= "kampf" then "" else zeit(s.rest)) else ""
	-- die letzten 10 Sekunden: Uhr in Rot
	obenUhr.TextColor3 = if s.phase == "spiel" and not s.ohneUhr and type(s.rest) == "number" and s.rest <= 10 then ROT else WEISS
	G.klWahl(if s.phase == "spiel" then s.klWahl else nil, s.rest)
	eigene.Text = ""
	if s.modus == "kl" and s.phase == "spiel" and s.ups then
		local l = {}
		for _, u in P.LISTE do
			local n = s.ups[u.id]
			if n then table.insert(l, u.n .. (if n > 1 then " " .. n else "")) end
		end
		eigene.Text = table.concat(l, "  ·  ")
	end
	schrott.Text = ""
	if s.modus == "rk" and s.phase == "spiel" and s.rk and s.rk.seiten[1] then
		local a, b = s.rk.seiten[1], s.rk.seiten[2]
		local function basis(x: any): string
			return zahl(x.hp) .. (if x.sh > 0 then " +" .. zahl(x.sh) else "") .. (if x.emp > 0 then " ⚡" else "")
		end
		obenZeile.Text = string.format('<font color="%s">Rot %s</font>   –   <font color="%s">Blau %s</font>%s', D.TEAMFARBEN[1][1], basis(a), D.TEAMFARBEN[2][1], basis(b),
			(if s.rk.endspurt then "   ·   ENDSPURT" else "") .. (if s.rk.funk and s.rk.funk.o >= 0 then "   ·   Funkturm: " .. (if s.rk.funk.o == 0 then "Rot" else "Blau") else ""))
		schrott.Text = string.format('⚙ %s Schrott  <font color="#f0f4fc">+%d/s  ·  %s</font>', zahl(s.rk.schrott), s.rk.plus, ({ tastatur = "B = Basis", pad = "Steuerkreuz runter = Basis", touch = "Knopf BASIS" })[G.eingabe()])
	elseif s.modus == "tdm" then
		obenZeile.Text = string.format('<font color="%s">Rot %d</font>   –   <font color="%s">Blau %d</font>   (bis %d)', D.TEAMFARBEN[1][1], s.teams[1], D.TEAMFARBEN[2][1], s.teams[2], s.ziel)
	elseif s.modus == "zm" then
		obenZeile.Text = "Zombies übrig: " .. s.zombies
	elseif s.modus == "kl" and s.tafel[1] then
		local e = s.tafel[1]
		obenZeile.Text = "Runde " .. s.runde .. "  ·  " .. e.name .. " führt: " .. e.punkte .. " / " .. s.ziel .. (if s.klPhase == "wahl" then "  ·  Fähigkeit wählen" else "")
	elseif s.tafel[1] then
		local e = s.tafel[1]
		obenZeile.Text = if s.modus == "gg" then e.name .. " führt: Stufe " .. math.min(e.stufe, s.stufen) .. "/" .. s.stufen elseif s.modus == "bz" then e.name .. " führt: " .. e.punkte .. " / " .. s.ziel .. "  ·  ein Treffer reicht" else e.name .. " führt: " .. e.k .. " / " .. s.ziel
	else
		obenZeile.Text = s.modusName
	end
	if s.phase == "pause" then
		obenUhr.Text = if s.wartet then "LOBBY" else "Start in " .. zeit(s.rest)
		obenZeile.Text = "Tritt auf ein Portal und stimm ab"
	end
	for i, b in G.rkKnoepfe do
		-- 1 = BASIS (im Raketenkrieg) bzw. SHOP (Zombies), 2 = NUTZEN (nur Raketenkrieg)
		b.Visible = s.phase == "spiel" and (s.modus == "rk" or (i == 1 and s.modus == "zm"))
		if i == 1 then b.Text = if s.modus == "zm" then "SHOP" else "BASIS" end
	end
	if tafel.Visible then tafelFuellen(tafel, s) end
	if s.phase ~= letztePhase then
		letztePhase = s.phase
		if s.phase == "spiel" then
			G.menu(false)
		elseif s.phase == "pause" and vorher == nil then
			-- erster Blick in die Lobby: nicht mit einem Fenster zudecken, sondern kurz erklären
			G.menu(false)
			task.delay(1.5, function()
				G.meldung(if G.touch then "Willkommen in der Lobby! Geh auf ein Portal zum Abstimmen · MENÜ für Arsenal und Skins" else "Willkommen in der Lobby! Geh auf ein Portal zum Abstimmen · M öffnet das Menü", true)
			end)
		else
			G.menu(true, "spielen")
		end
	elseif G.menuOffen and (G.reiter == "spielen" or G.reiter == "zmshop" or G.reiter == "rkshop") and (not vorher or s.phase ~= "spiel" or G.reiter == "zmshop" or G.reiter == "rkshop") then
		local k = menuSchluessel(s, G.reiter)
		if k ~= letzterSchluessel then
			zeichnen()
			letzterSchluessel = k -- nach dem Zeichnen: zeichnen() setzt ihn zurück
		else
			liveAktualisieren(s)
		end
	end
end

-- Klassik: Karten mit den angebotenen Fähigkeiten (3 für den Sieger der Runde, 4 für alle anderen)
local wahlKarten: { TextButton } = {}
local wahlSchluessel = ""
function G.klWahl(liste: any, rest: number?)
	if not liste then
		wahl.Visible = false
		wahlSchluessel = ""
		return
	end
	wahl.Visible = not G.menuOffen -- das Menü liegt sonst unter dem Fähigkeiten-Fenster und lässt sich am Handy nicht schließen
	wahlTitel.Text = "WÄHLE EINE FÄHIGKEIT  ·  noch " .. tostring(rest or 0) .. " s"
	local schluessel = ""
	for _, u in liste do schluessel ..= u.id .. "," end
	if schluessel == wahlSchluessel then return end
	wahlSchluessel = schluessel
	for _, b in wahlKarten do b:Destroy() end
	wahlKarten = {}
	for i, u in liste do
		local farbe = Color3.fromHex(u.farbe)
		local b: TextButton = neu("TextButton", { Name = "Karte" .. i, Text = "", BackgroundColor3 = BG2, BorderSizePixel = 0, Size = UDim2.new(1 / #liste, -10, 1, 0), LayoutOrder = i, AutoButtonColor = true, ZIndex = 21 }, wahlReihe)
		rund(b, 10)
		neu("UIStroke", { Color = farbe, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		neu("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 8, 0, 8), Size = UDim2.new(1, -16, 0, 18), Text = SELTEN_GROSS[u.selten] or string.upper(u.selten), TextSize = 13, Font = FETT, TextColor3 = farbe, ZIndex = 22 }, b)
		neu("TextLabel", { Name = "Titel", BackgroundTransparency = 1, Position = UDim2.new(0, 8, 0, 30), Size = UDim2.new(1, -16, 0, 44), Text = u.n, TextSize = 19, Font = FETT, TextColor3 = WEISS, TextWrapped = true, ZIndex = 22 }, b)
		neu("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 8, 0, 78), Size = UDim2.new(1, -16, 1, -110), Text = u.d, TextSize = 14, Font = NORMAL, TextColor3 = WEISS, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 22 }, b)
		neu("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -6), Size = UDim2.new(1, -16, 0, 18), Text = "Stufe " .. u.stufe .. " von " .. u.max, TextSize = 13, Font = FETT, TextColor3 = GELB, ZIndex = 22 }, b)
		b.Activated:Connect(function()
			Netz.holen("Aktion"):FireServer("perk", i)
			wahl.Visible = false
		end)
		wahlKarten[i] = b
	end
end
G.wahlFenster = wahl
G.wahlKarten = function(): { TextButton }
	return wahlKarten
end

function G.tafelNeu()
	if G.stand then tafelFuellen(tafel, G.stand) end
end

-- Knöpfe für Handy und Tablet
function G.touchKnoepfe(feuer: (boolean) -> (), zielen: () -> (), laden: () -> (), menue: () -> (), ducken: (() -> ())?, basis: (() -> ())?, nutzen: (() -> ())?)
	G.touch = true
	local function rundKnopf(t: string, pos: UDim2, groesse: number): TextButton
		local b: TextButton = neu("TextButton", { Text = t, TextSize = 15, Font = FETT, TextColor3 = WEISS, BackgroundColor3 = BG, BackgroundTransparency = 0.35, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 1),
			Position = pos, Size = UDim2.fromOffset(groesse, groesse) }, hud)
		rund(b, groesse)
		neu("UIStroke", { Color = WEISS, Transparency = 0.5, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		return b
	end
	local f = rundKnopf("FEUER", UDim2.new(1, -150, 1, -90), 92)
	f.InputBegan:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.Touch then feuer(true) end
	end)
	f.InputEnded:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.Touch then feuer(false) end
	end)
	rundKnopf("ZIELEN", UDim2.new(1, -250, 1, -150), 64).Activated:Connect(function()
		zielen()
	end)
	rundKnopf("LADEN", UDim2.new(1, -250, 1, -70), 64).Activated:Connect(function()
		laden()
	end)
	if ducken then
		local d = ducken
		rundKnopf("DUCKEN", UDim2.new(1, -330, 1, -70), 64).Activated:Connect(function()
			d()
		end)
	end
	if basis and nutzen then
		-- Raketenkrieg: Basis-Menü und „Benutzen“ (Waffe kaufen, heilen) – nur dort zu sehen
		local b1, n1 = basis, nutzen
		local kb = rundKnopf("BASIS", UDim2.new(1, -16, 0, 216), 56)
		kb.Activated:Connect(function() b1() end)
		local kn = rundKnopf("NUTZEN", UDim2.new(1, -150, 1, -190), 64)
		kn.Activated:Connect(function() n1() end)
		kb.Visible, kn.Visible = false, false
		G.rkKnoepfe = { kb, kn }
	end
	local m = rundKnopf("MENÜ", UDim2.new(1, -16, 0, 150), 56)
	m.Activated:Connect(function()
		menue()
	end)
	-- links von der Knopfspalte (MENÜ/BASIS sind 56 px breit bei -16), sonst liegen sie auf kleinen Bildschirmen über der Munition
	muni.Position = UDim2.new(1, -88, 1, -250)
	waffenName.Position = UDim2.new(1, -88, 1, -228)
	muniKarte.Position = UDim2.new(1, -80, 1, -220)
end

function G.start()
	gui.Parent = spieler:WaitForChild("PlayerGui")
	Rang.start()
	G.menu(true, "spielen")
end

return G
