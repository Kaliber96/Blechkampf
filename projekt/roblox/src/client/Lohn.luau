--!strict
-- Fortschritt spürbar machen: Sofort-Punkte neben dem Fadenkreuz, XP-Balken unten, Aufgaben-Einblendung, „Als Nächstes“ in der Lobby
-- und die Belohnung am Matchende (Abrechnung, Medaille, Level-Aufstieg, Coins, Pass, das nächste Ziel).
-- Alles hier ist nur Anzeige: Die laufenden XP sind eine Vorschau aus F.belohnung (dieselbe Regel wie beim Server). Gutgeschrieben wird
-- einmal, am Matchende, vom Server – sobald dessen Stand kommt, ist die Vorschau weg.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local R = require(RS.Shared.Regeln)
local F = require(RS.Shared.Fortschritt)
local Z = require(RS.Shared.Ziele)
local Lack = require(RS.Shared.Lack)
local Gesten = require(RS.Shared.Gesten)
local W = require(script.Parent.Werk)
local Buehne = require(script.Parent.Buehne)
local Hud: any = require(script.Parent.Hud)
local Glas = require(script.Parent.Glas)
local HudBild = require(script.Parent.HudBild) -- Rangabzeichen
local Leistung = require(script.Parent.Leistung)
local Vollbild = require(script.Parent.Vollbild)
local FD: any = F.D
local neu, rund, text = W.neu, W.rund, W.text
local ich = Players.LocalPlayer

local L = {}
L.tempo = 1 -- nur für Tests: kleiner = schneller
L.live = nil :: any -- laufendes Match { modus, k, hs, d, bs, r, seit, serie }
L.punkte = {} :: { any } -- die Zeilen neben dem Fadenkreuz (fester Vorrat)
L.verlauf = {} :: { any } -- je Match: Vorschau und Gutschrift (für die Prüfungen)
L.letzte = {} :: { string } -- zuletzt gezeigte Sofort-Punkte (für die Prüfungen)

function L.bauen(G: any, gui: Instance, hud: Instance, knopf: (Instance, string, Color3?, () -> ()) -> TextButton)
	-- ---------- XP-Balken unten ----------
	local leiste = neu("Frame", { Name = "XPLeiste", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.new(0.24, 0, 0, 34), Visible = false }, hud)
	neu("UISizeConstraint", { MaxSize = Vector2.new(440, 34) }, leiste)
	-- links das eigene Level, rechts das nächste: Rangabzeichen in der Farbe des Rangs, den man dort trägt
	local function abzeichen(x: number): (any, any)
		local a = HudBild.abzeichen(leiste, 6, x == 0)
		a.k.Position = UDim2.new(x, if x == 0 then 15 else -15, 1, -13)
		local l = text(a.k, "", UDim2.fromOffset(0, 2), UDim2.fromOffset(40, 20), 13, W.WEISS, 7)
		l.TextStrokeTransparency = 0.35
		l:SetAttribute("Fest", true)
		return l, a
	end
	local lvLinks, abLinks = abzeichen(0)
	local lvRechts, abRechts = abzeichen(1)
	local kasten, fest = W.balken(leiste, UDim2.new(0, 36, 1, -16), UDim2.new(1, -72, 0, 6), 0, W.AKZENT, 4)
	-- heller Teil = in diesem Match gesammelt, noch nicht gutgeschrieben
	local vorschau = neu("Frame", { Name = "Vorschau", BackgroundColor3 = Color3.fromRGB(255, 240, 190), BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), ZIndex = 4 }, kasten)
	W.kreis(vorschau)
	for i = 1, 3 do -- Viertel
		neu("Frame", { Name = "Marke", BackgroundColor3 = W.BG, BackgroundTransparency = 0.35, BorderSizePixel = 0, Position = UDim2.new(i / 4, -1, 0, 0), Size = UDim2.new(0, 2, 1, 0), ZIndex = 6 }, kasten)
	end
	-- ein heller Schein läuft einmal über den Balken, wenn XP dazukommen
	local licht = neu("Frame", { Name = "Licht", BackgroundColor3 = W.WEISS, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(0.16, 1), ZIndex = 7 }, kasten)
	neu("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 0), NumberSequenceKeypoint.new(1, 1) }) }, licht)
	local lichtAb = 0
	local function schein(anteil: number)
		if Leistung.stufe < 2 or os.clock() < lichtAb or anteil < 0.2 then return end -- höchstens alle 2 Sekunden, nie auf „Niedrig“
		lichtAb = os.clock() + 2
		licht.Position, licht.BackgroundTransparency = UDim2.new(), 0
		W.tween(licht, 0.7, { Position = UDim2.fromScale(anteil - 0.16, 0), BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	local xpText = text(leiste, "", UDim2.new(0, 36, 0, 0), UDim2.new(1, -72, 0, 15), 13, W.WEISS, 5)
	xpText.TextStrokeTransparency = 0.5
	L.zuschauen = false -- Zuschauen.luau: solange liegt dessen Karte unten in der Mitte
	Hud.teile.xp = leiste
	L.leiste, L.xpText, L.vorschau, L.lvLinks = leiste, xpText, vorschau, lvLinks

	-- ---------- Sofort-Punkte neben dem Fadenkreuz: fünf feste Zeilen, die neueste unten ----------
	local ZEILEN = 5
	L.wenig = false -- Klmehrbild: Über dem Fadenkreuz stehen gerade Zeichen
	local naechste = 0
	for i = 1, ZEILEN do
		local l = neu("TextLabel", { Name = "Punkte", BackgroundTransparency = 1, Text = "", TextSize = 17, Font = W.FETT, TextColor3 = W.AKZENT, TextTransparency = 1, TextStrokeTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
			AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.5, 46, 0.5, -34), Size = UDim2.fromOffset(240, 20), ZIndex = 3 }, hud)
		L.punkte[i] = { l = l, bis = 0, seit = 0 }
	end
	-- Mit der Maus: Liegt eine Meldung so tief, dass die oberen Zeilen in ihr stünden, beginnt der Stapel tiefer
	local function tiefer(zeilen: number): number
		local m = Hud.teile.meldungen
		if Hud.handy or not m or not m.Visible then return 0 end
		local n = 0
		for _, x in m:GetChildren() do if x:IsA("TextLabel") then n += 1 end end
		if n == 0 then return 0 end
		local cam = workspace.CurrentCamera
		local mitte = if cam then cam.ViewportSize.Y / 2 else 360
		return math.max(0, m.Position.Y.Offset + n * 34 + 6 - (mitte - 34 - zeilen * 20))
	end
	-- auch Gui.meldung ruft das: Eine neue Meldung schiebt die Zeilen, die schon stehen, unter sich
	function L.stapeln()
		if naechste == 0 then return end
		local jetzt = os.clock()
		local schmal = Hud.handy == true
		local x, y = if schmal then 14 else 46, if schmal then 44 else -34
		-- alle sichtbaren Zeilen neu stapeln: die jüngste unten, ältere rücken hoch. Im kleinen Fenster sind es höchstens drei, sonst liefen sie über das Punkteband
		local da = 0
		for _, e in L.punkte do if e.bis > jetzt then da += 1 end end
		local ab = tiefer(da)
		y += ab
		if ab > 0 then x = 120 end -- dort steht die Schadenszahl: rechts daneben
		for n = 0, ZEILEN - 1 do
			local e = L.punkte[(naechste - 1 - n) % ZEILEN + 1]
			if n >= (if schmal then 1 elseif Hud.klein or L.wenig then 3 else ZEILEN) then
				e.l.TextTransparency, e.l.TextStrokeTransparency = 1, 1
				continue
			end
			if n == 0 then e.l.Position = UDim2.new(0.5, x, 0.5, y) else W.tween(e.l, 0.14, { Position = UDim2.new(0.5, x, 0.5, y - n * 20) }) end
		end
	end
	Hud.beiMeldung = L.stapeln
	local function punkte(xp: number, was: string, farbe: Color3)
		if xp <= 0 then return end
		local jetzt = os.clock()
		naechste = naechste % ZEILEN + 1
		local z = L.punkte[naechste]
		z.seit, z.bis = jetzt, jetzt + 1.7
		z.l.Text = "+" .. xp .. " XP " .. was
		z.l.TextColor3 = farbe
		z.l.TextTransparency, z.l.TextStrokeTransparency = 0, 0.4
		-- Handy: rechts vom Fadenkreuz liegen Knöpfe und Meldungen, darum eine Zeile links darunter
		local schmal = Hud.handy == true
		local ax = if schmal then 1 else 0
		for _, e in L.punkte do
			e.l.AnchorPoint = Vector2.new(ax, 1)
			e.l.TextXAlignment = if schmal then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
		end
		z.l.TextSize = if schmal then 19 else 23
		W.tween(z.l, 0.16, { TextSize = 17 })
		table.insert(L.letzte, z.l.Text)
		if #L.letzte > 12 then table.remove(L.letzte, 1) end
		L.stapeln()
		local meine = z.seit
		task.delay(1.7, function()
			if z.seit == meine and z.bis <= os.clock() + 0.05 then W.tween(z.l, 0.35, { TextTransparency = 1, TextStrokeTransparency = 1 }) end
		end)
	end

	-- ---------- Einblendung links: Aufgaben und Level im laufenden Match ----------
	local tafel = neu("Frame", { Name = "AufgabenTafel", BorderSizePixel = 0, Position = UDim2.new(0, -260, 0, 112), Size = UDim2.fromOffset(236, 48), Visible = false, ZIndex = 5 }, hud)
	local tafelRand: any = Glas.tafel(tafel, 14, W.BLAU, 0.28)
	local tKopf = text(tafel, "", UDim2.fromOffset(12, 4), UDim2.new(1, -24, 0, 15), 13, W.BLAU, 6, true)
	local tText = text(tafel, "", UDim2.fromOffset(12, 19), UDim2.new(1, -24, 0, 15), 13, W.WEISS, 6, true)
	local _, tFuell = W.balken(tafel, UDim2.new(0, 12, 1, -11), UDim2.new(1, -24, 0, 5), 0, W.BLAU, 6)
	L.tafel, L.tafelKopf = tafel, tKopf
	Hud.imWeg.aufgaben = { rang = 3, o = function(): (number?, number, number, number) -- der Platz, auf den sie zufährt
		local o: UDim2? = L.tafelOrt
		if not tafel.Visible or not o then return nil, 0, 0, 0 end
		return o.X.Offset, o.Y.Offset, o.X.Offset + tafel.Size.X.Offset, o.Y.Offset + 48
	end }
	local wartend: { { any } } = {}
	local laeuft = false
	local function einblenden(kopf: string, was: string, anteil: number, farbe: Color3, klang: string?)
		if #wartend >= 3 then table.remove(wartend, 1) end
		table.insert(wartend, { kopf, was, anteil, farbe, klang })
		if laeuft then return end
		laeuft = true
		-- Am Handy liegen dort in Klassik die eigenen Fähigkeiten: Sie machen so lange Platz
		local eigene: any = if Hud.klein and G.touch then Hud.teile.eigene else nil
		if eigene then eigene.Visible = false end
		task.spawn(function()
			while #wartend > 0 do
				local x = table.remove(wartend, 1) :: { any }
				tKopf.Text, tText.Text = x[1], x[2]
				tKopf.TextColor3, tafelRand.Color, tFuell.BackgroundColor3 = x[4], x[4], x[4]
				tKopf.TextStrokeTransparency = W.umriss(x[4])
				tFuell.Size = UDim2.fromScale(math.clamp(x[3], 0, 1), 1)
				-- Am Handy: neben der Leiste der Spielart und nicht auf den Tafeln unter dem Punktestand
				local ort = UDim2.new(0, 16, 0, 112)
				if Hud.handy then
					for _, y in { 112, 84, 104, 58 } do
						local l, r = Hud.frei(y, y + 48, 4)
						if r - l >= 200 then
							ort = UDim2.new(0, math.max(16, l), 0, y)
							tafel.Size = UDim2.fromOffset(math.min(236, r - math.max(16, l)), 48)
							break
						end
					end
				end
				tafel.Position = UDim2.new(0, -260, 0, ort.Y.Offset)
				tafel.Visible = true
				L.tafelOrt = ort
				Hud.platzNeu()
				W.tween(tafel, 0.25, { Position = ort })
				if x[5] then W.klang(x[5]) end
				task.wait(2.6)
				W.tween(tafel, 0.25, { Position = UDim2.new(0, -260, 0, ort.Y.Offset) })
				task.wait(0.3)
			end
			tafel.Visible = false
			Hud.platzNeu()
			if eigene and Hud.wahlUnten == nil then eigene.Visible = true end -- während der Kartenwahl lägen sie auf der ersten Karte
			laeuft = false
		end)
	end

	-- ---------- „Als Nächstes“ in der Lobby (links, solange das Menü zu ist) ----------
	local ziel = neu("Frame", { Name = "LobbyZiel", BorderSizePixel = 0, Position = UDim2.new(0, 16, 0, 112), Size = UDim2.fromOffset(236, 92), Visible = false, ZIndex = 5 }, hud)
	Glas.tafel(ziel, 15, W.AKZENT, 0.28)
	local zKopf = text(ziel, "", UDim2.fromOffset(10, 5), UDim2.new(1, -20, 0, 17), 14, W.AKZENT, 6, true)
	local zText = text(ziel, "", UDim2.fromOffset(10, 23), UDim2.new(1, -20, 0, 14), 12, W.WEISS, 6, true)
	local _, zFuell = W.balken(ziel, UDim2.fromOffset(10, 40), UDim2.new(1, -20, 0, 7), 0, W.AKZENT, 6)
	local zAufgabe = text(ziel, "", UDim2.fromOffset(10, 51), UDim2.new(1, -20, 0, 16), 12, W.BLAU, 6, true)
	local zBereit = text(ziel, "", UDim2.fromOffset(10, 69), UDim2.new(1, -20, 0, 17), 13, W.GRUEN, 6, true)
	L.ziel, L.zielKopf = ziel, zKopf
	-- Am Handy liegen Meldungen und Gesten-Leiste an derselben Stelle: Solange eine da ist, macht die Karte Platz
	local function verdeckt(): boolean
		if not Hud.klein then return false end
		if G.gestenOffen then return true end
		local m = Hud.teile.meldungen
		return m ~= nil and (m:FindFirstChildOfClass("TextLabel") ~= nil or m:FindFirstChild("Gruss") ~= nil) -- „Gruss“ = Begrüßung mit goldenem Schild (Goldschild)
	end
	local function zielNeu()
		local p, s = G.profil, G.stand
		ziel.Visible = p ~= nil and s ~= nil and s.phase == "pause" and not G.parcours and not verdeckt() -- (auf dem Parcours steht dort die Zeit: Parcoursbild.luau)
		if not ziel.Visible then return end
		local z = Z.freischaltung(p)
		zKopf.Text = if z then "Als Nächstes: " .. z.titel else "Alles freigeschaltet!"
		zText.Text = if z then z.text else ""
		zFuell.Size = UDim2.fromScale(if z then z.anteil else 1, 1)
		local a = Z.aufgabe(p)
		zAufgabe.Text = if a then a.titel .. "  " .. F.punkte(a.anteil * 100) .. " %" else "Alle Aufgaben erledigt!"
		local da = Z.bereit(p).alle
		zBereit.Text = if da > 0 then "Belohnungen liegen bereit: " .. da else ""
	end

	L.zielNeu = zielNeu

	-- ---------- Vorschau der XP im laufenden Match ----------
	local function echteSpieler(): number -- gezählt wie auf dem Server (nur wer wirklich mitspielt)
		local echte = 0
		for _, t in (G.stand and G.stand.tafel) or {} do
			if t.uid then echte += 1 end
		end
		return echte
	end
	-- Bonus für echte Mitspieler: Der Server zählt über das ganze Match und schreibt das Ergebnis an den Spieler; bis dahin gilt die Tafel
	local function menschenZahl(): number
		local n: any = ich:GetAttribute("Menschen")
		return if type(n) == "number" then n else echteSpieler()
	end
	local function stand(l: any): any
		local echte = menschenZahl()
		local mit: any = ich:GetAttribute("Mitspieler")
		return { modus = l.modus, k = l.k, hs = l.hs, d = l.d, bs = l.bs, r = l.r, t = os.clock() - l.seit, online = if mit == nil then echte >= 2 else mit == true, menschen = echte,
			rk = if l.modus == "rk" and l.dabei then { rs = 0.01 } else nil } -- „dabei“ im Raketenkrieg: Die Zeit zählt, ohne einen eigenen Posten dazuzugeben
	end
	function L.vorschauXp(): number
		return if L.live then F.belohnung(stand(L.live)).xp else 0
	end
	local gezeigt, lvGezeigt, plusVor = "", -1, 0
	local liveLevel = 0
	local function balkenNeu()
		local p = G.profil
		local da = p ~= nil and type(p.xp) == "number"
		leiste.Visible = da and not L.zuschauen and G.stand ~= nil and G.stand.phase ~= "pause" -- in der Lobby steht unten schon anderes; dort zeigt die Ziel-Karte die XP
		if not da then return end
		local plus = L.vorschauXp()
		local lv, cur, need = R.level(math.min(R.xpMax(), p.xp + plus))
		local key = lv .. "|" .. cur .. "|" .. plus
		if key == gezeigt then return end
		gezeigt = key
		local auf = lv > p.level
		lvLinks.Text, lvRechts.Text = tostring(lv), if need > 0 then tostring(lv + 1) else "MAX"
		if lv ~= lvGezeigt then
			lvGezeigt = lv
			HudBild.abzeichenFarbe(abLinks, Color3.fromHex(R.rang(lv).c))
			HudBild.abzeichenFarbe(abRechts, Color3.fromHex(R.rang(lv + 1).c))
		end
		if plus > plusVor then schein(if need > 0 then cur / need else 1) end
		plusVor = plus
		fest.Size = UDim2.fromScale(if auf then 0 elseif p.need > 0 then math.clamp(p.cur / p.need, 0, 1) else 1, 1)
		W.tween(vorschau, 0.3, { Size = UDim2.fromScale(if need > 0 then cur / need else 1, 1) })
		xpText.Text = if L.live then "+" .. F.punkte(plus) .. " XP in diesem Match" elseif need > 0 then F.punkte(cur) .. " / " .. F.punkte(need) .. " XP" else "Höchstes Level"
		if L.live and auf and lv > liveLevel then
			liveLevel = lv
			einblenden("LEVEL " .. lv .. " geschafft!", "Gutgeschrieben am Matchende", 1, W.AKZENT, "aufgabe")
		end
	end

	-- Aufgaben, die man mitten im Match vorantreibt (Abschüsse, Schaden, Zombies, Klassik-Runden)
	local gemeldet: { [string]: number } = {}
	local function aufgabenPruefen()
		local l, p = L.live, G.profil
		if not l or not p then return end
		local k, hs, d = l.k, l.hs, l.d
		if l.modus == "zm" then k, hs, d = F.zmZaehlt(k, hs, d, os.clock() - l.seit) end
		for _, a in Z.alleAufgaben(p) do
			local z = Z.aufgabeZaehler(a.n, a.woche)
			local plus = if z == "kills" then k elseif z == "dmg" then d elseif z == "hs" then hs elseif z == "zmK" and l.modus == "zm" then l.k elseif z == "rw" and l.modus == "kl" then l.r else 0
			if not a.fertig and plus > 0 then
				local ist = math.min(a.v, a.ist + plus)
				-- kurze Aufgaben melden jeden Schritt, lange nur jedes Viertel
				local schritte = if a.v <= 10 then a.v else 4
				local stufe = math.floor(ist / a.v * schritte + 1e-6)
				local vor = gemeldet[a.n] or math.floor(a.ist / a.v * schritte + 1e-6)
				if stufe > vor then
					gemeldet[a.n] = stufe
					einblenden((if a.woche then "Wochenaufgabe " elseif a.kurz then (if (tonumber(a.geschafft) or 0) >= (tonumber(a.max) or math.huge) then "Zusatz-Aufgabe " else "Kurz-Aufgabe ") else "Tagesaufgabe ") .. F.punkte(math.floor(ist)) .. "/" .. F.punkte(a.v), if ist >= a.v then "Geschafft! " .. tostring(a.lohn) .. " am Matchende" else a.n, ist / a.v, if ist >= a.v then W.GRUEN else W.BLAU, if ist >= a.v then "aufgabe" else nil)
				end
			end
		end
	end

	-- Waffen-Meisterschaft: Der Server schickt mit jedem eigenen Abschuss den Stand der Waffe (mz). Gezeigt wird jedes Viertel des Weges,
	-- „noch 3“ und die geschaffte Stufe – nicht jeder Abschuss.
	local function meister(e: any)
		local x, zahl = D.WAFFEN[e.wi], tonumber(e.mz)
		if not x or not zahl then return end
		local vorher = zahl - (if e.zombie then F.MEISTER_ZOMBIE else 1)
		local s = F.meisterStufe(zahl)
		if s > F.meisterStufe(vorher) then
			einblenden(x.n .. ": " .. F.MEISTER[s].n .. "-Lack!", "+" .. F.meisterLohn(s) .. " am Matchende", 1, Lack.farbe(s), "medaille")
			return
		end
		local w, v = F.meisterWeg(zahl), F.meisterWeg(vorher)
		if w and v and (math.floor(w.anteil * 4) > math.floor(v.anteil * 4) or w.fehlt == 3 and v.fehlt > 3) then
			einblenden(x.n .. ": " .. w.n .. "-Lack", "Noch " .. F.punkte(w.fehlt) .. (if w.fehlt == 1 then " Abschuss" else " Abschüsse"), w.anteil, Lack.farbe(w.nr))
		end
	end

	-- Ein Abschuss ist gemeldet worden (Einhängepunkt in Gui.abschuss)
	function L.kill(e: any)
		local l = L.live
		if not l or not ich then return end
		if e.opferId == ich.UserId then l.serie = 0 end
		if e.taeterId ~= ich.UserId or e.opferId == ich.UserId then return end
		local w = Z.sofort(l.modus, l.r, menschenZahl())
		l.k += 1
		punkte(w.k, if e.zombie then "Zombie" else "Abschuss", W.WEISS)
		if e.kopf then
			l.hs += 1
			punkte(w.hs, "Kopfschuss", W.AKZENT)
		end
		local serie = tonumber(e.serie) or 0
		if serie > l.bs then
			punkte(Z.serie(l.modus, l.bs, serie), "Serie ×" .. serie, Color3.fromRGB(255, 150, 80))
			l.bs = serie
		end
		balkenNeu()
		aufgabenPruefen()
		meister(e)
	end
	-- Zwischen den Abschüssen: je volle 100 Schaden und je volle Minute im Match eine leise Zeile. Nur Text – die XP stecken schon in der Abrechnung.
	local function schadenZeile(l: any, vorher: number)
		local n = math.floor(l.d / 100) - math.floor(vorher / 100)
		if n > 0 then punkte(n * Z.schadenXp(l.modus), "Schaden", W.GRAU) end
	end
	local function einsatzZeile(l: any)
		local minute = math.floor((os.clock() - l.seit) / 60)
		local bis = l.minute or 0
		if minute <= bis or not (l.dabei or F.belohnung(stand(l)).zaehlt) then return end -- ohne Beteiligung zählt die Zeit nicht; sie kommt mit dem ersten Treffer nach
		local xp = 0
		for m = bis + 1, minute do xp += Z.einsatzXp(m, l.modus, menschenZahl()) end
		l.minute = minute
		punkte(xp, "Einsatz", W.BLAU)
	end
	function L.treffer(schaden: number, e: any)
		-- Im Raketenkrieg meldet derselbe Treffer auch Schaden an Mauern und am Kern; der zählt anders – darum dort erst am Matchende
		local l = L.live
		-- Dabei ist man, sobald es auch der Server so sieht (F.belohnung): 50 Schaden am Kern, ein zerstörtes Bauwerk oder 100 Schaden an Robotern
		if l and l.modus == "rk" and schaden > 0 and schaden < math.huge then
			local wo = if type(e) == "table" and (e.ziel == "kern" or e.ziel == "bau") then e.ziel else "robo"
			l.rkWo = l.rkWo or { kern = 0, bau = 0, robo = 0 }
			l.rkWo[wo] += if wo ~= "bau" then schaden elseif e.tot then 1 else 0
			if l.rkWo.kern >= 50 or l.rkWo.bau >= 1 or l.rkWo.robo >= 100 then l.dabei = true end
		end
		if l and l.modus ~= "rk" and schaden == schaden and schaden < math.huge then
			local vorher = l.d
			l.d += math.max(0, schaden) -- der Balken zieht beim nächsten Stand nach (jede Sekunde)
			schadenZeile(l, vorher)
		end
	end

	-- Was die Tafel sonst verschweigen würde: neue Stufen im Blech-Pass und neue Gesten (Gesten nur vor dem ersten Prestige, danach sind sie offen)
	local function neueGesten(e: any, p: any): { number }
		local l: { number } = {}
		if (tonumber(p.pr) or 0) > 0 then return l end
		for lv = (tonumber(e.levelVor) or 1) + 1, tonumber(e.levelNach) or 1 do
			local g = Gesten.beiLevel(lv)
			if g then table.insert(l, g) end
		end
		return l
	end
	local function neuesDazu(mehr: { string }, e: any, p: any)
		if (tonumber(e.passStufen) or 0) > 0 then table.insert(mehr, "Blech-Pass: Stufe " .. tostring(e.passStufe) .. " erreicht") end
		for _, g in neueGesten(e, p) do table.insert(mehr, "Neue Geste: " .. Gesten.LISTE[g].n) end
	end
	-- Der Vorschuss auf das nächste Level (steckt schon in den Coins oben)
	local function vorschussZeile(mehr: { string }, e: any)
		if (tonumber(e.fluss) or 0) > 0 then table.insert(mehr, "Unterwegs zu Level " .. (e.levelNach + 1) .. ": +" .. F.punkte(e.fluss) .. " Coins") end
	end

	-- Die grüne Zeile: höchstens vier Dinge und zusammen rund 150 Zeichen, sonst wird die Schrift am Handy winzig. Was nicht mehr passt, steht als
	-- „+ 3 mehr“ dahinter. Von den Stufen der Spielart bekommen die zwei höchsten eine eigene Zeile darüber.
	function L.mehrText(stufen: { string }, mehr: { string }): string
		local zeilen: { string }, teile: { string } = {}, {}
		local zeichen = 0
		for i = math.max(1, #stufen - 1), #stufen do
			table.insert(zeilen, stufen[i])
			zeichen += utf8.len(stufen[i]) or 0
		end
		for _, x in mehr do
			local n = 7 + (utf8.len(x) or 0) -- 7 = der Trenner
			if #teile < 4 and (zeichen == 0 or zeichen + n <= 145) then
				zeichen += n
				table.insert(teile, x)
			end
		end
		local rest = #stufen + #mehr - #zeilen - #teile
		if rest > 0 then table.insert(teile, "+ " .. rest .. " mehr") end
		if #teile > 0 then table.insert(zeilen, table.concat(teile, "   ·   ")) end
		return table.concat(zeilen, "\n")
	end

	-- Profil vom Server: Sind XP dazugekommen, ist das Match abgerechnet – die Vorschau zählt ab jetzt nicht mehr dazu
	local vorAbrechnung: any = nil
	function L.profil(alt: any, p: any)
		if type(p) ~= "table" then return end
		if type(alt) == "table" and L.live and (p.xp ~= alt.xp or (p.st and alt.st and (p.st.kills or 0) ~= (alt.st.kills or 0))) then
			vorAbrechnung = alt
			table.insert(L.verlauf, { modus = L.live.modus, k = L.live.k, vorschau = L.vorschauXp() })
			if #L.verlauf > 20 then table.remove(L.verlauf, 1) end
			L.live = nil
		end
		gezeigt = ""
		balkenNeu()
		zielNeu()
	end

	-- ---------- Belohnung am Matchende ----------
	local buehneNr = 0
	local skip = false
	local schau = neu("Frame", { Name = "Belohnung", BackgroundColor3 = Color3.fromRGB(8, 11, 22), BackgroundTransparency = 0.4, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 30 }, gui)
	Vollbild.saum(schau)
	L.schau = schau
	function L.zu()
		buehneNr += 1
		schau.Visible = false
		G.deckt("belohnung", false)
		W.chat("belohnung", false)
		for _, c in schau:GetChildren() do
			if c.Name ~= "Saum" then c:Destroy() end -- der Saum (Vollbild.saum) deckt den Rand neben der Aussparung und bleibt
		end
	end
	L.fertig = false
	local function warte(sek: number, nr: number): boolean
		local bis = os.clock() + sek * L.tempo
		while os.clock() < bis and not skip do
			task.wait(math.clamp(sek * L.tempo, 0.01, 0.03))
			if nr ~= buehneNr then return false end
		end
		return nr == buehneNr
	end
	-- zählt eine Zahl hoch; jeder Schritt ruft setzen(Wert)
	local function zaehle(von: number, bis: number, sek: number, nr: number, setzen: (number) -> ()): boolean
		local start = os.clock()
		local dauer = math.max(0.01, sek * L.tempo)
		local tick = 0
		while not skip do
			local f = math.clamp((os.clock() - start) / dauer, 0, 1)
			setzen(von + (bis - von) * (1 - (1 - f) * (1 - f)))
			if f >= 1 then break end
			tick += 1
			if tick % 5 == 0 then W.tick(1.2 + f * 0.8) end
			task.wait()
			if nr ~= buehneNr then return false end
		end
		setzen(bis)
		return nr == buehneNr
	end

	-- Level-Aufstieg: Strahlen, Konfetti, große Zahl, das Neue mit Bild
	local function aufstieg(nr: number, e: any, p: any): boolean
		local feld = neu("Frame", { Name = "Aufstieg", BackgroundColor3 = Color3.fromRGB(10, 14, 30), BackgroundTransparency = 0.5, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 34 }, schau)
		Vollbild.saum(feld)
		local hinten = schau:FindFirstChild("Karte") :: any -- sie schiene durch das Glas
		if hinten then hinten.Visible = false end
		W.strahlen(feld, UDim2.fromScale(0.5, 0.38), W.AKZENT, 1500, 34, 0.8)
		W.klang("levelauf")
		W.konfetti(feld, 0.5, 0.4, 70, { W.AKZENT, W.BLAU, W.GRUEN, Color3.fromRGB(255, 110, 150) }, 37)
		local gross = text(feld, "LEVEL " .. e.levelNach .. "!", UDim2.fromScale(0.1, 0.2), UDim2.fromScale(0.8, 0.24), 84, W.AKZENT, 36)
		gross.Font = W.TITEL
		gross.TextStrokeTransparency = 0.5
		W.plopp(gross, 0.45, 0.1)
		local vor = (tonumber(p.pr) or 0) * 100
		local neues = if vor > 0 then {} else Z.neuAb(e.levelVor, e.levelNach)
		-- Kacheln: zuerst Neues im Arsenal, dann Kisten, Skins und Coins dieses Aufstiegs (alles schon gutgeschrieben)
		local kacheln: { { n: string, bild: { any }?, wert: string?, farbe: Color3 } } = {}
		for _, x in neues do table.insert(kacheln, { n = x.n, bild = Z.bild(x), farbe = W.AKZENT }) end
		local lohn = e.lohn
		if type(lohn) == "table" then
			for _, i in lohn.skins or {} do table.insert(kacheln, 1 + math.min(1, #neues), { n = "Skin „" .. F.teilName({ t = "s", i = i }) .. "“", bild = { "s", i }, farbe = W.seltenFarbe(F.skinSelten(i)) }) end
			for _, art in lohn.kisten or {} do table.insert(kacheln, 1 + math.min(1, #neues), { n = FD.KISTEN[art].n, bild = { "k", Buehne.kistenNr(art) }, farbe = W.seltenFarbe(F.KISTEN_SELTEN[art]) }) end
			for _, i in lohn.huete or {} do table.insert(kacheln, 1 + math.min(1, #neues), { n = "Hut „" .. F.teilName({ t = "h", i = i }) .. "“", bild = { "h", i }, farbe = W.seltenFarbe(F.teilSelten({ t = "h", i = i })) }) end
			if (tonumber(lohn.g) or 0) > 0 then table.insert(kacheln, math.min(#kacheln + 1, 3), { n = lohn.g .. " Juwelen", wert = "gem", farbe = W.BLAU }) end
			if (tonumber(lohn.c) or 0) > 0 then table.insert(kacheln, math.min(#kacheln + 1, 4), { n = F.punkte(lohn.c) .. " Coins", wert = "c", farbe = W.COIN }) end
		end
		for _, g in neueGesten(e, p) do table.insert(kacheln, 1 + math.min(1, #kacheln), { n = "Geste: " .. Gesten.LISTE[g].n, bild = { "p", Gesten.BILD + g }, farbe = W.BLAU }) end
		text(feld, if #neues > 0 then "Neu im Arsenal:" elseif #kacheln > 0 then "Deine Belohnung:" else "Mehr Coins, mehr Ruhm – weiter so!", UDim2.fromScale(0.1, 0.48), UDim2.fromScale(0.8, 0.07), 22, W.WEISS, 36)
		local n = math.min(4, #kacheln)
		if n > 0 then
			local reihe = neu("Frame", { Name = "Neues", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.57), Size = UDim2.fromScale(0.9, 0.3), ZIndex = 36 }, feld)
			neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, reihe)
			for i = 1, n do
				local x = kacheln[i]
				local k = neu("Frame", { BackgroundColor3 = W.WEISS, BackgroundTransparency = 0.86, BorderSizePixel = 0, Size = UDim2.new(0, 158, 1, 0), LayoutOrder = i, ZIndex = 36 }, reihe)
				rund(k, 10)
				W.strich(k, x.farbe, 2)
				local bild = neu("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.05, 0.04), Size = UDim2.fromScale(0.9, 0.62), ZIndex = 36 }, k)
				if x.bild then
					Buehne.bild(bild, x.bild[1], x.bild[2])
				else
					W.wert(bild, x.wert or "paket", 37)
				end
				text(k, x.n, UDim2.fromScale(0.04, 0.68), UDim2.fromScale(0.92, 0.26), 17, W.WEISS, 37)
				W.plopp(k, 0.3 + i * 0.08)
			end
		end
		if not warte(if n > 0 then 2.6 else 1.8, nr) then return false end
		feld:Destroy()
		if hinten then hinten.Visible = true end
		return true
	end

	-- „Das schaffst du als Nächstes“: bis zu drei Karten mit Bild und Balken an der Stelle der Posten. Antippen führt zur passenden Menüseite.
	local function naechstes(rechts: any, l: { Z.Nah }, hin: (string) -> ())
		for _, c in rechts:GetChildren() do
			if c.Name == "Posten" then c:Destroy() end
		end
		local kopf = text(rechts, "Das schaffst du als Nächstes:", UDim2.fromScale(0.03, 0.02), UDim2.fromScale(0.94, 0.11), 17, W.AKZENT, 32, true)
		kopf.Name = "Fast"
		for i, n in l do
			local farbe = if n.art == "meister" then Lack.farbe(n.stufe or 0) elseif n.art == "level" then W.AKZENT elseif n.art == "kauf" then W.GRUEN elseif n.art == "kiste" then W.seltenFarbe("e") else W.BLAU
			local gleich = n.matches <= 1
			local b = neu("TextButton", { Name = "Nah" .. i, Text = "", BackgroundColor3 = farbe, BackgroundTransparency = 0.8, BorderSizePixel = 0, Position = UDim2.fromScale(0.02, 0.145 + (i - 1) * 0.285), Size = UDim2.fromScale(0.96, 0.255), ZIndex = 32 }, rechts)
			rund(b, 8)
			W.strich(b, farbe, if gleich then 2.2 else 1.2, if gleich then 0 else 0.5)
			local bild = neu("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.01, 0.06), Size = UDim2.fromScale(0.17, 0.88), ZIndex = 32 }, b)
			if n.bild then
				Buehne.bild(bild, n.bild[1], n.bild[2])
			else
				W.wert(bild, if n.art == "kauf" then "c" elseif n.art == "pass" then "tok" elseif n.art == "aufgabe" then "auftrag" else "schaedel", 33, 0.9, farbe)
			end
			text(b, n.titel, UDim2.fromScale(0.2, 0.06), UDim2.fromScale(if gleich then 0.5 else 0.78, 0.36), 17, W.WEISS, 33, true)
			if gleich then
				local m = text(b, if n.matches <= 0 then "Jetzt!" else "Gleich geschafft!", UDim2.fromScale(0.71, 0.08), UDim2.fromScale(0.275, 0.32), 14, W.BG, 34)
				m.Name = "Gleich"
				m.BackgroundTransparency = 0
				m.BackgroundColor3 = W.GRUEN
				rund(m, 6)
			end
			text(b, n.text, UDim2.fromScale(0.2, 0.43), UDim2.fromScale(0.78, 0.28), 13, W.GRAU, 33, true)
			local _, f = W.balken(b, UDim2.fromScale(0.2, 0.76), UDim2.fromScale(0.78, 0.14), 0, farbe, 33)
			if skip then f.Size = UDim2.fromScale(math.clamp(n.anteil, 0, 1), 1) else W.tween(f, 0.5 + i * 0.15, { Size = UDim2.fromScale(math.clamp(n.anteil, 0, 1), 1) }) end
			b.Activated:Connect(function() hin(n.wohin) end)
		end
	end

	-- Controller: Ist die Tafel zu, ist im Menü dahinter wieder etwas gewählt
	local function padMenue()
		if G.menuOffen then G.padWahl(schau.Parent, G.ersterKnopf()) else G.padWahl(nil) end
	end
	function L.zeigen(e: any)
		L.zu()
		local p = G.profil
		if type(p) ~= "table" or type(e) ~= "table" or type(e.teile) ~= "table" then return end
		local nr = buehneNr
		skip = false
		L.fertig = false
		schau.Visible = true
		G.deckt("belohnung", true)
		W.chat("belohnung", true)
		local tipp: TextButton = neu("TextButton", { Name = "BelohnungTipp", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), AutoButtonColor = false, Modal = true, ZIndex = 30 }, schau)
		tipp.Activated:Connect(function() skip = true end)
		G.padWahl(schau, tipp)
		-- Karte: unter der Roblox-Leiste, links Medaille und Summen, rechts die Posten, unten Balken, Ziel und Knöpfe
		local karte = neu("Frame", { Name = "Karte", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 26), Size = UDim2.new(0.94, 0, 1, -72), ZIndex = 31 }, schau)
		neu("UISizeConstraint", { MaxSize = Vector2.new(780, 540) }, karte)
		local kopf = text(karte, if e.sieg then "SIEG!" elseif e.zaehlt then "Match geschafft!" else "Match vorbei", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.12), 40, if e.sieg then W.AKZENT else W.WEISS, 32)
		kopf.Font = W.TITEL
		W.plopp(kopf, 0.3)
		local links = neu("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale(0, 0.13), Size = UDim2.fromScale(0.34, 0.5), ZIndex = 31 }, karte)
		local rechts = neu("Frame", { BackgroundColor3 = W.WEISS, BackgroundTransparency = Glas.KARTE, BorderSizePixel = 0, Position = UDim2.fromScale(0.36, 0.13), Size = UDim2.fromScale(0.64, 0.5), ZIndex = 31 }, karte)
		rund(rechts, 10)
		local medaille = neu("Frame", { Name = "Medaille", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.62, 0.58), ZIndex = 32 }, links)
		neu("UIAspectRatioConstraint", { AspectRatio = 1 }, medaille)
		local xpZahl = text(links, "+0 XP", UDim2.fromScale(0, 0.6), UDim2.fromScale(1, 0.21), 34, W.WEISS, 32)
		W.wert(neu("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.02, 0.8), Size = UDim2.fromScale(0.2, 0.19), ZIndex = 32 }, links), "c", 32, 1)
		local coinZahl = text(links, "0 Coins", UDim2.fromScale(0.2, 0.81), UDim2.fromScale(0.78, 0.17), 24, W.COIN, 32)
		-- XP-Balken mit beiden Leveln
		local startXp = if p.xp >= R.xpMax() then (if vorAbrechnung then vorAbrechnung.xp else p.xp) else math.max(0, p.xp - e.xp)
		vorAbrechnung = nil
		local l1 = text(karte, "", UDim2.fromScale(0, 0.655), UDim2.fromScale(0.13, 0.075), 18, W.WEISS, 32)
		local l2 = text(karte, "", UDim2.fromScale(0.87, 0.655), UDim2.fromScale(0.13, 0.075), 18, W.GRAU, 32)
		local bk, bf = W.balken(karte, UDim2.fromScale(0.14, 0.66), UDim2.fromScale(0.72, 0.06), 0, W.AKZENT, 32)
		local bText = text(bk, "", UDim2.fromScale(0, 0.05), UDim2.fromScale(1, 0.9), 15, W.WEISS, 34)
		bText.TextStrokeTransparency = 0.3
		local function xpZeigen(x: number)
			local lv, cur, need = R.level(math.min(R.xpMax(), x))
			l1.Text, l2.Text = "Level " .. lv, if need > 0 then "Level " .. (lv + 1) else "MAX"
			bf.Size = UDim2.fromScale(if need > 0 then cur / need else 1, 1)
			bText.Text = if need > 0 then F.punkte(math.floor(cur)) .. " / " .. F.punkte(need) .. " XP" else "Höchstes Level"
		end
		xpZeigen(startXp)

		task.spawn(function()
			if not warte(0.35, nr) then return end
			-- 1) Posten nacheinander, die Summe zählt mit
			local posten: { { any } } = {}
			local roh = 0
			for _, t in e.teile do
				if (tonumber(t[2]) or 0) ~= 0 then
					table.insert(posten, t)
					roh += t[2]
				end
			end
			if e.xp > roh then table.insert(posten, { "Bonus: mit echten Mitspielern", e.xp - roh }) end
			local hoehe = 1 / math.max(7, #posten)
			local summe = 0
			for i, t in posten do
				local z = neu("Frame", { Name = "Posten", BackgroundTransparency = 1, Position = UDim2.fromScale(0.06, (i - 1) * hoehe), Size = UDim2.fromScale(0.94, hoehe), ZIndex = 32 }, rechts)
				text(z, tostring(t[1]), UDim2.fromScale(0.03, 0.08), UDim2.fromScale(0.68, 0.84), 17, W.WEISS, 32, true)
				local v = text(z, "+" .. F.punkte(t[2]), UDim2.fromScale(0.72, 0.08), UDim2.fromScale(0.24, 0.84), 17, W.WEISS, 32)
				v.TextXAlignment = Enum.TextXAlignment.Right
				W.tween(z, 0.18, { Position = UDim2.fromScale(0, (i - 1) * hoehe) })
				local vor = summe
				summe += t[2]
				if not zaehle(vor, summe, 0.2, nr, function(x: number) xpZahl.Text = "+" .. F.punkte(math.floor(x + 0.5)) .. " XP" end) then return end
				if not warte(0.06, nr) then return end
			end
			xpZahl.Text = "+" .. F.punkte(e.xp) .. " XP"
			-- 2) Medaille prägt sich ein: groß heranfliegen, aufschlagen
			local m = tonumber(e.medaille) or 0
			if m > 0 then
				local farbe = W.MEDAILLE[m] or W.AKZENT
				local scheibe = neu("Frame", { Name = "Scheibe", BackgroundColor3 = farbe, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.8, 0.8), ZIndex = 33 }, medaille)
				W.kreis(scheibe)
				W.strich(scheibe, farbe:Lerp(Color3.new(1, 1, 1), 0.5), 4)
				neu("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 165)), Rotation = 55 }, scheibe)
				W.wert(scheibe, "schaedel", 34, 0.7, farbe:Lerp(Color3.new(0, 0, 0), 0.12)) -- geprägter Blechschädel
				text(medaille, FD.MEDAILLE.name[m], UDim2.fromScale(0, 0.84), UDim2.fromScale(1, 0.18), 20, farbe, 34)
				local s = neu("UIScale", { Scale = 3 }, scheibe)
				W.tween(s, 0.28, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				if not warte(0.28, nr) then return end
				W.klang("medaille")
				if m >= 3 then W.konfetti(schau, 0.2, 0.35, if m == 4 then 36 else 20, { farbe, W.WEISS }, 35) end
				if not warte(0.35, nr) then return end
			end
			-- 3) XP-Balken füllt sich (über Level hinweg)
			if not zaehle(startXp, math.min(R.xpMax(), startXp + e.xp), 1.1, nr, xpZeigen) then return end
			-- 4) Level-Aufstieg
			if e.levelNach > e.levelVor then
				skip = false -- den Höhepunkt überspringt erst ein eigener Tipp
				if not aufstieg(nr, e, p) then return end
			end
			-- 5) Coins fliegen
			if (tonumber(e.coins) or 0) > 0 then
				if not skip then
					for i = 1, 8 do
						local c = neu("Frame", { Name = "Coin", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + (math.random() - 0.5) * 0.2, 0.5), Size = UDim2.fromOffset(26, 26), Rotation = math.random(-30, 30), ZIndex = 35 }, schau)
						W.wert(c, "c", 35, 1)
						task.delay(i * 0.05, function()
							if c.Parent then W.tween(c, 0.4, { Position = UDim2.fromScale(0.17, 0.52), Rotation = 200 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
						end)
						task.delay(0.42 + i * 0.05, function()
							if c.Parent then c:Destroy() end
						end)
					end
					W.klang("kauf")
				end
				if not zaehle(0, e.coins, 0.6, nr, function(x: number) coinZahl.Text = F.punkte(math.floor(x + 0.5)) .. " Coins" end) then return end
			end
			-- 6) Pass, Kiste, Aufgaben, Geschenke
			local mehr: { string } = {}
			if e.kiste then table.insert(mehr, "+ " .. FD.KISTEN[e.kiste].n) end
			neuesDazu(mehr, e, p)
			for _, x in e.aufgaben or {} do table.insert(mehr, "Aufgabe erledigt: " .. x) end
			for _, x in e.extras or {} do table.insert(mehr, x) end
			vorschussZeile(mehr, e)
			-- Meisterschaft der Spielart: neue Stufen in eigenen Zeilen über den übrigen Meldungen
			local stufen: { string } = {}
			for _, x in (if type(e.spielart) == "table" then e.spielart.zeilen else nil) or {} do table.insert(stufen, x) end
			local ohne = not e.zaehlt and #mehr == 0
			if not e.zaehlt then table.insert(mehr, 1, "Zu kurz oder ohne Beteiligung: dafür gibt es keine Coins.") end
			local B = p.pass
			if type(B) == "table" then
				local rest = if B.stufe >= FD.PASS.stufen then 1 else (B.tok % FD.PASS.punkte) / FD.PASS.punkte
				text(karte, "Blech-Pass Stufe " .. B.stufe .. "   +" .. F.punkte(tonumber(e.punkte) or 0) .. " Pass-Punkte", UDim2.fromScale(0, 0.724), UDim2.fromScale(0.42, 0.044), 14, W.BLAU, 32, true)
				local _, pf = W.balken(karte, UDim2.fromScale(0.43, 0.732), UDim2.fromScale(0.57, 0.028), 0, W.BLAU, 32)
				W.tween(pf, 0.5, { Size = UDim2.fromScale(rest, 1) })
			end
			local nah = Z.nahe(p, e)
			if #stufen + #mehr > 0 then
				local l = text(karte, L.mehrText(stufen, mehr), UDim2.fromScale(0, 0.768), if #nah > 0 then UDim2.new(1, 0, 0.232, -36) else UDim2.fromScale(1, 0.05), 15, if ohne then W.GRAU else W.GRUEN, 32)
				l.Name = "Mehr"
				if #(e.aufgaben or {}) > 0 then W.klang("aufgabe") end
			end
			-- 7) Die nächsten Ziele und wie es weitergeht
			local function hin(ziel: string)
				W.klang("klick")
				L.zu()
				G.menu(true, ziel)
				padMenue()
			end
			if #nah > 0 then
				if not warte(0.5, nr) then return end -- die Posten noch kurz lesen lassen
				naechstes(rechts, nah, hin)
			else
				text(karte, Z.fast(p), UDim2.fromScale(0, 0.82), UDim2.fromScale(1, 0.06), 18, W.WEISS, 32).Name = "Fast"
			end
			local offen = Z.bereit(p)
			local function unten(name: string, t: string, farbe: Color3, x: number, breit: number, ziel: string)
				local b: any = knopf(karte, t, farbe, function() hin(ziel) end)
				b.Name = name
				b.AnchorPoint = Vector2.new(0.5, 1)
				b.Position = UDim2.fromScale(x, 1)
				b.Size = UDim2.new(breit, 0, 0, 34)
				b.ZIndex = 33
				return b
			end
			if offen.kisten > 0 or offen.geschenk then
				unten("ZuKisten", "Kiste öffnen", W.BG2, 0.29, 0.34, "kisten")
				local w = unten("Weiter", "Nächstes Match", W.AKZENT, 0.71, 0.34, "spielen")
				W.puls(w)
				G.padWahl(schau, w)
			elseif offen.pass > 0 then -- keine Kiste, aber im Blech-Pass liegt etwas bereit
				unten("ZumPass", "Abholen", W.BG2, 0.29, 0.34, "pass")
				local w = unten("Weiter", "Nächstes Match", W.AKZENT, 0.71, 0.34, "spielen")
				W.puls(w)
				G.padWahl(schau, w)
			else
				G.padWahl(schau, unten("Weiter", "Nächstes Match", W.AKZENT, 0.5, 0.4, "spielen"))
			end
			L.fertig = true
			-- Nie die Abstimmung verdecken: In der Pause geht die Tafel von selbst zu
			local bis = os.clock() + 14
			while nr == buehneNr do
				local s = G.stand
				if os.clock() > bis or (s and s.phase == "pause" and os.clock() > bis - 9) then
					L.zu()
					padMenue()
					return
				end
				task.wait(0.25)
			end
		end)
	end

	-- Erst die Rangliste (Modul Ansage, wenn vorhanden), dann die Belohnung. Meldet sich die Rangliste nicht (sie endet spätestens nach 10,6 s), geht es trotzdem los.
	L.NOTBREMSE = 11.5
	local offen: any = nil -- Abrechnung, die noch gezeigt werden soll
	local ansage: any = nil
	local function los()
		local e, s = offen, G.stand
		offen = nil
		-- nur, wenn es noch passt: gleiches Match, das nächste läuft noch nicht
		if e and s and s.phase ~= "spiel" and s.ergebnis ~= nil then L.zeigen(e) end
	end
	local function belohnen(e: any)
		offen = e
		local letzter = L.verlauf[#L.verlauf]
		if letzter and not letzter.xp then letzter.xp = e.xp end
		if ansage == nil then
			-- erst jetzt laden: Ansage.luau braucht selbst die fertige Gui
			local m = script.Parent:FindFirstChild("Ansage")
			local ok, A = false, nil :: any
			if m then ok, A = pcall(require :: any, m) end
			ansage = ok and type(A) == "table" and type(A.nachRangliste) == "function" and pcall(A.nachRangliste, los) -- läuft dort nach jeder Rangliste
		end
		if not ansage then return los() end
		task.delay(L.NOTBREMSE, function()
			if offen == e then los() end
		end)
	end

	-- Neuer Stand vom Server (jede Sekunde)
	function L.stand(vor: any, s: any)
		if type(s) ~= "table" then return end
		if s.phase == "spiel" then
			if not vor or vor.phase ~= "spiel" then
				L.zu()
				L.live = { modus = s.modus, k = 0, hs = 0, d = 0, bs = 0, r = 0, serie = 0, seit = os.clock() }
				vorAbrechnung = nil
				liveLevel = 0
				table.clear(gemeldet)
			end
			local l = L.live
			if l then -- wer untätig in der Lobby wartet, sammelt keine Zeit: Der Server hält seine Uhr an, also steht sie auch hier
				local jetzt = os.clock()
				if s.untaetig then l.seit += jetzt - (l.zuletzt or jetzt) end
				l.zuletzt = jetzt
			end
			if l and ich then
				-- Rundensieg (Klassik) bzw. überstandene Welle (Zombies): der Server zählt, hier wird nur gemeldet
				local r = l.r
				if s.modus == "zm" then
					for _, t in s.tafel or {} do -- nur Wellen, bei denen man von Anfang an dabei war
						if t.uid == ich.UserId then r = tonumber(t.wellen) or r end
					end
				elseif s.modus == "kl" then
					for _, t in s.tafel or {} do
						if t.uid == ich.UserId then r = tonumber(t.punkte) or r end
					end
				end
				if r > l.r then
					local xp = 0
					for x = l.r, r - 1 do xp += Z.sofort(l.modus, x, menschenZahl()).r end
					punkte(xp, if s.modus == "zm" then "Welle überstanden" else "Rundensieg", W.GRUEN)
					l.r = r
				end
				-- verpasste Abschüsse (z. B. nach einem Aussetzer der Leitung) still nachtragen
				for _, t in s.tafel or {} do
					if t.uid == ich.UserId and (tonumber(t.k) or 0) > l.k then l.k = t.k end
				end
			end
			aufgabenPruefen()
			if l then einsatzZeile(l) end
		else
			L.live = nil
			if s.ergebnis and not (vor and vor.ergebnis) and vor and vor.phase == "spiel" then
				belohnen(s.ergebnis)
			end
		end
		balkenNeu()
		zielNeu()
	end
	return L
end

return L
