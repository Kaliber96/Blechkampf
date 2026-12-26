--!strict
-- Anzeige im Match (Leben, Munition, Fadenkreuz, Punkte, Abschuss-Liste) und das Menü (Spielen, Arsenal, Skins, Fortschritt, Code).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local D: any = require(RS.Shared.Daten)
local R = require(RS.Shared.Regeln)
local Laden = require(RS.Shared.ZmLaden)
local Bau = require(RS.Shared.Bau)
local Netz = require(RS.Shared.Netz)
local P: any = require(RS.Shared.PerkDaten)
local F = require(RS.Shared.Fortschritt)
local Text = require(script.Parent.Text)
local Leistung = require(script.Parent.Leistung)
local Ton = require(script.Parent.Ton)
local Hud = require(script.Parent.Hud) -- Bausteine der Anzeige im Match (Leben, Munition, Punkteband, Abschüsse) und ihre Anordnung
local Glas = require(script.Parent.Glas)
local Vollbild = require(script.Parent.Vollbild)
local Sprache = require(RS.Shared.Sprache)
local Z = require(RS.Shared.Ziele)
local Werk = require(script.Parent.Werk)
local Buehne = require(script.Parent.Buehne)
local Seiten = require(script.Parent.Seiten)
local Wahlfeld = require(script.Parent.Wahlfeld)
local Lohn = require(script.Parent.Lohn)
local Kiste = require(script.Parent.Kiste)
local Truhen = require(RS.Shared.Truhen)
local Truhenfilm = require(script.Parent.Truhenfilm)
local Rang = require(script.Parent.Rang)
local PerkBild = require(script.Parent.PerkBild)
local FD: any = F.D

local G = {}
-- string.upper kennt keine Umlaute: die Seltenheiten der Fähigkeiten deshalb von Hand
local SELTEN_GROSS: { [string]: string } = { ["Gewöhnlich"] = "GEWÖHNLICH", ["Ungewöhnlich"] = "UNGEWÖHNLICH", ["Legendär"] = "LEGENDÄR" }
local Aktion = Netz.holen("Aktion")
local spieler = Players.LocalPlayer

local BG = Color3.fromRGB(18, 23, 34)
local BG2 = Color3.fromRGB(32, 40, 58)
local AKZENT = Glas.AKZENT
local WEISS = Color3.fromRGB(240, 244, 252)
local GRAU = Color3.fromRGB(184, 195, 216) -- heller als bis R-3.2: Es steht jetzt auf durchsichtigem Glas
local ROT = Color3.fromRGB(255, 90, 78)
local GRUEN = Color3.fromRGB(110, 226, 110)
local FETT = Enum.Font.GothamBold
local NORMAL = Enum.Font.GothamMedium

G.sprachwahl = require(script.Parent.Sprachwahl)
G.kaufkarte = require(script.Parent.Kaufkarte) -- Karte „Pass+ für immer“ auf der Pass-Seite
G.laden = require(script.Parent.Laden) -- Seite „Laden“: alles andere gegen Robux
G.verkauf = require(RS.Shared.Verkauf)
G.kaufOffen = false :: boolean -- das Kauffenster von Roblox ist gerade offen
G.profil = nil :: any
G.lohn = nil :: any -- Belohnungs-Anzeigen (Lohn.luau), am Ende dieser Datei eingehängt
G.klickZeit = -1 -- wann zuletzt ein Menü-Knopf gedrückt wurde (Schutz gegen Doppeltipps)
G.kisteLetzte = nil :: any
G.prestigeFrage = false :: boolean
G.kaufFrage = nil :: string? -- bei diesem teuren Kauf steht gerade „Wirklich? Nochmal“ (teuer in Gui.luau)
G.stand = nil :: any
G.waffe = nil :: any
G.menuOffen = true
G.gestenOffen = false -- Gesten-Leiste (GestenLeiste.luau)
G.ladezeit = 2 :: number? -- Dauer des Nachladens der gehaltenen Waffe (für den Balken)
G.rkKnoepfe = {} :: { TextButton }
G.wahlNeu = nil :: ((s: any) -> ())? -- bringt die Kacheln der Abstimmung auf den neuen Stand (Wahlfeld.luau)
-- Bringt diese Spielart eine offene Aufgabe voran? (Abstimmung im Menü und Schild am Portal) Die von heute gehen vor: Seit alle sieben Portale immer da
-- sind, hinge das Schild sonst an der halben Halle. Erst wenn heute keine mehr zu einer Spielart gehört, zählen die der Woche.
function G.passtZurAufgabe(modus: any): boolean
	local heute, woche = false, false
	for _, a in (G.profil and G.profil.aufgaben) or {} do
		if a.modus == nil or a.fertig then continue end
		if not a.woche then
			if a.modus == modus then return true end
			heute = true
		elseif a.modus == modus then
			woche = true
		end
	end
	return woche and not heute
end
G.startKarte = nil :: ((Instance, number) -> ())? -- Karte „Serie & erste Schritte“ (Einstieg.luau hängt sie ein)
G.reiter = "spielen"
G.geschenkVorn = nil :: boolean? -- Seite „Kisten“: steht das Tagesgeschenk über dem Shop? (gilt, bis man die Seite neu öffnet)
G.kistenVorn = nil :: { [string]: boolean }? -- ebenso: Diese Kisten lagen beim Öffnen der Seite bereit und stehen über dem Shop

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
		TextStrokeColor3 = BG, TextStrokeTransparency = if farbe == AKZENT then 0.3 else 1, -- Rot braucht auf hellem Grund hinter dem Glas einen dunklen Umriss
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
	local klar = farbe == nil or farbe == BG or farbe == BG2 -- ohne eigene Farbe: klares Glas
	local b: TextButton = neu("TextButton", {
		Text = t, TextSize = 16, Font = FETT, TextColor3 = if farbe == GRUEN then BG else WEISS, BackgroundColor3 = if klar then WEISS else farbe, BackgroundTransparency = if klar then Glas.KNOPF else 0.08,
		Size = UDim2.new(0, 150, 0, 34), AutoButtonColor = true, BorderSizePixel = 0,
	}, eltern)
	rund(b, 11)
	if klar then -- kein Farbverlauf: er färbte auch die Schrift grau
		neu("UIStroke", { Color = WEISS, Thickness = 1.4, Transparency = 0.68, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	else
		glas(b, (farbe :: Color3):Lerp(WEISS, 0.5), 0.55)
	end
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
local gui: ScreenGui = neu("ScreenGui", { AutoLocalize = false, Name = "Blechduell", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 5 })
local hud: Frame = neu("Frame", { Name = "Hud", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)

-- Fadenkreuz
-- Es hat eine eigene Oberfläche: Beim Schießen bewegt es sich in jedem Bild, und Roblox rechnet dann immer die ganze Oberfläche neu, in der es liegt
local kreuzGui: ScreenGui = neu("ScreenGui", { AutoLocalize = false, Name = "BlechduellKreuz", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 5 })
local kreuz: Frame = neu("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(60, 60) }, kreuzGui)
Vollbild.mitte(kreuz)
local striche: { Frame } = {}
for i, v in { { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } } do
	striche[i] = neu("Frame", { BackgroundColor3 = WEISS, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
		Size = if v[1] == 0 then UDim2.fromOffset(2, 9) else UDim2.fromOffset(9, 2), Position = UDim2.new(0.5, v[1] * 12, 0.5, v[2] * 12) }, kreuz)
	neu("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 0.45 }, striche[i]) -- dunkler Rand: auch vor weißen Wänden zu sehen
end
neu("Frame", { BackgroundColor3 = WEISS, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(2, 2), Position = UDim2.fromScale(0.5, 0.5) }, kreuz)

-- Graue Striche: Der Gegner im Fadenkreuz ist außer Reichweite der Waffe (Waffe.zuFern)
local kreuzGrau = false
function G.kreuzFern(fern: boolean)
	if fern == kreuzGrau then return end
	kreuzGrau = fern
	for _, s in striche do s.BackgroundColor3 = if fern then Color3.fromRGB(128, 134, 144) else WEISS end
end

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

-- Text nur setzen, wenn er sich ändert. Wichtig in anderen Sprachen: Die Anzeige zeigt dort die Übersetzung, der deutsche Text steht im Merkmal
-- „TextDe“. Ohne diesen Vergleich würde jedes Bild der deutsche Text gesetzt und gleich wieder übersetzt (zwei Textwechsel pro Bild).
local function setze(l: TextLabel, t: string)
	if l.Text == t or l:GetAttribute("TextDe") == t then return end
	l.Text = t
end
-- Schrift, die kleiner wird, wenn der Platz (Handy) nicht reicht
local function passend(l: TextLabel, gross: number)
	l.TextScaled = true
	neu("UITextSizeConstraint", { MaxTextSize = gross, MinTextSize = 9 }, l)
end

-- Leben, Munition, Punkteband, Abschuss-Liste, Schadensrichtung
Hud.bauen(hud)

-- Rot nur an den Bildrändern: Die Mitte bleibt frei, damit man weiter zielen kann. Die senkrechte Hälfte folgt der Durchsicht der waagerechten.
local function nurRand(f: Frame)
	local leer = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.24, 1), NumberSequenceKeypoint.new(0.76, 1), NumberSequenceKeypoint.new(1, 0) })
	neu("UIGradient", { Transparency = leer }, f)
	local quer: Frame = neu("Frame", { Name = "Quer", BackgroundColor3 = f.BackgroundColor3, BackgroundTransparency = f.BackgroundTransparency, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = f.ZIndex, Active = false }, f)
	neu("UIGradient", { Transparency = leer, Rotation = 90 }, quer)
	f:GetPropertyChangedSignal("BackgroundTransparency"):Connect(function() quer.BackgroundTransparency = f.BackgroundTransparency end)
end

-- Wenig Leben (ein Viertel oder weniger): Die Bildränder pulsieren rot, bis man wieder mehr hat oder zerstört ist –
-- der Balken unten links allein geht im Gefecht unter.
local knappBild: Frame = neu("Frame", { Name = "WenigLeben", BackgroundColor3 = Color3.fromRGB(200, 20, 20), BackgroundTransparency = 1, BorderSizePixel = 0,
	Size = UDim2.fromScale(1, 1), ZIndex = 0, Active = false }, gui)
G.knappBild = knappBild
nurRand(knappBild)
Vollbild.flaeche(knappBild)
local knappPuls: Tween? = nil
local function knapp(an: boolean)
	if an == (knappPuls ~= nil) then return end
	if knappPuls then
		knappPuls:Cancel()
		knappPuls = nil
		knappBild.BackgroundTransparency = 1
	else
		knappBild.BackgroundTransparency = 0.8
		local puls = TweenService:Create(knappBild, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.5 })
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
	Hud.leben(hp, max)
end

local hinweis: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 70), Size = UDim2.fromOffset(400, 26),
	Text = "", TextSize = 18, Font = FETT, TextColor3 = AKZENT, TextStrokeTransparency = 0.5 }, hud)
passend(hinweis, 18)
-- Zerstört: eine Tafel aus dunklem Glas, so breit wie der Text. Am unteren Rand läuft ein Balken bis zum Wiederkommen ab
local todTafel: Frame = neu("Frame", { Name = "Zerstoert", AnchorPoint = Vector2.new(0.5, 0.5), Position = hinweis.Position, Size = UDim2.fromOffset(0, 38), AutomaticSize = Enum.AutomaticSize.X, Visible = false }, hud)
Glas.tafel(todTafel, 10, AKZENT, 0.24)
neu("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, todTafel)
local todText: TextLabel = neu("TextLabel", { Name = "Text", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, -5), Text = "", TextSize = 18, Font = FETT, TextColor3 = WEISS }, todTafel)
neu("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 9 }, todText) -- gilt nur am Handy und Tablet (dort TextScaled)
local todRest: Frame = neu("Frame", { Name = "Rest", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = AKZENT, BorderSizePixel = 0, Visible = false }, todTafel)
neu("UICorner", { CornerRadius = UDim.new(1, 0) }, todRest)
-- t = "" nimmt die Tafel weg; rest = Anteil der Wartezeit, der noch übrig ist (nil = ohne Uhr: nächste Welle oder Runde)
local function todZeigen(t: string, rest: number?)
	if t == "" and not todTafel.Visible then return end
	Hud.zeile("tod", t ~= "" and Hud.texteEng)
	setze(todText, t)
	todTafel.Visible = t ~= ""
	todRest.Visible = rest ~= nil
	if rest then todRest.Size = UDim2.new(math.clamp(rest, 0, 1), 0, 0, 3) end
end

-- Ohne Figur (zerstört): Lebensanzeige leer und ein Hinweis, damit es nicht wie ein Hänger wirkt
G.bildHoch, G.bildBreit = 720, 1280 -- Größe des Bildschirms (G.anordnen)
G.waffeWi = nil :: number? -- Nummer der Waffe in der Hand (setzt Main.client)
G.touch = false -- Handy/Tablet ohne Maus: Hinweise nennen Knöpfe statt Tasten
local UIS = game:GetService("UserInputService")
-- Womit spielt man gerade? „tastatur“, „pad“ (Controller) oder „touch“ – Hinweise nennen die passende Taste
function G.eingabe(): string
	local ok, art = pcall(function() return UIS:GetLastInputType().Name end)
	if ok and type(art) == "string" and string.find(art, "Gamepad", 1, true) then return "pad" end -- auch am Handy: Dort lässt sich ein Controller verbinden
	if G.touch then return "touch" end
	if UIS.GamepadEnabled and not UIS.KeyboardEnabled then return "pad" end -- Konsole: noch nichts gedrückt
	return "tastatur"
end
G.figurZeit = 0 -- wann der Spieler zuletzt eine Figur hatte (Main.client setzt es jedes Bild)
G.totText = todText
G.totTafel = todTafel
-- Main.client meldet den eigenen Abschuss: wer es war (nil = man selbst oder niemand), Kopfschuss, Sekunden bis zum Wiederkommen (nil = nächste Welle/Runde)
local totWer, totKopf, totBis, totModus, totSeit = nil :: string?, false, nil :: number?, "", -99
local totSek = 1 -- ganze Wartezeit
local totGezeigt = false
function G.totVon(wer: string?, kopf: boolean, sek: number?, modus: string)
	totWer, totKopf, totModus, totSeit = wer, kopf, modus, os.clock()
	totBis = if sek and sek == sek and sek > 0 and sek < 60 then totSeit + sek else nil
	totSek = if totBis then totBis - totSeit else 1
end
function G.tot()
	-- zerstört: kein rotes Pulsieren mehr; die Anzeige rechnet beim nächsten Leben neu
	knapp(false)
	G.zustand(false, false) -- „geduckt“ und „Schild bereit“ gehören zur Figur: Ohne sie bliebe die Zeile bis zum nächsten Leben stehen
	local s = G.stand
	if not s or s.phase ~= "spiel" or (s.modus == "kl" and s.klPhase ~= "kampf") then
		lebenHp = -1
		-- Match oder Runde vorbei, während man zerstört war: Der Hinweis bliebe sonst mit stehendem Countdown im Bild
		if totGezeigt then
			totGezeigt = false
			todZeigen("")
		end
		return
	end
	if os.clock() - G.figurZeit > math.max(12, (totBis or 0) - totSeit + 2) then -- bei Zombies läuft der Countdown 30 s
		lebenHp = -1
		return
	end
	G.leben(0, 1) -- läuft jedes Bild, setzt die Anzeige aber nur beim ersten Mal (danach ist der Stand schon „0 von 1“)
	totGezeigt = true
	setze(hinweis, "") -- „Nachladen …“ gehört zum alten Leben
	if (G :: any).wahlFenster.Visible and G.bildHoch < 900 then
		todZeigen("") -- Klassik: Hier liegen schon die Karten zur Wahl darüber
		return
	end
	-- Gehört die letzte Abschuss-Meldung zu diesem Tod? (Sie kommt im selben Augenblick wie das Verschwinden der Figur, höchstens ein paar Bilder davor.)
	-- Sonst – z. B. gerade erst beigetreten – der allgemeine Hinweis. Die Regel hängt an figurZeit, das sich bis zur neuen Figur nicht ändert: kein Umkippen.
	if totSeit < G.figurZeit - 1.5 then
		todZeigen("ZERSTÖRT – gleich geht es weiter")
		return
	end
	-- Alles in einer Zeile (darunter liegt das Banner). Die Zahl springt erst um, wenn die Sekunde fast voll ist: Blitz (1,1 s) zeigt gleich „1“.
	local rest = if totBis then totBis - os.clock() else nil
	todZeigen((if totWer then "ZERSTÖRT von " .. totWer .. (if totKopf then " · Kopfschuss" else "") else "ZERSTÖRT") .. " – "
		.. (if rest and rest > 0.15 then "weiter in " .. math.ceil(rest - 0.15)
			elseif rest then "gleich geht es weiter"
			elseif totModus == "zm" then "weiter mit der nächsten Welle"
			elseif totModus == "kl" then "weiter in der nächsten Runde"
			else "gleich geht es weiter"), if rest then rest / totSek else nil)
end

local ladeStart = 0
function G.munition(ammo: number, mag: number, laedt: boolean, name: string, zusatz: string?, art: string?)
	todZeigen("")
	Hud.munition(ammo, mag, name .. (if zusatz then "   " .. zusatz else ""), art)
	if laedt then
		if ladeStart == 0 then ladeStart = os.clock() end
		Hud.laden((os.clock() - ladeStart) / math.max(0.3, G.ladezeit or 2))
	else
		ladeStart = 0
		Hud.laden(nil)
	end
	setze(hinweis, if laedt then "Nachladen …" elseif ammo == 0 then ({ touch = "Leer – LADEN tippen", pad = "Leer – X zum Nachladen", tastatur = "Leer – R zum Nachladen" })[G.eingabe()] else "")
end

-- Keine Waffe (Lobby, nach dem Match): Munitionskarte und Nachladebalken verschwinden
function G.keineWaffe()
	Hud.keineWaffe()
	ladeStart = 0
	hinweis.Text = ""
	todZeigen("")
	G.zustand(false, false)
end

local function hex(c: Color3?): string
	return "#" .. Hud.lesbar(c):ToHex()
end

function G.abschuss(e: any, ich: number?)
	if G.lohn then G.lohn.kill(e) end -- Sofort-Punkte neben dem Fadenkreuz
	Hud.abschuss(e, ich or 0)
end

-- Meldungen (Mitte oben)
local meldungLegen: () -> () = function() end
local meldungen: Frame = neu("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 76), Size = UDim2.fromOffset(600, 200), ZIndex = 20 }, gui)
neu("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 5), HorizontalAlignment = Enum.HorizontalAlignment.Center }, meldungen)
local meldNr = 0
-- Handy, im Match: Meldungen stehen dort, wo gerade frei ist – nie auf einem Knopf, einer Leiste, der Ansage oder den Tafeln darunter (Hud.frei)
function G.meldungenFrei(): boolean
	return Hud.handy and not Hud.menuAuf and Hud.wahlUnten == nil and G.stand ~= nil and G.stand.phase == "spiel"
end
local MELD_LUFT = 4
-- Schriftgröße, Breite und Höhe einer Meldung in einer Lücke der Breite b (nil = passt nicht lesbar)
local function meldMass(t: string, b: number, gross: number, klein: number, zeilen: number): (number?, number, number)
	for z = 1, zeilen do -- lieber eine Zeile in etwas kleinerer Schrift als zwei
		for g = gross, klein, -1 do
			local lang = Sprache.breite(t) * 0.6 * g
			local n = math.ceil(lang / (b - 24) * 1.12 - 0.12) -- beim Umbrechen bleibt am Zeilenende Platz übrig
			if n <= z then return g, if n <= 1 then lang + 26 else b, math.ceil(n * g * 1.15) + 9 end
		end
	end
	return nil, 0, 0
end
local meldOben, meldUhr = 112, false -- wo sie zuletzt lagen
G.punkteZu = false
local function punkteWeg(weg: boolean)
	weg = weg or G.punkteZu or Hud.punkteZu
	if G.summeText.Visible == not weg then return end
	G.summeText.Visible = not weg
	if G.lohn then
		for _, p in G.lohn.punkte do p.l.Visible = not weg end
	end
end
local meldListe: UIListLayout = meldungen:FindFirstChildOfClass("UIListLayout") :: UIListLayout
meldungLegen = function()
	if not G.meldungenFrei() then
		Hud.zeile("meldung", false)
		punkteWeg(false)
		return
	end
	local l: { TextLabel } = {}
	for _, x in meldungen:GetChildren() do
		if x:IsA("TextLabel") then table.insert(l, x) end
	end
	if #l == 0 then
		Hud.zeile("meldung", false)
		punkteWeg(false)
		meldOben = 112
		return
	end
	if not meldUhr then -- solange eine da ist, öfter nachsehen: Texte und Tafeln kommen und gehen
		meldUhr = true
		task.delay(0.25, function()
			meldUhr = false
			if G.meldungenFrei() then meldungLegen() end
		end)
	end
	table.sort(l, function(a: TextLabel, b: TextLabel) return a.LayoutOrder < b.LayoutOrder end)
	local texte: { [TextLabel]: string } = {}
	for _, x in l do texte[x] = Sprache.t(tostring(x:GetAttribute("Satz") or "")) end
	local function legen(oben: number, links: number, rechts: number, masse: { { number } })
		meldungen.Position, meldungen.Size = UDim2.fromOffset(math.floor((links + rechts) / 2), oben), UDim2.fromOffset(rechts - links, 70)
		for i, x in l do
			local m = masse[i]
			x.AutomaticSize, x.TextWrapped, x.TextScaled = Enum.AutomaticSize.None, true, true
			x.Size = UDim2.fromOffset(m[2], m[3])
			local c, k = x:FindFirstChildOfClass("UITextSizeConstraint"), x:FindFirstChildOfClass("UISizeConstraint")
			if not c then c = neu("UITextSizeConstraint", { MinTextSize = 9 }, x) end
			(c :: UITextSizeConstraint).MinTextSize, (c :: UITextSizeConstraint).MaxTextSize = 9, m[1]
			if k then k:Destroy() end
			if not x:FindFirstChildOfClass("UIPadding") then
				neu("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) }, x)
				x.Text = x:GetAttribute("Satz") :: string
			end
		end
	end
	local function versuch(oben: number, gross: number, klein: number, zeilen: number, tiefe: number): boolean
		local links, rechts = Hud.frei(oben, oben + 26, 5)
		for _ = 1, 3 do -- höher heißt vielleicht schmaler: noch einmal messen
			local b = math.min(420, rechts - links)
			if b < 150 then return false end
			local hoch, breit, masse = 0, 0, {}
			for i, x in l do
				local g, w, h = meldMass(texte[x], b, gross, klein, zeilen)
				if not g then return false end
				masse[i] = { g, w, h }
				hoch += h + (if i > 1 then MELD_LUFT else 0)
				breit = math.max(breit, w)
			end
			if oben + hoch > tiefe then return false end
			local l2, r2 = Hud.frei(oben, oben + hoch, 5)
			if r2 - l2 >= breit then
				local m = Hud.mitteIn(l2, r2, breit)
				legen(oben, m - breit / 2, m + breit / 2, masse)
				meldOben = oben
				return true
			end
			links, rechts = l2, r2
		end
		return false
	end
	meldListe.Padding = UDim.new(0, MELD_LUFT)
	local halb = G.bildHoch / 2
	local orte = { meldOben, 112, 106, 84, 58 }
	for y = 88, halb + 44, 6 do table.insert(orte, y) end
	-- Am Handy stehen Schaden und XP links unter dem Fadenkreuz; tiefer rücken Meldungen nur, wenn es anders nicht geht
	local bis = halb + 10
	while true do
		for nr, art in { { 14, 12, 2, bis }, { 12, 10, 3, bis }, { 13, 10, 3, halb + 90 } } do
			for _, y in orte do
				if versuch(y, art[1], art[2], art[3], art[4]) then
					punkteWeg(nr == 3)
					Hud.zeile("meldung", false)
					return
				end
			end
		end
		if #l == 1 then break end
		-- Alle zusammen passen nicht: Die älteste geht, Warnungen (rot) aber zuletzt
		local weg = 1
		for i = 1, #l - 1 do
			if not l[i]:GetAttribute("Warnung") then
				weg = i
				break
			end
		end
		l[weg]:Destroy()
		table.remove(l, weg)
	end
	-- nirgends Platz: die Zeile unter dem Punktestand
	local ort, mass = Hud.zeileMass()
	local g, w = meldMass(texte[l[1]], mass.X.Offset, 13, 9, if Hud.ZEILE_HOCH >= 22 then 2 else 1)
	legen(ort.Y.Offset, (G.bildBreit - mass.X.Offset) / 2, (G.bildBreit + mass.X.Offset) / 2, { { math.min(g or 9, 13), if g then w else mass.X.Offset, mass.Y.Offset } })
	Hud.zeile("meldung", true)
end
table.insert(Hud.beiPlatz, function() meldungLegen() end)
function G.meldung(t: string, gut: boolean?)
	meldNr += 1
	local z: TextLabel = neu("TextLabel", { Size = UDim2.fromOffset(0, 32),
		AutomaticSize = Enum.AutomaticSize.X, Text = "    " .. t .. "    ", TextSize = 16, Font = FETT, TextColor3 = if gut == false then Color3.fromRGB(255, 190, 180) else WEISS, LayoutOrder = meldNr, ZIndex = 20, TextTruncate = Enum.TextTruncate.AtEnd }, meldungen)
	z:SetAttribute("Satz", t)
	if gut == false then z:SetAttribute("Warnung", true) end
	Glas.tafel(z, 16, if gut == false then Color3.fromRGB(255, 120, 110) else AKZENT, 0.18)
	if gut == false then z.BackgroundColor3 = Color3.fromRGB(96, 28, 32) end
	-- nie breiter als der Bildschirm (lange Texte auf kleinen Handys)
	local cam = workspace.CurrentCamera
	-- Auf kleinen Bildern dürfen lange Texte zwei Zeilen haben, statt winzig zu werden
	local platz = if cam and cam.ViewportSize then math.max(280, cam.ViewportSize.X - 40) else 600
	local eineZeile = Hud.wahlUnten ~= nil -- unter den Fähigkeiten-Karten: nur eine Zeile, die neueste zählt
	if eineZeile then
		z.Size = UDim2.fromOffset(0, 26)
		for _, x in meldungen:GetChildren() do
			if x:IsA("TextLabel") and x ~= z then x:Destroy() end
		end
	end
	if Hud.wahlTief then -- unter dem Kartenfenster am PC: höchstens drei, darunter liegt der XP-Balken
		local da: { TextLabel } = {}
		for _, x in meldungen:GetChildren() do
			if x:IsA("TextLabel") then table.insert(da, x) end
		end
		table.sort(da, function(a: TextLabel, b: TextLabel) return a.LayoutOrder < b.LayoutOrder end)
		for i = 1, #da - 3 do da[i]:Destroy() end
	end
	if Hud.klein and Sprache.breite(Sprache.t(t)) * 9.4 + 40 > platz then
		z.AutomaticSize = Enum.AutomaticSize.None
		z.Size = UDim2.fromOffset(platz, if eineZeile then 26 else 48)
		z.TextWrapped = true
		z.TextScaled = true
		neu("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = if eineZeile then 9 else 12 }, z)
	end
	neu("UISizeConstraint", { MaxSize = Vector2.new(platz, if z.TextWrapped then 48 else 32) }, z)
	if G.meldungenFrei() then meldungLegen() end
	if G.lohn then G.lohn.zielNeu() end -- am Handy macht die Karte „Als Nächstes“ so lange Platz
	task.delay(math.clamp(#t * 0.065, 3.5, 8), function() -- lange Texte brauchen länger zum Lesen
		z:Destroy()
		if G.meldungenFrei() then meldungLegen() end
		if G.lohn then G.lohn.zielNeu() end
	end)
end

-- Treffer und Schaden
-- Treffer-Summe neben dem Fadenkreuz: zählt den Schaden zusammen, solange man weiter trifft (wie im Browser-Spiel 1,4 s)
local summe: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Text = "", TextSize = 22, Font = FETT, TextColor3 = WEISS, TextStrokeTransparency = 0.4, TextTransparency = 1,
	AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5, 34, 0.5, -18), Size = UDim2.fromOffset(120, 26), TextXAlignment = Enum.TextXAlignment.Left }, hud)
-- Große Meldung unter dem Fadenkreuz: „KOPFSCHUSS“, „… zerstört“
local banner: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Text = "", TextSize = 26, Font = FETT, TextColor3 = AKZENT, TextStrokeTransparency = 0.3, TextTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 96), Size = UDim2.fromOffset(600, 32) }, hud)
passend(banner, 26)
local bannerGross: UIScale = neu("UIScale", { Scale = 1 }, banner)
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
	banner.TextColor3 = farbe or AKZENT
	banner.TextTransparency = 0
	bannerGross.Scale = 1.3
	TweenService:Create(bannerGross, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(1.1, function()
		if nr == bannerNr then
			bannerAus = TweenService:Create(banner, TweenInfo.new(0.4), { TextTransparency = 1 })
			bannerAus:Play()
		end
	end)
end

-- dicht = weitere Kugel desselben Schusses im selben Augenblick: zählt in der Summe mit, blitzt aber nicht noch einmal auf
function G.treffer(e: any, dicht: boolean?)
	if G.lohn then G.lohn.treffer(tonumber(e.dmg) or 0, e) end
	local jetzt = os.clock()
	if jetzt > summeBis then
		summeWert, summeKrit = 0, false
	end
	summeWert += tonumber(e.dmg) or 0
	summeKrit = summeKrit or e.kopf == true
	summeBis = jetzt + 1.4
	local bis = summeBis
	summe.Text = tostring(math.floor(summeWert + 0.5)) .. (if summeKrit then "!" else "")
	summe.TextColor3 = if summeKrit then AKZENT else WEISS
	if summeAus then
		summeAus:Cancel()
		summeAus = nil
	end
	summe.TextTransparency = 0
	if not dicht then
		summe.TextSize = if Hud.handy then 22 else 28
		TweenService:Create(summe, TweenInfo.new(0.15), { TextSize = if Hud.handy then 18 else 22 }):Play()
	end
	task.delay(1.4, function()
		if bis == summeBis then
			summeAus = TweenService:Create(summe, TweenInfo.new(0.3), { TextTransparency = 1 })
			summeAus:Play()
		end
	end)
	if e.kopf and not dicht then G.banner("KOPFSCHUSS", AKZENT) end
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
neu("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 8 }, eigene)
eigene.TextScaled = true -- viele Fähigkeiten oder lange Wörter: lieber kleinere Schrift als abgeschnittene Zeilen
G.eigeneText = eigene
-- Bühne für das Bild einer Fähigkeit (Wahl-Karte und Anzeige im Kampf): fast schwarzer Grund mit einem Hauch der Seltenheit, dahinter ihr Schein.
-- gross = Karte: dazu Lichtkegel von oben, leuchtender Boden, Lichtkante innen und vier Nieten im Rahmen
local NACHT = Color3.fromRGB(9, 11, 19)
local function buehne(f: Frame, farbe: Color3, z: number, gross: boolean)
	f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel = WEISS, if gross then 0.62 else 0.5, 0 -- getöntes, klares Glas
	rund(f, if gross then 10 else 9)
	neu("UIGradient", { Rotation = 90, Color = ColorSequence.new(farbe:Lerp(NACHT, 0.25), farbe:Lerp(NACHT, 0.72)) }, f)
	-- der Rahmen in der vollen Farbe sitzt auf einem eigenen Feld über dem Bild, sonst dunkelte ihn der Verlauf des Grunds ab
	local rahmen: Frame = neu("Frame", { Name = "Rahmen", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z + 2 }, f)
	rund(rahmen, if gross then 10 else 9)
	local kante: UIStroke = neu("UIStroke", { Color = farbe, Thickness = if gross then 1.8 else 2.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, rahmen)
	if gross then neu("UIGradient", { Rotation = 65, Transparency = Glas.kurve(0, 0, 0.45, 0.5, 1, 0.1) }, kante) end -- Licht läuft über die Kante
	if gross then
		-- Lichtkegel: zwei Dreiecke ineinander, jedes aus zwei Hälften mit hartem Verlauf (wie die Spitzen in Glas.symbol)
		for _, e in { { 0.86, 0.88 }, { 0.5, 0.84 } } do
			for s = 0, 1 do
				local h: Frame = neu("Frame", { Name = "Kegel", BackgroundColor3 = farbe:Lerp(WEISS, 0.35), BorderSizePixel = 0, Position = UDim2.new(0.5 - e[1] / 2 * (1 - s), 0, 0, 3), Size = UDim2.new(e[1] / 2, 0, 0.88, -3), ZIndex = z }, f)
				neu("UIGradient", { Name = "Verlauf", Transparency = Glas.kurve(0, 1, 0.49, 1, 0.51, e[2], 1, e[2] + 0.06) }, h)
			end
		end
		for _, e in { { 0.78, 16, 0.72 }, { 0.5, 9, 0.3 } } do -- hier steht das Modell im Licht
			local boden: Frame = neu("Frame", { Name = "Boden", BackgroundColor3 = farbe:Lerp(WEISS, if e[2] < 10 then 0.4 else 0), BackgroundTransparency = e[3], BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -13), Size = UDim2.new(e[1], 0, 0, e[2]), ZIndex = z }, f)
			neu("UICorner", { CornerRadius = UDim.new(1, 0) }, boden)
		end
	end
	Werk.licht(f, { farbe:Lerp(WEISS, 0.3), farbe }, UDim2.fromScale(0.5, if gross then 0.56 else 0.5), if gross then UDim2.fromScale(0.72, 0.68) else UDim2.fromScale(0.7, 0.7), z, if gross then 0.4 else 0.35)
end
-- darunter dieselben Fähigkeiten als Bilder (Zahl = Stufe). Gebaut wird nur, was neu ist: Die übrigen Bilder bleiben stehen (weniger Ruckeln).
-- Auch auf „Niedrig“: Die Bilder stehen still und kosten dann nichts.
local EIGENE = 8 -- so viele passen in zwei Reihen; hat man mehr, fallen die gewöhnlichsten weg
local eigeneReihe: Frame = neu("Frame", { Name = "EigeneBilder", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 30) }, eigene)
local eigenePolster: UIPadding = neu("UIPadding", {}, eigene)
local eigeneSchluessel = ""
local eigeneKacheln: { [string]: { f: Frame, kern: Frame, n: number, stufe: TextLabel } } = {}
-- Neu bekommen: Das Bild springt groß herein, blitzt weiß auf und wirft einen Ring in der Farbe der Seltenheit (eine halbe Sekunde)
local function eigenAuftritt(kern: Frame, farbe: Color3)
	local alt = kern:FindFirstChildOfClass("UIScale")
	if alt then alt:Destroy() end
	Werk.plopp(kern, 0.5, 2.4)
	local blitz: Frame = neu("Frame", { Name = "Blitz", BackgroundColor3 = WEISS, BackgroundTransparency = 0.05, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 8 }, kern)
	rund(blitz, 9)
	Werk.tween(blitz, 0.4, { BackgroundTransparency = 1 })
	local ring: Frame = neu("Frame", { Name = "Stoss", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.9), ZIndex = 7 }, kern)
	rund(ring, 14)
	local rand: UIStroke = neu("UIStroke", { Color = farbe:Lerp(WEISS, 0.3), Thickness = 5 }, ring)
	Werk.tween(ring, 0.55, { Size = UDim2.fromScale(1.7, 1.7) })
	Werk.tween(rand, 0.55, { Transparency = 1, Thickness = 1 })
	task.delay(0.6, function()
		blitz:Destroy()
		ring:Destroy()
	end)
end
Hud.imWeg.eigene = { rang = 1, o = function(): (number?, number, number, number) -- Bilder und darüber die Namen (Handy: links auf halber Höhe)
	local n = 0
	for _ in eigeneKacheln do n += 1 end
	if not eigene.Visible or (n == 0 and eigene.Text == "") then return nil, 0, 0, 0 end
	local unten = G.bildHoch / 2 + eigene.Position.Y.Offset
	local b = eigene.Size.X.Scale * G.bildBreit
	local zeilen = if eigene.Text == "" then 0 else math.ceil(Sprache.breite(eigene.Text) * 0.6 * 13 / math.max(60, b) * 1.15)
	local hoch = eigenePolster.PaddingBottom.Offset + zeilen * 15
	return eigene.Position.X.Offset, unten - math.min(hoch, eigene.Size.Y.Offset), eigene.Position.X.Offset + b, unten
end }
function G.eigeneBilder(ups: any)
	local liste: { any }, schluessel = {}, ""
	if ups then
		for _, u in P.LISTE do
			local n = ups[u.id]
			if n then table.insert(liste, { u = u, n = n, nr = #liste }) end
		end
		if #liste > EIGENE then
			table.sort(liste, function(a: any, b: any): boolean
				local wa, wb = P.SELTEN[a.u.r].w, P.SELTEN[b.u.r].w
				return if wa ~= wb then wa < wb else a.nr < b.nr
			end)
			for i = #liste, EIGENE + 1, -1 do table.remove(liste, i) end
			table.sort(liste, function(a: any, b: any): boolean return a.nr < b.nr end)
		end
	end
	local b = Hud.perkB
	local kam = workspace.CurrentCamera
	local breit = (if kam and kam.ViewportSize and kam.ViewportSize.X > 1 then kam.ViewportSize.X else 1280) * 0.3
	local spalten = math.max(4, math.floor((breit + 7) / (b + 7)))
	for _, e in liste do schluessel ..= e.u.id .. e.n .. "," end
	schluessel ..= b .. "/" .. spalten
	if schluessel == eigeneSchluessel then return end
	eigeneSchluessel = schluessel
	local da: { [string]: boolean } = {}
	for _, e in liste do da[e.u.id] = true end
	for id, k in eigeneKacheln do
		if not da[id] then
			k.f:Destroy()
			eigeneKacheln[id] = nil
		end
	end
	-- der Text rückt über die Bilder
	local reihen = math.ceil(#liste / spalten)
	local hoch = if reihen > 0 then reihen * (b + 7) + 3 else 0
	eigenePolster.PaddingBottom = UDim.new(0, hoch)
	eigeneReihe.Position = UDim2.new(0, 0, 1, hoch)
	eigeneReihe.Size = UDim2.new(1, 0, 0, math.max(0, hoch - 3))
	local neue: { { kern: Frame, farbe: Color3 } } = {}
	for i, e in liste do
		local farbe = Bau.farbe(P.SELTEN[e.u.r].farbe)
		local k = eigeneKacheln[e.u.id]
		if not k then
			local f: Frame = neu("Frame", { Name = "Eigen_" .. e.u.id, BackgroundTransparency = 1, ZIndex = 3 }, eigeneReihe)
			local kern: Frame = neu("Frame", { Name = "Kern", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 1), ZIndex = 3 }, f)
			buehne(kern, farbe, 3, false)
			PerkBild.bild(neu("Frame", { Name = "Bild", BackgroundTransparency = 1, Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2), ZIndex = 4 }, kern), e.u.id)
			-- Stufe: dunkles Schild unten rechts, ragt etwas über den Rahmen
			local schild: TextLabel = neu("TextLabel", { Name = "Stufe", Visible = false, BackgroundColor3 = NACHT, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 3, 1, 3), Size = UDim2.fromOffset(18, 18), Text = "", TextSize = 14, Font = FETT, TextColor3 = WEISS, ZIndex = 6 }, kern)
			rund(schild, 6)
			neu("UIStroke", { Color = farbe, Thickness = 1.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, schild)
			k = { f = f, kern = kern, n = 0, stufe = schild }
			eigeneKacheln[e.u.id] = k
		end
		k.f.Size = UDim2.fromOffset(b, b)
		k.f.Position = UDim2.fromOffset((i - 1) % spalten * (b + 7), (i - 1) // spalten * (b + 7))
		if k.n ~= e.n then
			if k.n < e.n then table.insert(neue, { kern = k.kern, farbe = farbe }) end
			k.n = e.n
			k.stufe.Text, k.stufe.Visible = tostring(e.n), e.n > 1
		end
	end
	-- Mitten im Match dazugekommen: Dann sind alle auf einmal „neu“, und keine springt
	if #neue <= 2 then
		for _, x in neue do eigenAuftritt(x.kern, x.farbe) end
	end
end
-- Raketenkrieg: eigener Schrott (unten links über dem Leben) und der Hinweis zur Taste E (Mitte unten)
local schrott: TextLabel = neu("TextLabel", { Name = "Schrott", BackgroundTransparency = 1, Text = "", TextSize = 20, Font = FETT, TextColor3 = AKZENT, TextStrokeTransparency = 0.4, RichText = true,
	TextXAlignment = Enum.TextXAlignment.Left, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 24, 1, -62), Size = UDim2.fromOffset(420, 26) }, hud)
G.schrottText = schrott
local eHinweis: TextLabel = neu("TextLabel", { Name = "Hinweis", BackgroundTransparency = 1, Text = "", TextSize = 18, Font = FETT, TextColor3 = WEISS, TextStrokeTransparency = 0.3,
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -120), Size = UDim2.fromOffset(520, 26) }, hud)
G.hinweisText = eHinweis
passend(eHinweis, 18)
passend(schrott, 18)
passend(zustand, 15)
-- Hud.anordnen verschiebt auch diese Teile (Handy, kleines Fenster, Tablet, PC)
for name, o in { meldungen = meldungen, hinweis = hinweis, zerstoert = todTafel, banner = banner, summe = summe, zustand = zustand, eigene = eigene, schrott = schrott, eHinweis = eHinweis } :: { [string]: any } do
	Hud.teile[name] = o
end
function G.anordnen()
	local c = workspace.CurrentCamera
	local v = c and c.ViewportSize
	if v and v.X > 1 then Hud.anordnen(v.X, v.Y, G.touch) else Hud.anordnen(1280, 720, G.touch) end
	G.bildHoch, G.bildBreit = if v and v.X > 1 then v.Y else 720, if v and v.X > 1 then v.X else 1280
	G.menuPlatz()
end
G.zmNah = false
function G.zmNutzen(an: boolean) -- [B] ZmOrte: Steht man vor etwas zum Kaufen?
	if G.zmNah == an then return end
	G.zmNah = an
	local b = Hud.teile.nutzen
	if b then b.Visible = an end
end
function G.rkHinweis(t: string)
	if eHinweis.Text ~= t then eHinweis.Text = t end
end
local wahl: Frame = neu("Frame", { Name = "Wahl", Visible = false, BackgroundColor3 = BG, BackgroundTransparency = 0.08, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(0.92, 0, 0, 250), ZIndex = 20 }, gui)
local wahlMass: UISizeConstraint = neu("UISizeConstraint", { MaxSize = Vector2.new(920, 400) }, wahl)
Glas.tafel(wahl, 20, WEISS, 0.86)
-- Klares Glas wie auf dem iPhone: ein heller Schleier statt der dunklen Tafel, oben ein Glanz. Lesbar bleibt es durch das weiche Bild dahinter
-- (nur wenn das Fenster in der Mitte steht – kämpfen die anderen noch, soll man ihnen scharf zusehen) und dunkle Umrisse an der Schrift.
wahl.BackgroundColor3 = WEISS
local wahlPlatz: () -> ()
do
	local v = wahl:FindFirstChild("Verlauf") :: UIGradient?
	if v then
		v.Color = ColorSequence.new(WEISS, Color3.fromRGB(206, 222, 255))
		v.Transparency = Glas.kurve(0, 0, 0.18, 0.35, 0.7, 0.5, 1, 0.2)
	end
	local sprungWeg: GuiObject? = nil
	wahlPlatz = function() end
	local function weich()
		Glas.unscharf("wahl", wahl.Visible and wahl.AnchorPoint.Y < 0.9)
		-- Handy: Durch klares Glas schienen Feuer, Zielen und Co. mitten in die Karten. Solange man wählt, braucht sie niemand
		for _, n in { "feuer", "zielen", "laden", "ducken", "sprint", "tafel" } do
			local k = Hud.teile[n]
			if k then k.Visible = not wahl.Visible end
		end
		wahlPlatz()
		local j: GuiObject? = G.sprungKnopf
		if wahl.Visible and j and j.Visible then
			sprungWeg, j.Visible = j, false
		elseif not wahl.Visible and sprungWeg then
			sprungWeg.Visible = true
			sprungWeg = nil
		end
	end
	wahl:GetPropertyChangedSignal("Visible"):Connect(weich)
	wahl:GetPropertyChangedSignal("AnchorPoint"):Connect(weich)
end
neu("TextButton", { Name = "MausFrei", Modal = true, Selectable = false, Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 20, AutoButtonColor = false }, wahl)
-- Handy: Was unter dem Fenster läge (Punktestand, Abschuss-Liste, Leben, Munition), ist so lange weg. MENÜ rückt oben rechts in die Titelzeile
-- und nach vorn: Auf der vierten Karte verdeckte es die Schrift, und der Tipp darauf traf die Karte.
local wahlWeg: { [string]: boolean } = {}
wahlPlatz = function()
	local da = wahl.Visible and Hud.handy and wahl.Size.Y.Offset >= 100
	local hoch = math.max(wahlMass.MinSize.Y, wahl.Size.Y.Offset)
	local oben = wahl.Position.Y.Scale * G.bildHoch + wahl.Position.Y.Offset - hoch * wahl.AnchorPoint.Y
	Hud.wahlDeckt = da and oben + hoch + 28 > G.bildHoch - 54
	for n, weg in { band = da and oben < 56, feed = da, leben = Hud.wahlDeckt, muni = Hud.wahlDeckt, xp = Hud.wahlDeckt } :: { [string]: boolean } do
		local o = Hud.teile[n]
		if not o then continue end
		if weg and wahlWeg[n] == nil then
			wahlWeg[n] = o.Visible
			o.Visible = false
		elseif weg then
			o.Visible = false
		elseif wahlWeg[n] ~= nil then
			o.Visible = wahlWeg[n]
			wahlWeg[n] = nil
		end
	end
	Hud.wahlOben = if da then oben else math.huge
	-- In der Mitte des Bilds liegen auch Schaden und XP-Zeilen unter den Karten, und am PC die Meldungen
	local mitte = wahl.Visible and wahl.AnchorPoint.Y < 0.9 and wahl.Size.Y.Offset >= 100
	G.punkteZu = mitte
	punkteWeg(false)
	local tief = if mitte and not Hud.klein then math.floor(oben + hoch) + 8 else nil
	if Hud.wahlTief ~= tief then
		Hud.wahlTief = tief
		Hud.toasts()
	end
	local m: any = Hud.teile.menue
	if not m or not Hud.handy then return end
	if da then
		local rechts = G.bildBreit / 2 + math.min(920, wahl.Size.X.Scale * G.bildBreit + wahl.Size.X.Offset) / 2
		m.Parent, m.ZIndex = gui, 30
		m.Position, m.Size = UDim2.fromOffset(math.floor(rechts - 8), math.floor(oben + 4 + Hud.MENU_KLEIN)), UDim2.fromOffset(Hud.MENU_KLEIN, Hud.MENU_KLEIN)
		Glas.groesse(m, Hud.MENU_KLEIN)
	elseif m.Parent ~= hud then
		m.Parent, m.ZIndex = hud, 1
		m.Position, m.Size = UDim2.new(1, -16, 0, 108), UDim2.fromOffset(46, 46) -- wie in Hud.anordnen
		Glas.groesse(m, 46)
	end
end
local wahlTitel: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 26), Text = "", TextSize = 18, Font = FETT, TextColor3 = WEISS, TextStrokeColor3 = BG, TextStrokeTransparency = 1, ZIndex = 21 }, wahl)
neu("UIStroke", { Name = "Umriss", Color = Color3.fromRGB(4, 5, 12), Thickness = 2, Transparency = 0.08, LineJoinMode = Enum.LineJoinMode.Round, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, wahlTitel)
passend(wahlTitel, 18)
G.wahlTitel = wahlTitel
local wahlReihe: Frame = neu("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 42), Size = UDim2.new(1, -24, 1, -54), ZIndex = 21 }, wahl)
neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, wahlReihe)
-- Das Bild ist die Hauptsache der Karte (am PC 150, am Handy 92 Bildpunkte); wie viel davon bleibt, hängt an Höhe und Breite des Fensters.
-- Oben der Name der Seltenheit, dann die Bühne mit dem Bild, darunter Name, Text (mindestens drei Zeilen) und Stufe.
local function kartenLegen()
	local kl = Hud.klein
	local kam = workspace.CurrentCamera
	local v = kam and kam.ViewportSize
	local vb, vh = if v and v.X > 1 then v.X else 1280, if v and v.X > 1 then v.Y else 720
	-- Steht das Fenster unten am Rand (die anderen kämpfen noch), bleibt oben Platz zum Zuschauen; zusammengefaltet (42 hoch) bleibt es, wie es ist
	local soll = if wahl.Size.Y.Offset < 100 then 0
		elseif wahl.AnchorPoint.Y > 0.9 then (if kl then math.min(236, vh - 101) else math.clamp(vh / 2 - 60, 250, 356))
		else (if kl then math.min(300, vh - 30) else 356) -- (am Handy bleibt darunter eine Zeile für Meldungen)
	if wahlMass.MinSize.Y ~= soll then wahlMass.MinSize = Vector2.new(0, soll) end
	local hoch = math.max(soll, wahl.Size.Y.Offset) - 54
	local unten = if not kl or not wahl.Visible or soll == 0 then nil elseif wahl.AnchorPoint.Y > 0.9 then vh - 97 + 4 else math.floor(vh / 2 - 14 + (hoch + 54) / 2) + 1
	wahlPlatz()
	if Hud.wahlUnten ~= unten then
		Hud.wahlUnten = unten
		Hud.zeile("meldung", false)
		eigene.Visible = unten == nil -- die schon gewählten Fähigkeiten lägen am Handy auf der ersten Karte (zusammengefaltet sind sie wieder da)
		Hud.toasts()
	end
	local karten: { any } = {}
	for _, b in wahlReihe:GetChildren() do
		if b:IsA("TextButton") then table.insert(karten, b) end
	end
	local breit = (math.min(920, vb * 0.92) - 24) / math.max(1, #karten) - 10
	-- eng (0) bis bequem (1): Zeilen und Abstände schrumpfen mit, das Bild bekommt den Rest
	local t = math.clamp((hoch - 180) / 120, 0, 1)
	local kopf, name, stufe = math.round(15 + 7 * t), math.round(20 + 6 * t), math.round(14 + 6 * t)
	local bildB = math.floor(math.min(math.clamp(hoch - kopf - name - stufe - (38 + 18 * t) - (if breit < 150 then 30 else 20), 44, if kl then 92 else 150), breit - 20))
	-- Die Kegel laufen genau auf die Ecken zu: Der Winkel ihres harten Verlaufs hängt an der Größe der Bühne
	local hw, hh = breit - 18, (bildB + 6) * 0.88 - 3
	for _, b in karten do
		for _, k: any in b.Buehne:GetChildren() do
			if k.Name == "Kegel" then
				local w = math.deg(math.atan2(k.Size.X.Scale * hw, hh))
				k.Verlauf.Rotation = if k.Position.X.Scale < 0.49 then w else 180 - w
			end
		end
		b.Selten.Position, b.Selten.Size = UDim2.fromOffset(6, 4), UDim2.new(1, -12, 0, kopf - 4)
		b.Buehne.Position, b.Buehne.Size = UDim2.fromOffset(9, kopf + 2), UDim2.new(1, -18, 0, bildB + 6)
		b.Bild.Position, b.Bild.Size = UDim2.new(0.5, 0, 0, kopf + 5), UDim2.fromOffset(bildB, bildB)
		b.Titel.Position, b.Titel.Size = UDim2.fromOffset(6, kopf + bildB + 12), UDim2.new(1, -12, 0, name)
		local text: any = b:FindFirstChild("Text") -- b.Text wäre die Beschriftung des Knopfs
		text.Position, text.Size = UDim2.fromOffset(4, kopf + bildB + name + 14), UDim2.new(1, -8, 1, -(kopf + bildB + name + stufe + 20))
		b.Stufe.Size = UDim2.new(1, -16, 0, stufe - 2)
	end
end
for _, e in { "Size", "AnchorPoint", "Visible" } do wahl:GetPropertyChangedSignal(e):Connect(kartenLegen) end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() task.defer(kartenLegen) end) -- Handy gedreht (nach Hud.anordnen)

local rotBild: Frame = neu("Frame", { BackgroundColor3 = Color3.fromRGB(200, 20, 20), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 0, Active = false }, gui) -- hinter den Anzeigen
nurRand(rotBild)
Vollbild.flaeche(rotBild)
-- winkel: Grad im Uhrzeigersinn von „vorne“ (0 = von vorn, 90 = von rechts); nil = Richtung unbekannt
G.woher = Hud.woher
function G.schaden(winkel: number?)
	rotBild.BackgroundTransparency = 0.45
	TweenService:Create(rotBild, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
	if winkel then
		Hud.richtung(winkel)
		G.woher = Hud.woher
	end
end

-- Zielen: t = wie weit die Waffe oben ist (0 … 1). Beim Zielen blendet sich das Fadenkreuz aus: der Punkt des Visiers (oder das Fernrohr, siehe
-- Zielbild.luau) zeigt das Ziel. bereit = false: Man kann gerade nicht schießen (Lobby, Menü, zerstört) – dann gibt es keins.
G.kreuz = kreuz
function G.zielen(t: number, fernrohr: boolean, bereit: boolean?)
	local da = bereit ~= false and not fernrohr and t < 0.3
	if kreuz.Visible ~= da then kreuz.Visible = da end -- läuft jedes Bild
end
function G.zielfernrohr(an: boolean)
	G.zielen(if an then 1 else 0, an, false)
end

-- Punktetafel (Tab)
local tafel: Frame = neu("Frame", { BackgroundColor3 = BG, BackgroundTransparency = 0.12, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.8), Visible = false, ZIndex = 8 }, gui)
neu("UISizeConstraint", { MaxSize = Vector2.new(460, 360) }, tafel)
Glas.tafel(tafel, 18, AKZENT, 0.3)
neu("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, tafel)
neu("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) }, tafel)

local function tafelFuellen(ziel: Frame, s: any)
	for _, k in ziel:GetChildren() do
		if k:IsA("TextLabel") then k:Destroy() end
	end
	local kopf = text(ziel, s.modusName .. " · " .. s.karte, 18, AKZENT)
	kopf.LayoutOrder = 0
	for i, e in s.tafel do
		local rechts = if s.modus == "gg" then "Stufe " .. math.min(e.stufe, s.stufen) .. "/" .. s.stufen elseif s.modus == "zm" then zahl(e.punkte) .. " Punkte · " .. e.k .. " Abschüsse" elseif s.modus == "kl" then e.punkte .. " Runden  (" .. e.k .. " Abschüsse)" elseif s.modus == "rk" then e.punkte .. " Punkte  (" .. e.k .. " : " .. e.t .. ")" elseif s.modus == "bz" then e.punkte .. " Punkte  (" .. e.k .. " : " .. e.t .. ")" else e.k .. " : " .. e.t
		local z = text(ziel, string.format('%d.  %s%s', i, Rang.name(e, hex(e.farbe), s.modus == "tdm" or s.modus == "rk"), Rang.zusatz(e.uid) .. (if e.uid == spieler.UserId then "  (du)" elseif e.bot then '  <font color="' .. hex(GRAU) .. '">Bot</font>' else "")), 16, WEISS)
		z.RichText = true
		z.LayoutOrder = i
		z.ZIndex = 9
		z.TextStrokeColor3, z.TextStrokeTransparency = BG, 0.55 -- hinter dem Glas kann eine helle Wand liegen
		if e.uid == spieler.UserId then -- die eigene Zeile fällt auf
			z.BackgroundColor3, z.BackgroundTransparency = AKZENT, 0.84
			rund(z, 5)
		end
		Rang.gold.unterlegen(z, e.uid)
		local r: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = rechts, TextSize = 16, Font = FETT, TextColor3 = WEISS, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 9 }, z)
		r.TextTransparency = if e.lebt or s.phase ~= "spiel" then 0 else 0.5
		-- Langer Name und langer Wert (Zombies, Klassik) in einer Zeile: kleinere Schrift, sonst laufen sie ineinander
		if Sprache.breite(e.name .. Sprache.t(rechts)) + (if e.uid == spieler.UserId then 9 elseif e.bot then 5 else 0) + (if Rang.gold.nrVon(e.uid) then 5 else 0) > 48 then z.TextSize, r.TextSize = 13, 13 end
		-- Volles Match mit Bots für Neulinge (bis zu 11 Zeilen): am Handy niedrigere Zeilen, sonst ragte die Tafel unten hinaus
		if Hud.klein and #s.tafel > 8 then z.TextSize, r.TextSize, z.Size = 12, 12, UDim2.new(1, 0, 0, 15) end
	end
end

G.tafel = tafel
function G.tafelZeigen(an: boolean)
	tafel.Visible = an and G.stand ~= nil and not G.menuOffen
end

-- ---------- Menü ----------
local menu: Frame = neu("Frame", { Name = "Menue", BackgroundColor3 = BG, BackgroundTransparency = 0.04, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 18), -- etwas tiefer: Roblox-Symbole oben links (Menü, Chat) sollen den Titel nicht überdecken
	Size = UDim2.new(0.92, 0, 0.86, -12), ZIndex = 10 }, gui)
neu("UISizeConstraint", { MaxSize = Vector2.new(860, 560) }, menu)
Glas.tafel(menu, 20, AKZENT, Glas.FENSTER)
-- Unsichtbarer Knopf: Solange das Menü offen ist, gibt Roblox den Mauszeiger frei
neu("TextButton", { Name = "MausFrei", Modal = true, Selectable = false, Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 10, AutoButtonColor = false }, menu)
local titel: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 10), Size = UDim2.new(1, -40, 0, 34), Text = "BLECHDUELL", TextSize = 28, Font = Enum.Font.FredokaOne, TextColor3 = AKZENT, TextStrokeColor3 = BG, TextStrokeTransparency = 0.3,
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 11 }, menu)
-- oben rechts: Level, Coins und Juwelen mit denselben Bildern wie bei allen Belohnungen
local geld = neu("Frame", { Name = "Geld", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 10), Size = UDim2.fromOffset(420, 34), ZIndex = 11 }, menu)
neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, geld)
local geldTeile: { [string]: TextLabel } = {}
for i, e in { { "level", "", WEISS }, { "coins", "c", Werk.COIN }, { "gems", "gem", Color3.fromRGB(61, 252, 255) } } :: { { any } } do
	if e[2] ~= "" then Werk.wert(neu("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(24, 24), LayoutOrder = i * 2, ZIndex = 11 }, geld), e[2], 11, 1) end
	geldTeile[e[1]] = neu("TextLabel", { Name = "Geld_" .. e[1], BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, Text = "", TextSize = 17, Font = FETT, TextColor3 = e[3], LayoutOrder = i * 2 + 1, ZIndex = 11 }, geld)
	neu("UIPadding", { PaddingRight = UDim.new(0, 8) }, geldTeile[e[1]])
end
-- Platz des Menüs: Am Handy zählt jeder Bildpunkt Höhe. Dort reicht es fast vom oberen bis zum unteren Rand, und die Überschrift rückt neben die
-- beiden Knöpfe von Roblox (oben links, bis 120 px), statt darunter zu beginnen.
local function menuOrt(tiefer: number): UDim2
	return UDim2.new(0.5, 0, 0.5, (if Hud.klein then 0 else 18) + tiefer)
end
function G.menuPlatz()
	menu.Size = if Hud.klein then UDim2.new(0.96, 0, 1, -12) else UDim2.new(0.92, 0, 0.86, -12)
	menu.Position = menuOrt(0)
	local cam = workspace.CurrentCamera
	local breit = if cam and cam.ViewportSize then cam.ViewportSize.X else 1280
	local links = if Hud.klein and G.touch then math.max(20, 124 - math.floor((breit - math.min(860, breit * 0.96)) / 2)) else 20
	titel.TextSize = if Hud.klein and breit < 700 then 24 else 28 -- kleines Handy: „Prestige 3 · Level 59“ und die Coins stehen daneben
	titel.Position = UDim2.fromOffset(links, 10)
	titel.Size = UDim2.new(1, -links - 20, 0, 34)
	if G.sprachwahl.offen then G.sprachwahl.platz() end -- Handy gedreht
	G.sprachwahl.schild()
end
local leiste: Frame = neu("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 52), Size = UDim2.new(1, -32, 0, 36), ZIndex = 11 }, menu)
neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, leiste)
local inhalt: ScrollingFrame = neu("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(16, 96), Size = UDim2.new(1, -32, 1, -112), CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 11 }, menu)
neu("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, inhalt)
neu("UIPadding", { PaddingRight = UDim.new(0, 10) }, inhalt)

local REITER = { { "spielen", "Spielen" }, { "arsenal", "Arsenal" }, { "skins", "Skins" }, { "aufgaben", "Aufgaben" }, { "pass", "Pass" }, { "kisten", "Kisten" }, { "fortschritt", "Profil" }, { "code", "Code" } }
if G.verkauf.laden() then table.insert(REITER, 4, { "laden", "Laden" }) end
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
	local z: Frame = neu("Frame", { BackgroundColor3 = WEISS, BackgroundTransparency = Glas.KARTE, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, hoehe or 52), LayoutOrder = nr, ZIndex = 12 }, inhalt)
	rund(z, 10)
	neu("UIStroke", { Color = WEISS, Thickness = 1, Transparency = 0.8, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, z)
	neu("Frame", { BackgroundColor3 = AKZENT, BackgroundTransparency = 0.35, BorderSizePixel = 0, Size = UDim2.new(0, 3, 1, -14), Position = UDim2.fromOffset(3, 7), ZIndex = 12 }, z)
	return z
end

function G.schmal(): boolean
	local c = workspace.CurrentCamera
	local v = c and c.ViewportSize
	return v ~= nil and v.X < 900
end
-- Schrift, die kleiner wird, wenn der Platz nicht reicht
local function schrumpft(l: TextLabel | TextButton, gross: number, klein: number)
	l.TextScaled = true
	neu("UITextSizeConstraint", { MaxTextSize = gross, MinTextSize = klein }, l)
end
local function eintrag(nr: number, kopf: string, unter: string, knopfText: string?, farbe: Color3?, klick: (() -> ())?, punkt: Color3?, bild: number?, lang: boolean?): Frame
	-- Schmaler Bildschirm (Handy): Zeilen mit Bild und lange Beschreibungen bekommen drei Textzeilen und einen kürzeren Knopf, sonst fehlte bei Aufsätzen der Nachteil
	-- Die Spielarten in der Abstimmung (lang) bekommen den Platz auf jedem Bildschirm: In einer Zeile blieben ihnen auf PC und Tablet nur 9 Bildpunkte Schrift
	local eng = lang == true or (bild ~= nil and G.schmal())
	local breit = if eng then 112 else 160
	local z = zeile(nr, if eng then 66 else nil)
	local x = 12
	if bild and PerkBild.gibt(bild) then -- kleines 3D-Bild (Aufsatz, Weste, Helm, Rakete)
		local k: Frame = neu("Frame", { Name = "Bild", BackgroundColor3 = BG, BackgroundTransparency = 0.7, BorderSizePixel = 0, Position = UDim2.fromOffset(10, 3), Size = UDim2.fromOffset(54, 46), ZIndex = 12 }, z)
		rund(k, 6)
		Buehne.bild(k, "p", bild, inhalt)
		x = 74
	end
	if punkt then
		local p: Frame = neu("Frame", { Name = "Punkt", BackgroundColor3 = punkt, BorderSizePixel = 0, Position = UDim2.new(0, 12, 0.5, -14), Size = UDim2.fromOffset(28, 28), ZIndex = 12 }, z)
		rund(p, 14)
		x = 50
	end
	-- In anderen Sprachen sind manche Texte länger: Passt einer nicht, wird die Schrift kleiner, erst zuletzt wird er abgeschnitten
	local oben: TextLabel = neu("TextLabel", { Name = "Titel", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, 5), Size = UDim2.new(1, -30 - breit - x, 0, 22), Text = kopf, TextSize = 17, Font = FETT, TextColor3 = WEISS, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12, TextTruncate = Enum.TextTruncate.AtEnd }, z)
	schrumpft(oben, 17, 11)
	local drunter: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(x, if bild or eng then 25 else 27), Size = UDim2.new(1, -30 - breit - x, 0, if eng then 38 elseif bild then 25 else 20), Text = unter, TextSize = if bild then 12 else 13, Font = NORMAL, TextColor3 = GRAU, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = if bild or eng then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center, TextWrapped = bild ~= nil or eng, ZIndex = 12, TextTruncate = Enum.TextTruncate.AtEnd }, z)
	schrumpft(drunter, if bild then 12 else 13, 9)
	if knopfText then
		local b = knopf(z, knopfText, farbe, klick or function() end)
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.new(1, -10, 0.5, 0)
		b.Size = UDim2.fromOffset(breit, 34)
		b.ZIndex = 13
		schrumpft(b, 16, 9)
		neu("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3) }, b)
		if not klick then
			b.AutoButtonColor = false
			b.Active = false
		end
	end
	return z
end

-- Ungeöffnete Kisten, alle Arten zusammen
local function kistenDa(p: any): number
	local n = 0
	for _, art in F.KISTEN_ARTEN do n += p.boxes[art] or 0 end
	return n
end
-- Teure Käufe (Titan-Kiste, Drachentruhe, Pass+, Pass-Stufe) brauchen zwei Tipps, wie das Prestige: Der erste fragt nach, erst der zweite kauft. Gibt die letzten
-- Angaben für eintrag() zurück. Reicht das Geld nicht, fragt niemand nach: Der Server sagt gleich, was fehlt.
local function teuer(wofuer: string, preis: string, reicht: boolean, farbe: Color3, kauf: () -> (), punkt: Color3?): (string, Color3, () -> (), Color3?)
	local gefragt = reicht and G.kaufFrage == wofuer
	return if gefragt then "Wirklich? Nochmal" else preis, if gefragt then AKZENT else farbe, function()
		if reicht and not gefragt then
			G.kaufFrage = wofuer
		else
			G.kaufFrage = nil
			kauf()
		end
		zeichnen()
	end, punkt
end

local function ueberschrift(nr: number, t: string): TextLabel
	local l = text(inhalt, t, 18, AKZENT)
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
local PAD_TASTEN = "Steuerung: linker Stick laufen · rechter Stick umsehen · RT schießen · LT zielen · X nachladen · A springen · linken Stick drücken sprinten · B ducken · Steuerkreuz links: Punktetafel"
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
		absatz(3, if G.eingabe() == "touch" then "Das Match läuft. Schließe das Menü mit dem Knopf unten.\nSteuerung: linker Daumen laufen · rechter Daumen schauen · FEUER, ZIELEN, LADEN, DUCKEN und SPRINT rechts unten" .. (if s.modus == "zm" then " · SHOP: Waffen kaufen" else "")
			elseif G.eingabe() == "pad" then "Das Match läuft. Schließe das Menü mit B oder dem Knopf unten.\n" .. PAD_TASTEN .. (if s.modus == "zm" then " · Steuerkreuz runter: Waffen kaufen" elseif s.modus == "rk" then " · Steuerkreuz runter = Basis" else "")
			else "Das Match läuft. Schließe das Menü mit M oder dem Knopf unten.\nSteuerung: WASD laufen · Maus zielen · Linksklick schießen · Rechtsklick zielen · R nachladen · Leertaste springen · Umschalt sprinten · C ducken · Tab Punktetafel" .. (if s.modus == "zm" then " · B Waffen kaufen" else ""), WEISS)
		local z = zeile(4, 46)
		local b = knopf(z, "Zurück ins Match", AKZENT, function() G.menu(false) end)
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
				elseif e.xp <= 0 then "Dieses Match war zu kurz oder ohne Beteiligung – dafür gibt es nichts."
				else "Dieses Match war zu kurz oder ohne Beteiligung – es gibt XP (+" .. zahl(e.xp) .. "), aber keine Coins.", AKZENT)
			local mehr = {}
			if e.kiste then table.insert(mehr, "Kiste gewonnen: " .. FD.KISTEN[e.kiste].n) end
			if (e.passStufen or 0) > 0 then table.insert(mehr, "Blech-Pass: Stufe " .. e.passStufe .. " erreicht") end
			for _, x in e.aufgaben or {} do table.insert(mehr, "Aufgabe erledigt: " .. x) end
			for _, x in (if type(e.spielart) == "table" then e.spielart.zeilen else nil) or {} do table.insert(mehr, x) end
			for _, x in e.extras or {} do table.insert(mehr, x) end
			if #mehr > 0 then absatz(4, table.concat(mehr, "\n"), GRUEN) end
		end
		-- Von der Belohnung zur Kiste: was die Coins gerade wert sind und was noch ungeöffnet herumliegt
		local p = G.profil
		if p and p.boxes and type(p.coins) == "number" then
			local offen = kistenDa(p)
			local beste: string? = nil
			for _, art in { "b", "g", "m" } do
				if p.coins >= (F.kistenPreis(art, 1) or math.huge) then beste = art end
			end
			local leiste = zahl(p.coins) .. " Coins   ·   Glücksleiste " .. (tonumber(p.glueck) or 0) .. " / " .. F.GLUECK.voll
			local hin = function() G.menu(true, "kisten") end
			local z: Frame
			local gs = p.geschenk
			if type(gs) == "table" and gs.da and FD.KISTEN[gs.art] then
				z = eintrag(5, "Dein Tagesgeschenk wartet: " .. FD.KISTEN[gs.art].n, leiste, "Abholen", AKZENT, function()
					Aktion:FireServer("geschenk")
					hin()
				end, Bau.farbe(FD.KISTEN[gs.art].c1))
			elseif offen > 0 then
				z = eintrag(5, "Ungeöffnete Kisten: " .. offen, leiste, "Kisten öffnen", AKZENT, hin, AKZENT)
			elseif beste then
				z = eintrag(5, "Deine Coins reichen für: " .. FD.KISTEN[beste].n, leiste, "Zu den Kisten", AKZENT, hin, Bau.farbe(FD.KISTEN[beste].c1))
			else
				z = eintrag(5, "Bis zur Blechkiste fehlen noch Coins: " .. zahl((F.kistenPreis("b", 1) or 0) - p.coins), leiste, "Zu den Kisten", BG, hin, Bau.farbe(FD.KISTEN.b.c1))
			end
			z.Name = "KistenHinweis"
		end
	end
	if s.phase == "pause" then
		-- ganz oben: Hier läuft die Zeit, und so sind alle sieben ohne Rollen zu sehen
		live.pause = ueberschrift(-12, if s.wartet then "Stimm ab – kurz nach der ersten Stimme startet das Match:" else "Nächstes Match in " .. s.rest .. " s – stimm ab:")
		if Hud.klein then live.pause.TextSize, live.pause.Size = 14, UDim2.new(1, 0, 0, 18) end -- eine Zeile: Am kleinsten Handy zählt jeder Punkt
		G.wahlNeu = Wahlfeld.kacheln({ eltern = inhalt, nr = -11, klein = Hud.klein, knopf = knopf, passt = G.passtZurAufgabe, waehlen = function(i: number)
			Werk.klang("klick")
			Aktion:FireServer("stimme", i)
		end }, s)
	else
		absatz(6, "Gleich geht es weiter mit der Abstimmung …")
	end
	if G.startKarte then G.startKarte(inhalt, 10) end
	if G.privatZeile then G.privatZeile(inhalt, 15) end
	absatz(19, if G.eingabe() == "touch" then "Steuerung: linker Daumen laufen · rechter Daumen schauen · FEUER, ZIELEN, LADEN, DUCKEN und SPRINT rechts unten"
		elseif G.eingabe() == "pad" then PAD_TASTEN .. " · Steuerkreuz hoch: Menü"
		else "Steuerung: WASD laufen · Maus zielen · Linksklick schießen · Rechtsklick zielen · R nachladen · Leertaste springen · Umschalt sprinten · C ducken · Tab Punktetafel · M Menü", WEISS)
	absatz(20, s.version, GRAU)
end

-- Private Runden (Privatmenue.luau hängt sich hier ein): eigene Seite im Menü und eine Zeile auf „Spielen“
G.privatSeite = nil :: ((ScrollingFrame) -> ())?
G.privatZeile = nil :: ((ScrollingFrame, number) -> ())?
function seiten.privat()
	if G.privatSeite then G.privatSeite(inhalt) end
end

function seiten.fortschritt()
	local p = G.profil
	if not p then return end
	if p.besitzer then
		-- ganz oben, nur beim Besitzer; fester Text, den außer ihm niemand liest
		local z = zeile(-1, 50)
		z.Name = "BesitzerZeile"
		local b = knopf(z, "", AKZENT, function()
			G.reiter = "besitzer"
			zeichnen()
		end)
		b:SetAttribute("Fest", true)
		b.Text = "Besitzer-Menü öffnen"
		b.Position = UDim2.fromOffset(10, 8)
		b.Size = UDim2.new(1, -20, 0, 34)
		b.ZIndex = 13
	end
	ueberschrift(0, "Level " .. p.level .. " · " .. p.rang)
	local z = zeile(1, 26)
	local f = if p.need > 0 then math.clamp(p.cur / p.need, 0, 1) else 1
	local balken: Frame = neu("Frame", { BackgroundColor3 = AKZENT, BorderSizePixel = 0, Size = UDim2.fromScale(f, 1), ZIndex = 12 }, z)
	rund(balken, 6)
	neu("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = if p.need > 0 then zahl(p.cur) .. " / " .. zahl(p.need) .. " XP" else "Höchstes Level", TextSize = 14, Font = FETT, TextColor3 = WEISS, TextStrokeTransparency = 0.4, ZIndex = 13 }, z)
	bilderSeiten.strasse(2) -- was die nächsten Level bringen
	local st = p.st
	if (p.pr or 0) > 0 or p.prestigeGeht then
		local naechste = (p.pr or 0) + 1
		if p.prestigeGeht then
			local W = F.prestigeLohn(naechste)
			eintrag(3, "Prestige " .. naechste .. " von " .. FD.PRESTIGE.max, "Zurück auf Level 1. Dafür: " .. W.g .. " Juwelen, " .. FD.KISTEN[W.b].n .. " und ein eigener Skin. Waffen, Coins und Rang bleiben.",
				if G.prestigeFrage then "Wirklich? Nochmal" else "Prestige starten", AKZENT, function()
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
	eintrag(5, "Grafik: " .. Leistung.name(), "Ruckelt es? Dann niedriger stellen. „Auto“ schaltet von selbst herunter, wenn zu wenige Bilder pro Sekunde kommen (zuletzt " .. math.floor(Leistung.bilder + 0.5) .. ").", "Ändern", BG2, function()
		Leistung.weiter()
		Aktion:FireServer("einstellung", "gr", Leistung.nummer())
		zeichnen()
	end)
	eintrag(6, "Musik: " .. Ton.prozent(Ton.musikLaut()), "Musik in Lobby und Match. Jeder Tipp stellt sie leiser, nach „Aus“ geht es wieder oben los.", "Ändern", BG2, function()
		Ton.musikLaut(Ton.leiser(Ton.musikLaut()))
		Aktion:FireServer("einstellung", "mu", math.floor(Ton.musikLaut() * 4 + 0.5))
		zeichnen()
	end)
	eintrag(7, "Effekte: " .. Ton.prozent(Ton.effektLaut()), "Schüsse, Schritte, Knöpfe und Umgebung.", "Ändern", BG2, function()
		Ton.effektLaut(Ton.leiser(Ton.effektLaut()))
		Aktion:FireServer("einstellung", "ef", math.floor(Ton.effektLaut() * 4 + 0.5))
		zeichnen()
	end)
	local mitEffekt = p.ein.ae ~= 0
	eintrag(8, if mitEffekt then "Abschuss-Effekte: An" else "Abschuss-Effekte: Aus", "Eis, Blasen, Konfetti und mehr, wenn ein Roboter besiegt wird. Aus: immer nur die Blechteile.", "Ändern", BG2, function()
		Aktion:FireServer("einstellung", "ae", if mitEffekt then 0 else 1) -- das neue Profil zeichnet die Seite neu
	end)
	bilderSeiten.spielarten(9) -- Meisterschaft je Spielart (belegt 9 bis 11)
	bilderSeiten.erfolge(12) -- je Familie die nächste Stufe (belegt 12 bis 14)
end

-- Die laufende Kurz-Aufgabe, ganz oben im Reiter „Aufgaben“
function G.kurzZeile(nr: number, k: any)
	local voll = k.geschafft < k.max
	eintrag(nr, k.n, (if voll then "Kurz-Aufgabe " .. (k.geschafft + 1) .. " von " .. k.max .. " für heute" else "Zusatz-Aufgabe") .. "  ·  Belohnung: " .. k.lohn .. (if (k.punkte or 0) > 0 then " + " .. zahl(k.punkte) .. " Pass-Punkte" else ""),
		zahl(k.ist) .. " / " .. zahl(k.v), BG, nil).Name = "KurzZeile"
end
-- Tagesaufgabe, die man heute noch gratis tauschen darf (a.tausch entscheidet der Server): Der Stand rückt nach links, rechts sitzt der Knopf
function G.tauschZeile(nr: number, a: any, stufe: string): boolean
	if a.tausch ~= true or a.fertig then return false end
	local gedrueckt = false
	eintrag(nr, a.n, zahl(a.ist) .. " / " .. zahl(a.v) .. "  ·  " .. stufe .. "  ·  Belohnung: " .. a.lohn .. " + " .. zahl(a.punkte) .. " Pass-Punkte", "Tauschen", BG, function()
		if gedrueckt then return end -- das Profil baut die Seite gleich neu; der Server tauscht ohnehin nur einmal
		gedrueckt = true
		Aktion:FireServer("tausch", a.id)
	end).Name = "TauschZeile"
	return true
end

-- Tages- und Wochenaufgaben: gezählt wird am Matchende
function seiten.aufgaben()
	local p = G.profil
	if not p or not p.aufgaben then return end
	local STUFE = { "Leicht", "Mittel", "Schwer" }
	local nr = 1
	if p.kurz then G.kurzZeile(0, p.kurz) end
	local frei = false -- der Tausch von heute: Solange er frei ist, sagt es die Überschrift (für den Knopf wäre der Hinweis zu lang)
	for _, a in p.aufgaben do frei = frei or (a.tausch == true and not a.fertig) end
	for _, woche in { false, true } do
		ueberschrift(nr, if woche then "Wochenaufgaben – neue am Montag" else "Tagesaufgaben – neue um 0 Uhr (Weltzeit)" .. (if frei then " · eine pro Tag darfst du gratis tauschen" else ""))
		for _, a in p.aufgaben do
			if a.woche == woche then
				nr += 1
				if G.tauschZeile(nr, a, STUFE[(a.stufe or 0) + 1]) then continue end
				eintrag(nr, a.n, STUFE[(a.stufe or 0) + 1] .. "  ·  Belohnung: " .. a.lohn .. " + " .. zahl(a.punkte) .. " Pass-Punkte",
					if a.fertig then "Erledigt" else zahl(a.ist) .. " / " .. zahl(a.v), if a.fertig then GRUEN else BG, nil)
			end
		end
		nr += 1
	end
	local f = p.freunde -- kleiner Dank für Matches mit Roblox-Freunden (src/server/Freunde.luau)
	if f then
		eintrag(nr + 1, "Mit Freunden spielen", (if f.da > 0 then "Ein Freund ist hier! Spielt ein Match zusammen" else "Ein Match mit einem Roblox-Freund auf diesem Server") .. ": +" .. f.punkte .. " Pass-Punkte", if f.heute >= f.max then "Morgen wieder" else f.heute .. " / " .. f.max, if f.heute >= f.max then GRUEN else BG, nil).Name = "FreundeZeile"
	end
	absatz(nr + 2, "Gezählt wird am Ende eines Matches. Ein Match zählt ab " .. F.MIN_SEK_ENDE .. " Sekunden Spielzeit mit Beteiligung.")
end

-- Blech-Pass: 50 Stufen je Saison (Kalendermonat), 1.000 Pass-Punkte je Stufe. Pass-Punkte gibt es für XP, Aufgaben und aus Kisten.
function seiten.pass()
	local p = G.profil
	if not p or not p.pass then return end
	local B = p.pass
	local P0 = FD.PASS
	ueberschrift(1, "Blech-Pass · Stufe " .. B.stufe .. " von " .. P0.stufen .. (if not B.tage then "" elseif B.tage <= 1 then " · letzter Tag der Saison" else " · Saison endet in " .. B.tage .. " Tagen"))
	local z = zeile(2, 26)
	local anteil = (B.tok % P0.punkte) / P0.punkte -- nach der letzten Stufe: der Weg zur nächsten Bonus-Kiste
	local balken: Frame = neu("Frame", { BackgroundColor3 = AKZENT, BorderSizePixel = 0, Size = UDim2.fromScale(anteil, 1), ZIndex = 12 }, z)
	rund(balken, 6)
	neu("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = if B.stufe >= P0.stufen then "Bonus-Kiste: " .. zahl(B.tok % P0.punkte) .. " / " .. zahl(P0.punkte) .. " Pass-Punkte" else zahl(B.tok % P0.punkte) .. " / " .. zahl(P0.punkte) .. " Pass-Punkte bis Stufe " .. (B.stufe + 1),
		TextSize = 14, Font = FETT, TextColor3 = WEISS, TextStrokeTransparency = 0.4, ZIndex = 13 }, z)
	-- was bereitliegt
	local bereit = {}
	for n = 1, B.stufe do
		if not B.cf[tostring(n)] then table.insert(bereit, { "f", n }) end
		if B.own and not B.cp[tostring(n)] then table.insert(bereit, { "p", n }) end
	end
	local nr = 3
	if type(p.neuSaison) == "string" then
		absatz(nr, p.neuSaison, GRUEN)
		nr += 1
	end
	if #bereit > 0 then
		eintrag(nr, "Belohnungen liegen bereit: " .. #bereit, "Mit einem Klick alles abholen", "Alles abholen", AKZENT, function() Aktion:FireServer("pass", "f", 0) end)
	end
	nr += 1
	bilderSeiten.passZiel(nr) -- groß obenan: der mythische Skin am Ende des Pass+, von Stufe 1 an
	nr += 1
	bilderSeiten.passSchiene(nr) -- alle nächsten Stufen als Bilder; Bereites holt man dort mit einem Klick ab
	nr += 1
	absatz(nr, "Oben die freie Reihe, unten Pass+. Zur Seite schieben zeigt mehr, ganz rechts steht die letzte Stufe.")
	nr += 1
	if #bereit > 0 then
		absatz(nr, "Was am Saisonende noch offen ist, bekommst du von selbst. Danach beginnt der Pass von vorn.")
	elseif B.stufe >= P0.stufen then
		absatz(nr, "Pass geschafft! Ab jetzt bringen je " .. zahl(P0.punkte) .. " Pass-Punkte eine Blechkiste.", GRUEN)
	else
		absatz(nr, "Gerade liegt nichts bereit. Spiel Matches und erledige Aufgaben, um aufzusteigen.")
	end
	nr += 1
	ueberschrift(nr, "Schneller voran")
	if B.robux then
		nr += 1
		G.kaufkarte.karte(nr, B)
	end
	if not B.own then
		local kurz = if B.tage and B.tage <= 1 then "Achtung: gilt nur noch heute!" elseif B.tage and B.tage <= 7 then "Achtung: gilt nur noch " .. B.tage .. " Tage!" else nil
		eintrag(nr + 1, "Pass+ freischalten", kurz or "Zweite Reihe mit größeren Belohnungen, gilt für diese Saison", teuer("plusCoins", zahl(P0.preis) .. " Coins", p.coins >= P0.preis, if p.coins >= P0.preis then AKZENT else BG, function() Aktion:FireServer("passPlus", "coin") end))
		eintrag(nr + 2, "Pass+ freischalten", "Dasselbe mit Juwelen bezahlen", teuer("plusJuwelen", zahl(P0.juwelen) .. " Juwelen", p.gems >= P0.juwelen, if p.gems >= P0.juwelen then AKZENT else BG, function() Aktion:FireServer("passPlus", "gem") end))
	elseif not (B.robux and B.robux.s == "gehoert") then
		eintrag(nr + 1, "Pass+", "Für diese Saison freigeschaltet", "Aktiv", GRUEN, nil)
	end
	if B.stufe < P0.stufen then
		eintrag(nr + 3, "Eine Stufe kaufen", "Springt sofort auf Stufe " .. (B.stufe + 1), teuer("stufeCoins", zahl(P0.stufePreis) .. " Coins", p.coins >= P0.stufePreis, BG, function() Aktion:FireServer("passStufe", "coin") end))
		eintrag(nr + 4, "Eine Stufe kaufen", "Dasselbe mit Juwelen bezahlen", teuer("stufeJuwelen", zahl(P0.stufeJuwelen) .. " Juwelen", p.gems >= P0.stufeJuwelen, BG, function() Aktion:FireServer("passStufe", "gem") end))
	end
	absatz(nr + 5, if G.verkauf.verkauft() then (if B.robux and not G.verkauf.laden() then "Für Robux gibt es nur Pass+ für immer. Alles andere bezahlst du mit Coins und Juwelen aus dem Spiel." else "Bezahlt wird mit Coins und Juwelen aus dem Spiel.") else "Bezahlt wird nur mit Coins und Juwelen, die man im Spiel verdient – nie mit echtem Geld.")
end

-- Doppeltippen öffnet nur EINE Kiste: Solange die Antwort des Servers unterwegs ist (höchstens 1,5 s), geht keine zweite Bitte hinaus
local kisteFrei = 0
function G.kisteSenden(was: any, ...: any)
	if was == "kiste" or was == "kisteJetzt" then
		local jetzt = os.clock()
		if jetzt < kisteFrei then return end
		kisteFrei = jetzt + 1.5
	end
	Aktion:FireServer(was, ...)
end
-- Endlose Bewegungen der Kleinbilder: Sie enden mit ihrem Bild, sonst liefen sie nach jedem Neuzeichnen der Seite auf zerstörten Rändern weiter
G.truhenTweens = 0 -- so viele laufen gerade (für die Prüfung)
-- Zeile einer Kiste: Ihr Name bekommt die Farbe ihrer Seltenheit. Statt des farbigen Punkts steht dort ihr Kleinbild; gesperrt = grau mit Kette
-- (keine da oder zu wenig Coins), sonst ein leuchtender Rand
local function mitTruhe(z: Frame, art: string, gesperrt: boolean)
	local farbe = Werk.seltenFarbe(F.KISTEN_SELTEN[art])
	local name = z:FindFirstChild("Titel") :: TextLabel?
	if name then
		name.TextColor3 = farbe
		name.TextStrokeColor3, name.TextStrokeTransparency = BG, Werk.umriss(farbe)
	end
	if not Truhen.name(art) then return end
	local p = z:FindFirstChild("Punkt")
	if p then p:Destroy() end
	local k: Frame = neu("Frame", { Name = "Truhe", BackgroundColor3 = BG, BackgroundTransparency = if gesperrt then 0.7 else 0.35, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 2, 0.5, 0), Size = UDim2.fromOffset(46, 46), ZIndex = 12 }, z)
	rund(k, 8)
	local bild: Frame = neu("Frame", { Name = "Bild", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 12 }, k)
	if not gesperrt then -- bereit: Der Rand atmet leise, die Truhe schwebt ein wenig
		local rand = Werk.strich(k, farbe, 2.5)
		bild.Position = UDim2.fromOffset(0, 2)
		for i, x in { rand, bild } :: { any } do
			local t = TweenService:Create(x, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), if i == 1 then { Transparency = 0.7 } else { Position = UDim2.fromOffset(0, -2) })
			t:Play()
			G.truhenTweens += 1
			k.Destroying:Connect(function()
				t:Cancel()
				G.truhenTweens -= 1
			end)
		end
	end
	Buehne.bild(bild, "k", Buehne.kistenNr(art, gesperrt), inhalt)
end
-- Kisten: Glücksleiste, eigene Kisten öffnen, Kisten mit Coins kaufen (einzeln, Fünferpack), Titan-Kiste, Angebote des Tages
function seiten.kisten()
	Truhenfilm.vorbereiten()
	local p = G.profil
	if not p or not p.boxes then return end
	local gs = p.geschenk
	-- Am Handy steht das Geschenk über dem Shop, solange es wartet – sonst rutscht „Abholen“ aus dem Bild
	-- Die Reihenfolge bleibt, bis man die Seite neu öffnet: Sonst läge nach „Abholen“ ein Kaufknopf des Shops unter dem Finger
	-- Ebenso Kisten, die schon da sind: Der Reiter zählt sie, weiter unten müsste man sie erst suchen (am Handy zwei Bildschirme tiefer)
	local da: { [string]: boolean } = G.kistenVorn or {}
	if not G.kistenVorn then
		for art, n in p.boxes do if n > 0 then da[art] = true end end
		G.kistenVorn = da
	end
	if G.geschenkVorn == nil then G.geschenkVorn = type(gs) == "table" and gs.da == true and (G.schmal() or next(da) ~= nil) end
	local vorn = G.geschenkVorn == true
	local g0 = if vorn then -48 else -5
	bilderSeiten.tagesShop(if vorn then -5 else -8) -- ganz oben: vier Einzelteile des Tages
	-- Tagesgeschenk: sieben Felder (eine Serie), das heutige ist hervorgehoben, bei abgeholten leuchtet die Lampe
	if type(gs) == "table" and type(gs.tag) == "number" then
		local tage = #F.TAGESKISTE
		local tag = math.clamp(gs.tag, 1, tage)
		ueberschrift(g0, "Tagesgeschenk – Tag " .. tag .. " von " .. tage)
		local zg = zeile(g0 + 1, 60)
		zg.Name = "Geschenk"
		local reihe: Frame = neu("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -20, 1, -12), ZIndex = 12 }, zg)
		neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, reihe)
		for i, art in F.TAGESKISTE do
			local T = FD.KISTEN[art]
			local fertig = i < tag or (i == tag and not gs.da)
			local heute = i == tag and gs.da
			local feld: Frame = neu("Frame", { Name = "Tag" .. i, BackgroundColor3 = Bau.farbe(T.c1):Lerp(BG, 0.4), BackgroundTransparency = if heute then 0.1 elseif fertig then 0.8 else 0.55, BorderSizePixel = 0,
				Size = UDim2.new(1 / tage, -6, 1, 0), LayoutOrder = i, ZIndex = 12 }, reihe)
			rund(feld, 6)
			if heute then neu("UIStroke", { Color = AKZENT, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, feld) end
			if fertig then
				Werk.lampe(feld, UDim2.new(0.5, 0, 0, 11), 13, GRUEN, 13)
			else
				neu("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 3), Size = UDim2.new(1, 0, 0, 16), Text = tostring(i), TextSize = 13, Font = FETT, TextColor3 = WEISS, ZIndex = 13 }, feld):SetAttribute("Fest", true)
			end
			local nameL: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 3, 0, 20), Size = UDim2.new(1, -6, 1, -24), Text = T.n, TextScaled = true, Font = FETT,
				TextColor3 = if fertig then GRAU else WEISS, TextTransparency = if fertig then 0.3 else 0, ZIndex = 13 }, feld)
			neu("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 7 }, nameL)
		end
		local regel = "Jeden Tag eine Kiste gratis – an Tag " .. tage .. ": " .. FD.KISTEN[F.TAGESKISTE[tage]].n .. ", dazu Coins. Ein verpasster Tag kostet nur eine Stufe."
		local zeileG: Frame
		if gs.da then
			zeileG = eintrag(g0 + 2, "Heute gratis: " .. FD.KISTEN[F.TAGESKISTE[tag]].n, regel, "Abholen", AKZENT, function() Aktion:FireServer("geschenk") end, Bau.farbe(FD.KISTEN[F.TAGESKISTE[tag]].c1))
		else
			local morgen = F.TAGESKISTE[tag % tage + 1]
			local rest = math.max(0, (tonumber(gs.rest) or 0) - (os.clock() - (gs.seit or os.clock()))) -- läuft weiter, auch ohne neues Profil
			zeileG = eintrag(g0 + 2, "Morgen gratis: " .. FD.KISTEN[morgen].n, "Nächstes Geschenk in " .. math.floor(rest / 3600) .. " h " .. math.floor(rest % 3600 / 60) .. " min", "Abgeholt", GRUEN, nil, Bau.farbe(FD.KISTEN[morgen].c1))
		end
		zeileG.Name = "GeschenkZeile"
		mitTruhe(zeileG, F.TAGESKISTE[if gs.da then tag else tag % tage + 1], not gs.da)
	end
	-- Sammlung: wie viele Teile aus den Kisten (Skins, Hüte, Auren, Schussfarben) man schon hat, je Seltenheit (das Ziel hinter dem Kisten-Öffnen)
	local voll = false -- hat schon alles
	if type(p.skins) == "table" then
		local folge = { "c", "u", "r", "e", "l" }
		local hatAlle, alleAlle, hat, alle = F.sammlungVon(p)
		voll = hatAlle >= alleAlle
		ueberschrift(-2, if voll then "Sammlung vollständig – alle " .. alleAlle .. " Teile" else "Sammlung – " .. hatAlle .. " von " .. alleAlle .. " Teilen")
		local zs = zeile(-1, 40)
		zs.Name = "Sammlung"
		local reihe: Frame = neu("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -20, 1, -12), ZIndex = 12 }, zs)
		neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, reihe)
		if (alle.m or 0) > 0 then table.insert(folge, "m") end -- nur wer den Skin aus dem Pass+ hat, sieht dieses Feld
		for nr, ra in folge do
			local S0 = { n = Werk.seltenName(ra) }
			local n, von = hat[ra] or 0, alle[ra] or 0
			local farbe = Werk.seltenFarbe(ra)
			local feld: Frame = neu("Frame", { Name = "Selten_" .. ra, BackgroundColor3 = BG, BackgroundTransparency = 0.68, BorderSizePixel = 0, Size = UDim2.new(1 / #folge, -6, 1, 0), LayoutOrder = nr, ClipsDescendants = true, ZIndex = 12 }, reihe)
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
			zeileS = eintrag(0, "Sammler-Belohnungen", #F.SAMMLER .. " von " .. #F.SAMMLER .. " Stufen abgeholt", "Fertig", GRUEN, nil)
		elseif st.da then
			zeileS = eintrag(0, "Sammler-Stufe " .. st.nr .. " von " .. #F.SAMMLER .. ": " .. FD.KISTEN[st.art].n, st.ab .. " Teile gesammelt – die Belohnung wartet", "Abholen", AKZENT, function() Aktion:FireServer("sammler") end, Bau.farbe(FD.KISTEN[st.art].c1))
		else
			zeileS = eintrag(0, "Sammler-Stufe " .. st.nr .. " von " .. #F.SAMMLER .. ": " .. FD.KISTEN[st.art].n, "Noch " .. (st.ab - hatAlle) .. " Teile bis zur Belohnung (" .. hatAlle .. " / " .. st.ab .. ")", "Noch nicht", BG, nil, Bau.farbe(FD.KISTEN[st.art].c1))
		end
		zeileS.Name = "SammlerZeile"
		if st then mitTruhe(zeileS, st.art, not st.da) end
	end
	local _, _, hatS, alleS = F.sammlungVon(p)
	local allesL, allesE = (hatS.l or 0) >= (alleS.l or 0), (hatS.e or 0) >= (alleS.e or 0)
	local GL = F.GLUECK
	local gl = math.clamp(tonumber(p.glueck) or 0, 0, GL.voll)
	ueberschrift(1, "Glücksleiste  " .. gl .. " / " .. GL.voll)
	local z = zeile(2, 22)
	local balken: Frame = neu("Frame", { Name = "Glueck", BackgroundColor3 = Bau.farbe(P.SELTEN.e.farbe), BorderSizePixel = 0, Size = UDim2.fromScale(gl / GL.voll, 1), ZIndex = 12 }, z)
	rund(balken, 6)
	absatz(3, if voll and #F.mythischFehlt(F.zierBesitz(p)) > 0 then "Du hast alle Teile der Sammlung. Von den Kisten bringt nur noch die Drachentruhe Neues: mythische Auren." elseif voll then "Du hast schon alle Teile: In Kisten stecken jetzt Coins, Pass-Punkte und Juwelen." else "Jede geöffnete Kiste füllt die Leiste (Blechkiste +" .. GL.punkte.b .. ", Große +" .. GL.punkte.g .. ", Mega +" .. GL.punkte.m .. ", Titan +" .. GL.punkte.t .. ", Drache +" .. GL.punkte.d .. (if allesL and allesE then "). Ist sie voll, gibt es " .. zahl(F.GLUECK_ERSATZ.v) .. " Coins dazu.\nPech-Schutz: Nach " else "). Ist sie voll, steckt in der Kiste zusätzlich ein episches oder legendäres Teil.\nPech-Schutz: Nach ") .. F.PECH .. " Kisten ohne Teil steckt in der nächsten sicher eines. Dein Stand: "
		.. math.clamp(tonumber(p.pech) or 0, 0, F.PECH) .. " / " .. F.PECH, WEISS)
	if next(da) then ueberschrift(-40, "Liegt für dich bereit") end
	local alleVorn = true
	for _, art in F.KISTEN_ARTEN do alleVorn = alleVorn and da[art] == true end
	if not alleVorn then ueberschrift(4, "Deine Kisten") end
	local nr, oben = 4, -40
	for _, art in F.KISTEN_ARTEN do
		local T = FD.KISTEN[art]
		local n = p.boxes[art] or 0
		local platz = if da[art] then oben + 1 else nr + 1
		local zeileK = eintrag(platz, T.n, "Du hast " .. n .. "   ·   " .. T.drops .. " Plätze, " .. math.floor(T.item * 100 + 0.5) .. " % Chance auf ein Teil je Platz", if n > 0 then "Öffnen" else "Keine da", if n > 0 then AKZENT else BG,
			if n > 0 then function() G.kisteSenden("kiste", art) end else nil, Bau.farbe(T.c1))
		mitTruhe(zeileK, art, n <= 0)
		bilderSeiten.chancen(platz + 1, art) -- die Chancen stehen immer schon vor dem Öffnen da
		if da[art] then oben += 2 else nr += 2 end
	end
	nr += 1
	ueberschrift(nr, "Kisten kaufen – mit Coins aus deinen Matches")
	for _, art in { "b", "g", "m" } do
		local T = FD.KISTEN[art]
		local einzel, pack = F.kistenPreis(art, 1) or 0, F.kistenPreis(art, F.PACK.n) or 0
		nr += 1
		local zeileE = eintrag(nr, T.n .. " kaufen und öffnen", T.drops .. " Plätze, " .. math.floor(T.item * 100 + 0.5) .. " % Chance auf ein Teil je Platz", zahl(einzel) .. " Coins", if p.coins >= einzel then AKZENT else BG,
			function() G.kisteSenden("kisteJetzt", art) end, Bau.farbe(T.c1))
		mitTruhe(zeileE, art, p.coins < einzel)
		nr += 1
		local zeileP = eintrag(nr, F.PACK.n .. " × " .. T.n, "Fünferpack: " .. math.floor(F.PACK.rabatt * 100 + 0.5) .. " % billiger (statt " .. zahl(einzel * F.PACK.n) .. ")", zahl(pack) .. " Coins", if p.coins >= pack then AKZENT else BG,
			function() Aktion:FireServer("kisteKauf", art, F.PACK.n) end, Bau.farbe(T.c1))
		mitTruhe(zeileP, art, p.coins < pack)
	end
	-- Titan-Kiste und Drachentruhe, je einmal mit Juwelen und einmal mit Coins. Der Text verspricht nur, was dieser Spieler wirklich bekommt:
	-- Wer schon alles hat, bekommt kein legendäres Teil mehr; wer alle mythischen Auren hat, bekommt den Ersatz
	local nichtsMehr = voll or (allesL and allesE and (hatS.r or 0) >= (alleS.r or 0))
	local function grosse(art: string, T: any, was: string, text: string)
		for i, coins in { false, true } do
			local preis, hat = if coins then T.coin else T.gem, if coins then p.coins else p.gems
			nr += 1
			local z0 = eintrag(nr, FD.KISTEN[art].n, if coins then "Dasselbe mit Coins bezahlen" else text, teuer(was .. (if coins then "Coins" else "Juwelen"), zahl(preis) .. (if coins then " Coins" else " Juwelen"), hat >= preis, if hat >= preis then AKZENT else BG,
				function() Aktion:FireServer(was, if coins then "coin" else "gem") end, Bau.farbe(FD.KISTEN[art].c1)))
			mitTruhe(z0, art, hat < preis)
		end
	end
	grosse("t", FD.TITAN, "titan", if nichtsMehr then "10 Plätze: Coins, Pass-Punkte und viele Juwelen" elseif allesL then "10 Plätze, seltene oder epische Teile und Juwelen" else "10 Plätze, ein legendäres Teil und Juwelen sicher")
	local fehlt, ersatz = #F.mythischFehlt(F.zierBesitz(p)), F.DRACHE.ersatz
	grosse("d", F.DRACHE, "drache", if fehlt > 0 then "Sicher eine mythische Aura, dazu der Inhalt der Titan-Kiste" else ersatz .. " Juwelen statt der Aura, dazu der Inhalt der Titan-Kiste")
	nr += 1
	absatz(nr, if fehlt > 0
		then "Drachentruhe: Die mythische Aura ist immer eine, die dir noch fehlt (" .. fehlt .. " von " .. #F.MYTHISCH .. "). Jede davon kommt gleich oft. Hast du alle, gibt es stattdessen " .. ersatz .. " Juwelen."
		else "Drachentruhe: Du hast alle " .. #F.MYTHISCH .. " mythischen Auren. Statt einer Aura gibt es darum " .. ersatz .. " Juwelen.")
	nr += 1
	local K = G.kisteLetzte
	if K then
		ueberschrift(nr, "Aus der " .. K.name .. ":")
		for _, x in K.inhalt do
			nr += 1
			local selten = (P.SELTEN[x.selten] or x.selten == "m") and x.selten ~= "c"
			local z0 = absatz(nr, x.text .. (if selten then "   (" .. Werk.seltenName(x.selten) .. ")" else ""), if selten then Werk.seltenFarbe(x.selten) else WEISS)
			z0.TextStrokeColor3, z0.TextStrokeTransparency = BG, Werk.umriss(z0.TextColor3)
		end
		nr += 1
	end
	ueberschrift(nr, "Angebote heute – jedes einmal pro Tag")
	for _, o in p.angebote or {} do
		nr += 1
		local preis = zahl(o.cost[2]) .. (if o.cost[1] == "gem" then " Juwelen" else " Coins")
		eintrag(nr, o.n .. "  ·  " .. o.tag, o.d .. (if o.old then "   (statt " .. zahl(o.old) .. ")" else ""), if o.gekauft then "Gekauft" else preis, if o.gekauft then GRUEN elseif (if o.cost[1] == "gem" then p.gems else p.coins) >= o.cost[2] then AKZENT else BG,
			if o.gekauft then nil else function() Aktion:FireServer("angebot", o.id) end)
	end
	absatz(nr + 1, "In den Kisten stecken Skins, Hüte, Auren (mythische nur in der Drachentruhe) und Schussfarben, die du noch nicht hast. Kisten gibt es auch am Matchende, im Blech-Pass, für Aufgaben und beim Aufstieg. " .. (if G.verkauf.verkauft() then "Bezahlt wird mit Coins und Juwelen aus dem Spiel." else "Bezahlt wird nur mit Coins und Juwelen aus dem Spiel – nie mit echtem Geld."))
end
-- Kisten-Film: steht in Kiste.luau
G.ton = nil :: ((string, number?, number?) -> any)? -- Main.client hängt hier die Töne ein
Werk.ton = function(name: string, tempo: number?, laut: number?): any
	return if G.ton then G.ton(name, tempo, laut) else nil
end
local film: Frame, kisteFilm: (any) -> (), filmZu: () -> () = Kiste.bauen(G, gui, knopf, G.kisteSenden)
G.filmOffen = G.filmOffen == true
G.kistenFilm = film
G.kistenTempo = 1 -- nur für Tests: kleiner = schneller
function G.kisteNeu(k: any)
	if k.art == "pass" then -- der mythische Skin aus dem Pass+ nutzt denselben Film; eine Kiste ist er nicht (Liste „Aus der …“)
		if G.menuOffen or not G.stand or G.stand.phase ~= "spiel" then kisteFilm(k) end
		return
	end
	G.kisteLetzte = k
	kisteFrei = os.clock() + Truhen.SPERRE
	if not G.menuOffen and G.stand and G.stand.phase == "spiel" then
		-- das Match läuft schon: kein Film mitten im Kampf
		G.meldung(tostring(k.name) .. " geöffnet – der Inhalt steht im Menü unter Kisten.", true)
		return
	end
	if G.menuOffen then zeichnen() end
	kisteFilm(k)
end

-- Besitzer-Menü (nur mit dem Merkmal vom Server, siehe Besitzermenue.luau)
function seiten.besitzer()
	require(script.Parent.Besitzermenue).seite({ G = G, neu = neu, zeile = zeile, knopf = knopf, senden = function(...: any) Aktion:FireServer(...) end,
		WEISS = WEISS, GRAU = GRAU, AKZENT = AKZENT, BG2 = BG2, FETT = FETT, NORMAL = NORMAL })
end

local function dailyZeile(p: any)
	-- Das Code-Wort selbst darf nie übersetzt werden (man tippt es ab): fester Text, nur der Rest in der gewählten Sprache
	local zeileCode = absatz(2, "", WEISS)
	zeileCode:SetAttribute("Fest", true)
	zeileCode.Text = Sprache.t("Daily-Code heute: ") .. tostring(p.daily) .. Sprache.t("   (einmal pro Tag, " .. zahl(R.DAILY_COINS) .. " Coins)")
end
function seiten.code()
	local p = G.profil
	if not p then return end
	ueberschrift(1, "Daily-Code")
	local offen = false
	if (tonumber(p.gesamt) or p.level) < R.DAILY_LEVEL then
		absatz(2, "Den Daily-Code gibt es ab Level " .. R.DAILY_LEVEL .. ". Er bringt jeden Tag " .. zahl(R.DAILY_COINS) .. " Coins.")
	elseif p.dailyDa then
		absatz(2, "Daily-Code eingelöst  ·  Morgen gibt es einen neuen.", GRUEN)
	else
		offen = true
		dailyZeile(p)
	end
	-- Dasselbe Feld nimmt auch Codes, die der Besitzer verteilt (src/server/Codelager.luau): auf jedem Level und auch nach dem Daily-Code
	if not offen then ueberschrift(3, "Code eingeben") end
	local vorgabe = if offen then tostring(p.daily) else ""
	local getippt = G.codeText -- die Seite wird bei jedem neuen Profil frisch gebaut: Angefangenes bleibt stehen
	local z = zeile(4, 48)
	local feld: TextBox = neu("TextBox", { BackgroundColor3 = BG, BackgroundTransparency = 0.5, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 7), Size = UDim2.new(1, -190, 0, 34), Text = if getippt and getippt ~= "" then getippt else vorgabe, PlaceholderText = Sprache.t("Code eingeben"), TextSize = 17, Font = FETT,
		TextColor3 = WEISS, ClearTextOnFocus = offen, ZIndex = 13 }, z)
	feld:SetAttribute("Fest", true) -- das Tageswort steht schon da: ein Tipp auf „Einlösen“ reicht
	rund(feld, 6)
	feld:GetPropertyChangedSignal("Text"):Connect(function() G.codeText = if feld.Text ~= vorgabe then string.sub(feld.Text, 1, 40) else nil end)
	local b = knopf(z, "Einlösen", AKZENT, function()
		if feld.Text == "" then return end
		G.codeText = nil
		Aktion:FireServer("code", string.sub(feld.Text, 1, 40))
	end)
	b.AnchorPoint = Vector2.new(1, 0)
	b.Position = UDim2.new(1, -8, 0, 7)
	b.Size = UDim2.fromOffset(160, 34)
	b.ZIndex = 13
	absatz(5, "Hier gehen auch besondere Codes. Jeden kannst du einmal einlösen.")
end

-- Raketenkrieg: Das Basis-Menü (Taste B) klappt seit dem Umbau am Bildrand auf (Basismenue.luau hängt sich hier ein)
G.basismenue = nil :: ((boolean, number?) -> ())?

-- Weniger als die halbe Kraft: Dann steht die Reparatur im Zombie-Shop ganz oben
local function zmKaputt(): boolean
	local f = spieler.Character
	local h = f and f:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0 and h.Health < h.MaxHealth * 0.5
end
local zmVor: { [string]: number } = {} -- Stufen beim letzten Zeichnen: Ist eine höher, leuchtet ihre Zeile kurz grün auf
-- Zombie-Shop (Taste B): eigenes kleines Menü über denselben Kasten. Oben die Verstärkungen (das Menü bleibt offen: davon kauft man mehrere), unten die Waffen
function seiten.zmshop()
	local s = G.stand
	local punkte = 0
	if s then
		for _, e in s.tafel do
			if e.uid == spieler.UserId then punkte = e.punkte end
		end
	end
	local zm = s and s.zm
	local stufen: { [string]: number } = if zm then zm.stufen else {}
	live.zm1 = ueberschrift(1, "Du hast " .. zahl(punkte) .. " Punkte")
	absatz(2, "Treffer geben 10 Punkte, Abschüsse 30 (Kopfschuss 50). Alles hier gilt nur in diesem Match.")
	absatz(3, "Perks, Granaten, Fallen und die Zufallskiste stehen auf der Karte. Während der Welle kaufst du nur dort.") -- [B]
	local nr = 3
	local function ware(kopf: string, info: string, preis: number?, was: string): Frame
		nr += 1
		if not preis then return eintrag(nr, kopf, info, "Voll ausgebaut", GRUEN) end
		return eintrag(nr, kopf, info, zahl(preis) .. " Punkte", if punkte >= preis then AKZENT else BG, function() Aktion:FireServer("zmKauf", was) end)
	end
	local kaputt = zmKaputt()
	local function reparatur() ware("Reparatur", "Sofort wieder volles Leben", Laden.reparatur(s and s.runde or 1), "repar") end
	if kaputt then reparatur() end
	for _, w in Laden.WAREN do
		local n = stufen[w.id] or 0
		local z = ware(w.n .. (if n > 0 then " (Stufe " .. n .. ")" else ""), w.d, Laden.preis(w.id, n + 1), w.id)
		if n > 0 and n == (zmVor[w.id] or 0) + 1 then
			local licht: Frame = neu("Frame", { Name = "Gekauft", BackgroundColor3 = GRUEN, BackgroundTransparency = 0.35, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 11 }, z)
			rund(licht, 8)
			TweenService:Create(licht, TweenInfo.new(0.8), { BackgroundTransparency = 1 }):Play()
		end
		zmVor[w.id] = n
	end
	if not kaputt then reparatur() end
	nr += 1
	ueberschrift(nr, "Waffen")
	for i, x in D.WAFFEN do
		local preis = R.ZM_PREIS[x.id]
		if preis and i == G.waffeWi then
			nr += 1
			eintrag(nr, x.n, x.info, "Ausgerüstet", GRUEN) -- die Waffe in der Hand: nichts zu kaufen
		elseif preis then
			nr += 1
			eintrag(nr, x.n, x.info, zahl(preis) .. " Punkte", if punkte >= preis then AKZENT else BG, function()
				Aktion:FireServer("zmKauf", i)
				G.menu(false)
			end)
		end
	end
end

local letzteSeite = ""
-- Monatswechsel: Offene Pass-Belohnungen hat der Server gutgeschrieben. Einmal melden, sobald man in der Lobby steht und das Ladebild weg ist.
local saisonGesagt: string? = nil
local function saisonMelden()
	local t = G.profil and G.profil.neuSaison
	if type(t) ~= "string" or t == saisonGesagt or not G.stand or G.stand.phase ~= "pause" or G.filmOffen then return end
	saisonGesagt = t
	task.delay(6, function() G.meldung(t, true) end)
end
-- Tagesshop: ein Hinweis in der Lobby, solange das Tagesgeschenk noch wartet (= heute noch nicht am Menü gewesen), höchstens einmal je Tag
-- und Besuch. Genannt wird das erste Teil der Reihe, das man noch nicht hat.
local shopGesagt: number? = nil
local shopWartet = false
-- Das Teil, das jetzt genannt würde (nil: gerade passt es nicht)
local function shopTeil(): any
	local p = G.profil
	local s = p and p.shop
	if type(s) ~= "table" or shopGesagt == s.tag or not (p.geschenk and p.geschenk.da) or p.st.matches < 1 or not G.stand or G.stand.phase ~= "pause" or G.filmOffen then return nil end
	for _, x in s.teile do
		if not (if x.t == "h" then p.huete else p.skins)[tostring(x.i)] then return x end
	end
	return nil
end
local function shopMelden()
	if shopWartet or not shopTeil() then return end
	shopWartet = true
	task.delay(9, function()
		shopWartet = false
		local x = shopTeil() -- erst jetzt wählen: In den 9 s kann das Match beginnen, ein Film laufen oder das Teil gekauft werden
		if not x then return end -- nicht gezeigt: Er darf später noch kommen
		shopGesagt = G.profil.shop.tag
		G.meldung("Heute im Tagesshop: " .. F.lohnText({ k = "i", t = x.t, i = x.i }) .. " für " .. zahl(x.neu) .. " Coins – Menü „Kisten“", true)
	end)
end
-- Pulsierende Marke an einem Reiter: hier wartet etwas (Pass-Belohnungen, Waffe zum Leisten)
local function marke(reiter: string, t: string)
	local b = reiterKnopf[reiter]
	if not b then return end
	local m = b:FindFirstChild("Hinweis") :: TextLabel?
	if not m then
		if t == "" then return end
		local neuM: TextLabel = neu("TextLabel", { Name = "Hinweis", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 8, 0, -12), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = GRUEN,
			BorderSizePixel = 0, TextColor3 = BG, TextSize = 11, Font = FETT, Text = "", ZIndex = 14 }, b)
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
		local da = Z.bereit(G.profil)
		local pass = da.pass
		marke("code", if da.code then "!" else "")
		marke("pass", if pass > 99 then "99+" elseif pass > 0 then tostring(pass) else "")
		local kauf = Z.kauf(G.profil)
		marke("arsenal", if kauf and kauf.jetzt then "!" else "")
	end
	local b = reiterKnopf.kisten
	if not b then return end
	local p = G.profil
	local n = 0
	if p and p.boxes then n = kistenDa(p) end
	if p and type(p.geschenk) == "table" and p.geschenk.da then n += 1 end -- das Tagesgeschenk zählt wie eine wartende Kiste
	if p and type(p.skins) == "table" and type(p.sammler) == "number" then
		-- eine abholbare Sammler-Stufe ebenso
		local hat, alle = F.sammlungVon(p)
		local st = F.sammlerStufe(hat, alle, p.sammler)
		if st and st.da then n += 1 end
	end
	local m = b:FindFirstChild("Marke") :: TextLabel?
	if not m then
		if n <= 0 then return end
		local neuM: TextLabel = neu("TextLabel", { Name = "Marke", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 8, 0, -12), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = AKZENT,
			BorderSizePixel = 0, TextColor3 = WEISS, TextSize = 11, Font = FETT, Text = "", ZIndex = 14 }, b)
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
seiten.arsenal, seiten.skins, seiten.auren, seiten.schuesse, seiten.effekte = bilderSeiten.arsenal, bilderSeiten.skins, bilderSeiten.auren, bilderSeiten.schuesse, bilderSeiten.effekte
G.seiten = bilderSeiten
function seiten.laden() G.laden.seite() end
require(script.Parent.Kauffenster).start(G)
G.kaufkarte.start(G, { inhalt = inhalt, senden = function(...: any) Aktion:FireServer(...) end, knopf = knopf, zahl = zahl })
G.lohn = Lohn.bauen(G, gui, hud, knopf)
Rang.eigen = function(): any return G.profil end
Rang.gold.lage = function(): (string?, boolean) return if G.stand then G.stand.phase else nil, G.menuOffen or G.filmOffen == true end
Rang.gold.platz = function(): Instance? return meldungen end
Rang.gold.danach = function() if G.lohn then G.lohn.zielNeu() end end
local function knoepfeIn(o: Instance): { any }
	local l = {}
	for _, k in o:GetDescendants() do
		if k:IsA("GuiButton") and k.Selectable ~= false then table.insert(l, k) end
	end
	return l
end
-- „Auren“, „Schüsse“ und „Effekte“ haben keinen eigenen Reiter: Sie gehören zu „Skins“ (dort sitzt der Umschalter)
function G.oben(seite: string): string
	return if seite == "auren" or seite == "schuesse" or seite == "effekte" then "skins" elseif seite == "besitzer" then "fortschritt" else seite
end
zeichnen = function()
	local p = G.profil
	local oben = G.oben(G.reiter)
	if p then
		geldTeile.level.Text = (if (p.pr or 0) > 0 then "Prestige " .. p.pr .. " · " else "") .. "Level " .. p.level
		geldTeile.coins.Text = zahl(p.coins)
		geldTeile.gems.Text = zahl(p.gems)
	end
	for id, b in reiterKnopf do
		b.BackgroundColor3 = if id == oben then AKZENT else WEISS
		b.BackgroundTransparency = if id == oben then 0.05 else Glas.KNOPF
		b.TextColor3 = WEISS
		local st = b:FindFirstChildOfClass("UIStroke")
		if st then
			st.Color = WEISS
			st.Transparency = if id == oben then 0.1 else 0.68
			st.Thickness = if id == oben then 2.2 else 1.4
		end
	end
	local gleich = letzteSeite == G.reiter
	local y = if gleich then inhalt.CanvasPosition else Vector2.zero
	letzteSeite = G.reiter
	if not gleich then G.geschenkVorn, G.kistenVorn, G.prestigeFrage, G.kaufFrage, G.besitzerFrage = nil, nil, false, nil, nil end
	local gewaehlt = GuiService.SelectedObject
	local warGewaehlt = gewaehlt ~= nil and gewaehlt:IsDescendantOf(menu)
	local stelle = if warGewaehlt and gleich then table.find(knoepfeIn(inhalt), gewaehlt) else nil
	G.laden.weg()
	bilderSeiten.vorher(G.reiter)
	for _, k in inhalt:GetChildren() do
		if k:IsA("GuiObject") then k:Destroy() end
	end
	table.clear(live)
	letzterSchluessel = ""
	local f = seiten[G.reiter]
	if f then f() end
	inhalt.CanvasPosition = y
	titel.Text = if G.reiter == "zmshop" then "ZOMBIE-SHOP" else "BLECHDUELL"
	geld.Visible = not (Hud.klein and G.reiter == "zmshop") -- Handy: Dort zählen Punkte, und der lange Titel braucht den Platz
	reiterMarke()
	-- Controller: Wurde der gewählte Knopf neu gebaut, geht die Auswahl nicht verloren – gleiche Stelle auf der Seite, sonst der Reiter
	-- (Zombie-Shop und Basis-Menü haben keinen Reiter: dort der erste Knopf)
	if warGewaehlt and gewaehlt and not gewaehlt:IsDescendantOf(menu) then
		local da = knoepfeIn(inhalt)
		-- „Kaufen“, „Ausrüsten“ und „Anlegen“ sitzen links in der Vorschau, nicht in der Liste: Dort bleibt der neue Knopf an derselben Stelle gewählt
		local links = if gleich and not stelle and gewaehlt.Name == "Kaufen" then bilderSeiten.tafel:FindFirstChild("Kaufen", true) else nil
		GuiService.SelectedObject = if stelle and #da > 0 then da[math.min(stelle, #da)] else (links or reiterKnopf[oben] or da[1])
	end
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
	neu("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 7 }, b)
	neu("UIPadding", { PaddingLeft = UDim.new(0, if #REITER > 8 then 1 else 4), PaddingRight = UDim.new(0, if #REITER > 8 then 1 else 4), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, b)
	b.LayoutOrder = i
	b.ZIndex = 12
	reiterKnopf[r[1]] = b
end
G.laden.start(G, { inhalt = inhalt, senden = function(...: any) Aktion:FireServer(...) end, knopf = knopf, zahl = zahl, ueberschrift = ueberschrift, absatz = absatz, seiten = bilderSeiten, reiter = reiterKnopf.laden })
-- Sprache: Der Knopf zeigt die gerade eingestellte und öffnet das Fenster mit allen (Sprachwahl.luau). s = Kürzel oder „auto“ (wie in Roblox)
G.sprachwahl.start(G, gui, leiste, knopf, UDim2.new(1 / (#REITER + 2), -6, 0, 34))
function G.sprache(s: string, merken: boolean?)
	if not G.sprachwahl.setzen(s) then return end
	if merken then Aktion:FireServer("sprache", s) end
	if G.menuOffen then zeichnen() end
end
Text.beobachten(gui)
Text.beobachtenKind(workspace, "Lobby") -- Schilder gibt es nur in der Lobby; schwebende Wörter im Match übersetzt Waffe.luau selbst
local zu = knopf(leiste, "× (M)", BG2, function() G.menu(false) end)
zu.Size = UDim2.new(1 / (#REITER + 2), -6, 0, 34)
zu.LayoutOrder = 99
zu.ZIndex = 12

-- Das Menü gleitet von unten ins Bild (auch nach der Rangliste am Matchende)
local menuGross: UIScale = neu("UIScale", { Scale = 1 }, menu)
function G.menuGleiten()
	menu.Position = menuOrt(40)
	menuGross.Scale = 0.95
	TweenService:Create(menu, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = menuOrt(0) }):Play()
	TweenService:Create(menuGross, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end
-- Controller: Öffnet sich ein Fenster, ist sein erster Knopf schon gewählt; beim Schließen ist die Auswahl weg
function G.padWahl(fenster: Instance?, zuerst: GuiObject?)
	if not fenster then
		GuiService.SelectedObject = nil
		return
	end
	if G.eingabe() ~= "pad" then return end
	local ziel: any = zuerst
	if not ziel then
		for _, o in fenster:GetDescendants() do
			if o:IsA("TextButton") and o.Name ~= "MausFrei" then
				ziel = o
				break
			end
		end
	end
	GuiService.SelectedObject = ziel
end

-- Belohnung, Rangliste und Kisten-Film liegen als Glas über dem ganzen Bild: Solange eins davon da ist, ist das Menü dahinter weg (sonst läse man
-- beides durcheinander), und die Spielwelt ist unscharf.
local menuAuf = true
local verdeckt: { [string]: boolean } = {}
local function menuBild()
	menu.Visible = menuAuf and next(verdeckt) == nil
	Glas.unscharf("menue", menu.Visible)
end
function G.deckt(grund: string, an: boolean)
	if an and grund ~= "sprache" then G.sprachwahl.zu() end -- nie zwei Fenster übereinander
	verdeckt[grund] = if an then true else nil
	Glas.unscharf(grund, an)
	menuBild()
	if menu.Visible then G.seiten.buehne.weiter() end -- die Bild-Schleife der Bühne endet, solange das Menü verdeckt ist
end
function G.menu(an: boolean, reiter: string?)
	if reiter == "rkshop" then -- liegt am Bildrand, das große Menü bleibt zu
		if G.menuOffen and an then G.menu(false) end
		if G.basismenue then G.basismenue(an) end
		return
	end
	if G.basismenue then G.basismenue(false) end
	-- Nach dem Match bleibt das Ergebnis-Menü offen; in der Lobby (Pause) darf man es schließen und herumlaufen
	if not an and G.stand and G.stand.phase == "ende" then an = true end
	G.menuOffen = an
	if not an then G.lohn.zu() end -- sonst bliebe die Belohnung ohne Mauszeiger stehen
	-- Fähigkeiten-Karten: Mit dem Menü gehen sie, ohne es sind sie sofort wieder da (nicht erst mit dem nächsten Stand, bis zu 1 s später)
	if an then
		wahl.Visible = false
	elseif G.stand and G.stand.phase == "spiel" and G.stand.klWahl then
		(G :: any).klWahl(G.stand.klWahl, if G.stand.klPhase == "wahl" then G.stand.rest else nil)
	end
	if not an then filmZu() end -- die Kisten-Animation gehört zum Menü (ihr Knopf gibt die Maus frei)
	G.sprachwahl.zu() -- ebenso das Fenster mit den Sprachen
	if reiter then G.reiter = reiter elseif G.reiter == "zmshop" then G.reiter = "spielen" end
	if G.reiter == "laden" and not G.laden.offen() then G.reiter = "spielen" end -- mitten im Kampf gibt es keinen Laden
	local neuAuf = an and not menuAuf
	menuAuf = an
	if neuAuf then G.geschenkVorn, G.kistenVorn, G.prestigeFrage, G.kaufFrage, G.besitzerFrage = nil, nil, false, nil, nil end -- auch die Rückfragen gelten nur, solange die Seite offen ist
	menuBild()
	if neuAuf then
		local ein = G.eingabe()
		zu.Text = if ein == "pad" then "× (B)" elseif ein == "touch" then "×" else "× (M)"
		if ein == "pad" then G.klickZeit = os.clock() end -- dieselbe Taste, die das Menü öffnet, drückt nicht gleich den ersten Knopf
	end
	hud.Visible = not an
	kreuzGui.Enabled = not an
	Hud.menuAuf = an
	Hud.toasts()
	Hud.chat("menue", an == true)
	if an then zeichnen() else
		G.laden.zu()
		bilderSeiten.zu()
	end
	if neuAuf then G.menuGleiten() end
	if neuAuf then
		G.padWahl(menu, G.ersterKnopf())
	elseif not an then
		G.padWahl(nil)
		if wahl.Visible then G.padWahl(wahl, G.wahlKarten()[1]) end -- die Fähigkeiten-Karten sind noch offen: wieder die erste wählen
	end
end

-- Der Knopf, der im Menü zuerst gewählt sein soll (Controller): der Reiter; der Zombie-Shop hat keinen, dort der erste Kauf
function G.ersterKnopf(): GuiObject?
	return reiterKnopf[G.oben(G.reiter)] or knoepfeIn(inhalt)[1]
end

function G.profilNeu(p: any)
	local alt = G.profil
	G.profil = p
	if p.shop then p.shop.seit = os.clock() end -- ab hier läuft die Restzeit des Tagesshops
	if p.geschenk then p.geschenk.seit = os.clock() end -- und die bis zum nächsten Tagesgeschenk
	G.lohn.profil(alt, p)
	if G.menuOffen then zeichnen() else reiterMarke() end
end

-- Alles, was das Menü außer den "live"-Beschriftungen aus dem Stand zeigt. Ändert sich der Schlüssel nicht, bleibt das Menü unberührt.
local function menuSchluessel(s: any, reiter: string): string
	local t: { string } = { reiter, s.phase, tostring(s.sieger), tostring(s.ergebnis ~= nil), s.version or "" }
	if reiter == "spielen" then
		for _, w in s.wahl or {} do table.insert(t, w.modusName .. w.karteName) end -- (Stimmen ändern nur die Kacheln: liveAktualisieren)
	elseif reiter == "zmshop" then
		for _, e in s.tafel do
			if e.uid ~= spieler.UserId then continue end
			for id, preis in R.ZM_PREIS do table.insert(t, id .. tostring(e.punkte >= preis)) end
			for _, w in Laden.WAREN do
				local n = s.zm and s.zm.stufen[w.id] or 0
				table.insert(t, w.id .. n .. tostring(e.punkte >= (Laden.preis(w.id, n + 1) or 0)))
			end
			local rep = Laden.reparatur(s.runde or 1)
			table.insert(t, "repar" .. rep .. tostring(e.punkte >= rep) .. tostring(zmKaputt()))
		end
		table.insert(t, "waffe" .. tostring(G.waffeWi))
	end
	table.sort(t)
	return table.concat(t, "|")
end

local function liveAktualisieren(s: any)
	if live.pause then live.pause.Text = if s.wartet then "Stimm ab – kurz nach der ersten Stimme startet das Match:" else "Nächstes Match in " .. s.rest .. " s – stimm ab:" end
	if live.pause and G.wahlNeu then G.wahlNeu(s) end
	if live.zm1 then
		for _, e in s.tafel do
			if e.uid == spieler.UserId then live.zm1.Text = "Du hast " .. zahl(e.punkte) .. " Punkte" end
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
local obenUhr: TextLabel = Hud.uhr
G.uhrText = obenUhr
local letztePhase = ""
function G.standNeu(s: any)
	local vorher = G.stand
	G.stand = s
	G.lohn.stand(vorher, s)
	G.laden.stand()
	-- Anzeige oben
	obenUhr.Text = if s.phase == "spiel" then (if s.ohneUhr then "Welle " .. s.runde elseif s.modus == "kl" and s.klPhase ~= "kampf" then "Pause" else zeit(s.rest)) else ""
	-- die letzten 10 Sekunden: Uhr in Rot
	obenUhr.TextColor3 = if s.phase == "spiel" and not s.ohneUhr and type(s.rest) == "number" and s.rest <= 10 then ROT else WEISS
	G.klWahl(if s.phase == "spiel" then s.klWahl else nil, if s.klPhase == "wahl" then s.rest else nil) -- in der Runde läuft die Uhr der Runde, nicht die der Wahl
	eigene.Text = ""
	if s.modus == "kl" and s.phase == "spiel" and s.ups then
		local l = {}
		for _, u in P.LISTE do
			local n = s.ups[u.id]
			if n then table.insert(l, u.n .. (if n > 1 then " " .. n else "")) end
		end
		eigene.Text = table.concat(l, "  ·  ")
	end
	G.eigeneBilder(if eigene.Text ~= "" then s.ups else nil)
	schrott.Text = ""
	if s.modus == "rk" and s.phase == "spiel" and s.rk and s.rk.seiten[1] then
		schrott.Text = string.format('%s Schrott  <font color="#f0f4fc">+%d/s  ·  %s</font>', zahl(s.rk.schrott), s.rk.plus, ({ tastatur = "B = Basis", pad = "Steuerkreuz runter = Basis", touch = "Knopf BASIS" })[G.eingabe()])
	end
	if s.modus == "zm" and s.phase == "spiel" then
		-- Zombies: eigene Punkte und die Taste zum Shop – beides stand nur auf der Punktetafel und im Menü
		local _, ich = Hud.platz(s, spieler.UserId)
		if ich then
			schrott.Text = if Hud.handy then zahl(ich.punkte or 0) .. " Punkte" else string.format('%s Punkte <font color="#f0f4fc"> ·  %s</font>', zahl(ich.punkte or 0), ({ tastatur = "B = Shop", pad = "Steuerkreuz runter = Shop", touch = "Knopf SHOP" })[G.eingabe()])
		end
	end
	Hud.band(s, spieler.UserId)
	-- Handy: Kampfknöpfe nur, wo sie etwas tun (in der Lobby verdecken sie sonst nur die Halle)
	if G.touch then
		-- Die Symbole erklären sich nach ein paar Matches von selbst: Das Wort darunter steht nur in den ersten drei
		local st = G.profil and G.profil.st
		if st then Glas.woerter((st.matches or 0) < 3) end
		local kampf = s.phase == "spiel" and not s.untaetig and not wahl.Visible -- während der Fähigkeiten-Wahl keine Kampf-Knöpfe hinter den Karten
		for _, name in { "feuer", "zielen", "laden", "ducken", "sprint" } do
			local b = Hud.teile[name]
			if b and b.Visible ~= kampf then b.Visible = kampf end
		end
	end
	if s.phase == "pause" then
		obenUhr.Text = if s.wartet then "LOBBY" else "Start in " .. zeit(s.rest)
	end
	for i, b in G.rkKnoepfe do
		-- 1 = BASIS (im Raketenkrieg) bzw. SHOP (Zombies), 2 = NUTZEN (nur Raketenkrieg)
		b.Visible = s.phase == "spiel" and (s.modus == "rk" or (s.modus == "zm" and (i == 1 or G.zmNah == true))) -- [B] NUTZEN steht bei Zombies nur, wenn man vor etwas steht
		if i == 1 then
			if s.modus == "zm" then Glas.wechseln(b, "shop", "SHOP") else Glas.wechseln(b, "basis", "BASIS") end
		end
	end
	if Hud.teile.granate then Hud.teile.granate.Visible = s.phase == "spiel" and s.modus == "zm" and not s.untaetig end -- [B]
	if tafel.Visible then tafelFuellen(tafel, s) end
	saisonMelden()
	shopMelden()
	if s.phase ~= letztePhase then
		letztePhase = s.phase
		if Hud.teile.leben then Hud.teile.leben.Visible = s.phase ~= "pause" and not Hud.wahlDeckt end -- in der Lobby gibt es nichts zu verlieren (beim Zuschauen blendet Zuschauen.luau es aus)
		tafel.Visible = false -- am Handy ist TAFEL ein Umschalter: nie ins nächste Match mitnehmen
		if s.phase == "ende" then filmZu() end -- die Belohnung kommt gleich
		if s.phase == "spiel" then
			G.menu(false)
		elseif s.phase == "pause" and vorher == nil then
			-- erster Blick in die Lobby: nicht mit einem Fenster zudecken, sondern kurz erklären
			G.menu(false)
			task.delay(1.5, function()
				G.meldung(if G.eingabe() == "touch" then "Willkommen in der Lobby! Geh auf ein Portal zum Abstimmen · MENÜ für Arsenal und Skins" elseif G.eingabe() == "pad" then "Willkommen in der Lobby! Geh auf ein Portal zum Abstimmen · Steuerkreuz hoch öffnet das Menü" else "Willkommen in der Lobby! Geh auf ein Portal zum Abstimmen · M öffnet das Menü", true)
			end)
		else
			-- Zur Pause nichts wegreißen: den laufenden Kisten-Film nicht und auch keine Seite, die man gerade ansieht
			local bleibt = s.phase == "pause" and (G.filmOffen or (G.menuOffen and G.reiter ~= "zmshop"))
			G.menu(true, if bleibt then nil else "spielen")
		end
	elseif G.menuOffen and (G.reiter == "spielen" or G.reiter == "zmshop") and (not vorher or s.phase ~= "spiel" or G.reiter == "zmshop") then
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
local wahlSeit = 0 -- wann die Karten aufgegangen sind
local wahlSperre = 0.6 -- so lange nehmen frische Karten keinen Druck an
-- imKampf: Die anderen kämpfen noch. Dann stehen die Karten unten, damit man beim Zuschauen etwas sieht, und lassen die Karte „Du schaust zu“ frei
-- (dort wechselt ein Tipp zum nächsten Roboter). zu: Auf kleinen Bildschirmen bleibt nur die Überschrift stehen, ein Tipp darauf holt die Karten zurück.
local wahlKampf, wahlZu = false, false
local wahlAuf: TextButton = neu("TextButton", { Name = "Auf", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 23 }, wahl)
local function wahlOrt(imKampf: boolean, zu: boolean)
	wahlKampf, wahlZu = imKampf, zu
	wahl.AnchorPoint = Vector2.new(0.5, if imKampf then 1 else 0.5)
	wahl.Position = if imKampf then UDim2.new(0.5, 0, 1, -97) else UDim2.new(0.5, 0, 0.5, if Hud.klein then -14 else 0)
	wahl.Size = if zu then UDim2.fromOffset(330, 42) else UDim2.new(0.92, 0, 0, if imKampf and Hud.klein then 224 else 250)
	wahlReihe.Visible = not zu
	wahlAuf.Visible = zu
end
wahlAuf.Activated:Connect(function()
	wahlSeit = os.clock()
	wahlOrt(wahlKampf, false)
end)
-- Zuschauen: Er wechselt zum nächsten Roboter, will also etwas sehen
function G.wahlFalten()
	if wahl.Visible and wahlKampf and not wahlZu and Hud.klein then wahlOrt(true, true) end
end
-- Schrift auf klarem Glas: Dahinter kann alles stehen, hell oder bunt. Ein kräftiger dunkler Umriss trennt die Buchstaben davon, das Glas bleibt klar
local function lesbar(l: TextLabel, dick: number)
	l.TextStrokeTransparency = 1 -- der feine eingebaute Umriss (1 Bildpunkt) reichte nicht
	neu("UIStroke", { Name = "Umriss", Color = Color3.fromRGB(4, 5, 12), Thickness = if Hud.klein then dick * 0.8 else dick, Transparency = 0.08, LineJoinMode = Enum.LineJoinMode.Round, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, l)
end
function G.klWahl(liste: any, rest: number?)
	if not liste then
		if wahl.Visible then G.padWahl(nil) end
		wahl.Visible = false
		wahlSchluessel = ""
		for _, b in wahlKarten do b:Destroy() end -- mit ihnen enden auch die schwenkenden 3D-Bilder
		wahlKarten = {}
		return
	end
	local warDa = wahl.Visible
	wahl.Visible = not G.menuOffen -- das Menü liegt sonst unter dem Fähigkeiten-Fenster und lässt sich am Handy nicht schließen
	if wahl.Visible and not warDa then
		wahlSeit = os.clock()
		wahlSperre = if rest then 0.6 else 1 -- eben noch gekämpft: Der Finger liegt noch am Abzug
		wahlOrt(rest == nil, false) -- nur beim Aufgehen: Endet die Runde, rückt nichts unter der Maus weg
	elseif rest and wahlZu then
		wahlSeit = os.clock()
		wahlOrt(false, false) -- die Runde ist vorbei: Jetzt läuft die Uhr der Wahl
	end
	wahlTitel.Text = if rest then "WÄHLE EINE FÄHIGKEIT  ·  noch " .. tostring(rest) .. " s" else "WÄHLE EINE FÄHIGKEIT"
	local schluessel = ""
	for _, u in liste do schluessel ..= u.id .. "," end
	if schluessel == wahlSchluessel then
		if wahl.Visible and not warDa then G.padWahl(wahl, wahlKarten[1]) end
		return
	end
	wahlSchluessel = schluessel
	for _, b in wahlKarten do b:Destroy() end
	wahlKarten = {}
	local bildB = if Hud.klein then (if rest then 56 else 44) else 84 -- am Handy sind die Karten schmal: kleineres Bild, dafür Platz für den Text
	for i, u in liste do
		local farbe = Color3.fromHex(u.farbe)
		local b: TextButton = neu("TextButton", { Name = "Karte" .. i, Text = "", BackgroundColor3 = WEISS, BackgroundTransparency = 0.9, BorderSizePixel = 0, Size = UDim2.new(1 / #liste, -10, 1, 0), LayoutOrder = i, AutoButtonColor = true, ZIndex = 21 }, wahlReihe)
		rund(b, 16)
		neu("UIGradient", { Name = "Glanz", Rotation = 90, Transparency = Glas.kurve(0, 0, 0.3, 0.45, 0.75, 0.6, 1, 0.1) }, b)
		neu("UIGradient", { Rotation = 70, Transparency = Glas.kurve(0, 0.05, 0.4, 0.6, 0.75, 0.75, 1, 0.25) }, neu("UIStroke", { Color = farbe:Lerp(WEISS, 0.45), Thickness = 1.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b))
		local selten: TextLabel = neu("TextLabel", { Name = "Selten", BackgroundTransparency = 1, Text = SELTEN_GROSS[u.selten] or string.upper(u.selten), TextSize = 14, Font = FETT, TextColor3 = farbe:Lerp(WEISS, 0.15), TextStrokeColor3 = BG, TextStrokeTransparency = 0.35, ZIndex = 22 }, b)
		passend(selten, 14)
		lesbar(selten, 2)
		buehne(neu("Frame", { Name = "Buehne", ZIndex = 21 }, b), farbe, 21, true)
		local bild: Frame = neu("Frame", { Name = "Bild", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(bildB, bildB), ZIndex = 23 }, b)
		-- je Bild (45 bis 78 Teile) ein eigener Augenblick: vier auf einmal wären ein Ruckler
		local function malen() if b.Parent then PerkBild.bild(bild, u.id, true) end end
		if i == 1 then malen() else task.delay(0.03 * (i - 1), malen) end
		Werk.plopp(bild, 0.25 + 0.07 * i, 0.4)
		local titel: TextLabel = neu("TextLabel", { Name = "Titel", BackgroundTransparency = 1, TextStrokeColor3 = BG, TextStrokeTransparency = 0.5, Text = u.n, TextSize = 18, Font = FETT, TextColor3 = WEISS, TextWrapped = true, ZIndex = 22 }, b)
		passend(titel, if Hud.klein then 16 else 20)
		lesbar(titel, 2.4)
		local text: TextLabel = neu("TextLabel", { Name = "Text", BackgroundTransparency = 1, TextStrokeColor3 = BG, TextStrokeTransparency = 0.35, Text = u.d, TextSize = 14, Font = FETT, TextColor3 = WEISS, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 22 }, b)
		passend(text, if Hud.klein then 14 else 16)
		lesbar(text, 2.2)
		local stufe: TextLabel = neu("TextLabel", { Name = "Stufe", BackgroundTransparency = 1, TextStrokeColor3 = BG, TextStrokeTransparency = 0.35, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -4), Text = "Stufe " .. u.stufe .. " von " .. u.max, TextSize = 13, Font = FETT, TextColor3 = WEISS, ZIndex = 22 }, b)
		passend(stufe, 14)
		lesbar(stufe, 2)
		b.Activated:Connect(function()
			if os.clock() - wahlSeit < wahlSperre then return end -- wer gerade noch springt (A), lädt oder schießt, wählt nicht aus Versehen
			Netz.holen("Aktion"):FireServer("perk", i)
			wahl.Visible = false
			G.padWahl(nil)
		end)
		wahlKarten[i] = b
	end
	kartenLegen()
	if wahl.Visible then G.padWahl(wahl, wahlKarten[1]) end
end
G.wahlFenster = wahl
G.wahlKarten = function(): { TextButton }
	return wahlKarten
end

function G.tafelNeu()
	if G.stand then tafelFuellen(tafel, G.stand) end
end

-- Knöpfe für Handy und Tablet (Orte und Größen: Hud.anordnen)
export type TouchTaten = { feuer: (boolean) -> (), ziehen: (number, number) -> (), zielen: () -> (), laden: () -> (), ducken: () -> (), sprint: () -> boolean, tafel: () -> (), menue: () -> (), basis: () -> (), nutzen: () -> (), granate: ((boolean, boolean?) -> ())? }
function G.touchKnoepfe(tu: TouchTaten)
	G.touch = true
	-- Durchsichtiges Glas mit Symbol; das Wort darunter sehen nur Neulinge (Glas.woerter in standNeu)
	local function rundKnopf(name: string, zeichen: string, wort: string, klick: (() -> ())?): TextButton
		local b: TextButton = neu("TextButton", { Name = "Touch_" .. name, Text = "", AnchorPoint = Vector2.new(1, 1) }, hud)
		Glas.taste(b, zeichen, wort, if name == "feuer" then Color3.fromRGB(255, 120, 108) else nil)
		if klick then
			local k = klick
			b.Activated:Connect(function() k() end)
		end
		Hud.teile[name] = b
		return b
	end
	-- FEUER: halten schießt, und wer den Finger dabei zieht, zielt weiter. Roblox dreht die Kamera nur mit Fingern, die neben einem Knopf
	-- aufsetzen – deshalb wird genau dieser eine Finger hier verfolgt, auch wenn er den Knopf verlässt.
	local f = rundKnopf("feuer", "feuer", "FEUER")
	local finger: InputObject? = nil
	local fx, fy = 0, 0
	f.InputBegan:Connect(function(i: InputObject)
		if i.UserInputType ~= Enum.UserInputType.Touch then return end -- der neueste Finger gilt: Ging das Loslassen des vorigen verloren, bliebe FEUER sonst tot
		finger, fx, fy = i, i.Position.X, i.Position.Y
		tu.feuer(true)
	end)
	UIS.InputChanged:Connect(function(i: InputObject)
		if i ~= finger then return end
		local dx, dy = i.Position.X - fx, i.Position.Y - fy
		fx, fy = i.Position.X, i.Position.Y
		tu.ziehen(dx, dy)
	end)
	UIS.InputEnded:Connect(function(i: InputObject)
		if i ~= finger then return end
		finger = nil
		tu.feuer(false)
	end)
	-- Anruf, App gewechselt, Roblox-Menü offen: Das Loslassen kommt dann oft nicht mehr an
	local function loslassen()
		if not finger then return end
		finger = nil
		tu.feuer(false)
	end
	GuiService.MenuOpened:Connect(loslassen)
	UIS.WindowFocusReleased:Connect(loslassen)
	-- [B] Granate (nur Zombies): halten zeigt den Bogen, dabei ziehen zielt weiter, loslassen wirft. Derselbe Weg wie beim Feuerknopf, mit einem eigenen Finger
	local gk = rundKnopf("granate", "granate", "GRANATE")
	gk.Visible = false
	local gf: InputObject? = nil
	local gx, gy = 0, 0
	gk.InputBegan:Connect(function(i: InputObject)
		if i.UserInputType ~= Enum.UserInputType.Touch then return end
		if gf and tu.granate then tu.granate(false, true) end -- das Loslassen des alten Fingers ging verloren: Der neue übernimmt
		gf, gx, gy = i, i.Position.X, i.Position.Y
		if tu.granate then tu.granate(true) end
	end)
	UIS.InputChanged:Connect(function(i: InputObject)
		if i ~= gf then return end
		local dx, dy = i.Position.X - gx, i.Position.Y - gy
		gx, gy = i.Position.X, i.Position.Y
		tu.ziehen(dx, dy)
	end)
	UIS.InputEnded:Connect(function(i: InputObject)
		if i ~= gf then return end
		gf = nil
		if tu.granate then tu.granate(false) end
	end)
	-- Anruf, App gewechselt, Roblox-Menü (wie bei FEUER): Dann wird nicht geworfen, und der Knopf geht danach weiter
	local function wurfWeg()
		if not gf then return end
		gf = nil
		if tu.granate then tu.granate(false, true) end
	end
	GuiService.MenuOpened:Connect(wurfWeg)
	UIS.WindowFocusReleased:Connect(wurfWeg)
	rundKnopf("zielen", "zielen", "ZIELEN", tu.zielen)
	rundKnopf("laden", "laden", "LADEN", tu.laden)
	rundKnopf("ducken", "ducken", "DUCKEN", tu.ducken)
	local sprint: TextButton
	sprint = rundKnopf("sprint", "sprint", "SPRINT", function() Glas.an(sprint, tu.sprint()) end)
	-- Raketenkrieg: Basis-Menü und „Benutzen“ (Waffe kaufen, heilen) – nur dort zu sehen
	local kb, kn = rundKnopf("basis", "basis", "BASIS", tu.basis), rundKnopf("nutzen", "nutzen", "NUTZEN", tu.nutzen)
	kb.Visible, kn.Visible = false, false
	G.rkKnoepfe = { kb, kn }
	rundKnopf("tafel", "tafel", "TAFEL", tu.tafel)
	rundKnopf("menue", "menue", "MENÜ", tu.menue)
	-- Der Sprungknopf gehört Roblox. Er bekommt dasselbe Glas: Seine eigene Zeichnung wird unsichtbar, drücken und springen gehen wie immer
	local function sprung(j: Instance)
		if j.Name ~= "JumpButton" or not j:IsA("ImageButton") or j:FindFirstChild("Symbol") then return end
		j.ImageTransparency = 1
		G.sprungKnopf = j
		Glas.taste(j, "springen", "SPRUNG")
		Text.beobachten(j) -- er liegt nicht unter unserer Anzeige, übersetzt würde er sonst nie
		local function mass() Glas.groesse(j, j.AbsoluteSize.X) end
		j:GetPropertyChangedSignal("AbsoluteSize"):Connect(mass)
		mass()
	end
	task.spawn(function()
		local tg: Instance? = nil
		for _ = 1, 40 do -- Roblox legt sie erst an, wenn jemand den Bildschirm berührt hat
			local pg = spieler:FindFirstChild("PlayerGui")
			tg = pg and pg:FindFirstChild("TouchGui")
			if tg then break end
			task.wait(0.5)
		end
		if not tg then return end
		tg.DescendantAdded:Connect(function(j: Instance) task.defer(sprung, j) end)
		for _, j in tg:GetDescendants() do sprung(j) end
	end)
	G.anordnen()
end
-- Zielen und Ducken sind Umschalter: Solange sie an sind, leuchtet die Taste weiß (Main.client ruft das jedes Bild)
function G.touchStand(zielt: boolean, geduckt: boolean)
	local z, d = Hud.teile.zielen, Hud.teile.ducken
	if z then Glas.an(z, zielt) end
	if d then Glas.an(d, geduckt) end
end

function G.start()
	gui.Parent = spieler:WaitForChild("PlayerGui")
	kreuzGui.Parent = gui.Parent
	gui:GetPropertyChangedSignal("Enabled"):Connect(function() kreuzGui.Enabled = gui.Enabled and hud.Visible end) -- Siegerehrung: Sieger.luau schaltet die Anzeige ab
	G.anordnen()
	local c = workspace.CurrentCamera
	if c then c:GetPropertyChangedSignal("ViewportSize"):Connect(function() G.anordnen() end) end
	Hud.chatRichten()
	Rang.start()
	G.menu(true, "spielen")
end

return G
