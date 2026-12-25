--!strict
-- Kisten-Film: Die Kiste fällt groß in die Bildmitte und wackelt. Mit jedem Ruck geht der Spalt weiter auf und sein Licht steigt eine
-- Seltenheit höher – bis zu der, die wirklich drin ist. Dann platzt sie auf (Lichtsäule, Konfetti), der beste Fund dreht sich groß in 3D
-- („NEU!“), danach liegen alle Gewinne als Karten da: anlegen, nochmal öffnen oder weiter. Ein Tipp überspringt.
-- Der Server hat längst entschieden, was drin ist (k.inhalt) – hier wird nur gezeigt, nie gewürfelt.
local RS = game:GetService("ReplicatedStorage")
local Bau = require(RS.Shared.Bau)
local PD: any = require(RS.Shared.PerkDaten)
local F = require(RS.Shared.Fortschritt)
local Z = require(RS.Shared.Ziele)
local Zier = require(RS.Shared.Zier)
local W = require(script.Parent.Werk)
local Buehne = require(script.Parent.Buehne)
local Truhen = require(RS.Shared.Truhen)
local Truhenfilm = require(script.Parent.Truhenfilm)
local Vollbild = require(script.Parent.Vollbild)
local FD: any = F.D
local neu, rund = W.neu, W.rund

local K = {}
-- G = Gui-Modul, gui = ScreenGui, knopf = Knopf-Bauer des Menüs, senden = Aktion an den Server
function K.bauen(G: any, gui: Instance, knopf: (Instance, string, Color3?, () -> ()) -> TextButton, senden: (...any) -> ())
	local film = neu("Frame", { Name = "KistenFilm", BackgroundColor3 = Color3.fromRGB(6, 9, 18), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 40 }, gui)
	Vollbild.saum(film)
	local filmNr = 0
	-- „Mythisch“ steckt nur in der Drachentruhe (die Aura) und am Ende des Pass+ (der Skin): ein Rang über Legendär, den Ziele.luau nicht kennt
	local function rangVon(selten: string?): number
		return if selten == "m" then 6 else Z.RANG[selten or ""] or 0
	end
	-- Auftritt eines mythischen Teils: Das Bild taucht in Blutrot, Strahlen stehen hinter dem Fund, zwei Ringe laufen nach außen und alles bebt kurz
	local function mythisch(schau: any, vs: Vector2)
		local rot = W.seltenFarbe("m")
		W.tween(film, 0.25, { BackgroundColor3 = Color3.fromRGB(34, 2, 9), BackgroundTransparency = 0.16 })
		W.strahlen(schau, UDim2.fromScale(0.5, 0.42), rot, math.max(vs.X, vs.Y) * 1.3, 42, 0.62).Name = "MythischStrahlen"
		for i = 0, 1 do
			task.delay(0.22 * i * G.kistenTempo, function()
				if not schau.Parent then return end
				local r = neu("Frame", { Name = "Druckwelle", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(60, 60), ZIndex = 42 }, schau)
				W.kreis(r)
				local rand = W.strich(r, if i == 0 then Color3.fromRGB(255, 206, 160) else rot, 9)
				W.tween(r, 0.75, { Size = UDim2.fromOffset(vs.X * 1.1, vs.X * 1.1) })
				W.tween(rand, 0.75, { Transparency = 1, Thickness = 2 })
				task.delay(0.8, function() r:Destroy() end)
			end)
		end
		task.spawn(function()
			for i = 1, 9 do
				if not schau.Parent then return end
				local g = 11 * (1 - i / 9)
				schau.Position = UDim2.fromOffset(math.sin(i * 2.6) * g, math.cos(i * 3.9) * g)
				task.wait(0.03)
			end
		end)
	end
	G.filmOffen = false
	local skip = false
	local function zu()
		local lief = G.filmOffen
		filmNr += 1
		film.Visible = false
		G.filmOffen = false
		Truhenfilm.zu() -- Kammer weg, Kamera zurück (wenn es einen Film mit echter Truhe gab)
		G.deckt("kiste", false)
		W.chat("kiste", false)
		for _, c in film:GetChildren() do
			if c.Name ~= "Saum" then c:Destroy() end -- der Saum (Vollbild.saum) deckt den Rand neben der Aussparung und bleibt
		end
		if lief and G.menuOffen then G.padWahl(film.Parent, G.ersterKnopf()) end -- Controller: Auswahl zurück ins Menü
	end
	local function warte(sek: number, nr: number): boolean
		local bis = os.clock() + sek * G.kistenTempo
		while os.clock() < bis and not skip do
			task.wait(math.clamp(sek * G.kistenTempo, 0.01, 0.03))
			if nr ~= filmNr then return false end
		end
		return nr == filmNr
	end

	-- Eine gefundene Aura oder Schussfarbe groß zeigen: die Aura am eigenen Roboter, die Schussfarbe als fliegende Kugel wie auf der Seite „Schüsse“
	local function zierZeigen(kasten: any, teil: any)
		if teil.t == "a" then
			local p = G.profil or {}
			Buehne.buehne(kasten, 43).setze("r", 0, { skin = p.skin or 0, hut = p.hut or 0, aura = teil.i })
			return
		end
		local st: any = Zier.stueck("s", teil.i)
		local s = W.schuss(kasten, st.f, st.art, 43, true)
		task.spawn(function()
			local ab, nr = os.clock(), filmNr
			while nr == filmNr and s.rahmen.Parent and kasten.Parent do
				s.takt(os.clock() - ab)
				task.wait()
			end
		end)
	end

	local function zeigen(k: any)
		zu()
		local nr = filmNr
		skip = false
		film.Visible = true
		G.filmOffen = true -- andere Einblendungen warten so lange
		G.deckt("kiste", true) -- das Menü dahinter verschwindet ganz, die Lobby bleibt weich zu sehen
		film.BackgroundColor3, film.BackgroundTransparency = Color3.fromRGB(6, 9, 18), 1
		local echt = Truhen.name(k.art) ~= nil -- Truhe mit eigenem Film (Truhenfilm.luau): Man sieht durch die Fläche in die Kammer
		if not echt then W.tween(film, 0.2, { BackgroundTransparency = 0.35 }) end
		W.chat("kiste", true)
		local tipp: TextButton = neu("TextButton", { Name = "Ueberspringen", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 41, AutoButtonColor = false, Modal = true }, film)
		tipp.Activated:Connect(function()
			if not Truhenfilm.tipp() then skip = true end -- echte Truhe: der erste Tipp beschleunigt nur
		end)
		G.padWahl(film, tipp)
		local T = FD.KISTEN[k.art]
		local cam = workspace.CurrentCamera
		local vs: Vector2 = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
		local farbe = if k.art == "pass" then W.seltenFarbe("m") else Bau.farbe(if T then T.c1 else "#ffc23a")
		-- Das wertvollste Teil: dafür die große Feier. Was es ist, steht in der Zeile (neuere Server schicken t und i gleich mit).
		local bester: any, bestTeil: any = nil, nil
		for _, x in k.inhalt do
			if x.art == "i" and (not bester or rangVon(x.selten) > rangVon(bester.selten)) then bester = x end
		end
		if bester then bestTeil = if bester.t and bester.i then { t = bester.t, i = bester.i } else Z.teilAusText(bester.text) end
		local rang = if bester then math.max(1, rangVon(bester.selten)) else 0
		local bestFarbe = if bester then W.seltenFarbe(bester.selten) else W.GRAU

		-- 1) Kiste groß in der Mitte (Bild rund 78 % der Höhe, Rand durchsichtig), Name mit Abstand darunter
		local mitte = UDim2.fromScale(0.5, 0.48)
		local kante = math.floor(vs.Y * 0.78)
		local kranz, strahlen = W.strahlen(film, mitte, farbe, math.max(vs.X, vs.Y) * 1.2, 41, 0.93)
		local schein = neu("Frame", { Name = "Schein", BackgroundColor3 = farbe, BackgroundTransparency = 0.9, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = mitte, Size = UDim2.fromOffset(kante * 0.7, kante * 0.7), ZIndex = 41 }, film)
		W.kreis(schein)
		local titel = W.text(film, tostring(k.name), UDim2.fromScale(0.1, 0.84), UDim2.fromScale(0.8, 0.09), 38, farbe, 46)
		titel.Font = W.TITEL
		if echt then
			-- Er steht ohne Band auf dem hellen Podest: Ein voller dunkler Umriss macht ihn auf jedem Grund lesbar
			titel.TextStrokeTransparency = 0
			neu("UIStroke", { Name = "Umriss", Color = W.BG, Thickness = 3, LineJoinMode = Enum.LineJoinMode.Round, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, titel)
		end
		-- Bei echten Truhen wird diese Kiste nur gebaut, wenn der neue Film nicht läuft (kisteStellen unten)
		local vp: any, lage: any, glut: any = nil, nil, nil
		local function kisteStellen()
			local kam
			vp, kam = Buehne.viewport(film, 43)
			vp.Name = "Kiste3D"
			vp.AnchorPoint, vp.Position, vp.Size = Vector2.new(0.5, 0.5), mitte, UDim2.fromOffset(math.floor(kante * 1.3), kante)
			vp.Ambient = Color3.fromRGB(205, 208, 220)
			kam.FieldOfView = 20
			kam.CFrame = CFrame.lookAt(Vector3.new(0, 6.2, 18.5), Vector3.new(0, 0.7, 0))
			local l: (CFrame, number) -> (), g = Buehne.kiste3D(vp, farbe, W.seltenFarbe("c"), k.art, false, true)
			l(CFrame.new(0, 9, 0), 0)
			lage, glut = l, g
		end
		if echt then schein.Visible, kranz.Visible = false, false else kisteStellen() end
		local s = { phase = "rein", seit = os.clock(), auf = 0, spalt = 0, stark = 0, laeuft = true }
		local function phase(name: string)
			s.phase, s.seit = name, os.clock()
		end
		task.spawn(function()
			while nr == filmNr and s.laeuft do
				local t = (os.clock() - s.seit) / math.max(0.01, G.kistenTempo)
				local hoch, drehen, kippen = 0, math.sin(os.clock() * 0.9) * 0.16 - 0.38, 0
				if s.phase == "rein" then
					local f = math.clamp(t / 0.38, 0, 1)
					hoch = (1 - f) * (1 - f) * 8 + math.sin(math.clamp((t - 0.38) / 0.24, 0, 1) * math.pi) * 0.5
				elseif s.phase == "wackeln" then
					-- ein Ruck: stark los, klingt ab
					local ab = math.max(0, 1 - t / 0.42)
					kippen = math.sin(t * 40) * 0.15 * s.stark * ab
					hoch = math.abs(math.sin(t * 16)) * 0.4 * s.stark * ab
					s.auf += (s.spalt - s.auf) * 0.25
				elseif s.phase == "auf" then
					s.auf = math.min(1, s.auf + (1 - s.auf) * 0.3 + 0.02)
					hoch = math.sin(math.clamp(t / 0.3, 0, 1) * math.pi) * 0.6
				end
				if vp then lage(CFrame.new(0, hoch, 0) * CFrame.Angles(0, drehen, kippen), s.auf) end
				task.wait()
			end
		end)

		task.spawn(function()
			local saeule: any = nil
			-- Echte Truhe: Kammer, Kamerafahrt, Funken. Klappt das nicht, läuft wie bei den anderen Kisten der Film auf der Fläche (Schritte 1 bis 4).
			local gesehen = false
			local wert: string? = nil
			if echt then
				local WERT: { [string]: number } = { c = 1, tok = 2, gem = 3 }
				local wertvoll: any = nil -- ohne Teil steigt das Wertvollste auf: Juwelen vor Punkten vor Coins
				for _, x in k.inhalt do
					if not wertvoll or (WERT[x.art] or 1) > (WERT[wertvoll.art] or 1) then wertvoll = x end
				end
				local w: string = if wertvoll and WERT[wertvoll.art] then wertvoll.art else "c"
				local doppelt = bester and tonumber(bester.doppelt)
				gesehen = Truhenfilm.spielen({
					kiste = k.art, rang = if bester and bester.selten == "m" then 6 else rang, teil = bestTeil, wert = w, wertFarbe = if w == "gem" then W.BLAU elseif w == "tok" then W.GRUEN else W.GOLD, film = film, titel = titel, profil = G.profil, tempo = G.kistenTempo,
					farbeVon = function(r: number): Color3 return W.seltenFarbe(Z.FOLGE[r] or "m") end,
					oben = if bester then W.seltenName(bester.selten) else nil, unten = if bester then tostring(bester.text) elseif wertvoll then tostring(wertvoll.text) else "",
					marke = if not bester then nil elseif doppelt then "Doppelt: +" .. G.zahl(doppelt) .. " Coins" else "NEU!", markeFarbe = if doppelt then W.GRAU else W.AKZENT, markeSchrift = if doppelt then W.BG else W.WEISS,
				})
				if nr ~= filmNr then return end
				W.tween(film, 0.25, { BackgroundTransparency = 0.35 })
				if gesehen then
					s.laeuft = false
					wert = w -- ohne Teil steht über den Karten, was gerade aufgestiegen ist
				else
					kisteStellen()
					phase("rein")
				end
			end
			if not gesehen then
			schein.Visible, kranz.Visible = true, true
			if not warte(0.6, nr) then return end
			-- 2) Je Seltenheit ein Ruck: Der Spalt leuchtet erst grau, dann grün, blau, lila, golden – und bleibt bei der echten Farbe stehen
			for stufe = 1, math.max(1, rang) do
				local c = W.seltenFarbe(Z.FOLGE[stufe] or "m")
				s.stark = 0.55 + stufe * 0.14
				s.spalt = 0.03 + stufe * 0.028
				phase("wackeln")
				for _, g in glut do g.Color = c end
				for _, x in strahlen do W.tween(x, 0.25, { BackgroundColor3 = c, BackgroundTransparency = 0.93 - stufe * 0.035 }) end
				W.tween(schein, 0.25, { BackgroundColor3 = c, BackgroundTransparency = 0.9 - stufe * 0.03, Size = UDim2.fromOffset(kante * (0.7 + stufe * 0.12), kante * (0.7 + stufe * 0.12)) })
				if not skip then W.klang("kisteWackeln") end
				if not warte(0.36 + stufe * 0.05, nr) then return end
			end
			-- 3) Aufplatzen
			phase("auf")
			W.klang("kisteAuf")
			local blitz = neu("Frame", { BackgroundColor3 = if bester then bestFarbe:Lerp(Color3.new(1, 1, 1), 0.6) else Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), BackgroundTransparency = if rang >= 4 then 0.05 else 0.35, ZIndex = 47 }, film)
			W.tween(blitz, 0.5, { BackgroundTransparency = 1 })
			saeule = neu("Frame", { Name = "Lichtsaeule", BackgroundColor3 = if bester then bestFarbe else farbe, BackgroundTransparency = 0.35, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = mitte, Size = UDim2.fromOffset(kante * 0.4, 0), ZIndex = 42 }, film)
			neu("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }), Rotation = 90 }, saeule)
			W.tween(saeule, 0.35, { Size = UDim2.fromOffset(kante * 0.4, vs.Y * 0.6) })
			W.konfetti(film, 0.5, 0.45, ({ [0] = 8, 14, 22, 34, 56, 90, 120 })[rang] or 8, if bester then { bestFarbe, bestFarbe:Lerp(Color3.new(1, 1, 1), 0.5), farbe, W.AKZENT } else { farbe, W.WEISS }, 45)
			if not warte(0.55, nr) then return end
			W.tween(saeule, 0.3, { BackgroundTransparency = 1 })

			-- 4) Der beste Fund dreht sich groß in der Mitte
			local schau: any = nil
			if bester and not skip then
				s.laeuft = false
				vp:Destroy()
				titel.Visible = false
				schau = neu("Frame", { Name = "Schau", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 43 }, film)
				if bestTeil then
					local istHut = bestTeil.t == "h"
					local kasten = neu("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, if istHut then 0.45 else 0.41), Size = UDim2.fromOffset(math.floor(kante * 1.2), math.floor(vs.Y * (if istHut then 0.56 else 0.66))), ZIndex = 43 }, schau)
					if F.ZIER_SORTE[bestTeil.t] then
						zierZeigen(kasten, bestTeil)
					else
						-- Ein Skin wirbelt einmal herum und bleibt dann von vorn stehen
						local b = Buehne.buehne(kasten, 43, if istHut then 1.3 else nil)
						if istHut then b.setze("h", bestTeil.i) else b.setze("r", bestTeil.i, { skin = bestTeil.i, hut = 0, schau = true }) end
					end
					W.plopp(kasten, 0.35)
				end
				if rang >= 6 then mythisch(schau, vs) end
				local n1 = W.text(schau, W.seltenName(bester.selten), UDim2.fromScale(0.1, 0.735), UDim2.fromScale(0.8, 0.1), 42, bestFarbe, 48)
				n1.Font = W.TITEL
				n1.TextStrokeTransparency = 0.4
				W.plopp(n1, 0.3)
				W.text(schau, tostring(bester.text), UDim2.fromScale(0.1, 0.84), UDim2.fromScale(0.8, 0.07), 24, W.WEISS, 48)
				local doppelt = tonumber(bester.doppelt)
				local marke = W.text(schau, if doppelt then "Doppelt: +" .. G.zahl(doppelt) .. " Coins" else "NEU!", UDim2.fromScale(if doppelt then 0.58 else 0.64, 0.2), UDim2.fromScale(if doppelt then 0.3 else 0.16, 0.1), 34, if doppelt then W.BG else W.WEISS, 48)
				marke.Name = "Neu"
				marke.BackgroundTransparency = 0
				marke.BackgroundColor3 = if doppelt then W.GRAU else W.AKZENT
				marke.Rotation = 8
				rund(marke, 10)
				W.plopp(marke, 0.4, 2.6)
				W.klang("selten" .. math.min(5, rang)) -- mythisch klingt wie legendär (einen sechsten Ton gibt es nicht)
				-- sehr seltene Funde: zweite Welle Konfetti, längeres Staunen
				if rang >= 4 then
					task.delay(0.6 * G.kistenTempo, function()
						if nr == filmNr and schau and schau.Parent then W.konfetti(film, 0.3, 0.4, if rang >= 5 then 60 else 30, { bestFarbe, W.AKZENT, W.WEISS }, 45) end
					end)
				end
				if not warte(({ 1.3, 1.4, 1.7, 2.4, 3.2, 4.2 })[rang] or 1.3, nr) then return end
				schau:Destroy()
				if rang >= 6 then W.tween(film, 0.4, { BackgroundTransparency = 0.3 }) end
			end
			end
			if nr ~= filmNr then return end

			-- 5) Alle Gewinne als Karten. Passen sie in zwei Reihen, bleibt oben Platz für den besten Fund (oder die offene Kiste).
			local anzahl = #k.inhalt
			local spalten = if vs.X >= 620 then 3 else 2
			local zeilen = math.max(1, math.ceil(anzahl / spalten))
			local obenPlatz = zeilen <= 2 and vs.Y >= 400
			local rasterY = if obenPlatz then 0.56 else math.max(0.17, 62 / vs.Y)
			local zellB = math.min(270, math.floor((vs.X * 0.94 - 8 * (spalten - 1)) / spalten))
			local platz = vs.Y * (0.96 - rasterY) - 44 - 26 -- Höhe zwischen Titel und Glücksleiste
			local zellH = math.clamp(math.floor((platz - 8 * (zeilen - 1)) / zeilen), 22, 110)
			-- Ohne Bild darüber stehen die Karten in der Mitte des Lichtkegels, nicht oben am Titel
			if not obenPlatz then rasterY += math.max(0, platz - zeilen * (zellH + 8) + 8) / 2 / vs.Y end
			local gross = zellH >= 80
			W.tween(schein, 0.4, { BackgroundTransparency = 0.95 })
			if saeule and saeule.Parent then saeule:Destroy() end
			titel.Visible = true
			if obenPlatz then
				local hoehe = math.floor(vs.Y * 0.4)
				titel.Position, titel.Size = UDim2.new(0.1, 0, 0.56, -34), UDim2.new(0.8, 0, 0, 28)
				if bestTeil then
					if vp and vp.Parent then
						s.laeuft = false
						vp:Destroy()
					end
					local kasten = neu("Frame", { Name = "BesterFund", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, math.floor(vs.Y * 0.09)), Size = UDim2.fromOffset(math.floor(hoehe * 1.5), hoehe), ZIndex = 43 }, film)
					if F.ZIER_SORTE[bestTeil.t] then
						zierZeigen(kasten, bestTeil)
					else
						local b = Buehne.buehne(kasten, 43, if bestTeil.t == "h" then 0.8 else nil)
						if bestTeil.t == "h" then b.setze("h", bestTeil.i) else b.setze("r", bestTeil.i, { skin = bestTeil.i, hut = 0 }) end
					end
				elseif wert then
					local kasten = neu("Frame", { Name = "BesterFund", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, math.floor(vs.Y * 0.09)), Size = UDim2.fromOffset(math.floor(hoehe * 1.5), hoehe), ZIndex = 43 }, film)
					W.plopp(W.wert(kasten, wert, 43, 0.72), 0.3)
				elseif vp then
					vp.Position, vp.Size = UDim2.new(0.5, 0, 0, math.floor(vs.Y * 0.09 + hoehe / 2)), UDim2.fromOffset(math.floor(hoehe * 1.3), hoehe)
				end
			else
				s.laeuft = false
				if vp and vp.Parent then vp:Destroy() end
				titel.Position, titel.Size = UDim2.new(0.1, 0, rasterY, -30), UDim2.new(0.8, 0, 0, 24)
			end
			local raster = neu("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, rasterY, 0), Size = UDim2.new(0.94, 0, 0, zeilen * (zellH + 8)), ZIndex = 43 }, film)
			raster:SetAttribute("Spalten", spalten)
			neu("UIGridLayout", { CellSize = UDim2.fromOffset(zellB, zellH), CellPadding = UDim2.fromOffset(8, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, raster)
			local FARBE: { [string]: Color3 } = { c = W.GOLD, gem = W.BLAU, tok = W.GRUEN }
			for i, x in k.inhalt do
				local selten = PD.SELTEN[x.selten]
				local c = if x.art == "i" then W.seltenFarbe(x.selten) else FARBE[x.art] or W.GRAU
				local edel = x.art == "i" and rangVon(x.selten) >= 4
				-- Das Gitter bestimmt die Größe seiner Kinder – darum wächst die Karte in einer eigenen Zelle
				local zelle = neu("Frame", { Name = "Zelle", BackgroundTransparency = 1, Size = UDim2.fromOffset(zellB, zellH), LayoutOrder = i, ZIndex = 43 }, raster)
				local karte = neu("Frame", { Name = "Gewinn", BackgroundColor3 = if x.art == "i" then c:Lerp(W.BG2, if edel then 0.45 else 0.6) else W.BG2, BackgroundTransparency = if x.art == "i" then 0.12 else 0.35, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 43 }, zelle)
				rund(karte, 8)
				local kartenRand = W.strich(karte, c, if x.selten == "l" or x.selten == "m" then 3.5 elseif x.selten == "e" then 3 else 2)
				if x.selten == "m" then W.laufrand(kartenRand, true) end
				local bild = neu("Frame", { BackgroundColor3 = c, BackgroundTransparency = 0.82, BorderSizePixel = 0, Size = UDim2.new(0, zellH, 1, 0), ZIndex = 44 }, karte)
				local teil: any = if x.art == "i" then (if x.t and x.i then { t = x.t, i = x.i } else Z.teilAusText(x.text)) else nil
				if teil and teil.t == "f" then
					local st: any = Zier.stueck("s", teil.i)
					W.schuss(bild, st.f, st.art, 44)
				elseif teil then
					Buehne.bild(bild, teil.t, teil.i)
				else
					W.wert(bild, if FARBE[x.art] then x.art else "paket", 45)
				end
				local zusatz = if x.bonus then "Glücksbonus" elseif tonumber(x.doppelt) then "Doppelt: +" .. G.zahl(x.doppelt) .. " Coins" elseif x.art == "i" and (selten or x.selten == "m") then W.seltenName(x.selten) else nil
				local zweiZeilen = zusatz ~= nil and zellH >= 40
				W.text(karte, tostring(x.text), UDim2.new(0, zellH + 8, 0, 3), UDim2.new(1, -zellH - 14, if zweiZeilen then 0.6 else 1, -6), if gross then 24 else 16, W.WEISS, 45, true)
				if zweiZeilen then W.text(karte, zusatz :: string, UDim2.new(0, zellH + 8, 0.6, 0), UDim2.new(1, -zellH - 14, 0.34, 0), if gross then 18 else 13, if x.selten == "m" then W.WEISS else c, 45, true) end
				karte.Size = UDim2.fromScale(0, 0)
				W.tween(karte, 0.22, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Back)
				if not skip then W.klang(if x.art == "i" then "selten" .. math.clamp(rangVon(x.selten), 1, 5) else "selten1") end
				if not warte(if edel then 0.35 else 0.16, nr) then return end
			end
			if nr ~= filmNr then return end
			-- Glücksleiste: füllt sich mit jeder Kiste; voll = sicheres episches oder legendäres Teil
			local voll = tonumber(k.glueckVoll) or 0
			if voll > 0 then
				local jetzt, vorher = tonumber(k.glueck) or 0, tonumber(k.glueckVor) or 0
				local rahmen = neu("Frame", { Name = "Gluecksleiste", BackgroundColor3 = W.WEISS, BackgroundTransparency = 0.84, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.96, -42), Size = UDim2.new(0.6, 0, 0, 18), ZIndex = 49 }, film)
				neu("UISizeConstraint", { MaxSize = Vector2.new(420, 18) }, rahmen)
				W.kreis(rahmen)
				local fuell = neu("Frame", { BackgroundColor3 = if k.bonus then W.AKZENT else W.seltenFarbe("e"), BorderSizePixel = 0, Size = UDim2.fromScale(math.clamp(vorher / voll, 0, 1), 1), ZIndex = 49 }, rahmen)
				W.kreis(fuell)
				local l = W.text(rahmen, if k.bonus then "Glücksleiste voll – Bonus-Teil in dieser Kiste!" else "Glücksleiste " .. jetzt .. " / " .. voll, UDim2.fromOffset(6, 1), UDim2.new(1, -12, 1, -2), 13, W.WEISS, 50)
				l.TextStrokeTransparency = 0.5
				W.tween(fuell, 0.5, { Size = UDim2.fromScale(if k.bonus then 1 else math.clamp(jetzt / voll, 0, 1), 1) })
			end
			-- Knöpfe: Anlegen (der beste Fund), Nochmal (vorhandene öffnen oder mit Coins nachkaufen), Weiter
			local knoepfe: { { any } } = {}
			if bestTeil then
				table.insert(knoepfe, { "Anlegen", "Anlegen", W.GRUEN, 130, function()
					W.klang("klick")
					local sorte = F.ZIER_SORTE[bestTeil.t]
					if sorte then senden("zier", sorte, bestTeil.i) else senden(if bestTeil.t == "h" then "hut" else "skin", bestTeil.i) end
					zu()
				end })
			end
			local uebrig, preis, coins = tonumber(k.rest) or 0, tonumber(k.preis), tonumber(k.coins) or 0
			if uebrig > 0 then
				table.insert(knoepfe, { "Nochmal", "Nochmal öffnen (" .. uebrig .. ")", W.AKZENT, 200, function() senden("kiste", k.art) end })
			elseif preis and coins >= preis then
				-- Wer tippt, um den Film zu überspringen (oder schnell alle seine Kisten öffnet), tippt oft gleich weiter – genau dorthin, wo
				-- jetzt „Noch eine“ steht. Darum kauft der Knopf erst, wenn 0,6 s lang niemand auf ihn getippt hat.
				local frei = os.clock() + 0.6
				table.insert(knoepfe, { "Nochmal", "Noch eine · " .. G.zahl(preis) .. " Coins", W.AKZENT, 200, function()
					if os.clock() < frei then
						frei = os.clock() + 0.6
						return
					end
					senden("kisteJetzt", k.art)
				end })
			end
			table.insert(knoepfe, { "Weiter", "Weiter", if #knoepfe == 0 then W.AKZENT else W.BG2, 130, zu })
			local breit = -10
			for _, x in knoepfe do breit += x[4] + 10 end
			local links = -breit / 2
			for _, x in knoepfe do
				local b = knopf(film, x[2], x[3], x[5])
				b.Name = x[1]
				b.AnchorPoint = Vector2.new(0, 1)
				b.Position = UDim2.new(0.5, links, 0.96, 0)
				b.Size = UDim2.fromOffset(x[4], 34)
				b.ZIndex = 50
				if x[1] == "Weiter" then G.padWahl(film, b) end
				links += x[4] + 10
			end
		end)
	end
	return film, zeigen, zu
end

return K
