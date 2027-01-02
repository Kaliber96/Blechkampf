-- ===== Neue Einstellungen im Rundenmenü: Jede wirkt =====
M.studio = true
workspace:SetAttribute("PauseStart", 3)
local Sp = game:GetService("Players")
local R = holen("shared/Regeln")
local Fe, D, RD, W, SW = holen("shared/Regelfelder"), holen("shared/Daten"), holen("shared/RaketenDaten"), holen("shared/ZmWaren"), holen("shared/Spielwahl")
local stand: { [any]: any } = {}
do
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, b: any, ...)
		if self.Name == "Stand" then stand[sp] = a end
		return alt(self, sp, a, b, ...)
	end
end
skript("server/Main", sv)
local Kampf, RKs, Karten, Privat, Zk, RM = geladen["server/Kampf"], geladen["server/Raketen"], geladen["server/Karten"], geladen["server/Privat"], geladen["server/ZmKauf"], geladen["server/Rkmehr"]
M.karte = function() return Karten.ordner end
local ich = M.spieler("Eins", 3001, false)
Sp.PlayerAdded:Fire(ich)
local function ruhe()
	for _, k in Kampf.liste do
		if k.spieler then
			k.stillSek = 0
			k.schutzBis = M.jetzt() + 5
		else
			k.stunBis = 1e9
		end
	end
end
local function bis(b: () -> any, hoechstens: number): boolean
	local ende = M.jetzt() + hoechstens
	while not b() do
		if M.jetzt() >= ende then return false end
		M.lauf(0.05, ruhe)
	end
	return true
end
assert(bis(function() return stand[ich] and stand[ich].phase == "pause" end, 40), "keine Pause")
local naechste: any = nil
Privat.an = true
Privat.warten = function(): any
	local n = naechste
	naechste = nil
	return n
end
-- Eine Runde mit diesen Einstellungen aus dem Menü spielen und darin etwas messen
local function messen(modus: string, mehr: any, was: (any) -> any): any
	local w = SW.sauber(modus, { mehr = mehr }, true)
	local satz = SW.satz(modus, w, true)
	for id, v in mehr do
		if modus == "zm" then
			assert(SW.mehrWert(w, id) ~= v, id .. " steht bei den Zombies noch im Menü")
			if satz then satz[id] = v end -- trotzdem hineingeschmuggelt: Der Server darf es nicht beachten
		else
			assert(SW.mehrWert(w, id) == v, modus .. ": " .. id .. " steht nicht im Menü")
		end
	end
	naechste = { modus = modus, karte = 2, regeln = satz }
	assert(bis(function() return stand[ich].phase == "spiel" and Kampf.von(ich) ~= nil end, 20), modus .. " beginnt nicht")
	M.lauf(0.6, ruhe)
	local r = was(Kampf.von(ich))
	Kampf.beiGGSieg(Kampf.liste[1])
	assert(bis(function() return stand[ich].phase == "pause" end, 60), "die Pause kommt nicht")
	return r
end
local function abschnitt(name: string, f: () -> ())
	local gut, warum = xpcall(f, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not gut then pruefe("Abschnitt „" .. name .. "“ läuft durch", false, string.sub(tostring(warum), 1, 700)) end
	fehlerZeigen(name)
end

abschnitt("Waffen und Heilen", function()
	for _, modus in { "dm", "bz" } do
		for art, gut in Fe.WAFFENART do
			if art == "rakete" then continue end -- (nur in den Regeln privater Runden)
			local falsch = messen(modus, { waffenArt = art }, function()
				local l = {}
				for _, k in Kampf.liste do if not gut[D.WAFFEN[k.wi].id] then table.insert(l, D.WAFFEN[k.wi].id) end end
				return l
			end)
			pruefe("Waffenart " .. art .. " (" .. modus .. "): Alle tragen nur diese Sorte", #falsch == 0, table.concat(falsch, ", "))
		end
	end
	local function heilt(k: any): number
		k.hp, k.letzterSchaden = k.maxHp * 0.4, M.jetzt()
		k.hum.Health = k.hp
		local vor = k.hp
		M.lauf(2, ruhe)
		local gleich = k.hp
		M.lauf(6, ruhe)
		return if gleich > vor + 0.5 and gleich < k.maxHp then -1 else k.hp - vor
	end
	local n, l, s = messen("dm", {}, heilt), messen("dm", { heilen = "langsam" }, heilt), messen("dm", { heilen = "schnell" }, heilt)
	pruefe("Von selbst heilen (dm): normal gar nicht, langsam ein wenig, schnell ganz; nie gleich nach einem Treffer", n == 0 and l > 5 and l < 30 and s >= 55, string.format("%.0f / %.0f / %.0f", n, l, s))
	local bot = messen("tdm", { heilen = "schnell" }, function()
		for _, k in Kampf.liste do if k.bot then return heilt(k) end end
		return 0
	end)
	pruefe("… auch Bots", bot > 20, bot)
end)

abschnitt("Raketenkrieg", function()
	local function lesen(k: any): any
		local z = RM.zustand()
		local arten = 0
		for _ in z.plan or {} do arten += 1 end
		return { preis = RKs.preis(k, 1), menue = stand[ich].mehr and stand[ich].mehr.preise and stand[ich].mehr.preise["5"], seiten = #RKs.seiten, alle = RKs.alle, n = #Kampf.liste, wetter = arten }
	end
	local a = messen("rk", {}, lesen)
	local b = messen("rk", { rkPreis = 50, wetter = false }, lesen)
	local c = messen("rk", { rkPreis = 200, rkArt = "alle" }, lesen)
	pruefe("Preis der Raketen: halb und doppelt, im Menü steht dasselbe", a.preis == RD.RAKETEN[1].p and math.abs(b.preis - a.preis / 2) <= 5 and c.preis == a.preis * 2 and b.menue == b.preis and c.menue == c.preis, a.preis .. " / " .. b.preis .. " / " .. c.preis)
	pruefe("Wetter aus: Es ist keines geplant", a.wetter > 0 and b.wetter == 0, a.wetter .. " / " .. b.wetter)
	pruefe("Alle gegen alle: acht Stellungen statt zwei", a.seiten == 2 and not a.alle and c.seiten == 8 and c.alle, c.n .. " Kämpfer")
	local k = messen("rk", { kern = 50, startSchrott = 2000, rkArt = "alle" }, function(k: any) return { RKs.seiten[k.team + 1].mhp, k.schrott } end)
	pruefe("… auch dort gelten Kernleben und Startschrott", k[1] == holen("shared/RkAlle").KERN / 2 and k[2] >= 2000 and k[2] < 2100, k[1] .. " / " .. k[2])
end)

abschnitt("Zombies", function()
	local function lesen(k: any): any
		local punkte = k.punkte
		k.punkte = 20000
		local tempo: number? = nil
		bis(function()
			for _, z in Kampf.liste do if z.zombie and z.lebt and z.zombieArt == nil then tempo = z.tempo end end
			for _, z in Kampf.liste do if z.zombie and z.lebt then tempo = tempo or z.tempo end end
			return tempo ~= nil
		end, 40)
		local tuer: any = nil
		for _, t in W.TUEREN or holen("shared/ZmKarte").TUEREN do
			if (t.preis or 0) > 0 then
				tuer = t
				break
			end
		end
		return { punkte = punkte, tempo = tempo, tuer = tuer and W.tuer(tuer, Zk.zustandVon(k)).preis, strom = Zk.zustand.strom, mal = stand[ich].zm.kauf.mal, stromStand = stand[ich].zm.kauf.strom }
	end
	local a = messen("zm", {}, lesen)
	local b = messen("zm", { zmStart = 5000, zmPreise = 50, zmStrom = true, zmTempo = 150 }, lesen)
	pruefe("Zombies: Startpunkte, Preise, Strom und Tempo sind für alle gleich, auch wenn sie jemand verlangt", b.punkte == a.punkte and b.tuer == a.tuer and a.tuer ~= nil and b.mal == nil and a.mal == nil and not a.strom and not b.strom
		and a.tempo ~= nil and b.tempo ~= nil and b.tempo / a.tempo < 1.35, a.punkte .. " / " .. b.punkte .. ", " .. tostring(a.tuer) .. " / " .. tostring(b.tuer) .. string.format(", %.1f / %.1f", a.tempo or 0, b.tempo or 0))
	local function heilt(k: any): number
		k.hp, k.letzterSchaden = k.maxHp * 0.4, M.jetzt()
		k.hum.Health = k.hp
		local vor = k.hp
		M.lauf(2, ruhe)
		local gleich = k.hp
		M.lauf(6, ruhe)
		return if gleich > vor + 0.5 and gleich < k.maxHp then -1 else k.hp - vor
	end
	local n, l, s = messen("dm", {}, heilt), messen("dm", { heilen = "langsam" }, heilt), messen("dm", { heilen = "schnell" }, heilt)
	pruefe("Von selbst heilen (dm): normal gar nicht, langsam ein wenig, schnell ganz; nie gleich nach einem Treffer", n == 0 and l > 5 and l < 30 and s >= 55, string.format("%.0f / %.0f / %.0f", n, l, s))
	local bot = messen("tdm", { heilen = "schnell" }, function()
		for _, k in Kampf.liste do if k.bot then return heilt(k) end end
		return 0
	end)
	pruefe("… auch Bots", bot > 20, bot)
end)

-- Die gemeinsamen Einstellungen: in jeder Spielart, die sie anbietet, einmal normal und einmal geändert gemessen
abschnitt("Alle Spielarten", function()
	local NEU: { [string]: any } = { leben = 200, tempo = 150, sprung = 200, schwerkraft = 50, nachladen = 50, munition = "doppelt", wieder = 8, schaden = 200, nurKopf = true }
	local function lesen(k: any): any
		if k.werte.ex > 0 then Kampf.waffeSetzen(k, 1) end -- Raketenwerfer (erste Waffe im Gun Game): Sein Volltreffer gilt immer als Kopftreffer
		local gegner: any = nil
		for _, q in Kampf.liste do if q ~= k and not q.zombie and (k.team == nil or q.team ~= k.team) then gegner = q end end
		local hieb: number? = nil
		if gegner then
			gegner.schutzBis, gegner.hp = 0, gegner.maxHp
			Kampf.schaden(gegner, 10, k, false, nil, { fx = true })
			local rumpf = gegner.maxHp - gegner.hp
			Kampf.schaden(gegner, 10, k, true, nil, { fx = true })
			hieb = if rumpf == 0 then 0 else rumpf
			if rumpf == 0 and gegner.hp == gegner.maxHp then hieb = nil end
		end
		local w = R.waffe(k.wi, k.att) -- (Waffe und Aufsätze sind gelost: Verglichen wird mit ihren eigenen Werten)
		return { leben = k.maxHp, tempo = k.werte.spd / w.spd, sprung = k.hum.JumpHeight, schwerkraft = workspace.Gravity, nachladen = k.werte.reload / w.reload, munition = k.werte.mag / w.mag, wieder = Kampf.wiederSek(k), schaden = hieb, nurKopf = hieb }
	end
	for _, modus in { "dm", "tdm", "gg", "bz", "kl", "rk" } do
		local w1, w2, da = {}, {}, {}
		for _, q in SW.MEHR[modus] do
			local v = NEU[q.id]
			if v == nil then continue end
			da[q.id] = true
			if q.id ~= "nurKopf" then w1[q.id] = v else w2[q.id] = v end
		end
		local a, b = messen(modus, {}, lesen), messen(modus, w1, lesen)
		local falsch, zahl = {}, 0
		for id in da do
			if id == "nurKopf" then continue end
			if id == "schaden" and a.schaden == nil then continue end -- (allein gegen Zombies: unten)
			zahl += 1
			local x, y = a[id], b[id]
			local gut = if id == "wieder" then y == 8 and x ~= 8 elseif id == "sprung" then y > x * 1.3 else math.abs(y / x - (if id == "munition" then 2 else NEU[id] / 100)) < 0.06
			if not gut then table.insert(falsch, id .. " " .. tostring(x) .. " / " .. tostring(y)) end
		end
		pruefe("Einstellungen, die es überall gibt, wirken: " .. modus, #falsch == 0 and zahl >= 4, zahl .. " gemessen" .. (if #falsch > 0 then ": " .. table.concat(falsch, ", ") else ""))
		if da.nurKopf then
			local c = messen(modus, w2, lesen)
			pruefe("Nur Kopftreffer: " .. modus, a.nurKopf > 0 and c.nurKopf == 0, tostring(a.nurKopf) .. " / " .. tostring(c.nurKopf))
		end
	end
	local function zombie(k: any): any
		local hieb: number? = nil
		bis(function()
			for _, z in Kampf.liste do
				if z.zombie and z.lebt and hieb == nil then
					z.schutzBis = 0
					local vor = z.hp
					Kampf.schaden(z, 4, k, false, nil, { fx = true })
					if z.hp < vor then hieb = vor - z.hp end
				end
			end
			return hieb ~= nil
		end, 40)
		M.lauf(1.5, ruhe) -- (der Stand kommt nur alle paar Zehntel)
		return { hieb = hieb or 0, runde = stand[ich].runde }
	end
	local a, b = messen("zm", {}, zombie), messen("zm", { schaden = 200, startWelle = 10 }, zombie)
	pruefe("Zombies: Schaden und erste Welle immer normal", a.hieb > 0 and math.abs(b.hieb / a.hieb - 1) < 0.05 and a.runde == 1 and b.runde == 1, a.hieb .. " / " .. b.hieb .. ", Welle " .. tostring(b.runde))
end)
pruefe("Keine Warnung", #M.warnungen == 0, M.warnungen[1])
print(if ok then "regelneu: alle " .. n .. " Prüfungen bestanden" else "regelneu: FEHLER")
if not ok then error("regelneu: rot", 0) end
