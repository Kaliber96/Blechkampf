-- Rechnung zur Fortschritt-Schleife: Wie lange dauert es bis zur nächsten Belohnung? Gerechnet wird mit der echten Abrechnung des Servers
-- (Spielstand.abrechnen und dieselben Aktionen wie im Menü) – nur die Leistung je Match ist angenommen (Tabelle SPIELER).
-- Aufruf:  DATEI=tools/fortschritt-rechnen.luau LUAU=/pfad/zu/luau sh tests/spielstand.sh        (SAAT=<Zahl> für anderen Zufall)
local F, R, D = geladen["shared/Fortschritt"], geladen["shared/Regeln"], geladen["shared/Daten"]
local FD, MD = F.D, F.MD
local TAG = 86400
-- Annahmen: ein Match dauert 5 Minuten, dazu 12 s Ende und 22 s Pause. Gespielt wird allein gegen Bots (halbe Coins), wie am Anfang üblich.
local MATCH_SEK, UM_SEK = 300, 334
local SPIELER = {
	{ n = "Neuling", k = 5, hs = 1, d = 650, bs = 2, tode = 7, sieg = 8, zmk = 75, zmr = 8 }, -- gewinnt jedes 8. Match
	{ n = "Normal", k = 9, hs = 2, d = 1150, bs = 3, tode = 5, sieg = 4, zmk = 110, zmr = 11 },
}
-- zmk, zmr: Zombies und Wellen in fünf Minuten, gemessen mit einem künstlichen Spieler am echten Server
local LAEUFE = 20
local AM_TAG = 60 * 60 -- so lange wird am Tag gespielt
local MODI = { "dm", "tdm", "gg", "bz", "dm", "kl", "zm" }

local function anzahl(t: any): number
	local n = 0
	for _ in t do n += 1 end
	return n
end
-- Was der Spieler besitzt oder geschafft hat (Zuwachs = Belohnung)
local function bild(sp: any, p: any): any
	return {
		level = R.level(p.xp), waffe = anzahl(p.wf), schutz = anzahl(p.weste) + anzahl(p.helm), teil = anzahl(p.skins) + anzahl(p.huete), erfolg = anzahl(p.ach),
		rang = F.rangNr(Spielstand.level(sp)), lack = if p.mw then F.meisterSumme(p.mw) else 0, kisten = p.st.kisten,
	}
end
local GROSS = { "waffe", "schutz", "teil", "rang", "lack" } -- etwas Neues, das man sieht oder benutzt

local function mensch(nr: number, art: any, stunden: number): any
	local s = M.spieler("Rechner" .. nr, 500000 + nr)
	game:GetService("Players").PlayerAdded:Fire(s)
	M.lauf(0.06)
	local p = Spielstand.von(s)
	local erg: any = { ereignis = {}, coins = {}, frei = {}, kauf = {}, kiste = 0, leer = 0, reihe = 0, laengste = 0, verdient = 0 }
	local zeit, tagStart, m = 0, M.zeitPlus or 0, 0
	local tagNr = 0
	local vor = bild(s, p)
	local function schauen()
		local jetzt = bild(s, p)
		for k, v in jetzt do
			if v > vor[k] then table.insert(erg.ereignis, { t = zeit, was = k, n = v - vor[k] }) end
		end
		vor = jetzt
	end
	local function kisten()
		for _, a in F.KISTEN_ARTEN do
			while p.boxes[a] > 0 do
				local n0 = anzahl(p.skins) + anzahl(p.huete)
				Spielstand.aktion(s, "kiste", a)
				erg.kiste += 1
				if anzahl(p.skins) + anzahl(p.huete) == n0 then
					erg.leer += 1
					erg.reihe += 1
					erg.laengste = math.max(erg.laengste, erg.reihe)
				else
					erg.reihe = 0
				end
			end
		end
	end
	local function menue()
		Spielstand.aktion(s, "geschenk")
		Spielstand.aktion(s, "pass", "f", 0)
		kisten()
		Spielstand.aktion(s, "sammler")
		if p.skin == 0 and p.coins >= 150 then Spielstand.aktion(s, "skin", 1) end
		kisten()
		-- Kaufen: die nächste offene Waffe, sobald die Coins reichen
		for i, w in D.WAFFEN do
			if not w.gg and not p.wf[w.id] then
				if Spielstand.level(s) >= w.lv and not erg.frei[w.id] then erg.frei[w.id] = zeit end
				if Spielstand.level(s) >= w.lv and p.coins >= w.p then
					Spielstand.aktion(s, "waffeKaufen", i)
					erg.kauf[w.id] = zeit
				end
				if not erg.kauf[w.id] then break end
			end
		end
		for i, w in D.WAFFEN do
			if not w.gg and Spielstand.level(s) >= w.lv and not erg.frei[w.id] then erg.frei[w.id] = zeit end
		end
		schauen()
	end
	Spielstand.ereignis(s, "stimme")
	menue()
	while zeit < stunden * 3600 do
		m += 1
		zeit += UM_SEK
		if math.floor(zeit / AM_TAG) > tagNr then
			tagNr += 1
			M.zeitPlus = tagStart + tagNr * TAG
		end
		local modus = MODI[(m - 1) % #MODI + 1]
		local streuung = 0.6 + math.random() * 0.8
		local zm = modus == "zm"
		local k = math.max(1, math.floor((if zm then art.zmk else art.k) * streuung + 0.5))
		local sieg = not zm and m % art.sieg == 0
		-- eigene Waffe in Deathmatch, Team-Deathmatch und Zombies, sonst gemischt (Gun Game, Blitz) bzw. Blaster (Klassik)
		local wk: any = {}
		if modus == "gg" or modus == "bz" then
			for _ = 1, k do
				local id = D.WAFFEN[math.random(2, 9)].id
				wk[id] = (wk[id] or 0) + 1
			end
		else
			wk[if modus == "kl" then "blaster" else D.WAFFEN[p.wp[1]].id] = k
		end
		local vorCoins = p.coins
		Spielstand.abrechnen(s, { modus = modus, k = k, d = math.floor(art.d * streuung), hs = math.floor(art.hs * streuung + 0.5), bs = art.bs, t = MATCH_SEK, tode = art.tode, sieg = sieg, online = false,
			r = if zm then math.floor(art.zmr * streuung + 0.5) elseif modus == "kl" then 1 else 0, jeWaffe = wk })
		erg.verdient += p.coins - vorCoins
		menue()
	end
	erg.matches, erg.p = m, p
	erg.level = R.level(p.xp)
	game:GetService("Players").PlayerRemoving:Fire(s)
	s.Parent = nil
	M.lauf(0.06)
	M.zeitPlus = tagStart
	return erg
end

local function min(sek: number): string
	return if sek >= 5400 then string.format("%.1f h", sek / 3600) else string.format("%.0f min", sek / 60)
end
local function median(l: { number }): number
	table.sort(l)
	return l[math.ceil(#l / 2)] or 0 / 0
end
print("")
print("===== Fortschritt-Schleife: " .. LAEUFE .. " gedachte Spieler je Zeile, " .. min(AM_TAG) .. " Spielzeit am Tag, Match " .. min(MATCH_SEK) .. " =====")
local nr = 0
for _, art in SPIELER do
	local alle = {}
	for _ = 1, LAEUFE do
		nr += 1
		table.insert(alle, mensch(nr, art, 10))
	end
	print("")
	print("--- " .. art.n .. ": " .. art.k .. " Abschüsse je Match, gewinnt jedes " .. art.sieg .. ". ---")
	for _, ab in { { 0, 10 }, { 10, 60 }, { 60, 300 }, { 300, 600 } } do
		local gesamt, gross, luecke, zahl = 0, 0, {}, {}
		for _, e in alle do
			local letzte, l = ab[1] * 60, 0
			for _, x in e.ereignis do
				if x.t >= ab[1] * 60 and x.t < ab[2] * 60 then
					gesamt += 1
					zahl[x.was] = (zahl[x.was] or 0) + x.n
					if table.find(GROSS, x.was) then
						gross += 1
						l = math.max(l, x.t - letzte)
						letzte = x.t
					end
				end
			end
			table.insert(luecke, math.max(l, ab[2] * 60 - letzte))
		end
		local teile = {}
		for _, k in { "level", "rang", "waffe", "schutz", "teil", "lack", "erfolg", "kisten" } do table.insert(teile, k .. " " .. string.format("%.1f", (zahl[k] or 0) / LAEUFE)) end
		local dauer = ab[2] - ab[1]
		print(string.format("Minute %3d–%3d: etwas Neues alle %5.1f min, längste Zeit ohne Neues (Median) %s   |  %s", ab[1], ab[2], dauer / math.max(0.01, gross / LAEUFE), min(median(luecke)), table.concat(teile, " · ")))
	end
	local z = {}
	for _, w in D.WAFFEN do
		if not w.gg and w.p > 0 then
			local a, b, na, nb = {}, {}, 0, 0
			for _, e in alle do
				if e.frei[w.id] then table.insert(a, e.frei[w.id]); na += 1 end
				if e.kauf[w.id] then table.insert(b, e.kauf[w.id]); nb += 1 end
			end
			table.insert(z, "  " .. w.n .. ": Level reicht nach " .. (if na * 2 >= LAEUFE then min(median(a)) else "über 10 h") .. ", gekauft nach " .. (if nb * 2 >= LAEUFE then min(median(b)) else "über 10 h"))
		end
	end
	print(table.concat(z, "\n"))
	local kisten, leer, lang, coins, lv, teile = 0, 0, 0, 0, 0, 0
	for _, e in alle do
		kisten += e.kiste
		leer += e.leer
		lang += e.laengste
		coins += e.verdient
		lv += e.level
		teile += anzahl(e.p.skins) + anzahl(e.p.huete)
	end
	print(string.format("Nach 10 h: Level %.0f, %.0f Coins am Matchende verdient (%.0f je Match), %.0f Kisten geöffnet, davon %.0f %% ohne Skin oder Hut, längste Pechsträhne %.1f Kisten, %.0f Skins und Hüte",
		lv / LAEUFE, coins / LAEUFE, coins / LAEUFE / alle[1].matches, kisten / LAEUFE, leer / kisten * 100, lang / LAEUFE, teile / LAEUFE))
end
if #M.fehler > 0 then fehlerZeigen("Rechnung") error("Rechnung mit Fehlern") end
