--!strict
-- Menüseiten mit Bildern: feste 3D-Bühne links (eigener Roboter bzw. Waffe mit Vergleichsbalken), rechts Kacheln für Waffen, Skins und
-- Hüte, dazu die Ziel-Leiste „Als Nächstes“ und die Chancen der Kisten. Gekauft wird erst mit dem Knopf unter der Vorschau.
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local R = require(RS.Shared.Regeln)
local F = require(RS.Shared.Fortschritt)
local MD: any = require(RS.Shared.ModellDaten)
local PD: any = require(RS.Shared.PerkDaten)
local Z = require(RS.Shared.Ziele)
local Bau = require(RS.Shared.Bau)
local W = require(script.Parent.Werk)
local Buehne = require(script.Parent.Buehne)
local neu, rund, text = W.neu, W.rund, W.text

local S = {}
S.waffe = nil :: number? -- gerade angesehen (nil = das Ausgerüstete)
S.skin = nil :: number?
S.hut = nil :: number?
S.zuletzt = "s"
S.passVon = nil :: number?
S.passX = 0

-- K: Bausteine des Menüs aus Gui.luau
export type Kasten = {
	G: any, menu: any, inhalt: any, senden: (...any) -> (), knopf: (Instance, string, Color3?, () -> ()) -> TextButton,
	eintrag: (number, string, string, string?, Color3?, (() -> ())?, Color3?) -> Frame, ueberschrift: (number, string) -> TextLabel, absatz: (number, string, Color3?) -> TextLabel,
	zeile: (number, number?) -> Frame, zahl: (number) -> string,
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
	local tafel = neu("Frame", { Name = "Vorschau", BackgroundColor3 = W.BG2, BackgroundTransparency = 0.35, BorderSizePixel = 0, Position = UDim2.fromOffset(16, 96), Size = UDim2.new(0.36, -20, 1, -112), Visible = false, ZIndex = 11 }, K.menu)
	rund(tafel, 10)
	W.strich(tafel, W.BLAU, 1.2, 0.6)
	neu("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(120, 150, 210), Color3.fromRGB(255, 255, 255)), Rotation = 90 }, tafel)
	local kasten = neu("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -90), ZIndex = 12 }, tafel)
	local buehne = Buehne.buehne(kasten, 12)
	local info: any = nil
	local MIT: { [string]: boolean } = { spielen = true, arsenal = true, skins = true }

	local function infoNeu(hoch: number): any
		if info then info:Destroy() end
		info = neu("Frame", { Name = "Info", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -6), Size = UDim2.new(1, -16, 0, hoch), ZIndex = 13 }, tafel)
		kasten.Size = UDim2.new(1, 0, 1, -hoch - 8)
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
	type Kachel = { name: string, art: string, i: number, farbe: Color3, unten: string, untenFarbe: Color3, gewaehlt: boolean, zu: boolean?, ausgeruestet: boolean?, klick: () -> () }
	local function kachel(eltern: Instance, nr: number, o: Kachel): any
		local b = neu("TextButton", { Name = "Kachel", Text = "", BackgroundColor3 = o.farbe:Lerp(W.BG, 0.78), BorderSizePixel = 0, LayoutOrder = nr, AutoButtonColor = true, ZIndex = 12 }, eltern)
		rund(b, 8)
		local rand = W.strich(b, if o.gewaehlt then W.WEISS else o.farbe, if o.gewaehlt then 3 else 1.6, if o.gewaehlt then 0 else 0.25)
		rand.Name = "Rand"
		local bild = neu("Frame", { Name = "Bild", BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -38), ZIndex = 12 }, b)
		if o.i >= 0 then
			Buehne.bild(bild, o.art, o.i, inhalt)
		else
			text(bild, "×", UDim2.fromScale(0.2, 0.15), UDim2.fromScale(0.6, 0.7), 44, W.GRAU, 13):SetAttribute("Fest", true)
		end
		if o.zu then
			neu("Frame", { BackgroundColor3 = W.BG, BackgroundTransparency = 0.45, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 14 }, bild)
			text(bild, "🔒", UDim2.fromScale(0.3, 0.25), UDim2.fromScale(0.4, 0.5), 30, W.WEISS, 15):SetAttribute("Fest", true)
		end
		if o.ausgeruestet then
			local h = text(b, "✓", UDim2.new(1, -24, 0, 4), UDim2.fromOffset(20, 20), 15, W.BG, 16)
			h.BackgroundTransparency = 0
			h.BackgroundColor3 = W.GRUEN
			h:SetAttribute("Fest", true)
			W.kreis(h)
		end
		text(b, o.name, UDim2.new(0, 4, 1, -36), UDim2.new(1, -8, 0, 17), 14, W.WEISS, 13)
		text(b, o.unten, UDim2.new(0, 4, 1, -19), UDim2.new(1, -8, 0, 15), 12, o.untenFarbe, 13)
		b.Activated:Connect(function()
			W.klang("klick")
			for _, k in eltern:GetChildren() do
				local r = k.Name == "Kachel" and k:FindFirstChild("Rand") :: any
				if r then
					local ja = k == b
					r.Color = if ja then W.WEISS else (k:GetAttribute("Farbe") or W.GRAU)
					r.Thickness = if ja then 3 else 1.6
					r.Transparency = if ja then 0 else 0.25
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
		neu("UIGridLayout", { CellSize = UDim2.new(0.25, -8, 0, hoch or 108), CellPadding = UDim2.fromOffset(7, 7), SortOrder = Enum.SortOrder.LayoutOrder }, g)
		return g
	end

	-- ---------- Arsenal ----------
	local function waffenInfo(p: any)
		local an = p.wp[1]
		local wi = S.waffe or an
		local x = D.WAFFEN[wi]
		buehne.setze("w", wi)
		local f = infoNeu(142)
		text(f, x.n, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 20), 18, W.GELB, 13)
		local jetzt = R.waffe(an, { p.wp[2], p.wp[3], p.wp[4], p.wp[5] }, p.wp[6], p.wp[7])
		-- Vorschau ohne Aufsätze (die gehören zur einzelnen Waffe), mit derselben Weste – so ist das Tempo vergleichbar
		local neuW = if wi == an then jetzt else R.waffe(wi, nil, p.wp[6], p.wp[7])
		local hoch = maxWerte()
		for n, w in WERTE do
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
			infoKnopf("Ausrüsten", W.GELB, function()
				W.klang("klick")
				S.waffe = nil
				K.senden("waffeNehmen", wi)
			end)
		elseif Z.gesamt(p) < x.lv then
			infoKnopf("ab Level " .. x.lv .. " – noch " .. K.zahl(math.max(0, Z.xpFuer(x.lv) - (tonumber(p.xp) or 0))) .. " XP", W.BG, nil)
		else
			infoKnopf(K.zahl(x.p) .. " Coins", if p.coins >= x.p then W.GELB else W.BG, function()
				W.klang(if p.coins >= x.p then "kauf" else "klick")
				if p.coins >= x.p then S.waffe = nil end
				K.senden("waffeKaufen", wi)
			end)
		end
	end
	local seiten: any = {}
	function seiten.arsenal()
		local p = G.profil
		if not p then return end
		local wi, gl = p.wp[1], Z.gesamt(p)
		local Wa = D.WAFFEN[wi]
		waffenInfo(p)
		K.ueberschrift(1, "Waffen – antippen zum Ansehen und Vergleichen")
		local g = gitter(2)
		for i, x in D.WAFFEN do
			if not x.gg then
				local hat, zu = p.wf[x.id] == true, gl < x.lv
				kachel(g, i, { name = x.n, art = "w", i = i, farbe = if hat then W.GRUEN elseif zu then W.GRAU else W.GELB, gewaehlt = i == (S.waffe or wi), zu = zu and not hat, ausgeruestet = i == wi,
					unten = if i == wi then "Ausgerüstet" elseif hat then "gehört dir" elseif zu then "ab Level " .. x.lv else K.zahl(x.p) .. " Coins",
					untenFarbe = if hat then W.GRUEN elseif zu then W.GRAU else W.GELB, klick = function()
						S.waffe = i
						if G.profil then waffenInfo(G.profil) end
					end })
			end
		end
		local nr = 2
		if Wa.m ~= "blaster" then
			for pn, platz in D.AUFSATZ_PLATZ do
				nr += 1
				K.ueberschrift(nr, D.AUFSATZ_NAME[platz] .. " für " .. Wa.n)
				for st0, a in D.AUFSATZ[platz] do
					local stufe = st0 - 1
					nr += 1
					local hat = stufe == 0 or (p.auf[Wa.id] and p.auf[Wa.id][platz] and p.auf[Wa.id][platz][tostring(stufe)])
					local function los() K.senden("aufsatz", pn, stufe) end
					if p.wp[pn + 1] == stufe then
						K.eintrag(nr, a.n, a.d, "Angelegt", W.GRUEN, nil)
					elseif hat then
						K.eintrag(nr, a.n, a.d, "Anlegen", W.BG, los)
					elseif gl < (a.lv or 0) then
						K.eintrag(nr, a.n, a.d, "ab Level " .. a.lv, W.BG, nil)
					else
						K.eintrag(nr, a.n, a.d, K.zahl(R.aufsatzPreis(wi, platz, stufe)) .. " Coins", W.GELB, los)
					end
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
				local function los() K.senden(art[3], stufe) end
				if p.wp[art[4]] == stufe then
					K.eintrag(nr, v.n, v.d, "Angelegt", W.GRUEN, nil)
				elseif hat then
					K.eintrag(nr, v.n, v.d, "Anlegen", W.BG, los)
				elseif gl < (v.lv or 0) then
					K.eintrag(nr, v.n, v.d, "ab Level " .. v.lv, W.BG, nil)
				else
					K.eintrag(nr, v.n, v.d, K.zahl(v.p) .. " Coins", W.GELB, los)
				end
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
	local function skinInfo(p: any)
		local si, hi = S.skin or p.skin or 0, S.hut or p.hut or 0
		buehne.setze("r", 0, { skin = si, hut = hi, waffe = p.wp[1], nah = S.zuletzt == "h" }) -- Hut angetippt: nah an den Kopf
		local f = infoNeu(82)
		local istHut = S.zuletzt == "h"
		local s = D.SKINS[si + 1]
		local h = MD.HUETE[hi]
		local ra: string? = if istHut then MD.HUT_SELTEN[hi] else F.skinSelten(si)
		if not istHut and s.bp then ra = "l" end
		local selten = ra and PD.SELTEN[ra]
		text(f, if istHut then (if h then "Hut „" .. h.n .. "“" else "Hut abnehmen") else "Skin „" .. s.n .. "“", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 22), 18, W.WEISS, 13)
		text(f, if not istHut and s.bp then "Prestige " .. prestigeNr(si) elseif selten then selten.n else "Start", UDim2.fromOffset(0, 23), UDim2.new(1, 0, 0, 17), 14, if selten then Bau.farbe(selten.farbe) else W.GRAU, 13)
		if istHut then
			local hat = hi == 0 or (type(p.huete) == "table" and p.huete[tostring(hi)] == true)
			if (p.hut or 0) == hi then
				infoKnopf("Ausgewählt", W.GRUEN, nil)
			else
				local preis = if hat then 0 else MD.HUT_PREIS[hi]
				infoKnopf(if hat then (if hi == 0 then "Hut abnehmen" else "Anlegen") else K.zahl(preis) .. " Coins", if p.coins >= preis then W.GELB else W.BG, function()
					W.klang(if hat then "klick" else "kauf")
					K.senden("hut", hi)
				end)
			end
		else
			local hat = p.skins[tostring(si)] == true
			if p.skin == si then
				infoKnopf("Ausgewählt", W.GRUEN, nil)
			elseif s.bp and not hat then
				infoKnopf("Nur als Belohnung für Prestige " .. prestigeNr(si), W.BG, nil)
			else
				local preis = if hat then 0 else F.skinPreis(si)
				infoKnopf(if hat then "Anlegen" else K.zahl(preis) .. " Coins", if p.coins >= preis then W.GELB else W.BG, function()
					W.klang(if hat then "klick" else "kauf")
					K.senden("skin", si)
				end)
			end
		end
	end
	function seiten.skins()
		local p = G.profil
		if not p then return end
		skinInfo(p)
		K.ueberschrift(1, "Roboter-Skins – antippen zum Anprobieren")
		local g = gitter(2)
		for i0, s in D.SKINS do
			local i = i0 - 1
			local ra = F.skinSelten(i)
			local hat = p.skins[tostring(i)] == true
			-- Reihenfolge: nach Preis (häufig → legendär), Prestige-Skins am Ende
			kachel(g, if s.bp then 900000 + i else F.skinPreis(i) * 10 + i0, { name = s.n, art = "s", i = i, farbe = if s.bp then W.seltenFarbe("l") else W.seltenFarbe(ra), gewaehlt = i == (S.skin or p.skin), zu = s.bp and not hat, ausgeruestet = p.skin == i,
				unten = if p.skin == i then "Ausgewählt" elseif hat then "gehört dir" elseif s.bp then "Prestige " .. prestigeNr(i) else K.zahl(F.skinPreis(i)) .. " Coins",
				untenFarbe = if hat then W.GRUEN elseif s.bp then W.GRAU else W.GELB, klick = function()
					S.skin, S.zuletzt = i, "s"
					if G.profil then skinInfo(G.profil) end
				end })
		end
		K.ueberschrift(3, "Hüte – die anderen sehen sie im Match")
		local g2 = gitter(4, 128)
		local hut = p.hut or 0
		kachel(g2, 0, { name = "Ohne Hut", art = "h", i = -1, farbe = W.GRAU, gewaehlt = (S.hut or hut) == 0, ausgeruestet = hut == 0, unten = if hut == 0 then "Ausgewählt" else "Hut abnehmen", untenFarbe = W.GRAU, klick = function()
			S.hut, S.zuletzt = 0, "h"
			if G.profil then skinInfo(G.profil) end
		end })
		for i, h in MD.HUETE do
			local hat = type(p.huete) == "table" and p.huete[tostring(i)] == true
			kachel(g2, MD.HUT_PREIS[i] * 10 + i, { name = h.n, art = "h", i = i, farbe = W.seltenFarbe(MD.HUT_SELTEN[i]), gewaehlt = i == (S.hut or hut), ausgeruestet = hut == i,
				unten = if hut == i then "Ausgewählt" elseif hat then "gehört dir" else K.zahl(MD.HUT_PREIS[i]) .. " Coins", untenFarbe = if hat then W.GRUEN else W.GELB, klick = function()
					S.hut, S.zuletzt = i, "h"
					if G.profil then skinInfo(G.profil) end
				end })
		end
		K.absatz(5, "Skins und Hüte stecken auch in den Kisten. Im Team-Deathmatch trägt jeder zusätzlich seine Teamfarbe.")
	end

	-- ---------- Start: eigener Roboter mit Level und Rang, „Als Nächstes“ ----------
	local function startInfo(p: any)
		buehne.setze("r", 0, { skin = p.skin or 0, hut = p.hut or 0, waffe = p.wp[1] })
		local f = infoNeu(74)
		text(f, "Level " .. p.level, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 24), 22, W.GELB, 13)
		text(f, tostring(p.rang), UDim2.fromOffset(0, 24), UDim2.new(1, 0, 0, 16), 14, Bau.farbe(p.rangFarbe), 13)
		W.balken(f, UDim2.fromOffset(0, 44), UDim2.new(1, 0, 0, 10), if p.need > 0 then p.cur / p.need else 1, W.GELB, 13)
		text(f, if p.need > 0 then K.zahl(p.cur) .. " / " .. K.zahl(p.need) .. " XP" else "Höchstes Level", UDim2.fromOffset(0, 56), UDim2.new(1, 0, 0, 16), 12, W.WEISS, 13)
	end
	-- Drei Karten nebeneinander: nächste Freischaltung, naheste Aufgabe, was bereitliegt (oder der nächste Kauf)
	function seiten.ziele(nr: number)
		local p = G.profil
		if not p then return end
		local reihe = neu("Frame", { Name = "Ziele", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 84), LayoutOrder = nr, ZIndex = 12 }, inhalt)
		neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, reihe)
		local function karte(n: number, kopf: string, z: any, farbe: Color3, ziel: string, bild: { any }?)
			local b = neu("TextButton", { Name = "Ziel" .. n, Text = "", BackgroundColor3 = farbe:Lerp(W.BG2, 0.8), BorderSizePixel = 0, Size = UDim2.new(1 / 3, -4, 1, 0), LayoutOrder = n, ZIndex = 12 }, reihe)
			rund(b, 8)
			W.strich(b, farbe, if z.jetzt then 2.4 else 1.2, if z.jetzt then 0 else 0.5)
			local breit = if bild then -58 else -12
			if bild then Buehne.bild(neu("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 14), Size = UDim2.fromOffset(52, 46), ZIndex = 12 }, b), bild[1], bild[2], inhalt) end
			text(b, kopf, UDim2.fromOffset(6, 3), UDim2.new(1, -12, 0, 14), 12, farbe, 13, true)
			text(b, z.titel, UDim2.fromOffset(6, 18), UDim2.new(1, breit, 0, 28), 14, W.WEISS, 13, true)
			text(b, z.text, UDim2.fromOffset(6, 47), UDim2.new(1, breit, 0, 22), 12, W.GRAU, 13, true)
			W.balken(b, UDim2.new(0, 6, 1, -11), UDim2.new(1, -12, 0, 6), z.anteil, farbe, 13)
			b.Activated:Connect(function()
				W.klang("klick")
				G.menu(true, ziel)
			end)
		end
		local frei = Z.freischaltung(p)
		if frei then karte(1, "Als Nächstes", frei, W.GELB, if frei.art == "prestige" then "fortschritt" else "arsenal", if frei.art == "w" then { "w", frei.i } else nil) end
		local a = Z.aufgabe(p)
		if a then karte(2, if a.art == "woche" then "Wochenaufgabe" elseif a.art == "kurz" then "Kurz-Aufgabe" else "Tagesaufgabe", a, W.BLAU, "aufgaben") end
		local da = Z.bereit(p)
		local kauf = Z.kauf(p)
		if da.alle > 0 then
			local was: { string } = {}
			if da.geschenk then table.insert(was, "Tagesgeschenk") end
			if da.kisten > 0 then table.insert(was, "Kisten: " .. da.kisten) end
			if da.pass > 0 then table.insert(was, "Blech-Pass: " .. da.pass) end
			if da.sammler then table.insert(was, "Sammler-Belohnung") end
			local nurPass = da.pass > 0 and da.pass == da.alle
			karte(3, "Liegt für dich bereit", { titel = was[1], text = table.concat(was, "  ·  ", 2), anteil = 1, jetzt = true }, W.GRUEN, if nurPass then "pass" else "kisten", if nurPass then nil else { "k", 1 })
		elseif kauf then
			karte(3, "Dein nächster Kauf", kauf, W.GRUEN, "arsenal", if kauf.art == "w" then { "w", kauf.i } else nil)
		end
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
		local rolle = neu("ScrollingFrame", { Name = "PassSchiene", BackgroundColor3 = W.BG2, BackgroundTransparency = 0.5, BorderSizePixel = 0, LayoutOrder = nr, Size = UDim2.new(1, 0, 0, 204), CanvasSize = UDim2.fromOffset(#stufen * BREIT + 8, 0),
			ScrollBarThickness = 6, ScrollingDirection = Enum.ScrollingDirection.X, ZIndex = 11 }, inhalt)
		rund(rolle, 10)
		-- Linie: gefüllt bis zum eigenen Stand (von Kreis zu Kreis eine Stufe)
		local rest = if B.stufe >= P0.stufen then 0 else (B.tok % P0.punkte) / P0.punkte
		local strecke = neu("Frame", { Name = "Strecke", BackgroundColor3 = W.BG, BorderSizePixel = 0, Position = UDim2.fromOffset(4, 95), Size = UDim2.fromOffset(#stufen * BREIT, 6), ZIndex = 12 }, rolle)
		neu("Frame", { Name = "Fuellung", BackgroundColor3 = W.GELB, BorderSizePixel = 0, Size = UDim2.new(0, math.clamp((B.stufe - von + 0.5 + rest) * BREIT, 0, #stufen * BREIT), 1, 0), ZIndex = 13 }, strecke)
		local function belohnung(spur: string, n: number, x: number, y: number)
			local l = F.passLohn(spur, n)
			if not l then return end
			local bereit = offen(spur, n)
			local geholt = (if spur == "f" then B.cf else B.cp)[tostring(n)] ~= nil
			local zu = spur == "p" and not B.own
			local farbe = if l.k == "gem" then W.BLAU elseif l.k == "box" then W.seltenFarbe("e") else W.GELB
			local b = neu("TextButton", { Name = "Lohn_" .. spur .. n, Text = "", AutoButtonColor = bereit, BackgroundColor3 = if bereit then W.GRUEN:Lerp(W.BG, 0.6) else farbe:Lerp(W.BG, 0.82), BorderSizePixel = 0, Position = UDim2.fromOffset(x + 4, y), Size = UDim2.fromOffset(BREIT - 8, 80), ZIndex = 12 }, rolle)
			rund(b, 8)
			W.strich(b, if bereit then W.GRUEN else farbe, if bereit then 2.6 else 1.2, if bereit then 0 elseif geholt then 0.75 else 0.45)
			local bild = neu("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 3), Size = UDim2.new(1, -8, 0, 46), ZIndex = 12 }, b)
			if l.k == "box" then
				Buehne.bild(bild, "k", Buehne.kistenNr(l.b), rolle)
			else
				text(bild, if l.k == "gem" then "◆" else "●", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 40, farbe, 13):SetAttribute("Fest", true)
			end
			text(b, if l.k == "c" then K.zahl(l.v) .. " Coins" else F.lohnText(l), UDim2.fromOffset(3, 48), UDim2.new(1, -6, 0, 15), 13, W.WEISS, 14)
			text(b, if bereit then "Abholen" elseif geholt then "✓ geholt" elseif zu then "mit Pass+" else "ab Stufe " .. n, UDim2.fromOffset(3, 63), UDim2.new(1, -6, 0, 13), 11, if bereit then W.GRUEN elseif geholt then W.GRUEN:Lerp(W.GRAU, 0.5) else W.GRAU, 14)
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
			local k = text(rolle, tostring(n), UDim2.fromOffset(x + BREIT / 2 - 13, 85), UDim2.fromOffset(26, 26), 14, if da then W.BG else W.WEISS, 15)
			k.BackgroundTransparency = 0
			k.BackgroundColor3 = if da then W.GELB else W.BG2
			k:SetAttribute("Fest", true)
			W.kreis(k)
			W.strich(k, if n == B.stufe + 1 then W.GELB else W.GRAU, 1.6, if n == B.stufe + 1 then 0 else 0.5)
		end
		-- Beim Neuzeichnen (nach dem Abholen) bleibt die Schiene, wo man sie hingeschoben hat
		if S.passVon == von then rolle.CanvasPosition = Vector2.new(S.passX, 0) else S.passVon, S.passX = von, 0 end
		rolle:GetPropertyChangedSignal("CanvasPosition"):Connect(function() S.passX = rolle.CanvasPosition.X end)
	end

	-- ---------- Chancen einer Kiste ----------
	function seiten.chancen(nr: number, art: string)
		local p = G.profil
		if not p then return end
		local c = Z.chancen(art, function(i: number) return p.skins[tostring(i)] == true end, function(i: number) return type(p.huete) == "table" and p.huete[tostring(i)] == true end)
		local z = K.zeile(nr, 50)
		z.Name = "Chancen_" .. art
		text(z, if c.sicher then "Ein legendäres Teil ist sicher. Jedes weitere Teil ist zu:"
			else "Mindestens ein Skin oder Hut: " .. Z.prozent(c.mindestens) .. "   ·   Ist einer drin, dann zu:", UDim2.fromOffset(12, 3), UDim2.new(1, -24, 0, 15), 12, W.GRAU, 13, true)
		for n, ra in Z.FOLGE do
			local v = c.teil[ra]
			local farbe = W.seltenFarbe(ra)
			local f = neu("Frame", { Name = "Chance_" .. ra, BackgroundColor3 = farbe, BackgroundTransparency = if v > 0 then 0.72 else 0.92, BorderSizePixel = 0, Position = UDim2.new((n - 1) / 5, if n == 1 then 12 else 6, 0, 20), Size = UDim2.new(0.2, -10, 0, 25), ZIndex = 12 }, z)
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
		local mit = MIT[reiter] == true and G.profil ~= nil
		tafel.Visible = mit
		inhalt.Position = if mit then UDim2.new(0.36, 4, 0, 96) else UDim2.fromOffset(16, 96)
		inhalt.Size = if mit then UDim2.new(0.64, -20, 1, -112) else UDim2.new(1, -32, 1, -112)
		if not mit then buehne.setze("", 0) end
		if mit and reiter == "spielen" then startInfo(G.profil) end
	end
	function seiten.zu()
		S.waffe, S.skin, S.hut = nil, nil, nil
		S.passVon = nil
		buehne.setze("", 0)
		Buehne.abraeumen()
	end
	seiten.buehne = buehne
	seiten.tafel = tafel
	return seiten
end

return S
