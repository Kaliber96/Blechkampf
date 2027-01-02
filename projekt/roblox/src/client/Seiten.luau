--!strict
-- Menüseiten mit Bildern: feste 3D-Bühne links (eigener Roboter bzw. Waffe mit Vergleichsbalken), rechts Kacheln für Waffen, Skins und
-- Hüte, Auren und Schussfarben, dazu die Ziel-Leiste „Als Nächstes“ und die Chancen der Kisten. Gekauft wird erst mit dem Knopf unter der Vorschau.
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local R = require(RS.Shared.Regeln)
local F = require(RS.Shared.Fortschritt)
local MD: any = require(RS.Shared.ModellDaten)
local Z = require(RS.Shared.Ziele)
local Bau = require(RS.Shared.Bau)
local Lack = require(RS.Shared.Lack)
local Zier = require(RS.Shared.Zier)
local Verkauf = require(RS.Shared.Verkauf)
local Kaufteile = require(RS.Shared.Kaufteile)
local Kaufbild = require(script.Parent.Kaufbild)
local Neuheiten = require(RS.Shared.Neuheiten)
local W = require(script.Parent.Werk)
local Glas = require(script.Parent.Glas)
local Hud = require(script.Parent.Hud)
local Buehne = require(script.Parent.Buehne)
local Leistung = require(script.Parent.Leistung)
local neu, rund, text = W.neu, W.rund, W.text

local S = {}
S.waffe = nil :: number? -- gerade angesehen (nil = das Ausgerüstete)
S.skin = nil :: number?
S.hut = nil :: number?
S.zuletzt = "s"
S.passVon = nil :: number?
S.passX = 0
S.lack = nil :: number? -- gerade angesehener Lack der Waffe im Arsenal (nil = der getragene)
S.zier = {} :: { [string]: number } -- gerade angesehene Aura („a“) und Schussfarbe („s“), Abschuss-Effekt („e“); 0 = ohne, nichts eingetragen = das Getragene
S.bereich = "skins" -- was auf der Seite „Skins“ gerade oben steht: „skins“ oder „huete“ (für den Umschalter)
S.gesehen = {} :: { [string]: boolean } -- diese neuen Seiten hat der Spieler in dieser Sitzung schon geöffnet (dann ist die Marke „NEU“ weg)

-- K: Bausteine des Menüs aus Gui.luau
export type Kasten = {
	G: any, menu: any, inhalt: any, senden: (...any) -> (), knopf: (Instance, string, Color3?, () -> ()) -> TextButton,
	eintrag: (number, string, string, string?, Color3?, (() -> ())?, Color3?, number?, boolean?) -> Frame, ueberschrift: (number, string) -> TextLabel, absatz: (number, string, Color3?) -> TextLabel,
	zeile: (number, number?) -> Frame, zahl: (number) -> string,
	kopf: (string) -> any, -- was über einer Seite steht: Reiter der verwandten Seiten oder „Zurück“ (Hauptmenue.luau)
	kopfHoch: () -> number, faerben: (any, boolean) -> (),
}
local WERTE: { { any } } = {
	{ "Schaden", function(w: any) return w.dmg * w.count end },
	{ "Feuerrate", function(w: any) return w.rate end },
	{ "Magazin", function(w: any) return w.mag end },
	{ "Reichweite", function(w: any) return w.reichweite end },
	{ "Nachladen", function(w: any) return 1 / math.max(0.1, w.reload) end },
	{ "Tempo", function(w: any) return w.spd end },
}
local hoechst: { number }? = nil
local function maxWerte(): { number }
	local h = hoechst
	if h then return h end
	h = {}
	for n, x in WERTE do
		local m = 0
		for i, w in D.WAFFEN do
			if not w.gg then m = math.max(m, x[2](R.waffe(i))) end
		end
		(h :: { number })[n] = m
	end
	hoechst = h
	return h :: { number }
end

function S.bauen(K: Kasten): any
	local G, inhalt = K.G, K.inhalt
	-- Fläche links: oben die Bühne, unten Name, Werte und Knopf
	local tafel = neu("Frame", { Name = "Vorschau", BackgroundColor3 = W.WEISS, BackgroundTransparency = 0.86, BorderSizePixel = 0, Size = UDim2.new(0.36, -6, 1, 0), Visible = false, ZIndex = 11 }, K.menu)
	rund(tafel, 10)
	local tafelRand = W.strich(tafel, W.BLAU, 1.2, 0.6)
	neu("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(120, 150, 210), Color3.fromRGB(255, 255, 255)), Rotation = 90 }, tafel)
	local kasten = neu("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -90), ZIndex = 12 }, tafel)
	local buehne = Buehne.buehne(kasten, 12)
	local info: any = nil
	local MIT: { [string]: boolean } = { spielen = true, arsenal = true, skins = true, auren = true, schuesse = true, effekte = true, laden = true }

	local function infoNeu(hoch: number): any
		if info then info:Destroy() end
		info = neu("Frame", { Name = "Info", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -6), Size = UDim2.new(1, -16, 0, hoch), ZIndex = 13 }, tafel)
		kasten.Size = UDim2.new(1, 0, 1, -hoch - 8)
		tafelRand.Color, tafelRand.Thickness, tafelRand.Transparency = W.BLAU, 1.2, 0.6
		W.laufrand(tafelRand, false)
		tafel.BackgroundColor3, tafel.BackgroundTransparency = W.WEISS, 0.86
		return info
	end
	local function infoKnopf(t: string, farbe: Color3, klick: (() -> ())?)
		local b: any = K.knopf(info, t, farbe, klick or function() end)
		b.Name = "Kaufen"
		b.AnchorPoint = Vector2.new(0, 1)
		b.Position = UDim2.fromScale(0, 1)
		b.Size = UDim2.new(1, 0, 0, 30)
		b.TextScaled = true
		neu("UITextSizeConstraint", { MaxTextSize = 16, MinTextSize = 8 }, b)
		neu("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, b)
		b.ZIndex = 14
		if not klick then
			b.AutoButtonColor = false
			b.Active = false
		end
	end

	-- Kachel: Bild, Name, Zustand. Seltenheit bzw. Zustand als Randfarbe.
	type Kachel = { name: string, art: string, i: number, farbe: Color3, unten: string, untenFarbe: Color3, gewaehlt: boolean, zu: boolean?, ausgeruestet: boolean?, selten: string?, tief: number?, klick: () -> (), malen: ((any) -> ())?, neu: boolean? }
	local function kachel(eltern: Instance, nr: number, o: Kachel): any
		local b = neu("TextButton", { Name = "Kachel", Text = "", BackgroundColor3 = o.farbe, BackgroundTransparency = Glas.TON, BorderSizePixel = 0, LayoutOrder = nr, AutoButtonColor = true, ZIndex = 12 }, eltern)
		rund(b, 8)
		-- mit Seltenheit (Skins, Hüte): Grund, Rand und Schild in ihrer Farbe, ab „Episch“ mit dickerem Rand
		local dicke = if o.selten == "m" then 3.4 elseif o.selten == "e" or o.selten == "l" or o.selten == "p" then 2.6 else 1.6
		local matt = if o.selten then 0 else 0.25
		if o.selten then W.seltenGrund(b, o.selten) end
		b:SetAttribute("Dicke", dicke)
		b:SetAttribute("Selten", o.selten)
		b:SetAttribute("Matt", matt)
		local rand = W.strich(b, if o.gewaehlt then W.WEISS else o.farbe, if o.gewaehlt then 3 else dicke, if o.gewaehlt then 0 else matt)
		rand.Name = "Rand"
		if o.selten == "m" then
			W.laufrand(rand, not o.gewaehlt)
			W.glanz(b, 13)
		end
		local tief = o.tief or 0 -- so viel mehr Platz bekommt die unterste Zeile (zwei Zeilen am Handy)
		local bild = neu("Frame", { Name = "Bild", BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, (if o.selten then -53 else -38) - tief), ZIndex = 12 }, b)
		if o.selten then
			local schild = W.seltenSchild(b, o.selten, UDim2.new(0, 5, 1, -51 - tief), UDim2.new(1, -10, 0, 14), 10, 13)
			neu("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3), PaddingTop = UDim.new(0, 1), PaddingBottom = UDim.new(0, 1) }, schild)
		end
		if o.malen then
			o.malen(bild)
		elseif o.i >= 0 then
			Buehne.bild(bild, o.art, o.i, inhalt)
		else
			Glas.symbol(bild, "kopf", 34, W.GRAU, 13) -- „ohne“: der nackte Roboter
		end
		if o.zu and (o.art == "w" or o.art == "l") then -- Waffen bleiben hell und ganz zu sehen: Man soll ja Lust auf sie bekommen
			W.wert(neu("Frame", { Name = "Schloss", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 2), Size = UDim2.fromOffset(24, 24), ZIndex = 15 }, bild), "schloss", 15, 1)
		elseif o.zu then
			rund(neu("Frame", { BackgroundColor3 = W.BG, BackgroundTransparency = 0.55, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 14 }, bild), 7)
			W.wert(bild, "schloss", 15, 0.5)
		end
		if o.ausgeruestet then
			W.lampe(b, UDim2.new(1, -14, 0, 14), 18, W.GRUEN, 16)
		end
		if o.neu then -- frisch dazugekommen (Neuheiten.luau), still: kein Blinken, kein Countdown
			local marke = text(b, "NEU", UDim2.fromOffset(5, 5), UDim2.fromOffset(38, 16), 11, W.BG, 16)
			marke.Name = "Neu"
			marke.BackgroundTransparency, marke.BackgroundColor3 = 0, W.GRUEN
			W.rund(marke, 7)
		end
		text(b, o.name, UDim2.new(0, 4, 1, -36 - tief), UDim2.new(1, -8, 0, 17), 14, W.WEISS, 13)
		text(b, o.unten, UDim2.new(0, 4, 1, -19 - tief), UDim2.new(1, -8, 0, 15 + tief), 12, o.untenFarbe, 13)
		b.Activated:Connect(function()
			W.klang("klick")
			for _, k in eltern:GetChildren() do
				local r = k.Name == "Kachel" and k:FindFirstChild("Rand") :: any
				if r then
					local ja = k == b
					r.Color = if ja then W.WEISS else (k:GetAttribute("Farbe") or W.GRAU)
					r.Thickness = if ja then 3 else (k:GetAttribute("Dicke") or 1.6)
					r.Transparency = if ja then 0 else (k:GetAttribute("Matt") or 0.25)
					W.laufrand(r, not ja and k:GetAttribute("Selten") == "m")
				end
			end
			o.klick()
		end)
		b:SetAttribute("Farbe", o.farbe)
		return b
	end
	local function gitter(nr: number, hoch: number?): any
		local g = neu("Frame", { Name = "Gitter", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nr, ZIndex = 12 }, inhalt)
		neu("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) }, g)
		neu("UIGridLayout", { CellSize = UDim2.new(if G.eng() then 1 / 3 else 0.25, -8, 0, hoch or 108), CellPadding = UDim2.fromOffset(7, 7), SortOrder = Enum.SortOrder.LayoutOrder }, g)
		return g
	end

	-- ---------- Arsenal ----------
	-- Lack, den eine Waffe gerade trägt (Meisterschaft)
	local function lackVon(p: any, wi: number): number
		local x = D.WAFFEN[wi]
		return if x then F.lack((p.mw or {})[x.id] or 0, (p.ml or {})[x.id]) else 0
	end
	local meister: any = nil -- Kasten der Meisterschaft über den Kacheln
	local waffenInfo: (any) -> ()
	-- Gesperrtes zeigt neben dem Level auch den Preis: Dann weiß man, worauf man spart
	local function gesperrt(lv: number, preis: number, trenner: string?): string
		return "ab Level " .. lv .. (trenner or " · ") .. K.zahl(preis) .. " Coins"
	end
	-- Meisterschaft der angesehenen Waffe: Weg zur nächsten Stufe und alle Lacke zum Ansehen – auch die, die man noch nicht hat
	local function meisterNeu(p: any, wi: number)
		local x = D.WAFFEN[wi]
		for _, c in meister:GetChildren() do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		local zahl = (p.mw or {})[x.id] or 0
		local da, an = F.meisterStufe(zahl), lackVon(p, wi)
		local zeigt = S.lack or an
		local weg = F.meisterWeg(zahl)
		local farbe = Lack.farbe(if weg then weg.nr else da)
		text(meister, x.n .. "-Meisterschaft", UDim2.fromOffset(10, 4), UDim2.new(0.5, -10, 0, 18), 15, farbe, 13, true)
		local r = text(meister, if weg then K.zahl(math.floor(zahl)) .. " / " .. K.zahl(weg.ab) .. " Abschüsse" else "Gemeistert!  " .. K.zahl(math.floor(zahl)) .. " Abschüsse", UDim2.new(0.5, 0, 0, 4), UDim2.new(0.5, -10, 0, 18), 14, W.WEISS, 13)
		r.TextXAlignment = Enum.TextXAlignment.Right
		W.balken(meister, UDim2.fromOffset(10, 25), UDim2.new(1, -20, 0, 9), if weg then weg.anteil else 1, farbe, 13)
		-- Unter dem Balken: was die nächste Stufe bringt – oder die, die man gerade ansieht
		local s0 = if zeigt > da then zeigt elseif weg then weg.nr else 0
		text(meister, if s0 > 0 then F.MEISTER[s0].n .. "-Lack nach " .. K.zahl(F.MEISTER[s0].ab) .. " Abschüssen: " .. F.meisterLohn(s0) else "Alle Lacke gehören dir – tippe einen an.", UDim2.fromOffset(10, 37), UDim2.new(1, -20, 0, 15), 12, W.GRAU, 13, true)
		local reihe = neu("Frame", { Name = "Lacke", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 55), Size = UDim2.new(1, -16, 0, 62), ZIndex = 12 }, meister)
		neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, reihe)
		for nr = 1, #F.MEISTER + 1 do
			local stufe = nr - 1 -- 0 = Original
			local hat = stufe <= da
			local ton = if stufe == 0 then W.GRAU else Lack.farbe(stufe)
			local b = neu("TextButton", { Name = "Lack" .. stufe, Text = "", BackgroundColor3 = ton, BackgroundTransparency = Glas.TON, BorderSizePixel = 0, Size = UDim2.new(1 / (#F.MEISTER + 1), -5, 1, 0), LayoutOrder = stufe, ZIndex = 12 }, reihe)
			rund(b, 7)
			W.strich(b, if stufe == zeigt then W.WEISS else ton, if stufe == zeigt then 2.6 else 1.3, if stufe == zeigt then 0 elseif hat then 0.2 else 0.6)
			local bild = neu("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 1), Size = UDim2.new(1, -4, 1, -30), ZIndex = 12 }, b)
			if Leistung.stufe >= 2 then
				Buehne.bild(bild, "l", wi * 10 + stufe, inhalt)
			else
				-- „Niedrig“: nur ein Farbfeld statt sieben kleiner 3D-Bilder
				rund(neu("Frame", { BackgroundColor3 = ton, BorderSizePixel = 0, Position = UDim2.fromScale(0.15, 0.2), Size = UDim2.fromScale(0.7, 0.6), ZIndex = 12 }, bild), 5)
			end
			text(b, if stufe == 0 then "Original" else F.MEISTER[stufe].n, UDim2.new(0, 2, 1, -29), UDim2.new(1, -4, 0, 14), 12, if hat then W.WEISS else W.GRAU, 13)
			text(b, if stufe == an then "Aktiv" elseif hat then "wählen" else "ab " .. K.zahl(F.MEISTER[stufe].ab), UDim2.new(0, 2, 1, -15), UDim2.new(1, -4, 0, 13), 11, if stufe == an then W.GRUEN elseif hat then W.WEISS else W.GRAU, 13)
			b.Activated:Connect(function()
				W.klang("klick")
				if hat then
					S.lack = nil
					if stufe ~= an then K.senden("lack", wi, stufe) end
				else
					S.lack = stufe -- nur ansehen
				end
				if G.profil then waffenInfo(G.profil) end
				-- Controller: Die Reihe wurde neu gebaut, die Auswahl bleibt auf demselben Lack
				local k = meister:FindFirstChild("Lack" .. stufe, true)
				if k then G.padWahl(meister, k) end
			end)
		end
	end
	function waffenInfo(p: any)
		local an = p.wp[1]
		local wi = S.waffe or an
		local x = D.WAFFEN[wi]
		local lack = S.lack or lackVon(p, wi)
		-- wie in der Hand: mit Lack und den eigenen Aufsätzen (die zeigt auch das Spiel erst auf „Hoch“)
		local auf = if wi == an and Leistung.stufe >= 3 then { p.wp[2] or 0, p.wp[3] or 0, p.wp[4] or 0, p.wp[5] or 0 } else nil
		if auf and math.max(auf[1], auf[2], auf[3], auf[4]) == 0 then auf = nil end
		buehne.setze("w", wi, if lack > 0 or auf then { lack = lack, auf = auf } else nil)
		if meister and meister.Parent then meisterNeu(p, wi) end
		-- Niedriger Bildschirm (Handy quer): Name und Knopf reichen, sonst bliebe für das Bild der Waffe nichts übrig
		local kam = workspace.CurrentCamera
		local v = kam and kam.ViewportSize
		local niedrig = v ~= nil and v.Y < 410
		local f = infoNeu(if niedrig then 56 else 142)
		local ra = R.SELTEN[x.id]
		if ra then -- Seltenheit wie bei den Skins: Rand und Grund der Tafel, das Wort über dem Namen
			tafelRand.Color, tafelRand.Thickness, tafelRand.Transparency = W.seltenFarbe(ra), 2.4, 0
			tafel.BackgroundColor3, tafel.BackgroundTransparency = W.seltenFarbe(ra), 0.72
			local schild = W.seltenSchild(f, ra, UDim2.new(0.5, -52, 0, -17), UDim2.fromOffset(104, 15), 11, 13)
			neu("UIPadding", { PaddingTop = UDim.new(0, 1), PaddingBottom = UDim.new(0, 1) }, schild)
		end
		text(f, x.n, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 20), 18, if ra then W.WEISS else W.AKZENT, 13)
		local jetzt = R.waffe(an, { p.wp[2], p.wp[3], p.wp[4], p.wp[5] }, p.wp[6], p.wp[7])
		-- Vorschau ohne Aufsätze (die gehören zur einzelnen Waffe), mit derselben Weste – so ist das Tempo vergleichbar
		local neuW = if wi == an then jetzt else R.waffe(wi, nil, p.wp[6], p.wp[7])
		local hoch = maxWerte()
		for n, w in if niedrig then {} else WERTE do
			local a, b = w[2](neuW), w[2](jetzt)
			local y = 21 + (n - 1) * 14
			text(f, w[1], UDim2.fromOffset(0, y), UDim2.new(0.36, 0, 0, 13), 12, W.GRAU, 13, true)
			local kastenB = W.balken(f, UDim2.new(0.37, 0, 0, y + 3), UDim2.new(0.43, 0, 0, 7), a / hoch[n], if a > b * 1.005 then W.GRUEN elseif a < b * 0.995 then Color3.fromRGB(255, 120, 100) else W.BLAU, 13)
			kastenB.Name = "Wert" .. n
			-- Strich: der Wert der ausgerüsteten Waffe
			if wi ~= an then neu("Frame", { BackgroundColor3 = W.WEISS, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(math.clamp(b / hoch[n], 0, 1), 0.5), Size = UDim2.new(0, 2, 1, 5), ZIndex = 15 }, kastenB) end
			local pro = (a / b - 1) * 100
			local l = text(f, if wi == an then "" elseif math.abs(pro) < 0.5 then "=" else string.format("%+d %%", math.floor(pro + 0.5)), UDim2.new(0.81, 0, 0, y), UDim2.new(0.19, 0, 0, 13), 11, if pro > 0.5 then W.GRUEN elseif pro < -0.5 then Color3.fromRGB(255, 120, 100) else W.GRAU, 13)
			l:SetAttribute("Fest", true)
		end
		if wi == an then
			infoKnopf("Ausgerüstet", W.GRUEN, nil)
		elseif p.wf[x.id] then
			infoKnopf("Ausrüsten", W.AKZENT, function()
				W.klang("klick")
				S.waffe = nil
				K.senden("waffeNehmen", wi)
			end)
		elseif Z.gesamt(p) < x.lv then
			infoKnopf(gesperrt(x.lv, x.p), W.BG, nil)
		else
			infoKnopf(K.zahl(x.p) .. " Coins", if p.coins >= x.p then W.AKZENT else W.BG, function()
				W.klang("klick") -- den Kauf-Ton spielt Ton.luau, sobald der Server gebucht hat: nie doppelt und nie bei „Zu wenig Coins“
				if p.coins >= x.p then S.waffe = nil end
				K.senden("waffeKaufen", wi)
			end)
		end
	end
	-- Zeile eines Aufsatzes, einer Weste oder des Helms: Bild in der Farbe der Seltenheit, das Wort als Schild darunter
	local function seltenZeile(nr: number, ra: string?)
		if not ra then return end
		for _, z in inhalt:GetChildren() do
			local bild = z:IsA("Frame") and z.LayoutOrder == nr and z:FindFirstChild("Bild") :: any
			if not bild then continue end
			z.Size = UDim2.new(1, 0, 0, 68)
			for _, l in z:GetChildren() do -- das Schild braucht mehr Breite als das Bild: Text ein Stück nach rechts
				if l:IsA("TextLabel") then
					l.Position += UDim2.fromOffset(12, 0)
					l.Size += UDim2.fromOffset(-12, 0)
				end
			end
			bild.Position, bild.Size = UDim2.fromOffset(10, 5), UDim2.fromOffset(70, 42)
			W.seltenGrund(bild, ra)
			W.strich(bild, W.seltenFarbe(ra), 1.6, 0)
			local schild = W.seltenSchild(z, ra, UDim2.fromOffset(9, 49), UDim2.fromOffset(72, 14), 10, 13)
			neu("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3), PaddingTop = UDim.new(0, 1), PaddingBottom = UDim.new(0, 1) }, schild)
		end
	end
	local seiten: any = {}
	function seiten.arsenal()
		local p = G.profil
		if not p then return end
		local wi, gl = p.wp[1], Z.gesamt(p)
		local Wa = D.WAFFEN[wi]
		meister = K.zeile(0, 124)
		meister.Name = "Meister"
		waffenInfo(p)
		K.ueberschrift(1, "Waffen – antippen zum Ansehen und Vergleichen")
		K.absatz(2, "Deine Waffe zählt in Deathmatch, Team-Deathmatch und Zombies. Weste und Helm auch im Raketenkrieg.")
		local schmal = G.schmal() -- am Handy ist eine Kachel zu schmal für Level und Preis nebeneinander
		local g = gitter(3, if schmal then 134 else 122)
		for i, x in D.WAFFEN do
			if not x.gg then
				local hat, zu = p.wf[x.id] == true, gl < x.lv
				local lack = lackVon(p, i)
				local ra = R.SELTEN[x.id]
				kachel(g, i, { name = x.n, art = if lack > 0 then "l" else "w", i = if lack > 0 then i * 10 + lack else i, farbe = W.seltenFarbe(ra), selten = ra, tief = if schmal then 11 else 0, gewaehlt = i == (S.waffe or wi), zu = zu and not hat, ausgeruestet = i == wi,
					unten = if i == wi then "Ausgerüstet" elseif hat then "gehört dir" elseif zu then gesperrt(x.lv, x.p, if schmal then "\n" else nil) else K.zahl(x.p) .. " Coins",
					untenFarbe = if hat then W.GRUEN elseif zu then W.GRAU else W.COIN, klick = function()
						S.waffe, S.lack = i, nil
						if G.profil then waffenInfo(G.profil) end
					end })
			end
		end
		local nr = 3
		if Wa.m ~= "blaster" then
			for pn, platz in D.AUFSATZ_PLATZ do
				nr += 1
				K.ueberschrift(nr, D.AUFSATZ_NAME[platz] .. " für " .. Wa.n)
				for st0, a in D.AUFSATZ[platz] do
					local stufe = st0 - 1
					nr += 1
					local hat = stufe == 0 or (p.auf[Wa.id] and p.auf[Wa.id][platz] and p.auf[Wa.id][platz][tostring(stufe)])
					local bild = pn * 10 + stufe
					local function los() K.senden("aufsatz", pn, stufe) end
					if p.wp[pn + 1] == stufe then
						K.eintrag(nr, a.n, a.d, "Angelegt", W.GRUEN, nil, nil, bild)
					elseif hat then
						K.eintrag(nr, a.n, a.d, "Anlegen", W.BG, los, nil, bild)
					elseif gl < (a.lv or 0) then
						K.eintrag(nr, a.n, a.d, gesperrt(a.lv, R.aufsatzPreis(wi, platz, stufe), "\n"), W.BG, nil, nil, bild)
					else
						local preis = R.aufsatzPreis(wi, platz, stufe)
						K.eintrag(nr, a.n, a.d, K.zahl(preis) .. " Coins", if p.coins >= preis then W.AKZENT else W.BG, los, nil, bild)
					end
					seltenZeile(nr, R.seltenStufe(platz, stufe))
				end
			end
		else
			nr += 1
			K.absatz(nr, "Der Blaster hat keine Aufsätze.")
		end
		for _, art in { { "Weste", D.WESTE, "weste", 6 }, { "Helm", D.HELM, "helm", 7 } } :: { any } do
			nr += 1
			K.ueberschrift(nr, art[1])
			for st0, v in art[2] do
				local stufe = st0 - 1
				nr += 1
				local hat = stufe == 0 or p[art[3]][tostring(stufe)]
				local bild = Z.bildNr(art[3], stufe)
				local function los() K.senden(art[3], stufe) end
				if p.wp[art[4]] == stufe then
					K.eintrag(nr, v.n, v.d, "Angelegt", W.GRUEN, nil, nil, bild)
				elseif hat then
					K.eintrag(nr, v.n, v.d, "Anlegen", W.BG, los, nil, bild)
				elseif gl < (v.lv or 0) then
					K.eintrag(nr, v.n, v.d, gesperrt(v.lv, v.p, "\n"), W.BG, nil, nil, bild)
				else
					K.eintrag(nr, v.n, v.d, K.zahl(v.p) .. " Coins", if p.coins >= v.p then W.AKZENT else W.BG, los, nil, bild)
				end
				seltenZeile(nr, R.seltenStufe(art[3], stufe))
			end
		end
		nr += 1
		K.absatz(nr, "Änderungen gelten ab deinem nächsten Leben.")
	end

	-- ---------- Skins und Hüte ----------
	local function prestigeNr(i: number): number
		local n = 0
		for i0, s in D.SKINS do
			if s.bp then n += 1 end
			if i0 - 1 == i then return n end
		end
		return n
	end
	local shopHinweis: (any, Instance, string, number) -> ()
	-- Mythischer Skin, der in dieser Saison am Ende des Pass+ wartet
	local function monatsSkin(p: any): number
		return F.passSkin(p.pass and p.pass.s)
	end
	-- Teil aus der freien Reihe des Blech-Pass, das es in dieser Saison gibt (nil: keins)
	local function monatsTeil(p: any): any
		local l = if p.pass then F.passLohn("f", F.PASS_MITTE, nil, p.pass.s) else nil
		return if l and l.k == "i" then l else nil
	end
	local function zumPass()
		W.klang("klick")
		G.menu(true, "pass")
	end
	local function skinInfo(p: any)
		local si, hi = S.skin or p.skin or 0, S.hut or p.hut or 0
		buehne.setze("r", 0, { skin = si, hut = hi, waffe = p.wp[1], lack = lackVon(p, p.wp[1]), nah = S.zuletzt == "h" }) -- Hut angetippt: nah an den Kopf
		local f = infoNeu(82)
		local istHut = S.zuletzt == "h"
		local s = D.SKINS[si + 1]
		local h = MD.HUETE[hi]
		local ra: string? = if istHut then MD.HUT_SELTEN[hi] else F.skinSelten(si)
		if not istHut and s.bp then ra = "p" end
		text(f, if istHut then (if h then "Hut „" .. h.n .. "“" else "Hut abnehmen") else "Skin „" .. s.n .. "“", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 22), 18, W.WEISS, 13)
		if not istHut or h then
			local farbe = W.seltenFarbe(ra)
			local schild = W.seltenSchild(f, ra, UDim2.new(0.5, -62, 0, 24), UDim2.fromOffset(124, 18), 13, 13)
			neu("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2) }, schild)
			if not istHut and s.bp then schild.Text = "Prestige " .. prestigeNr(si) end
			tafelRand.Color, tafelRand.Thickness, tafelRand.Transparency = farbe, if ra == "m" then 3.4 else 2.4, 0
			W.laufrand(tafelRand, ra == "m")
			tafel.BackgroundColor3, tafel.BackgroundTransparency = farbe, 0.72
		end
		if istHut then
			local hat = hi == 0 or (type(p.huete) == "table" and p.huete[tostring(hi)] == true)
			if (p.hut or 0) == hi then
				infoKnopf("Ausgewählt", W.GRUEN, nil)
			elseif h and h.pass and not hat then
				infoKnopf("Nur auf Stufe " .. F.PASS_MITTE .. " im Blech-Pass", W.BG, zumPass)
			else
				local preis = if hat then 0 else MD.HUT_PREIS[hi]
				infoKnopf(if hat then (if hi == 0 then "Hut abnehmen" else "Anlegen") else K.zahl(preis) .. " Coins", if p.coins >= preis then W.AKZENT else W.BG, function()
					W.klang("klick")
					K.senden("hut", hi)
				end)
				if not hat then shopHinweis(p, f, "h", hi) end
			end
		else
			local hat = p.skins[tostring(si)] == true
			if p.skin == si then
				infoKnopf("Ausgewählt", W.GRUEN, nil)
			elseif s.ps and not hat then
				infoKnopf(if si == monatsSkin(p) then "Nur auf Stufe " .. F.D.PASS.stufen .. " im Pass+" else "Kommt im Pass+ wieder", W.BG, function()
					W.klang("klick")
					G.menu(true, "pass")
				end)
			elseif s.bp and not hat then
				infoKnopf("Nur als Belohnung für Prestige " .. prestigeNr(si), W.BG, nil)
			else
				local preis = if hat then 0 else F.skinPreis(si)
				infoKnopf(if hat then "Anlegen" else K.zahl(preis) .. " Coins", if p.coins >= preis then W.AKZENT else W.BG, function()
					W.klang("klick")
					K.senden("skin", si)
				end)
				if not hat then shopHinweis(p, f, "s", si) end
			end
		end
	end
	-- Farb-Erklärung: von häufig nach selten, nur die Seltenheiten, die es auf der Seite gibt
	local function seltenReihe(nr: number, welche: { string })
		local je = if #welche > 6 and G.schmal() then math.ceil(#welche / 2) else #welche -- am Handy sind sieben nebeneinander zu klein zum Lesen: zwei Reihen
		local reihe = neu("Frame", { Name = "Seltenheiten", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, math.ceil(#welche / je) * 24 - 4), LayoutOrder = nr, ZIndex = 12 }, inhalt)
		if je < #welche then
			neu("UIGridLayout", { CellSize = UDim2.new(1 / je, -5, 0, 20), CellPadding = UDim2.fromOffset(5, 4), SortOrder = Enum.SortOrder.LayoutOrder }, reihe)
		else
			neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, reihe)
		end
		for n, art in welche do
			local schild = W.seltenSchild(reihe, art, UDim2.new(), UDim2.new(1 / je, -5, 0, 20), 12, 13)
			schild.LayoutOrder = n
			neu("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) }, schild)
		end
	end
	-- Teile aus dem Laden gegen Robux, die ihm gehören (Nummer → Aussehen). Was er nicht hat, steht nur auf der Laden-Seite
	local function kaufteile(art: string, p: any): { [number]: any }
		local l = {}
		for id, x in Kaufteile.TEILE do
			if x.art == art and p.laden and p.laden.hat[id] then l[x.nr] = Kaufteile.wie(art, x.nr) end
		end
		return l
	end
	-- Teile aus dem Blech-Pass (Passmonat.luau): was ihm gehört und was es gerade gibt. Was erst noch kommt, steht hier nicht
	local function passteile(t: string, p: any): { [number]: any }
		local l = {}
		local jetzt = monatsTeil(p)
		for nr, st in F.passTeile(if t == "h" then "hut" elseif t == "a" then "aura" else "schuss") do
			if F.passBesitz(p)(nr, t) or jetzt and jetzt.t == t and jetzt.i == nr then l[nr] = st end
		end
		return l
	end
	local huete: any = nil -- Überschrift der Hüte: dorthin rollt der Umschalter
	function seiten.skins()
		local p = G.profil
		if not p then return end
		skinInfo(p)
		K.ueberschrift(1, "Roboter-Skins – antippen zum Anprobieren")
		seltenReihe(2, { "c", "u", "r", "e", "l", "m", "p" })
		local g = gitter(3, 120)
		for i0, s in D.SKINS do
			local i = i0 - 1
			local ra = F.skinSelten(i)
			local hat = p.skins[tostring(i)] == true
			if s.ps and not hat and not F.passGezeigt(i, p.pass and p.pass.s) then continue end -- kommt erst noch
			-- Reihenfolge: nach Preis (häufig → legendär), dann die mythischen aus dem Pass+, Prestige-Skins am Ende
			kachel(g, if s.bp or s.ps then (if s.ps then 890000 else 900000) + i else F.skinPreis(i) * 10 + i0, { name = s.n, art = "s", i = i, farbe = W.seltenFarbe(if s.bp then "p" else ra), selten = if s.bp then "p" else ra, gewaehlt = i == (S.skin or p.skin), zu = (s.bp or s.ps) and not hat, ausgeruestet = p.skin == i,
				unten = if p.skin == i then "Ausgewählt" elseif hat then "gehört dir" elseif s.ps then (if i == monatsSkin(p) then "Pass+ Stufe " .. F.D.PASS.stufen else "Kommt wieder") elseif s.bp then "Prestige " .. prestigeNr(i) else K.zahl(F.skinPreis(i)) .. " Coins",
				untenFarbe = if hat then W.GRUEN elseif s.bp or s.ps then W.GRAU else W.COIN, klick = function()
					S.skin, S.zuletzt = i, "s"
					if G.profil then skinInfo(G.profil) end
				end })
		end
		for i in kaufteile("skin", p) do
			kachel(g, -i, { name = D.SKINS[i + 1].n, art = "s", i = i, farbe = W.seltenFarbe("k"), selten = "k", gewaehlt = i == (S.skin or p.skin), ausgeruestet = p.skin == i, unten = if p.skin == i then "Ausgewählt" else "gehört dir", untenFarbe = W.GRUEN, klick = function()
				S.skin, S.zuletzt = i, "s"
				if G.profil then skinInfo(G.profil) end
			end })
		end
		huete = K.ueberschrift(4, "Hüte – die anderen sehen sie im Match")
		local g2 = gitter(5, 136)
		local hut = p.hut or 0
		kachel(g2, 0, { name = "Ohne Hut", art = "h", i = -1, farbe = W.GRAU, gewaehlt = (S.hut or hut) == 0, ausgeruestet = hut == 0, unten = if hut == 0 then "Ausgewählt" else "Hut abnehmen", untenFarbe = W.GRAU, klick = function()
			S.hut, S.zuletzt = 0, "h"
			if G.profil then skinInfo(G.profil) end
		end })
		for i, h in MD.HUETE do
			local hat = type(p.huete) == "table" and p.huete[tostring(i)] == true
			kachel(g2, MD.HUT_PREIS[i] * 10 + i, { name = h.n, art = "h", i = i, farbe = W.seltenFarbe(MD.HUT_SELTEN[i]), selten = MD.HUT_SELTEN[i], neu = not hat and Neuheiten.neu("h", i, p.jetzt), gewaehlt = i == (S.hut or hut), ausgeruestet = hut == i,
				unten = if hut == i then "Ausgewählt" elseif hat then "gehört dir" else K.zahl(MD.HUT_PREIS[i]) .. " Coins", untenFarbe = if hat then W.GRUEN else W.COIN, klick = function()
					S.hut, S.zuletzt = i, "h"
					if G.profil then skinInfo(G.profil) end
				end })
		end
		for i, h in passteile("h", p) do
			local hat = type(p.huete) == "table" and p.huete[tostring(i)] == true
			kachel(g2, 800000 + i, { name = h.n, art = "h", i = i, farbe = W.seltenFarbe(h.r), selten = h.r, gewaehlt = i == (S.hut or hut), zu = not hat, ausgeruestet = hut == i,
				unten = if hut == i then "Ausgewählt" elseif hat then "gehört dir" else "Pass Stufe " .. F.PASS_MITTE, untenFarbe = if hat then W.GRUEN else W.GRAU, klick = function()
					S.hut, S.zuletzt = i, "h"
					if G.profil then skinInfo(G.profil) end
				end })
		end
		for i in kaufteile("hut", p) do
			kachel(g2, i, { name = MD.HUETE[i].n, art = "h", i = i, farbe = W.seltenFarbe("k"), selten = "k", gewaehlt = i == (S.hut or hut), ausgeruestet = hut == i, unten = if hut == i then "Ausgewählt" else "gehört dir", untenFarbe = W.GRUEN, klick = function()
				S.hut, S.zuletzt = i, "h"
				if G.profil then skinInfo(G.profil) end
			end })
		end
		K.absatz(6, "Skins und Hüte stecken auch in den Kisten. Im Team-Deathmatch trägt jeder zusätzlich seine Teamfarbe.")
	end

	-- ---------- Auren, Schussfarben und Abschuss-Effekte ----------
	-- Antippen probiert nur an; gekauft, angelegt und abgelegt wird mit dem Knopf unter der Vorschau (Aktion „zier“, Nummer 0 = ablegen)
	local ZIER: { [string]: { [string]: string } } = {
		a = { kopf = "Auren – antippen zum Anprobieren", ohne = "Ohne Aura", ohneSatz = "Nur du und dein blankes Blech." },
		s = { kopf = "Schussfarben – antippen zum Ansehen", ohne = "Normaler Schuss", ohneSatz = "So schießt jeder Roboter von Anfang an." },
		e = { kopf = "Abschuss-Effekte – antippen zum Ansehen", ohne = "Ohne Effekt", ohneSatz = "Besiegte Roboter zerfallen in ihre Blechteile." },
	}
	local NORMAL = { Color3.fromRGB(255, 226, 150) } -- Leuchtspur ohne gekaufte Farbe
	-- Vorschau von Schussfarbe und Abschuss-Effekt: gezeichnet statt 3D, liegt über der (dann leeren) Bühne
	type Schau = { sorte: string, nr: number, laeuft: boolean, bild: W.SchussBild }
	local schau: Schau? = nil
	local function schauWeg()
		if schau then schau.bild.rahmen:Destroy() end
		schau = nil
	end
	local function schauZeigen(sorte: string, nr: number)
		if not schau or schau.nr ~= nr or schau.sorte ~= sorte then
			schauWeg()
			local st = Zier.stueck(sorte, nr)
			schau = { sorte = sorte, nr = nr, laeuft = false, bild = if sorte == "e" then Kaufbild.buehne(kasten, "effekt", nr, 12) else W.schuss(kasten, if st then st.f else NORMAL, if st then st.art else nil, 12, true) }
		end
		local s = schau :: Schau
		if s.laeuft then return end
		s.laeuft = true
		Buehne.schleifen += 1
		task.spawn(function()
			local ab = os.clock()
			while s.bild.rahmen.Parent and Buehne.sichtbar(s.bild.rahmen) do
				s.bild.takt(os.clock() - ab)
				task.wait()
			end
			s.laeuft = false
			Buehne.schleifen -= 1
		end)
	end
	local function zierInfo(p: any, sorte: string)
		local an = Zier.traegt(p, sorte)
		local nr = S.zier[sorte] or an
		local st = Zier.stueck(sorte, nr)
		if sorte == "a" then
			buehne.setze("r", 0, { skin = p.skin or 0, hut = p.hut or 0, waffe = p.wp[1], lack = lackVon(p, p.wp[1]), aura = nr })
		else
			buehne.setze("", 0)
			schauZeigen(sorte, nr)
		end
		-- Niedriger Bildschirm (Handy quer): alles etwas enger, damit für das Bild genug übrig bleibt
		local kam = workspace.CurrentCamera
		local v = kam and kam.ViewportSize
		local niedrig = v ~= nil and v.Y < 410
		local f = infoNeu(if niedrig then 92 else 112)
		text(f, if st then st.n else ZIER[sorte].ohne, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, if niedrig then 18 else 22), 18, W.WEISS, 13)
		local y = if niedrig then 19 else 24
		if st then
			local schild = W.seltenSchild(f, st.r, UDim2.new(0.5, -62, 0, y), UDim2.fromOffset(124, if niedrig then 14 else 18), 13, 13)
			neu("UIPadding", { PaddingTop = UDim.new(0, if niedrig then 1 else 2), PaddingBottom = UDim.new(0, if niedrig then 1 else 2) }, schild)
			local farbe = W.seltenFarbe(st.r)
			tafelRand.Color, tafelRand.Thickness, tafelRand.Transparency = farbe, if st.r == "m" then 3.4 else 2.4, 0
			W.laufrand(tafelRand, st.r == "m")
			tafel.BackgroundColor3, tafel.BackgroundTransparency = farbe, 0.72
		end
		text(f, if st then st.d else ZIER[sorte].ohneSatz, UDim2.fromOffset(0, if niedrig then 34 else 45), UDim2.new(1, 0, 0, if niedrig then 26 else 33), 13, W.WEISS, 13).Name = "Satz"
		if nr == 0 and an == 0 then
			infoKnopf("Ausgewählt", W.GRUEN, nil)
		elseif nr == 0 or nr == an then
			infoKnopf("Ablegen", W.BG, function()
				W.klang("klick")
				K.senden("zier", sorte, 0)
			end)
		elseif Zier.hat(p, sorte, nr) then
			infoKnopf("Anlegen", W.AKZENT, function()
				W.klang("klick")
				K.senden("zier", sorte, nr)
			end)
		elseif st and st.pass then
			infoKnopf("Nur auf Stufe " .. F.PASS_MITTE .. " im Blech-Pass", W.BG, zumPass)
		elseif st and st.ab then
			local fehlt = math.max(1, st.ab.v - (tonumber(p.st[st.ab.k]) or 0)) -- (heute nur Abschüsse)
			infoKnopf(if fehlt == 1 then "Noch 1 Abschuss" else "Noch " .. K.zahl(fehlt) .. " Abschüsse", W.BG, nil)
		elseif st and p.coins >= st.p then
			infoKnopf("Kaufen · " .. K.zahl(st.p) .. " Coins", W.AKZENT, function()
				W.klang("klick")
				K.senden("zier", sorte, nr)
			end)
		elseif st then
			infoKnopf("Noch " .. K.zahl(st.p - p.coins) .. " Coins", W.BG, nil)
		end
	end
	local function zierSeite(sorte: string)
		local p = G.profil
		if not p then return end
		zierInfo(p, sorte)
		K.ueberschrift(1, ZIER[sorte].kopf)
		seltenReihe(2, if sorte == "a" then { "c", "u", "r", "e", "l", "m" } elseif sorte == "e" then { "u", "r", "e" } else { "c", "u", "r", "e", "l" })
		local g = gitter(3, 120)
		local an = Zier.traegt(p, sorte)
		local zeigt = S.zier[sorte] or an
		local function klick(nr: number): () -> ()
			return function()
				S.zier[sorte] = nr
				if G.profil then zierInfo(G.profil, sorte) end
			end
		end
		kachel(g, 0, { name = ZIER[sorte].ohne, art = "a", i = -1, farbe = W.GRAU, gewaehlt = zeigt == 0, ausgeruestet = an == 0, unten = if an == 0 then "Ausgewählt" else "Ablegen", untenFarbe = W.GRAU, klick = klick(0),
			malen = if sorte == "s" then function(bild: any) W.schuss(bild, NORMAL, nil, 12) end elseif sorte == "e" then function(bild: any) Kaufbild.kachel(bild, "effekt", 0, 12) end else nil })
		local alle: { [number]: any } = {} -- die ganze Liste, dazu was er im Laden gegen Robux gekauft hat
		for nr, st in Zier.SORTEN[sorte].liste do alle[nr] = st end
		for nr, st in kaufteile(if sorte == "a" then "aura" elseif sorte == "e" then "effekt" else "schuss", p) do alle[nr] = st end
		if sorte ~= "e" then
			for nr, st in passteile(if sorte == "a" then "a" else "f", p) do alle[nr] = st end
		end
		for nr, st in alle do
			local hat = Zier.hat(p, sorte, nr)
			-- Reihenfolge: nach Seltenheit, darin nach Preis
			kachel(g, if st.r == "k" then nr else (table.find(W.SELTEN, st.r) or 1) * 1000000 + (if st.ab then 0 elseif st.pass then 900000 else st.p * 10) + nr, { name = st.n, art = "a", i = nr, farbe = W.seltenFarbe(st.r), selten = st.r, neu = not hat and Neuheiten.neu(sorte, nr, p.jetzt), gewaehlt = zeigt == nr, zu = st.pass and not hat, ausgeruestet = an == nr,
				unten = if an == nr then "Ausgewählt" elseif hat then "gehört dir" elseif st.pass then "Pass Stufe " .. F.PASS_MITTE elseif st.ab then K.zahl(st.ab.v) .. " Abschüsse" else K.zahl(st.p) .. " Coins", untenFarbe = if hat then W.GRUEN elseif st.ab or st.pass then W.GRAU else W.COIN, klick = klick(nr),
				malen = function(bild: any)
					if sorte == "s" then
						W.schuss(bild, st.f, st.art, 12)
					elseif sorte == "e" then
						Kaufbild.kachel(bild, "effekt", nr, 12)
					else
						-- Lichtschein hinter dem Roboter (die Teilchen der Aura sieht man auf Bildern nicht)
						W.licht(bild, st.f, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.96, 1.16), 11, 0.18)
						Buehne.bild(bild, "a", nr, inhalt)
					end
				end })
		end
		K.absatz(4, if sorte == "e" then "Abschuss-Effekte sind nur Zierde: Alle sehen sie, wenn du jemanden besiegst. Ausschalten kannst du sie im Menü unter „Einstellungen“." else "Auren und Schussfarben sind nur Zierde: Schaden und Feuerrate bleiben gleich. Es gibt sie für Coins und in den Kisten (mythische Auren nur für Coins oder in der Drachentruhe).")
		if sorte == "e" then K.absatz(5, "Gilt nicht bei Zombies: Sie zerfallen wie immer.") end
	end
	function seiten.auren() zierSeite("a") end
	function seiten.schuesse() zierSeite("s") end
	function seiten.effekte() zierSeite("e") end

	-- ---------- Kopf über einer Seite: Reiter der verwandten Seiten oder „Zurück“, immer an derselben Stelle ----------
	-- Er bleibt beim Rollen stehen. „Skins“ und „Hüte“ sind dieselbe Seite: „Hüte“ rollt nur weiter nach unten.
	local NEU: { [string]: boolean } = { auren = true, schuesse = true, effekte = true } -- tragen „NEU“, bis man sie in dieser Sitzung einmal geöffnet hat
	local umschalter: any = nil
	local kopfId = ""
	local function umschalterNeu(reiter: string)
		local an = if reiter == "skins" then S.bereich else reiter
		for _, b in umschalter:GetChildren() do
			local id = b:GetAttribute("Seite")
			if not id then continue end
			K.faerben(b, id == an)
			local marke = b:FindFirstChild("Neu")
			if marke and S.gesehen[id] then marke:Destroy() end
		end
	end
	-- So weit steht die Überschrift der Hüte unter dem oberen Rand der Liste (nil = nicht zu sagen)
	local function zuHueten(): number?
		if G.reiter ~= "skins" or not huete or not huete.Parent or not huete.AbsolutePosition or not inhalt.AbsolutePosition then return nil end
		return huete.AbsolutePosition.Y - inhalt.AbsolutePosition.Y
	end
	local rollt = false -- unterwegs zu den Hüten: Zwischenstände schalten den Umschalter nicht zurück
	local function zuDenHueten()
		rollt = true
		task.spawn(function()
			for _ = 1, 2 do -- Lage und Länge einer frisch gezeichneten Seite stehen erst ein Bild später fest; danach einmal nachbessern
				task.wait()
				local weg = if S.bereich == "huete" then zuHueten() else nil
				if weg and math.abs(weg) > 1 then inhalt.CanvasPosition = Vector2.new(0, math.max(0, inhalt.CanvasPosition.Y + weg)) end
			end
			task.wait()
			rollt = false
		end)
	end
	local function umschalten(id: string)
		W.klang("klick")
		local seite = if id == "huete" then "skins" else id
		if seite == "skins" then S.bereich = id end -- vor dem Zeichnen, damit der Umschalter gleich richtig leuchtet
		if G.reiter ~= seite then
			G.menu(true, seite)
		else
			umschalterNeu(seite)
			if id == "skins" then inhalt.CanvasPosition = Vector2.zero end
		end
		if id == "huete" then zuDenHueten() end
	end
	-- Wer von Hand zu den Hüten rollt, sieht das auch am Umschalter
	local wartet = false
	inhalt:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		if wartet or rollt or G.reiter ~= "skins" or not umschalter then return end
		wartet = true
		task.wait() -- erst das nächste Bild kennt die neue Lage
		wartet = false
		local weg = zuHueten()
		if rollt or not weg or not umschalter then return end
		local bereich = if weg < 60 then "huete" else "skins"
		if bereich ~= S.bereich then
			S.bereich = bereich
			umschalterNeu("skins")
		end
	end)
	local function umschalterZeigen(reiter: string): boolean
		local k = K.kopf(reiter)
		if umschalter and (not k or k.id ~= kopfId) then
			umschalter:Destroy()
			umschalter = nil
		end
		if not k then return false end
		if NEU[reiter] then S.gesehen[reiter] = true end
		local klein = Hud.klein
		if not umschalter then
			kopfId = k.id
			umschalter = neu("Frame", { Name = "Umschalter", BackgroundTransparency = 1, ZIndex = 12 }, K.menu)
			local function taste(name: string, t: string, klick: () -> ()): any
				local b: any = K.knopf(umschalter, t, nil, klick)
				b.Name, b.ZIndex, b.TextScaled = name, 12, true
				neu("UITextSizeConstraint", { MaxTextSize = if klein then 14 else 16, MinTextSize = 8 }, b)
				neu("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5), PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7) }, b)
				return b
			end
			if k.zurueck then
				taste("Zurueck", "Zurück", function()
					W.klang("klick")
					G.zurueck()
				end).Size = UDim2.new(0, if klein then 110 else 150, 1, 0)
			end
			local luft = if klein then 5 else 8
			for n, u in k.liste or {} do
				local b = taste("Seite_" .. u[1], u[2], function() umschalten(u[1]) end)
				b:SetAttribute("Seite", u[1])
				b.Position, b.Size = UDim2.new((n - 1) / #k.liste, (n - 1) * luft / #k.liste, 0, 0), UDim2.new(1 / #k.liste, -luft * (#k.liste - 1) / #k.liste, 1, 0)
				if NEU[u[1]] and not S.gesehen[u[1]] then
					local marke = text(b, "NEU", UDim2.new(1, -28, 0, -14), UDim2.fromOffset(34, 15), 11, W.BG, 14)
					marke.Name = "Neu"
					marke.BackgroundTransparency, marke.BackgroundColor3 = 0, W.GRUEN
					W.rund(marke, 7)
					W.puls(marke)
				end
			end
		end
		umschalter.Position, umschalter.Size = UDim2.fromOffset(3, 0), UDim2.new(1, -6, 0, K.kopfHoch() - (if klein then 6 else 8))
		if k.liste then umschalterNeu(reiter) end
		return true
	end

	-- ---------- Tagesshop (eigene Seite unter „Kisten“): vier Einzelteile, für alle gleich ----------
	-- Liegt das Teil heute im Shop? Dann seine Zeile (für den Hinweis auf der Seite „Skins“)
	local function imShop(p: any, t: string, i: number): any
		for _, x in (p.shop and p.shop.teile) or {} do
			if x.t == t and x.i == i then return x end
		end
		return nil
	end
	function shopHinweis(p: any, eltern: Instance, t: string, i: number)
		local x = imShop(p, t, i)
		if x then text(eltern, "Heute im Tagesshop: " .. K.zahl(x.neu) .. " Coins (Seite „Kisten“)", UDim2.fromOffset(0, 38), UDim2.new(1, 0, 0, 13), 12, W.GRUEN, 13).Name = "ShopHinweis" end
	end
	function seiten.tagesShop(nr: number)
		local p = G.profil
		local s = p and p.shop
		if type(s) ~= "table" or type(s.teile) ~= "table" then return end
		local kopf = K.ueberschrift(nr, "")
		kopf.Name = "ShopKopf"
		local function rest(): number
			return s.rest - (os.clock() - (s.seit or os.clock()))
		end
		local function zeigen()
			local m = math.max(1, math.ceil(rest() / 60))
			kopf.Text = "Tagesshop – neue Teile in " .. (if m >= 60 then m // 60 .. " h " else "") .. m % 60 .. " min"
		end
		zeigen()
		task.spawn(function()
			while true do
				task.wait(math.clamp(rest() + 0.5, 1, 20))
				if not kopf.Parent then return end -- Seite neu gezeichnet: Die neue hat ihre eigene Uhr
				if G.menuOffen and rest() <= 0 then
					K.senden("shop", 0) -- 0 Uhr: neue Teile holen
					task.wait(4)
				end
				if kopf.Parent then zeigen() end
			end
		end)
		-- Breit: vier Kacheln nebeneinander, Bild oben. Handy: zwei Reihen zu zwei, Bild links.
		local schmal = G.schmal()
		local g = gitter(nr + 1, if schmal then 92 else 164)
		g.Name = "Tagesshop"
		if schmal then g:FindFirstChildOfClass("UIGridLayout").CellSize = UDim2.new(0.5, -8, 0, 92) end
		local links = if schmal then 82 else 6 -- so weit rückt die Schrift nach rechts
		for n, x in s.teile do
			local ra = F.teilSelten(x)
			local farbe = W.seltenFarbe(ra)
			local hat = (if x.t == "h" then p.huete else p.skins)[tostring(x.i)] == true
			local k = neu("Frame", { Name = "Shop" .. n, BorderSizePixel = 0, LayoutOrder = n, ZIndex = 12 }, g)
			W.seltenGrund(k, ra, schmal)
			rund(k, 8)
			W.strich(k, farbe, if ra == "e" or ra == "l" then 2.6 else 1.6)
			local bild = neu("Frame", { Name = "Bild", BackgroundTransparency = 1, Position = UDim2.fromOffset(3, 3), Size = if schmal then UDim2.new(0, 76, 1, -24) else UDim2.new(1, -6, 0, 66), ZIndex = 12 }, k)
			Buehne.bild(bild, x.t, x.i, inhalt)
			local wort = W.seltenSchild(k, ra, if schmal then UDim2.new(0, 5, 1, -20) else UDim2.fromOffset(6, 70), if schmal then UDim2.fromOffset(74, 15) else UDim2.new(1, -12, 0, 15), 11, 14)
			neu("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3), PaddingTop = UDim.new(0, 1), PaddingBottom = UDim.new(0, 1) }, wort)
			local y = if schmal then 5 else 86
			local name = text(k, F.teilName(x), UDim2.fromOffset(links, y), UDim2.new(1, -links - 6, 0, 18), 15, W.WEISS, 13, schmal)
			name.Name = "Name"
			if not hat then
				local schild = text(k, "−" .. x.rabatt .. " %", if schmal then UDim2.fromOffset(4, 4) else UDim2.new(1, -46, 0, 4), UDim2.fromOffset(42, 17), 12, W.WEISS, 15)
				schild.Name = "Rabatt"
				schild.BackgroundTransparency = 0
				schild.BackgroundColor3 = W.AKZENT
				rund(schild, 6)
			end
			-- alter Preis durchgestrichen; der neue steht auf dem Knopf
			local alt = text(k, if hat then "" else "<s>" .. K.zahl(x.alt) .. "</s>", UDim2.fromOffset(links, y + 19), UDim2.new(1, -links - 6, 0, 15), 13, W.GRAU, 13, schmal)
			alt.Name = "Alt"
			alt.RichText = true
			local b: any = K.knopf(k, if hat then "gehört dir" else K.zahl(x.neu) .. " Coins", if hat then W.GRUEN elseif p.coins >= x.neu then W.AKZENT else W.BG, function()
				if hat then return end
				W.klang("klick")
				K.senden("shop", n, s.tag)
			end)
			b.Name = "Kaufen"
			b.AnchorPoint = Vector2.new(0, 1)
			b.Position = UDim2.new(0, links, 1, -6)
			b.Size = UDim2.new(1, -links - 6, 0, 34)
			b.ZIndex = 13
			b.AutoButtonColor, b.Active = not hat, not hat
		end
	end

	-- ---------- Start: eigener Roboter mit Level und Rang, „Als Nächstes“ ----------
	local function startInfo(p: any)
		buehne.setze("r", 0, { skin = p.skin or 0, hut = p.hut or 0, waffe = p.wp[1], lack = lackVon(p, p.wp[1]) })
		local f = infoNeu(74)
		text(f, "Level " .. p.level, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 24), 22, W.AKZENT, 13)
		text(f, tostring(p.rang), UDim2.fromOffset(0, 24), UDim2.new(1, 0, 0, 16), 14, Bau.farbe(p.rangFarbe), 13)
		W.balken(f, UDim2.fromOffset(0, 44), UDim2.new(1, 0, 0, 10), if p.need > 0 then p.cur / p.need else 1, W.AKZENT, 13)
		text(f, if p.need > 0 then K.zahl(p.cur) .. " / " .. K.zahl(p.need) .. " XP" else "Höchstes Level", UDim2.fromOffset(0, 56), UDim2.new(1, 0, 0, 16), 12, W.WEISS, 13)
	end
	-- Eine Karte: was als Nächstes lohnt. Zuerst, was nur noch abzuholen ist, dann die naheste Aufgabe, dann die nächste Freischaltung, zuletzt der nächste Kauf.
	-- (Bis R-4.13 standen hier drei Karten nebeneinander; Aufgaben, Level-Straße und Arsenal zeigen den Rest auf ihren eigenen Seiten.)
	function seiten.ziele(nr: number)
		local p = G.profil
		if not p then return end
		local function karte(n: number, kopf: string, z: any, farbe: Color3, ziel: string, bild: { any }?)
			local hoch = if Hud.klein then 60 else 76
			local b = neu("TextButton", { Name = "Ziel" .. n, Text = "", BackgroundColor3 = farbe, BackgroundTransparency = Glas.TON, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, hoch), LayoutOrder = nr, ZIndex = 12 }, inhalt)
			rund(b, 12)
			W.strich(b, farbe, if z.jetzt then 2.4 else 1.2, if z.jetzt then 0 else 0.5)
			local links = if bild then hoch + 8 else 14
			if bild then Buehne.bild(neu("Frame", { Name = "Bild", BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 5), Size = UDim2.fromOffset(hoch - 6, hoch - 10), ZIndex = 12 }, b), bild[1], bild[2], inhalt) end
			local knopfB = if Hud.klein then 92 else 124
			local breit = -links - knopfB - 20
			text(b, kopf, UDim2.fromOffset(links, if Hud.klein then 4 else 7), UDim2.new(1, breit, 0, 15), 12, farbe, 13, true).Name = "Kopf"
			text(b, z.titel, UDim2.fromOffset(links, if Hud.klein then 19 else 23), UDim2.new(1, breit, 0, if Hud.klein then 19 else 22), if Hud.klein then 16 else 19, W.WEISS, 13, true).Name = "Titel"
			text(b, z.text, UDim2.fromOffset(links, if Hud.klein then 38 else 46), UDim2.new(1, breit, 0, 15), 12, W.GRAU, 13, true).Name = "Text"
			if not z.jetzt then W.balken(b, UDim2.new(0, links, 1, if Hud.klein then -7 else -11), UDim2.new(1, breit, 0, if Hud.klein then 4 else 6), z.anteil, farbe, 13) end
			-- sieht aus wie ein Knopf und sagt, was passiert; drücken lässt sich die ganze Karte
			local k = text(b, if z.jetzt and n == 3 then "Abholen" else "Ansehen", UDim2.new(1, -knopfB - 8, 0.5, if Hud.klein then -17 else -20), UDim2.fromOffset(knopfB, if Hud.klein then 34 else 40), if Hud.klein then 14 else 17, if z.jetzt then W.BG else W.WEISS, 13)
			k.Name, k.BackgroundColor3, k.BackgroundTransparency = "Hin", if z.jetzt then farbe else W.WEISS, if z.jetzt then 0.05 else Glas.KNOPF
			rund(k, 10)
			neu("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, k)
			b.Activated:Connect(function()
				W.klang("klick")
				G.menu(true, ziel)
			end)
		end
		local da = Z.bereit(p)
		if da.alle > 0 then
			local was: { string } = {}
			if da.geschenk then table.insert(was, "Tagesgeschenk") end
			if da.kisten > 0 then table.insert(was, "Kisten: " .. da.kisten) end
			if da.pass > 0 then table.insert(was, "Blech-Pass: " .. da.pass) end
			if da.sammler then table.insert(was, "Sammler-Belohnung") end
			if da.code then table.insert(was, "Daily-Code: +" .. F.punkte(R.DAILY_COINS) .. " Coins") end
			local nurPass, nurCode = da.pass > 0 and da.pass == da.alle, da.code and da.alle == 1
			-- Darunter höchstens zwei weitere Dinge (die Zahlen links in der Leiste zeigen alles)
			karte(3, "Liegt für dich bereit", { titel = was[1], text = table.concat(was, "  ·  ", 2, math.min(3, #was)), anteil = 1, jetzt = true }, W.GRUEN, if nurPass then "pass" elseif nurCode then "code" else "kisten", if nurPass then nil elseif nurCode then { "p", Z.MUENZEN } else { "k", 1 })
			return
		end
		local a = Z.aufgabe(p)
		if a then
			karte(2, if a.art == "woche" then "Wochenaufgabe" elseif a.art == "kurz" then "Kurz-Aufgabe" else "Tagesaufgabe", a, W.BLAU, "aufgaben")
			return
		end
		local frei = Z.freischaltung(p)
		if frei then
			karte(1, "Als Nächstes", frei, W.AKZENT, if frei.art == "prestige" then "fortschritt" else "arsenal", frei.bild)
			return
		end
		local kauf = Z.kauf(p)
		if kauf then karte(4, "Dein nächster Kauf", kauf, W.GRUEN, "arsenal", kauf.bild) end
	end

	-- ---------- Level-Straße: was die nächsten Level bringen ----------
	-- Eine Karte je Level, von links nach rechts; ganz rechts steht immer das Höchstlevel. Waffen führen ins Arsenal.
	local L_BREIT, L_SCHAU = 120, 14
	function seiten.strasse(nr: number)
		local p = G.profil
		if not p or type(p.level) ~= "number" or p.level >= R.MAXLEVEL then return end
		local stufen: { number } = {}
		for lv = p.level + 1, math.min(R.MAXLEVEL, p.level + L_SCHAU) do table.insert(stufen, lv) end
		if stufen[#stufen] ~= R.MAXLEVEL then table.insert(stufen, R.MAXLEVEL) end
		local rolle = neu("ScrollingFrame", { Name = "LevelStrasse", BackgroundColor3 = W.WEISS, BackgroundTransparency = 0.93, BorderSizePixel = 0, LayoutOrder = nr, Size = UDim2.new(1, 0, 0, 162), CanvasSize = UDim2.fromOffset(#stufen * L_BREIT + 8, 0),
			ScrollBarThickness = 6, ScrollingDirection = Enum.ScrollingDirection.X, ZIndex = 11 }, inhalt)
		rund(rolle, 10)
		-- Der Weg: gefüllt bis zu den XP, die man für das nächste Level schon hat
		local strecke = neu("Frame", { BackgroundColor3 = W.WEISS, BackgroundTransparency = 0.82, BorderSizePixel = 0, Position = UDim2.fromOffset(4, 136), Size = UDim2.fromOffset(#stufen * L_BREIT, 6), ZIndex = 12 }, rolle)
		neu("Frame", { Name = "Fuellung", BackgroundColor3 = W.AKZENT, BorderSizePixel = 0, Size = UDim2.new(0, L_BREIT / 2 * (if p.need > 0 then math.clamp(p.cur / p.need, 0, 1) else 1), 1, 0), ZIndex = 13 }, strecke)
		for n, lv in stufen do
			local preise = Z.levelPreise(p, lv)
			local bestes = preise[1]
			local gross = bestes.art ~= "coins"
			local farbe = if bestes.art == "w" then W.AKZENT elseif bestes.art == "kiste" or lv == R.MAXLEVEL then W.seltenFarbe("e") elseif bestes.art == "skin" or bestes.art == "hut" then W.GRUEN elseif gross then W.BLAU else W.GRAU
			local x = 4 + (n - 1) * L_BREIT
			local b = neu("TextButton", { Name = "Stufe" .. lv, Text = "", AutoButtonColor = bestes.art == "w", BackgroundColor3 = farbe, BackgroundTransparency = 0.82, BorderSizePixel = 0, Position = UDim2.fromOffset(x + 4, 6), Size = UDim2.fromOffset(L_BREIT - 8, 113), ZIndex = 12 }, rolle)
			rund(b, 8)
			W.strich(b, farbe, if n == 1 then 2.6 else 1.3, if n == 1 then 0 elseif gross then 0.3 else 0.7)
			local bild = neu("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 3), Size = UDim2.new(1, -8, 0, 50), ZIndex = 12 }, b)
			if bestes.bild and gross then
				Buehne.bild(bild, bestes.bild[1], bestes.bild[2], rolle)
			else
				if not gross then
					W.wert(bild, "c", 13, 0.86)
				else
					W.wert(bild, "paket", 13, 0.92)
				end
			end
			text(b, bestes.n, UDim2.fromOffset(3, 54), UDim2.new(1, -6, 0, 24), 13, if gross then W.WEISS else W.GRAU, 14)
			-- Zweite Zeile: was es sonst noch gibt, höchstens drei Dinge – die Coins stehen hinten und fallen zuerst weg (auf dem Höchstlevel: das Prestige)
			local mehr: { string } = {}
			for m = 2, math.min(4, #preise) do table.insert(mehr, preise[m].n) end
			text(b, if lv == R.MAXLEVEL then "danach: Prestige" elseif #mehr > 0 then "+ " .. table.concat(mehr, ", ") else "", UDim2.fromOffset(3, 79), UDim2.new(1, -6, 0, 31), 13, W.GRAU, 14)
			local k = text(rolle, tostring(lv), UDim2.fromOffset(x + L_BREIT / 2 - 14, 125), UDim2.fromOffset(28, 28), 14, W.WEISS, 15)
			k.BackgroundTransparency = 0
			k.BackgroundColor3 = if n == 1 then W.AKZENT else W.BG2
			k:SetAttribute("Fest", true)
			W.kreis(k)
			W.strich(k, if gross then farbe else W.GRAU, 1.6, if gross then 0.1 else 0.6)
			if bestes.art == "w" then
				b.Activated:Connect(function()
					W.klang("klick")
					S.waffe, S.lack = bestes.i, nil
					G.menu(true, "arsenal")
				end)
			end
		end
	end

	-- ---------- Meisterschaft je Spielart und Erfolge ----------
	-- Beide Blöcke zeigen Karten in zwei Spalten: oben Name und Stufe, darunter das Ziel, der Balken, zuletzt Stand und Belohnung.
	type Weg = { name: string, stufe: string, ziel: string, anteil: number, stand: string, lohn: string, fertig: boolean }
	local function wegGitter(nr: number, name: string, zeilen: number): any
		local g = neu("Frame", { Name = name, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, zeilen * 82), LayoutOrder = nr, ZIndex = 12 }, inhalt)
		neu("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2) }, g)
		neu("UIGridLayout", { CellSize = UDim2.new(0.5, -5, 0, 74), CellPadding = UDim2.fromOffset(7, 7), SortOrder = Enum.SortOrder.LayoutOrder }, g)
		return g
	end
	local function wegKarte(g: any, nr: number, id: string, w: Weg)
		local farbe = if w.fertig then W.GRUEN else W.BLAU
		local k = neu("Frame", { Name = "Weg_" .. id, BackgroundColor3 = farbe, BackgroundTransparency = 0.88, BorderSizePixel = 0, LayoutOrder = nr, ZIndex = 12 }, g)
		rund(k, 8)
		W.strich(k, farbe, 1.2, if w.fertig then 0.35 else 0.65)
		local function rechts(t: string, y: number, hoch: number, gross: number, ton: Color3)
			text(k, t, UDim2.new(0.5, 4, 0, y), UDim2.new(0.5, -14, 0, hoch), gross, ton, 13).TextXAlignment = Enum.TextXAlignment.Right
		end
		text(k, w.name, UDim2.fromOffset(10, 5), UDim2.new(0.5, -10, 0, 18), 16, W.WEISS, 13, true)
		rechts(w.stufe, 6, 16, 13, if w.fertig then W.GRUEN else W.WEISS)
		text(k, w.ziel, UDim2.fromOffset(10, 25), UDim2.new(1, -20, 0, 15), 12, W.GRAU, 13, true)
		W.balken(k, UDim2.fromOffset(10, 43), UDim2.new(1, -20, 0, 8), w.anteil, farbe, 13)
		text(k, w.stand, UDim2.fromOffset(10, 54), UDim2.new(0.5, -10, 0, 15), 12, W.WEISS, 13, true)
		rechts(w.lohn, 54, 15, 12, W.WEISS)
	end
	function seiten.spielarten(nr: number)
		local p = G.profil
		if not p then return end
		local sa: any = if type(p.sa) == "table" then p.sa else {}
		K.ueberschrift(nr, "Meisterschaft je Spielart")
		K.absatz(nr + 1, "Punkte je Match: Bronze 1, Silber 2, Gold 3, Platin 4, bei einem Sieg 2 dazu – mal die gespielten Minuten. Deine höchste Stufe sehen andere als Blechschädel über deinem Namen.")
		local g = wegGitter(nr + 2, "Spielarten", math.ceil(#F.SPIELARTEN / 2))
		for i, x in F.SPIELARTEN do
			local punkte = tonumber(sa[x.id]) or 0
			local weg = F.spielartWeg(punkte)
			wegKarte(g, i, x.id, {
				name = x.n, stufe = "Stufe " .. F.spielartStufe(punkte) .. " von " .. #F.SPIELART,
				ziel = if weg then "Noch " .. K.zahl(weg.fehlt) .. (if weg.fehlt == 1 then " Punkt" else " Punkte") .. " bis Stufe " .. weg.nr else "Alle Stufen geschafft!",
				anteil = if weg then weg.anteil else 1, stand = K.zahl(punkte) .. (if weg then " / " .. K.zahl(weg.ab) else "") .. " Punkte",
				lohn = if weg then "+" .. F.spielartLohn(weg.nr, (tonumber(p.level) or 0) >= R.MAXLEVEL) else "", fertig = weg == nil,
			})
		end
	end
	function seiten.erfolge(nr: number)
		local p = G.profil
		if not p then return end
		local ach: any, st: any = p.ach or {}, p.st or {}
		local fertig = 0
		for _, a in F.ALLE_ERFOLGE do
			if ach[a.id] then fertig += 1 end
		end
		K.ueberschrift(nr, "Erfolge – immer die nächste Stufe")
		local g = wegGitter(nr + 1, "Erfolge", math.ceil(#F.ERFOLG_FAMILIE / 2))
		for i, fam in F.ERFOLG_FAMILIE do
			local l = F.ERFOLG_STUFEN[fam.k]
			local a = F.erfolgOffen(fam.k, ach)
			local ist = F.erfolgWert(fam.k, st, Z.gesamt(p))
			if a then
				wegKarte(g, i, fam.k, { name = fam.n, stufe = "Stufe " .. a.nr .. " von " .. #l, ziel = if ist >= a.v then a.d .. " – zählt am Ende des nächsten Matches" else a.d, anteil = ist / a.v,
					stand = K.zahl(math.min(ist, a.v)) .. " / " .. K.zahl(a.v), lohn = "+" .. F.erfolgLohn(a.c, a.g), fertig = false })
			else
				-- ganze Familie geschafft: ans Ende
				wegKarte(g, 100 + i, fam.k, { name = fam.n, stufe = "Geschafft", ziel = "Alle Stufen geschafft!", anteil = 1, stand = K.zahl(ist), lohn = "", fertig = true })
			end
		end
		K.absatz(nr + 2, "Geschafft: " .. fertig .. " von " .. #F.ALLE_ERFOLGE .. " Erfolgen", if fertig == #F.ALLE_ERFOLGE then W.GRUEN else nil).Name = "ErfolgeZahl"
	end

	-- ---------- Blech-Pass: das große Ziel (der mythische Skin am Ende des Pass+) ----------
	-- Eine einzige lebende Bühne, die beim Neuzeichnen der Seite erhalten bleibt: Sonst würde der Roboter nach jedem Abholen neu gebaut
	local zielBuehne: any = nil
	local zielKasten: any = nil
	function seiten.passZiel(nr: number)
		local p = G.profil
		local P0 = F.D.PASS
		if not p or not p.pass then return end
		local l = F.passLohn("p", P0.stufen, nil, p.pass.s)
		if not l or l.k ~= "i" then return end
		local B = p.pass
		local eng = G.schmal()
		local hat = p.skins[tostring(l.i)] == true
		local bereit = B.own and B.stufe >= P0.stufen and not B.cp[tostring(P0.stufen)]
		local karte = neu("Frame", { Name = "PassZiel", BorderSizePixel = 0, LayoutOrder = nr, Size = UDim2.new(1, 0, 0, if eng then 132 else 156), ClipsDescendants = true, ZIndex = 11 }, inhalt)
		rund(karte, 10)
		W.seltenGrund(karte, "m", true)
		W.laufrand(W.strich(karte, W.WEISS, 3.4, 0), true)
		W.strahlen(karte, UDim2.fromScale(0.21, 0.52), W.seltenFarbe("m"), if eng then 320 else 460, 11, 0.74)
		W.glanz(karte, 12)
		-- links der Skin in 3D (dreht sich, man kann ihn auch selbst drehen)
		if not zielKasten then
			zielKasten = neu("Frame", { Name = "PassZielBild", BackgroundTransparency = 1, ZIndex = 12 })
			zielBuehne = Buehne.buehne(zielKasten, 12)
		end
		zielKasten.Size = UDim2.fromScale(0.42, 1)
		zielKasten.Parent = karte
		zielBuehne.setze("r", l.i, { skin = l.i, hut = 0, ziel = true })
		zielBuehne.weiter()
		-- rechts Name, Weg dorthin und Knopf
		local r = neu("Frame", { Name = "Text", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.43, 0.5), Size = UDim2.new(0.57, -14, 0, if eng then 116 else 138), ZIndex = 13 }, karte)
		local schild = W.seltenSchild(r, "m", UDim2.fromOffset(0, 0), UDim2.fromOffset(if eng then 84 else 118, if eng then 16 else 20), if eng then 11 else 14, 13)
		neu("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2) }, schild)
		local name = W.text(r, F.teilName(l), UDim2.fromOffset(0, if eng then 18 else 22), UDim2.new(1, 0, 0, if eng then 32 else 40), if eng then 28 else 38, W.WEISS, 13, true)
		name.Font = W.TITEL
		name.TextStrokeTransparency = 0.4
		local satz = if not hat then "Nur auf Stufe " .. P0.stufen .. " im Pass+" elseif bereit then "gehört dir · " .. F.lohnText(F.passGewinn(l, function() return true end)) else "gehört dir"
		W.text(r, satz, UDim2.fromOffset(0, if eng then 50 else 62), UDim2.new(1, 0, 0, if eng then 16 else 20), if eng then 13 else 17, if hat then W.GRUEN else W.WEISS, 13, true)
		local bahn = neu("Frame", { Name = "Weg", BackgroundColor3 = W.BG, BackgroundTransparency = 0.35, BorderSizePixel = 0, Position = UDim2.fromOffset(0, if eng then 69 else 84), Size = UDim2.new(1, 0, 0, if eng then 14 else 18), ZIndex = 13 }, r)
		W.kreis(bahn)
		local fuell = neu("Frame", { BackgroundColor3 = W.seltenFarbe("m"), BorderSizePixel = 0, Size = UDim2.fromScale(math.clamp(B.stufe / P0.stufen, 0.03, 1), 1), ZIndex = 13 }, bahn)
		W.kreis(fuell)
		W.text(bahn, "Stufe " .. B.stufe .. " von " .. P0.stufen, UDim2.fromOffset(6, 1), UDim2.new(1, -12, 1, -2), if eng then 11 else 14, W.WEISS, 14).TextStrokeTransparency = 0.4
		local knopf: any = K.knopf(r, if bereit then "Abholen" elseif hat then "Anlegen" else "Anprobieren", if bereit then W.GRUEN else W.AKZENT, function()
			if bereit then
				W.klang("kauf")
				K.senden("pass", "p", P0.stufen)
				return
			end
			W.klang("klick")
			if hat then K.senden("skin", l.i) end
			S.skin, S.zuletzt = l.i, "s"
			G.menu(true, "skins")
		end)
		knopf.Name = "ZielKnopf"
		knopf.AnchorPoint = Vector2.new(0, 1)
		knopf.Position = UDim2.fromScale(0, 1)
		knopf.Size = UDim2.fromOffset(if eng then 150 else 190, if eng then 28 else 30)
		knopf.ZIndex = 14
	end

	-- ---------- Blech-Pass: Schiene mit Bildern ----------
	-- Oben die freie Reihe, unten Pass+, dazwischen die Linie mit den Stufen. Gezeigt wird ab dem, was noch offen ist; ganz rechts steht immer die letzte Stufe.
	local BREIT, SCHAU = 92, 16
	function seiten.passSchiene(nr: number)
		local p = G.profil
		if not p or not p.pass then return end
		local B = p.pass
		local P0 = F.D.PASS
		local function offen(spur: string, n: number): boolean
			return n <= B.stufe and (if spur == "f" then not B.cf[tostring(n)] else B.own and not B.cp[tostring(n)]) :: boolean
		end
		local von = math.max(1, B.stufe - 1)
		for n = B.stufe, 1, -1 do
			if offen("f", n) or offen("p", n) then von = math.min(von, n) end
		end
		-- Weiter zum nächsten Stück erst, wenn im gezeigten nichts mehr offen ist und der eigene Stand schon dahinter liegt
		local ende = (S.passVon or 1) + SCHAU - 1
		if S.passVon and (von > ende or B.stufe > ende and not offen("f", von) and not offen("p", von)) then S.passVon = nil end
		von = math.max(1, math.min(von, P0.stufen - SCHAU, S.passVon or von)) -- beim Abholen rutscht nichts weg, solange das Menü offen ist
		local stufen: { number } = {}
		for n = von, math.min(P0.stufen, von + SCHAU - 1) do table.insert(stufen, n) end
		if stufen[#stufen] ~= P0.stufen then table.insert(stufen, P0.stufen) end
		local rolle = neu("ScrollingFrame", { Name = "PassSchiene", BackgroundColor3 = W.WEISS, BackgroundTransparency = 0.93, BorderSizePixel = 0, LayoutOrder = nr, Size = UDim2.new(1, 0, 0, 204), CanvasSize = UDim2.fromOffset(#stufen * BREIT + 8, 0),
			ScrollBarThickness = 6, ScrollingDirection = Enum.ScrollingDirection.X, ZIndex = 11 }, inhalt)
		rund(rolle, 10)
		-- Linie: gefüllt bis zum eigenen Stand (von Kreis zu Kreis eine Stufe)
		local rest = if B.stufe >= P0.stufen then 0 else (B.tok % P0.punkte) / P0.punkte
		local strecke = neu("Frame", { Name = "Strecke", BackgroundColor3 = W.WEISS, BackgroundTransparency = 0.82, BorderSizePixel = 0, Position = UDim2.fromOffset(4, 95), Size = UDim2.fromOffset(#stufen * BREIT, 6), ZIndex = 12 }, rolle)
		neu("Frame", { Name = "Fuellung", BackgroundColor3 = W.AKZENT, BorderSizePixel = 0, Size = UDim2.new(0, math.clamp((B.stufe - von + 0.5 + rest) * BREIT, 0, #stufen * BREIT), 1, 0), ZIndex = 13 }, strecke)
		local function belohnung(spur: string, n: number, x: number, y: number)
			local l = F.passLohn(spur, n, B.alt, B.s)
			if not l then return end
			if spur == "p" and B.ersatz then l = Verkauf.ohneZufall(l) end -- Käufer, denen Roblox keinen bezahlten Zufall erlaubt: feste Coins statt Kisten
			local bereit = offen(spur, n)
			local geholt = (if spur == "f" then B.cf else B.cp)[tostring(n)] ~= nil
			local zu = spur == "p" and not B.own
			if not geholt then l = F.passGewinn(l, F.passBesitz(p)) end
			local ra: string? = if l.k == "i" then F.teilSelten(l) else nil -- der mythische Skin am Ende, das Teil des Monats
			local farbe = if ra then W.seltenFarbe(ra) elseif l.k == "gem" then W.BLAU elseif l.k == "box" then W.seltenFarbe(F.KISTEN_SELTEN[l.b]) else W.AKZENT
			local b = neu("TextButton", { Name = "Lohn_" .. spur .. n, Text = "", AutoButtonColor = bereit, BackgroundColor3 = if bereit then W.GRUEN else farbe, BackgroundTransparency = if bereit then 0.6 else 0.82, BorderSizePixel = 0, Position = UDim2.fromOffset(x + 4, y), Size = UDim2.fromOffset(BREIT - 8, 80), ZIndex = 12 }, rolle)
			rund(b, 8)
			W.strich(b, if bereit then W.GRUEN else farbe, if bereit then 2.6 else 1.2, if bereit then 0 elseif geholt then 0.75 else 0.45)
			local bild = neu("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 3), Size = UDim2.new(1, -8, 0, 46), ZIndex = 12 }, b)
			if ra then
				if not bereit then b.BackgroundTransparency = 0.5 end
				local rand = b:FindFirstChildOfClass("UIStroke") :: any
				rand.Thickness, rand.Transparency = 2.8, 0
				W.laufrand(rand, ra == "m")
				local st: any = Zier.stueck(F.ZIER_SORTE[l.t], l.i)
				if l.t == "f" then
					W.schuss(bild, st.f, st.art, 12)
				else
					if l.t == "a" then W.licht(bild, st.f, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.96, 1.16), 11, 0.18) end
					Buehne.bild(bild, l.t, l.i, rolle)
				end
				if l.dazu then text(bild, "+" .. K.zahl(l.dazu.v) .. " Coins", UDim2.new(0, 0, 1, -13), UDim2.new(1, 0, 0, 13), 11, W.COIN, 15).Name = "Dazu" end
			elseif l.k == "box" then
				Buehne.bild(bild, "k", Buehne.kistenNr(l.b), rolle)
			else
				W.wert(bild, l.k, 13, 0.8)
			end
			text(b, if l.k == "c" then K.zahl(l.v) .. " Coins" elseif ra then F.teilName(l) else F.lohnText(l), UDim2.fromOffset(3, 48), UDim2.new(1, -6, 0, 15), 13, if l.k == "c" then W.COIN else W.WEISS, 14)
			text(b, if bereit then "Abholen" elseif geholt then "Geholt" elseif zu then "mit Pass+" else "ab Stufe " .. n, UDim2.fromOffset(3, 63), UDim2.new(1, -6, 0, 13), 11, if bereit then W.GRUEN elseif geholt then W.GRUEN:Lerp(W.GRAU, 0.5) else W.GRAU, 14)
			if geholt then neu("UICorner", { CornerRadius = UDim.new(0, 8) }, neu("Frame", { BackgroundColor3 = W.BG, BackgroundTransparency = 0.5, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 13 }, b)) end
			if bereit then
				b.Activated:Connect(function()
					W.klang("kauf")
					K.senden("pass", spur, n)
				end)
			end
		end
		for i, n in stufen do
			local x = 4 + (i - 1) * BREIT
			belohnung("f", n, x, 6)
			belohnung("p", n, x, 110)
			local da = n <= B.stufe
			local k = text(rolle, tostring(n), UDim2.fromOffset(x + BREIT / 2 - 13, 85), UDim2.fromOffset(26, 26), 14, if da then W.WEISS else W.WEISS, 15)
			k.BackgroundTransparency = 0
			k.BackgroundColor3 = if da then W.AKZENT else W.BG2
			k:SetAttribute("Fest", true)
			W.kreis(k)
			W.strich(k, if n == B.stufe + 1 then W.AKZENT else W.GRAU, 1.6, if n == B.stufe + 1 then 0 else 0.5)
		end
		-- Beim Neuzeichnen (nach dem Abholen) bleibt die Schiene, wo man sie hingeschoben hat
		if S.passVon == von then rolle.CanvasPosition = Vector2.new(S.passX, 0) else S.passVon, S.passX = von, 0 end
		rolle:GetPropertyChangedSignal("CanvasPosition"):Connect(function() S.passX = rolle.CanvasPosition.X end)
	end

	-- ---------- Chancen einer Kiste ----------
	function seiten.chancen(nr: number, art: string)
		local p = G.profil
		if not p then return end
		local erste = type(p.st) == "table" and (p.st.kisten or 0) == 0 -- in der allerersten Kiste steckt sicher ein Skin oder Hut
		local c = Z.chancen(art, function(i: number) return p.skins[tostring(i)] == true end, function(i: number) return type(p.huete) == "table" and p.huete[tostring(i)] == true end, if erste then nil else F.zierBesitz(p))
		local tief = if art == "d" then 16 else 0
		local z = K.zeile(nr, 50 + tief)
		z.Name = "Chancen_" .. art
		local pech = (tonumber(p.pech) or 0) >= F.PECH and c.mindestens > 0
		-- Drachentruhe: eine Zeile mehr. Fehlt noch eine mythische Aura, ist sie sicher, sonst gibt es den Ersatz
		if art == "d" then
			text(z, if #F.mythischFehlt(F.zierBesitz(p)) > 0 then "Eine mythische Aura ist sicher dabei." else F.DRACHE.ersatz .. " Juwelen statt einer mythischen Aura", UDim2.fromOffset(12, 3), UDim2.new(1, -24, 0, 15), 12, W.seltenFarbe("m"):Lerp(W.WEISS, 0.45), 13, true) -- heller als das reine Rot: so kleine Schrift wäre auf dem dunklen Grund kaum zu lesen
		end
		text(z, if c.sicher then "Ein legendäres Teil ist sicher. Jedes weitere Teil ist zu:"
			elseif erste then "In deiner ersten Kiste steckt sicher ein Skin oder Hut."
			elseif pech then "Pech-Schutz: In der nächsten Kiste steckt sicher ein Teil, und zwar zu:"
			elseif art == "d" and c.mindestens <= 0 then "Sonst nur Coins, Pass-Punkte und Juwelen."
			else "Mindestens ein Teil: " .. Z.prozent(c.mindestens) .. "   ·   Ist eines drin, dann zu:", UDim2.fromOffset(12, 3 + tief), UDim2.new(1, -24, 0, 15), 12, W.GRAU, 13, true)
		for n, ra in Z.FOLGE do
			local v = c.teil[ra]
			local farbe = W.seltenFarbe(ra)
			local f = neu("Frame", { Name = "Chance_" .. ra, BackgroundColor3 = farbe, BackgroundTransparency = if v > 0 then 0.72 else 0.92, BorderSizePixel = 0, Position = UDim2.new((n - 1) / 5, if n == 1 then 12 else 6, 0, 20 + tief), Size = UDim2.new(0.2, -10, 0, 25), ZIndex = 12 }, z)
			f:SetAttribute("Prozent", v)
			rund(f, 5)
			W.strich(f, farbe, 1.2, if v > 0 then 0.2 else 0.7)
			text(f, W.seltenName(ra) .. "  " .. Z.prozent(v), UDim2.fromOffset(4, 2), UDim2.new(1, -8, 1, -4), 13, if v > 0 then W.WEISS else W.GRAU, 13)
		end
	end

	-- Vor jedem Neuzeichnen: Fläche links nur auf Start, Arsenal und Skins; sonst gehört die ganze Breite der Liste
	function seiten.vorher(reiter: string)
		if reiter ~= "pass" then S.passVon = nil end -- beim nächsten Öffnen beginnt die Pass-Leiste wieder beim ersten Offenen
		Buehne.retten()
		if zielKasten then zielKasten.Parent = nil end -- die Bühne des Pass-Ziels überlebt das Neuzeichnen
		local lage = if G.stand then G.stand.phase else nil
		local mit = MIT[reiter] == true and G.profil ~= nil and not (reiter == "spielen" and lage ~= "pause") -- im Match zählt dort nur der Weg zurück
		tafel.Visible = mit
		-- Reiter oder „Zurück“ oben: Die Seite beginnt dann ein Stück tiefer
		local tief = if umschalterZeigen(reiter) then K.kopfHoch() else 0
		if reiter ~= "schuesse" and reiter ~= "effekte" then schauWeg() end
		if reiter ~= "skins" then S.bereich = "skins" end -- beim nächsten Mal beginnt die Seite wieder oben bei den Skins
		tafel.Position, tafel.Size = UDim2.fromOffset(3, tief + 3), UDim2.new(0.36, -6, 1, -tief - 6)
		inhalt.Position = if mit then UDim2.new(0.36, if Hud.klein then 2 else 6, 0, tief) else UDim2.fromOffset(0, tief)
		inhalt.Size = if mit then UDim2.new(0.64, if Hud.klein then -2 else -6, 1, -tief) else UDim2.new(1, 0, 1, -tief)
		if not mit then buehne.setze("", 0) end
		if mit and reiter == "spielen" then startInfo(G.profil) end
	end
	function seiten.zu()
		S.waffe, S.skin, S.hut, S.lack = nil, nil, nil, nil
		table.clear(S.zier)
		schauWeg()
		S.passVon = nil
		buehne.setze("", 0)
		if zielKasten then
			zielKasten:Destroy()
			zielKasten, zielBuehne = nil, nil
		end
		Buehne.abraeumen()
	end
	seiten.buehne = buehne
	seiten.tafel = tafel
	-- für die Laden-Seite (Laden.luau)
	seiten.kasten, seiten.infoNeu = kasten, infoNeu
	function seiten.randfarbe(farbe: Color3)
		tafelRand.Color, tafelRand.Thickness, tafelRand.Transparency = farbe, 2.4, 0
		tafel.BackgroundColor3, tafel.BackgroundTransparency = farbe, 0.8
	end
	return seiten
end

return S
