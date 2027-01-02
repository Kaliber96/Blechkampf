--!strict
-- Das Fenster nach der Wahl einer Spielart (Kachel im Menü oder Schritt in ein Portal): öffentlich oder privat, Runden, Rundenlänge, Spielerzahl, Bots.
-- Danach die Reiter mit den Regeln der Spielart (Spielwahl.MEHR) und „Zurücksetzen“.
-- Dazu die Eingabe eines Beitritts-Codes. Zeigt nur an und fragt den Server; welche Werte es gibt, steht in shared/Spielwahl.luau.
-- Alles sind Knöpfe zum Antippen: gleich zu bedienen mit Finger, Maus und Controller. Am kleinsten Handy (568 × 320) passt es ohne Rollen.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Sprache = require(game:GetService("ReplicatedStorage").Shared.Sprache)
local Spielwahl = require(RS.Shared.Spielwahl)
local Felder = require(RS.Shared.Regelfelder)
local Namen = require(RS.Shared.Regelnamen)
local Netz = require(RS.Shared.Netz)
local W: any = require(script.Parent.Werk)
local Glas: any = require(script.Parent.Glas)
local Hud: any = require(script.Parent.Hud)
local Wahlfeld: any = require(script.Parent.Wahlfeld)
local neu = W.neu

local M = {}
M.offen = nil :: string? -- „wahl“, „code“ oder nil
M.privat = false -- zuletzt gewählt: private Runde
M.gemerkt = {} :: { [string]: Spielwahl.Wahl } -- je Spielart die letzte Einstellung dieser Sitzung
M.nr = 1
M.seite = 1 -- 1: die Runde selbst, danach die Regeln der Spielart
M.code = ""

local G: any = nil
local fenster: Frame, inhalt: Frame, masse: UIScale, titel: TextLabel, schluss: TextButton
local breit, hoch = 760, 470
local BUCHSTABEN, ZIFFERN = "CDFHJKLMNPRTVWX", "23456789" -- dieselben wie auf dem Server (Privatwechsel.luau); dort wird geprüft
M.LANG = 6
local KOPF, LUFT = 46, 6

local function senden(...: any)
	Netz.holen("Aktion"):FireServer(...)
end
local function raum(): any
	return G.stand and G.stand.privat
end
local function modus(): string?
	local w = G.stand and G.stand.wahl and G.stand.wahl[M.nr]
	return w and w.modus
end
local malen: () -> ()

-- ---------- Bausteine ----------
local function taste(name: string, t: string, an: boolean, x: UDim2, g: UDim2, klick: () -> (), fest: boolean?): TextButton
	local b: TextButton = neu("TextButton", { Name = name, Text = t, TextScaled = true, TextWrapped = true, Font = W.FETT, TextColor3 = W.WEISS, BorderSizePixel = 0, AutoButtonColor = true,
		BackgroundColor3 = if an then Glas.AKZENT else W.WEISS, BackgroundTransparency = if an then 0.08 else Glas.KNOPF, Position = x, Size = g, ZIndex = 4 }, inhalt)
	if fest then b:SetAttribute("Fest", true) end
	if an then b:SetAttribute("Gewaehlt", true) end
	W.rund(b, 10)
	W.strich(b, W.WEISS, if an then 2.2 else 1.3, if an then 0.1 else 0.68) -- gewählt: Farbe UND heller Rand (auch ohne Farben zu erkennen)
	neu("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 9 }, b)
	neu("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) }, b)
	b.Activated:Connect(function()
		W.klang("klick")
		klick()
	end)
	return b
end
local function schrift(name: string, t: string, x: UDim2, g: UDim2, gross: number, farbe: Color3): TextLabel
	local l: any = W.text(inhalt, t, x, g, gross, farbe, 4, true)
	l.Name = name
	return l
end

function M.platz()
	local cam = workspace.CurrentCamera
	local v = if cam and cam.ViewportSize then cam.ViewportSize else Vector2.new(1280, 720)
	local b: number, h: number = v.X * (if Hud.klein then 0.96 else 0.92), if Hud.klein then v.Y - 12 else v.Y * 0.86
	breit, hoch = math.min(760, b), math.min(470, h)
	fenster.Size = UDim2.fromOffset(breit, hoch)
end

-- ---------- Seite 1: Einstellen ----------
local function wahlVon(m: string): Spielwahl.Wahl
	return Spielwahl.sauber(m, M.gemerkt[m], M.privat or raum() ~= nil)
end
-- Eine Zeile unter den Knöpfen: was die Einstellung für ihn bedeutet
function M.hinweis(m: string, w: Spielwahl.Wahl): string
	local allein = #Players:GetPlayers() == 1
	if Spielwahl.spass(m, w) then
		if raum() or M.privat or allein then return "Geänderte Regeln: Diese Runde ist nur zum Spaß, ohne Coins und XP." end
		return "Geänderte Regeln gelten nur, wenn alle hier dasselbe einstellen. Coins und XP gibt es dann nicht."
	end
	if raum() then return if w.bots or m == "zm" then "Deine Freunde sehen sofort, was du änderst." else "Ohne Bots brauchst du mindestens einen Mitspieler. Bist du allein, kommt ein Bot dazu." end
	if M.privat then return "Eigener Server mit Code für deine Freunde. Ab zwei Spielern gibt es die Hälfte der Coins und XP." end
	if not w.bots and m ~= "zm" and allein then return "Bist du beim Start noch allein, kommt trotzdem ein Bot dazu." end
	return if allein then "Du bist allein hier: Es gilt genau, was du einstellst." else "Hier spielen auch andere: In jeder Zeile gilt, was die meisten wählen."
end
local function ab()
	M.offen = nil
	fenster.Visible = false
	G.deckt("modus", false)
	local wahl = GuiService.SelectedObject
	if wahl and wahl:IsDescendantOf(fenster) then GuiService.SelectedObject = nil end
	if G.menuOffen then G.padWahl(fenster.Parent, G.ersterKnopf()) end
end
function M.los()
	local m = modus()
	if not m then return end
	local w = wahlVon(m)
	if raum() then
		senden("privat", "regeln", { modus = m, wahl = w })
	elseif M.privat then
		senden("privat", "eroeffnen", { modus = m, wahl = w })
	else
		senden("stimme", M.nr, w)
	end
	ab()
end
local function einstellen(m: string)
	local r, w = raum(), wahlVon(m)
	local privat = M.privat or r ~= nil
	titel.Text = G.stand.wahl[M.nr].modusName
	titel.TextColor3 = Wahlfeld.farbe(m):Lerp(W.WEISS, 0.35)
	-- Oben rechts die Reiter: „Runde“ und die Regeln dieser Spielart. Auf jedem höchstens vier Zeilen, dieselben auf jedem Gerät
	local alle, reiter = Spielwahl.MEHR[m], Spielwahl.reiter(m)
	local seiten = 1 + #reiter
	M.seite = math.clamp(M.seite, 1, seiten)
	local rechts = math.floor(breit * (if seiten > 5 then 0.24 else 0.3))
	-- Jeder Reiter so breit wie sein Wort: „Fähigkeiten“ braucht mehr als „Bots“
	local worte: { string }, lang, summe = { "Runde" }, {} :: { number }, 0
	for _, t in reiter do table.insert(worte, t) end
	for i, t in worte do
		lang[i] = Sprache.breite(Sprache.t(t)) + 2.5
		summe += lang[i]
	end
	local tx = rechts
	titel.Size = UDim2.fromOffset(rechts - 24, 32)
	for i = 1, if seiten > 1 then seiten else 0 do -- (Zombies haben nur eine Seite: kein Reiter)
		local tb = (breit - rechts - 82) * lang[i] / summe
		taste("Seite_" .. i, worte[i], M.seite == i, UDim2.fromOffset(tx, 6), UDim2.fromOffset(tb - LUFT, 36), function()
			M.seite = i
			malen()
		end)
		tx += tb
	end
	local zeilen: { any } = {}
	if not r and M.seite == 1 then
		table.insert(zeilen, { "Wer", "Mitspieler", { { "Öffentlich", not privat, function() M.privat = false end }, { "Privat", privat, function() M.privat = true end } } })
	end
	local function setzen(feld: string, v: any)
		local n: any = table.clone(w)
		n[feld] = v
		if (feld == "bots" and not v) or feld == "leute" then -- beides bestimmt schon, wie viele Bots es sind
			n.mehr = table.clone(w.mehr or {})
			n.mehr.bots = nil
		end
		M.gemerkt[m] = n
	end
	local function reihe(name: string, kopf: string, feld: string, werte: { any }?, text: (any) -> string)
		if not werte then return end
		local l = {}
		for i, v in werte do l[i] = { text(v), (w :: any)[feld] == v and not (feld == "leute" and w.bots and Spielwahl.mehrWert(w, "bots") > 0), function() setzen(feld, v) end } end
		table.insert(zeilen, { name, kopf, l })
	end
	if M.seite == 1 then
		reihe("Runden", Spielwahl.rundenKopf(m), "runden", Spielwahl.runden(m, privat), Spielwahl.rundenText)
		reihe("Zeit", "Rundenlänge", "zeit", Spielwahl.zeiten(m), function(v) return Spielwahl.zeitText(m, v) end)
		reihe("Leute", "Spielerzahl", "leute", Spielwahl.leute(m, privat), tostring)
		if Spielwahl.botsWaehlbar(m) then reihe("Bots", "Bots", "bots", { true, false }, function(v) return if v then "Mit Bots" else "Ohne Bots" end) end
	else
		for _, q in alle do
			if q.seite ~= reiter[M.seite - 1] or not Spielwahl.wirkt(w, q.id) then continue end
			local werte, jetzt = Spielwahl.mehrWerte(m, q), Spielwahl.mehrWert(w, q.id)
			local function stellen(v: any)
				local n: any = table.clone(w)
				n.mehr = table.clone(w.mehr or {})
				n.mehr[q.id] = if v == Felder.VON[q.id].vorgabe then nil else v
				-- Alle gegen alle hat acht Stellungen, das Team-Spiel drei gegen drei: Die Spielerzahl geht mit (und lässt sich danach ändern)
				if q.id == "rkArt" and v ~= jetzt then n.leute = if v == "alle" then Felder.PLAETZE else Spielwahl.normal(m).leute end
				if q.id == "bots" and v > 0 then n.bots = true end -- (die Spielerzahl bleibt gemerkt, gilt so lange aber nicht)
				M.gemerkt[m] = n
			end
			local l = {}
			if q.werte then
				for j, v in werte do l[j] = { Namen.wertName(q.id, v), v == jetzt, function() stellen(v) end } end
			else -- die Karten: zu viele für Knöpfe nebeneinander, also blättern (werte[1] ist der Zufall)
				local stelle = table.find(werte, jetzt) or 1
				local function gehen(um: number) return function() stellen(werte[(math.max(stelle, if um > 0 then 1 else 2) - 2 + um) % (#werte - 1) + 2]) end end
				l = { { Namen.wertName(q.id, 0), jetzt == 0, function() stellen(0) end }, { "Vorige", false, gehen(-1) },
					{ if jetzt == 0 then "Karte wählen" else Namen.wertName(q.id, jetzt), jetzt ~= 0, gehen(1) }, { "Nächste", false, gehen(1) } }
			end
			table.insert(zeilen, { q.id, Namen.NAMEN[q.id], l })
		end
	end

	local fuss, text = if Hud.klein then 42 else 50, if Hud.klein then 28 else 40
	local platz = hoch - KOPF - fuss - text - 20
	-- Kleines Handy: „Öffentlich/Privat“ und „Mit/Ohne Bots“ teilen sich eine Zeile, sonst wären die Knöpfe zu niedrig für einen Finger
	local neben: any = nil
	if Hud.klein and #zeilen == 5 then neben = table.remove(zeilen) end
	local h = math.clamp(math.floor(platz / (if Hud.klein then 4 else 5)) - LUFT, 34, 52)
	local y = KOPF
	local links = math.floor(breit * 0.24)
	for _, z in zeilen do
		schrift("Kopf_" .. z[1], z[2], UDim2.fromOffset(16, y), UDim2.fromOffset(links - 20, h), if Hud.klein then 14 else 17, W.WEISS)
		local function gruppe(g: any, x: number, weite: number)
			local b = weite / #g[3]
			for i, k in g[3] do
				taste("Wahl_" .. g[1] .. "_" .. i, k[1], k[2], UDim2.fromOffset(x + (i - 1) * b, y), UDim2.fromOffset(b - LUFT, h), function()
					k[3]()
					malen()
				end)
			end
		end
		local weite = breit - links - 14
		if neben and z[1] == "Wer" then
			gruppe(z, links, weite / 2 - 7)
			gruppe(neben, links + weite / 2 + 7, weite / 2 - 7)
		else
			gruppe(z, links, weite)
		end
		y += h + LUFT
	end
	schrift("Hinweis", M.hinweis(m, w), UDim2.new(0, 16, 1, -fuss - text - 8), UDim2.new(1, -32, 0, text), if Hud.klein then 12 else 14, W.GRAU)
	-- unten: Code (nicht im Warteraum), alles zurück auf normal, los
	local ab1 = if r then 0 else 0.3
	if not r then taste("Code", "Mit Code beitreten", false, UDim2.new(0, 14, 1, -fuss - 4), UDim2.new(ab1, -14 - LUFT, 0, fuss - 4), function() M.codeAuf() end) end
	local normal = Spielwahl.gleich(w, Spielwahl.normal(m))
	local weg = taste("Normal", "Zurücksetzen", false, UDim2.new(ab1, if r then 14 else 0, 1, -fuss - 4), UDim2.new(0.22, if r then -14 - LUFT else -LUFT, 0, fuss - 4), function()
		M.gemerkt[m] = nil
		malen()
	end)
	weg.Active, weg.Selectable, weg.TextTransparency = not normal, not normal, if normal then 0.55 else 0
	taste("Los", if r then "Übernehmen" elseif privat then "Private Runde eröffnen" else "Spielen", true, UDim2.new(ab1 + 0.22, 0, 1, -fuss - 4), UDim2.new(1 - ab1 - 0.22, -14, 0, fuss - 4), M.los)
end

-- ---------- Seite 2: Code eingeben ----------
-- Buchstabe und Ziffer wechseln sich ab: Es stehen immer nur die Zeichen da, die als Nächstes kommen können
function M.zeichen(c: string): boolean
	if #M.code >= M.LANG then return false end
	local aus = if #M.code % 2 == 0 then BUCHSTABEN else ZIFFERN
	c = string.upper(c)
	if #c ~= 1 or not string.find(aus, c, 1, true) then return false end
	M.code ..= c
	return true
end
function M.zurueck()
	M.code = string.sub(M.code, 1, -2)
end
function M.beitreten()
	if #M.code ~= M.LANG then return end
	senden("privat", "beitreten", M.code)
	ab()
end
local function eingeben()
	titel.Text = "Mit Code beitreten"
	titel.Size = UDim2.new(1, -96, 0, 32)
	titel.TextColor3 = W.WEISS
	local fuss = if Hud.klein then 42 else 50
	local feldH = if Hud.klein then 44 else 64
	local b = math.min(64, (breit - 60) / M.LANG - 8)
	local ab0 = (breit - (b + 8) * M.LANG + 8) / 2
	for i = 1, M.LANG do
		local dran = i == #M.code + 1
		local f = neu("Frame", { Name = "Feld" .. i, BackgroundColor3 = W.WEISS, BackgroundTransparency = if dran then 0.75 else Glas.KARTE, BorderSizePixel = 0, Position = UDim2.fromOffset(ab0 + (i - 1) * (b + 8), KOPF), Size = UDim2.fromOffset(b, feldH), ZIndex = 4 }, inhalt)
		W.rund(f, 10)
		W.strich(f, if dran then Glas.AKZENT else W.WEISS, 2, if dran then 0.1 else 0.7)
		local l = neu("TextLabel", { Name = "Zeichen", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = string.sub(M.code, i, i), TextSize = if Hud.klein then 26 else 36, Font = W.FETT, TextColor3 = W.WEISS, ZIndex = 5 }, f)
		l:SetAttribute("Fest", true) -- ein Code wird nie übersetzt
	end
	local y0 = KOPF + feldH + 10
	local h = hoch - y0 - fuss - 14
	if #M.code < M.LANG then
		local aus = if #M.code % 2 == 0 then BUCHSTABEN else ZIFFERN
		local spalten = if #aus > 8 then 5 else 4
		local reihen = math.ceil(#aus / spalten)
		local tb, th = (breit - 28) / spalten, math.min(60, h / reihen)
		for i = 1, #aus do
			local c = string.sub(aus, i, i)
			taste("Zeichen_" .. c, c, false, UDim2.fromOffset(14 + (i - 1) % spalten * tb, y0 + (i - 1) // spalten * th), UDim2.fromOffset(tb - LUFT, th - LUFT), function()
				M.zeichen(c)
				malen()
			end, true)
		end
	else
		schrift("Hinweis", "Du wechselst auf den Server der privaten Runde. Dein Spielstand kommt mit.", UDim2.fromOffset(20, y0 + 6), UDim2.new(1, -40, 0, 44), 16, W.WEISS)
	end
	taste("Loeschen", if M.code == "" then "Zurück" else "Löschen", false, UDim2.new(0, 14, 1, -fuss - 4), UDim2.new(0.36, -10, 0, fuss - 4), function()
		if M.code == "" then
			if not modus() then
				ab()
				return
			end
			M.offen = "wahl"
		else
			M.zurueck()
		end
		malen()
	end)
	local voll = #M.code == M.LANG
	local los = taste("Beitreten", "Beitreten", voll, UDim2.new(0.36, 12, 1, -fuss - 4), UDim2.new(0.64, -26, 0, fuss - 4), M.beitreten)
	los.Active, los.Selectable, los.TextTransparency = voll, voll, if voll then 0 else 0.5
end

-- ---------- Auf und zu ----------
malen = function()
	local wahl = GuiService.SelectedObject
	local gemerkt = if wahl and wahl:IsDescendantOf(inhalt) then wahl.Name else nil -- Controller: nach dem Neuzeichnen steht die Auswahl wieder auf derselben Taste
	inhalt:ClearAllChildren()
	local m = modus()
	if M.offen == "code" then
		eingeben()
	elseif M.offen == "wahl" and m then
		einstellen(m)
	else
		ab()
		return
	end
	if gemerkt then GuiService.SelectedObject = (inhalt:FindFirstChild(gemerkt) or inhalt:FindFirstChild("Beitreten") or inhalt:FindFirstChildWhichIsA("TextButton")) :: any end
end
local function zeigen(seite: string)
	local neuAuf = M.offen == nil
	M.offen = seite
	M.platz()
	malen()
	if not neuAuf or not M.offen then return end
	fenster.Visible = true
	schluss.Text = if G.eingabe() == "pad" then "× (B)" else "×"
	G.deckt("modus", true)
	masse.Scale = 0.94
	TweenService:Create(masse, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	if G.eingabe() == "pad" then G.klickZeit = os.clock() end
	G.padWahl(fenster, inhalt:FindFirstChild(if seite == "wahl" then "Los" else "Zeichen_C") :: any)
end
-- nr: Nummer der Spielart in der Abstimmung; privat = true: gleich mit „Privat“ (Tor in der Halle)
function M.auf(nr: number, privat: boolean?)
	local s = G.stand
	if not s or s.phase ~= "pause" or s.serie or not s.wahl or not s.wahl[nr] then return end
	local r = s.privat
	if r and not r.gast then
		G.meldung("Nur der Gastgeber stellt die Runde ein.", false)
		return
	end
	if r and r.start then return end
	M.nr = nr
	if privat then M.privat = true end
	M.seite = 1
	if r and r.regeln.modus == s.wahl[nr].modus then M.gemerkt[r.regeln.modus] = Spielwahl.vonSatz(Felder.sauber(r.regeln)) end
	zeigen("wahl")
end
function M.codeAuf(code: string?)
	if raum() then return end
	M.code = ""
	for c in string.gmatch(code or "", ".") do M.zeichen(c) end
	zeigen("code")
end
function M.zu()
	if M.offen then ab() end
end

function M.start(g: any)
	G = g
	g.modusmenue = M
	fenster = neu("Frame", { Name = "Modusmenue", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Visible = false, ZIndex = 15 }, g.grund)
	masse = neu("UIScale", { Scale = 1 }, fenster)
	Glas.tafel(fenster, 20, Glas.AKZENT, Glas.FENSTER)
	neu("TextButton", { Name = "MausFrei", Modal = true, Selectable = false, Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 1, AutoButtonColor = false }, fenster) -- gibt die Maus frei
	titel = neu("TextLabel", { Name = "Titel", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -96, 0, 32), Text = "", TextScaled = true, Font = Enum.Font.FredokaOne, TextColor3 = W.WEISS, TextStrokeColor3 = Color3.fromRGB(8, 11, 18), TextStrokeTransparency = 0.3,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }, fenster)
	neu("UITextSizeConstraint", { MaxTextSize = 28, MinTextSize = 12 }, titel)
	inhalt = neu("Frame", { Name = "Inhalt", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3 }, fenster)
	schluss = g.knopf(fenster, "×", nil, function()
		W.klang("klick")
		ab()
	end)
	schluss.Name, schluss.AnchorPoint = "Zu", Vector2.new(1, 0)
	schluss.Position, schluss.Size, schluss.TextSize, schluss.ZIndex = UDim2.new(1, -12, 0, 5), UDim2.fromOffset(60, 38), 20, 6
	-- Tastatur: den Code einfach tippen
	UIS.InputBegan:Connect(function(e: InputObject)
		if M.offen ~= "code" or e.UserInputType ~= Enum.UserInputType.Keyboard then return end
		local k = e.KeyCode
		local name = string.gsub(k.Name, "^KeypadO?", "")
		local ziffer = ({ Two = "2", Three = "3", Four = "4", Five = "5", Six = "6", Seven = "7", Eight = "8", Nine = "9" } :: { [string]: string })[name]
		if k == Enum.KeyCode.Backspace then M.zurueck()
		elseif k == Enum.KeyCode.Return then
			M.beitreten()
			return
		elseif not M.zeichen(ziffer or name) then return end
		malen()
	end)
end
-- Beginnt das Match (oder eine Serie), ist nichts mehr zu wählen
function M.stand(vor: any, s: any)
	if M.offen == "wahl" and (s.phase ~= "pause" or s.serie or (s.privat and (s.privat.start or not s.privat.gast))) then M.zu() end
	if M.offen == "code" and s.privat then M.zu() end
end
function M.effekt(art: any, e: any)
	if type(e) ~= "table" then return end
	if art == "pr_portal" and type(e.nr) == "number" and not G.menuOffen and not M.offen then M.auf(e.nr)
	elseif art == "pr_einladung" and type(e.code) == "string" then M.codeAuf(e.code) end
end

return M
