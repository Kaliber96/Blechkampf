-- ===== Raketenkrieg: die Waren aus shared/RkWaren.luau am echten Server =====
M.studio = true
workspace:SetAttribute("PauseStart", 3)
workspace:SetAttribute("TestModus", "rk")
local Sp = game:GetService("Players")
local V3 = M.Vector3
local X, RD, D, R, Wa, F = holen("shared/RkZusatz"), holen("shared/RaketenDaten"), holen("shared/Daten"), holen("shared/Regeln"), holen("shared/RkWaren"), holen("shared/RkFeld")
local stand: { [any]: any } = {}
local post: { { an: any, name: string, a: any, b: any } } = {}
do
	local eins, alle = M.meta.METH.FireClient, M.meta.METH.FireAllClients
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, b: any, ...)
		if self.Name == "Stand" then stand[sp] = a else table.insert(post, { an = sp, name = self.Name, a = a, b = b }) end
		return eins(self, sp, a, b, ...)
	end
	M.meta.METH.FireAllClients = function(self: any, a: any, b: any, ...)
		table.insert(post, { an = nil, name = self.Name, a = a, b = b })
		return alle(self, a, b, ...)
	end
end
local function kamen(art: string, frage: ((any) -> any)?): number
	local n = 0
	for _, p in post do if p.a == art and (not frage or frage(p.b)) then n += 1 end end
	return n
end
local function ware(was: string): number return kamen("rk_ware", function(e) return e.was == was end) end
RD.ZEIT = 1e6 -- das Match endet nicht mitten in der Prüfung
skript("server/Main", sv)
local Kampf, RKs, Netz, Karten, RM, Zusatz, RK = geladen["server/Kampf"], geladen["server/Raketen"], geladen["shared/Netz"], geladen["server/Karten"], geladen["server/Rkmehr"], geladen["server/Zusatz"], geladen["server/RkKauf"]
M.karte = function() return Karten.ordner end
local Aktion = Netz.holen("Aktion")
local ich, gast = M.spieler("Eins", 3001, true), M.spieler("Zwei", 3002, false)
Sp.PlayerAdded:Fire(ich)
Sp.PlayerAdded:Fire(gast)
local function tun(sp: any, ...: any) Aktion.OnServerEvent:Fire(sp, ...) end
local fest: { [any]: any } = {} -- wer hier steht, bleibt da stehen
local function lauf(sek: number, jeBild: (() -> ())?)
	M.lauf(sek, function()
		for _, k in Kampf.liste do
			if k.spieler then k.stillSek = 0 end
			if k.bot then
				k.stunBis, k.komAb = 1e9, 1e9
				if k.rk then k.rk.kaufAb = 1e9 end
			end
			local p = fest[k]
			if p and k.lebt and k.wurzel and (k.wurzel.Position - p).Magnitude > 0.5 then Kampf.versetzen(k, p) end
		end
		if jeBild then jeBild() end
	end)
end
local function bis(b: () -> any, hoechstens: number): boolean
	local ende = M.jetzt() + hoechstens
	while not b() do
		if M.jetzt() >= ende then return false end
		lauf(0.05)
	end
	return true
end
local function abschnitt(name: string, f: () -> ())
	local gut, warum = xpcall(f, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not gut then pruefe("Abschnitt „" .. name .. "“ läuft durch", false, string.sub(tostring(warum), 1, 900)) end
	fehlerZeigen(name)
end
pruefe("Raketenkrieg beginnt mit zwei Menschen", bis(function() return stand[ich] and stand[ich].phase == "spiel" and stand[gast] and stand[gast].phase == "spiel" and #Kampf.liste >= 6 end, 60))
local ki, kg = Kampf.von(ich), Kampf.von(gast)
if ki.team == kg.team then -- der Gast soll drüben spielen: Rolle übernimmt sonst ein Bot
	for _, k in Kampf.liste do if k.team ~= ki.team then kg = k break end end
end
local A, B = RKs.seiten[ki.team + 1], RKs.seiten[2 - ki.team]
RM.zustand().plan, RM.zustand().kisteAb = {}, 1e9
local weit = V3.new(0, 3.2, 200) -- Dorf: weit weg von allem
local function alleWeg() -- alle an einen ruhigen Ort, geheilt
	table.clear(fest)
	local n = 0
	for _, k in Kampf.liste do
		n += 1
		if k.lebt then
			k.hp, k.schutzBis, k.langsamBis = k.maxHp, 0, 0
			fest[k] = V3.new((n - 4) * 7, 3.2, 215)
			Kampf.versetzen(k, fest[k])
		end
	end
end
local function hin(k: any, x: number, y: number, z: number)
	fest[k] = V3.new(x, y, z)
	Kampf.versetzen(k, fest[k])
end
local function leer() -- alle Bauten weg, Stufen auf Anfang
	for _, s in RKs.seiten do
		for _, p in s.alle do if p.b then RKs.werkzeug.bauWeg(p.b, nil, false, true) end end
		for k in s.lv do s.lv[k] = 1 end
		s.emp, s.hp, s.sh = 0, s.mhp, 0
	end
	for _, m in RK.zustand() do
		for _, h in m.hof do h.modell:Destroy() end
		table.clear(m.hof)
		table.clear(m.frei)
		m.stoer, m.kuppel = 0, 0
	end
	for _, r in RKs.raketen do r.tot = true end
	alleWeg()
	lauf(0.3)
	table.clear(post)
end
local function kauf(id: string, aus: boolean?, wer: any?): string
	local k = wer or ki
	k.schrott, k.rkKaufAb = 9000, 0
	return RKs.kaufen(k, (if aus then Wa.AUSBAU else Wa.KAUF) + Wa.VON[id].nr)
end
local function bau(id: string, j: number?): any
	local n = 0
	for _, p in A.alle do
		if p.b and p.b.art == Wa.VON[id].bau then
			n += 1
			if n == (j or 1) then return p.b end
		end
	end
	return nil
end
local vorn = if A.pos.X > 0 then -1 else 1
local function feind(): any return if kg.lebt then kg else nil end
local function heil() kg.hp, kg.schutzBis = kg.maxHp, 0 end
-- Schaden, den der Gegner in so vielen Sekunden an dieser Stelle nimmt
local function schadenBei(x: number, z: number, sek: number, y: number?): number
	heil()
	hin(kg, x, y or 3.2, z)
	kg.maxHp, kg.hp = 1e5, 1e5
	lauf(sek)
	local d = 1e5 - kg.hp
	kg.maxHp, kg.hp = 100, 100
	return d
end

-- ---------- Liste ----------
abschnitt("Liste", function()
	local fehl, preis = {}, {}
	for i, q in Wa.LISTE do
		if #q.p ~= 3 or not (q.p[1] > 0 and q.p[2] > 0 and q.p[3] > 0) then table.insert(preis, q.id) end
		if q.art == "bau" then
			for seite = 0, 1 do for j = 1, q.max do
				local o = Wa.ort(q, j, seite)
				if not o then table.insert(fehl, q.id .. j) end
			end end
		end
	end
	pruefe("Jede Ware hat drei Preise, jeder Bau auf beiden Seiten so viele Plätze, wie man kaufen darf", #fehl == 0 and #preis == 0, table.concat(fehl, " ") .. table.concat(preis, " "))
	local ungleich = {}
	for _, q in Wa.LISTE do
		if q.art == "bau" then for j = 1, q.max do
			local a, b = Wa.ort(q, j, 0), Wa.ort(q, j, 1)
			if a and b and (math.abs(a.X + b.X) > 0.01 or math.abs(math.abs(a.Z) - math.abs(b.Z)) > 0.01) then table.insert(ungleich, q.id .. j) end
		end end
	end
	pruefe("Beide Seiten haben ihre Plätze spiegelgleich", #ungleich == 0, table.concat(ungleich, " "))
	local alt = {}
	for i = 1, 5 do alt[i] = RD.BAUWERKE[i].id end
	pruefe("Die alten Bauwerke und Raketen behalten ihre Nummern", table.concat(alt, " ") == "tur flak shd mine rep" and X.STOER == 6 and RD.RAKETEN[10].id ~= nil and X.NEU.bohrer == 11 and Wa.VON.streu.rk == 14 and Wa.VON.koloss.rk == 17)
	local text = {}
	for _, q in Wa.LISTE do for n = 1, 3 do
		local t = Wa.zeile(q, n)
		if string.find(t, "{", 1, true) or #t < 5 then table.insert(text, q.id) end
	end end
	pruefe("Jede Ware sagt auf jeder Stufe in Zahlen, was sie tut", #text == 0, table.concat(text, " "))
end)

-- ---------- Kaufen ----------
abschnitt("Kaufen", function()
	leer()
	local nr = Wa.KAUF + Wa.VON.mg.nr
	ki.schrott, ki.rkKaufAb = 199, 0
	tun(ich, "rkKauf", nr)
	pruefe("Zu wenig Schrott: kein Bau, nichts abgezogen", bau("mg") == nil and ki.schrott >= 199 and ki.schrott < 230)
	ki.schrott, ki.rkKaufAb = 1000, 0
	tun(ich, "rkKauf", nr)
	pruefe("Genug Schrott: Der MG-Turm steht, genau der Preis ist weg", bau("mg") ~= nil and ki.schrott == 800, ki.schrott)
	tun(ich, "rkKauf", nr)
	pruefe("Zwei Käufe im selben Augenblick: Der zweite verfällt", bau("mg", 2) == nil and ki.schrott == 800)
	lauf(0.2)
	ki.schrott = 1000
	tun(ich, "rkKauf", nr)
	pruefe("… kurz danach geht er", bau("mg", 2) ~= nil)
	lauf(0.2)
	ki.schrott = 1000
	tun(ich, "rkKauf", nr)
	pruefe("Höchstzahl erreicht: kein dritter, nichts abgezogen, der Grund heißt „voll“", bau("mg", 3) == nil and ki.schrott >= 1000 and RK.warum(ki, nr) == "voll", RK.warum(ki, nr))
	-- Unsinn
	local vor = 0
	for _, s in RKs.seiten do for _, p in s.alle do if p.b then vor += 1 end end end
	ki.schrott = 9000
	for _, x in { 0 / 0, 1 / 0, -1 / 0, 100, 99.5, 100 + #Wa.LISTE + 1, 200, 200 + #Wa.LISTE + 1, 1e18, -106, "106", {}, true } :: { any } do
		ki.rkKaufAb = 0
		tun(ich, "rkKauf", x)
	end
	pruefe("Falsche Nummern, Text, Tabellen, unendlich: nichts gekauft, kein Fehler", ki.schrott >= 9000 and Zusatz.fehler == 0, ki.schrott)
	ki.rkKaufAb = 0
	local g = RK.kaufen(ki, nr - 0.5)
	pruefe("Krumme Nummern lehnt der Server ab", g == "aus", g)
	-- Ausbau
	leer()
	pruefe("Ausbauen, bevor etwas steht: geht nicht", kauf("moerser", true) == "keins")
	kauf("moerser")
	local b = bau("moerser")
	local hp1 = b.mhp
	b.hp = 100
	pruefe("Ausbau auf Stufe 2: mehr Leben, der Schaden bleibt, die Stufe steht am Bau", kauf("moerser", true) == "" and b.mhp == Wa.VON.moerser.hp[2] and b.hp == 100 + b.mhp - hp1 and b.modell:GetAttribute("Stufe") == 2, b.hp)
	kauf("moerser", true)
	pruefe("Stufe 3 ist die letzte", b.modell:GetAttribute("Stufe") == 3 and kauf("moerser", true) == "voll" and ki.schrott == 9000)
	kauf("moerser")
	pruefe("Der nächste Bau dieser Art steht gleich auf Stufe 3", bau("moerser", 2) and bau("moerser", 2).mhp == Wa.VON.moerser.hp[3])
	-- Preise
	leer()
	local falsch = {}
	for _, q in Wa.LISTE do
		if q.art == "rakete" then continue end
		local vor2 = 9000
		if kauf(q.id) ~= "" or ki.schrott ~= vor2 - q.p[1] then table.insert(falsch, q.id .. " " .. ki.schrott) end
		if kauf(q.id, true) ~= "" or ki.schrott ~= vor2 - q.p[2] then table.insert(falsch, q.id .. "+2 " .. ki.schrott) end
		if kauf(q.id, true) ~= "" or ki.schrott ~= vor2 - q.p[3] then table.insert(falsch, q.id .. "+3 " .. ki.schrott) end
		if kauf(q.id, true) ~= "voll" then table.insert(falsch, q.id .. "+4") end
	end
	pruefe("Jede Ware lässt sich kaufen und zweimal ausbauen, jedes Mal zum angeschriebenen Preis", #falsch == 0, table.concat(falsch, ", "))
	lauf(1.2)
	local s = stand[ich].mehr.kauf
	pruefe("Der Stand nennt je Ware Anzahl, Stufe und Grund", s ~= nil and #s.waren == #Wa.LISTE and s.waren[1][1] == 1 and s.waren[1][2] == 3 and s.waren[1][4] == "voll")
	-- alle Plätze frei von Wänden und voneinander
	for _, q in Wa.LISTE do if q.art == "bau" then for _ = 2, q.max do kauf(q.id) end end end
	local eng = {}
	local l = {}
	for _, p in A.alle do if p.b then table.insert(l, p.b) end end
	for i, a in l do for j = i + 1, #l do
		local c = l[j]
		if a.modell.Position.Y > 15 or c.modell.Position.Y > 15 then continue end
		local dx = math.abs(a.pos.X - c.pos.X) - (a.modell.Size.X + c.modell.Size.X) / 2
		local dz = math.abs(a.pos.Z - c.pos.Z) - (a.modell.Size.Z + c.modell.Size.Z) / 2
		if dx < 0 and dz < 0 then table.insert(eng, a.modell.Name .. "+" .. c.modell.Name) end
	end end
	pruefe("Alles auf einmal gebaut: Kein Bau steckt in einem anderen (" .. #l .. " Bauten)", #eng == 0, table.concat(eng, ", "))
	leer()
	local rest = 0
	for _, o in RKs.werkzeug.basen():GetChildren() do if Wa.VON[o:GetAttribute("Basis") or ""] then rest += 1 end end
	pruefe("Nach dem Abräumen ist nichts übrig", rest == 0, rest)
end)

-- ---------- Türme ----------
abschnitt("Türme", function()
	for _, id in { "mg", "flammen", "moerser" } do
		leer()
		local q = Wa.VON[id]
		kauf(id)
		local b = bau(id)
		local weg = if id == "moerser" then 60 elseif id == "flammen" then 7 else 14
		local x, z = b.pos.X + vorn * weg, b.pos.Z
		lauf(1)
		local d1 = schadenBei(x, z, 12)
		local soll = if id == "mg" then 15 * 12 elseif id == "flammen" then q.sek[1] * 12 else 36
		pruefe(q.n .. ": trifft den Gegner, etwa so stark, wie es dasteht", d1 >= soll * (if id == "moerser" then 0.55 else 0.88) and d1 <= soll * (if id == "moerser" then 2.05 else 1.12), string.format("%.0f in 12 s, angeschrieben %.0f", d1, soll))
		-- eigener Mitspieler am selben Ort
		alleWeg()
		ki.maxHp, ki.hp = 1e5, 1e5
		hin(ki, x, 3.2, z)
		lauf(1) -- (was noch in der Luft ist, kommt herunter)
		local schuesse, wuerfe = kamen("spur"), ware("moerser")
		lauf(9)
		local eigen = 1e5 - ki.hp
		ki.maxHp, ki.hp = 100, 100
		pruefe(q.n .. ": eigenes Team bleibt heil, er schießt nicht einmal darauf", eigen == 0 and kamen("spur") == schuesse and ware("moerser") == wuerfe and b.modell:GetAttribute("Feuer") == nil, eigen)
		alleWeg()
		lauf(3)
		local fern = schadenBei(b.pos.X + vorn * (if id == "moerser" then 20 else q.weit[1] + 6), z, 5)
		pruefe(q.n .. ": außer Reichweite passiert nichts", fern == 0, fern)
		alleWeg()
		A.emp = 6
		lauf(2)
		local lahm = schadenBei(x, z, 3)
		pruefe(q.n .. ": EMP legt ihn lahm", lahm == 0, lahm)
	end
	-- Wand dazwischen
	leer()
	kauf("mg")
	local b = bau("mg")
	b.still = M.jetzt() + 4 -- so macht es ein EMP-Gewitter
	lauf(0.3)
	local still = b.modell:GetAttribute("Still")
	local ds = schadenBei(b.pos.X + vorn * 14, b.pos.Z, 3)
	lauf(1.5)
	pruefe("Gewitter: Der Turm schweigt, sagt es und läuft danach weiter", still == true and ds == 0 and b.still == nil and b.modell:GetAttribute("Still") ~= true, ds)
	alleWeg()
	local w = M.Instance.new("Part")
	w.Size, w.Anchored, w.Position = V3.new(2, 14, 14), true, b.pos + V3.new(vorn * 8, 7, 0)
	w.Parent = Karten.ordner
	lauf(0.5)
	local d = schadenBei(b.pos.X + vorn * 14, b.pos.Z, 4)
	w:Destroy()
	pruefe("MG-Turm: schießt nicht durch Wände", d == 0, d)
end)

-- ---------- Minen und Draht ----------
abschnitt("Minen und Draht", function()
	leer()
	kauf("minen")
	local b = bau("minen")
	hin(kg, b.pos.X, 3.2, b.pos.Z)
	kg.hp = kg.maxHp
	local hp0 = kg.hp
	lauf(2.5)
	local d = hp0 - kg.hp
	pruefe("Mine: Wer darauf tritt, nimmt einmal ihren Schaden, stirbt aber nicht sofort", kg.lebt and d >= 20 and d <= 60, d)
	pruefe("Mine: Eine ist verbraucht, die anderen liegen noch", b.hp < b.mhp and b.hp > b.mhp * 0.7 and RK.minen(b)[1] == nil and RK.minen(b)[2] ~= nil and RK.minen(b)[5] ~= nil and b.modell:GetAttribute("Weg") == 1, b.hp)
	kg.maxHp, kg.hp = 1e5, 1e5
	for i = 5, 1, -1 do
		local o = b.pos + Wa.mineOrt(i, 5)
		hin(kg, o.X, 3.2, o.Z)
		lauf(1.2)
	end
	kg.maxHp, kg.hp = 100, 100
	pruefe("Minenfeld: Nach der letzten ist der Platz wieder frei", bau("minen") == nil and kauf("minen") == "")
	leer()
	kauf("minen")
	b = bau("minen")
	hin(ki, b.pos.X, 3.2, b.pos.Z)
	lauf(0.5)
	pruefe("Mine: Eigene Leute lösen sie nicht aus", b.hp == b.mhp and ki.hp == ki.maxHp)
	leer()
	kauf("draht")
	b = bau("draht")
		hin(kg, b.pos.X, 3.2, b.pos.Z)
	kg.hp = kg.maxHp
	lauf(1.2)
	pruefe("Stacheldraht: bremst und kratzt", kg.figur:GetAttribute("Tempo") == 0.6 and kg.hp < kg.maxHp and kg.hp > kg.maxHp - 12, kg.hp)
	alleWeg()
	lauf(1)
	pruefe("… danach läuft man wieder normal", kg.figur:GetAttribute("Tempo") == 1, kg.figur:GetAttribute("Tempo"))
	pruefe("Draht und Minen: Man läuft darüber, sie stehen niemandem im Weg", not b.modell.CanCollide and b.sperre == nil)
end)

-- ---------- Versorgung ----------
abschnitt("Versorgung", function()
	leer()
	kauf("heilung")
	local b = bau("heilung")
	hin(ki, b.pos.X + vorn * 4, 3.2, b.pos.Z)
	ki.hp = 40
	lauf(5)
	pruefe("Heilstation: heilt etwa 6 Leben in der Sekunde", ki.hp > 60 and ki.hp < 76, ki.hp)
	ki.hp = 40
	RK.treffer(ki)
	lauf(3)
	pruefe("Heilstation: nach einem Treffer wartet sie 4 Sekunden", ki.hp <= 41, ki.hp)
	hin(kg, b.pos.X - vorn * 4, 3.2, b.pos.Z)
	kg.hp = 40
	local weg = Kampf.schaden
	lauf(4)
	pruefe("Heilstation: Gegner heilt sie nicht", kg.hp <= 40.5, kg.hp)
	-- Munition
	leer()
	kauf("munition")
	b = bau("munition")
	hin(ki, b.pos.X + vorn * 4, 3.2, b.pos.Z)
	ki.ammo, ki.ladenBis = 1, 0
	lauf(0.4)
	pruefe("Munitionskiste: das Magazin ist sofort voll", ki.ammo == ki.werte.mag, ki.ammo)
	ki.ammo = 1
	lauf(3)
	pruefe("… danach erst wieder nach der Pause", ki.ammo == 1 or ki.ladenBis > 0, ki.ammo)
	ki.ammo, ki.ladenBis = ki.werte.mag, 0
	lauf(18)
	ki.ammo, ki.ladenBis = 1, 0
	lauf(0.5)
	pruefe("… und dann wieder", ki.ammo == ki.werte.mag, ki.ammo)
	-- Reparatur
	leer()
	kauf("repstation")
	kauf("mg")
	b = bau("mg")
	b.hp = 100
	lauf(5)
	pruefe("Reparatur-Station: 8 Leben je Sekunde am kaputtesten Bau", b.hp > 134 and b.hp < 146, b.hp)
	-- Drohne
	leer()
	kauf("drohne")
	b = bau("drohne")
	hin(kg, b.pos.X + 20, 3.2, b.pos.Z)
	local gesehen = 0
	lauf(8)
	for _, p in post do if p.a == "rk_sicht" or p.a == "rk_blick" or p.a == "rk_zeigen" then gesehen += 1 end end
	pruefe("Aufklärungsdrohne: zeigt Gegner unter sich", RM.zaehler.drohne ~= nil and RM.zaehler.drohne >= 1, RM.zaehler.drohne)
	lauf(43)
	pruefe("Aufklärungsdrohne: nach 50 s ist sie weg, die nächste braucht 30 s Pause", bau("drohne") == nil and kauf("drohne") == "warte")
	lauf(31)
	pruefe("… dann geht sie wieder", kauf("drohne") == "")
end)

-- ---------- Schutz ----------
abschnitt("Schutz", function()
	leer()
	kauf("mg")
	local b = bau("mg")
	local gibt = RKs.bauSchaden
	local d0 = RK.bauSchaden(b, 100, nil)
	kauf("mauer")
	local d1 = RK.bauSchaden(b, 100, nil)
	kauf("mauer", true)
	kauf("mauer", true)
	local d3 = RK.bauSchaden(b, 100, nil)
	pruefe("Stärkere Mauern: 10 % und auf Stufe 3 25 % weniger Schaden an Bauten", d0 == 100 and math.abs(d1 - 90) < 0.01 and math.abs(d3 - 75) < 0.01, d1 .. " / " .. d3)
	leer()
	kauf("mg")
	kauf("kuppel")
	b = bau("mg")
	local a = RK.bauSchaden(b, 300, nil)
	local c = RK.bauSchaden(b, 300, nil)
	pruefe("Schutzkuppel: fängt 400 Schaden ab, dann ist sie leer", a == 0 and c == 200 and ware("kuppelweg") == 1, a .. " / " .. c)
	lauf(12)
	pruefe("Schutzkuppel: lädt nach 8 s Pause wieder auf", RK.zustand()[A.i + 1].kuppel > 30 and RK.zustand()[A.i + 1].kuppel < 60, RK.zustand()[A.i + 1].kuppel)
	local hp = A.hp
	pruefe("Schutzkuppel: am Kern hilft sie nicht", RK.zustand()[A.i + 1].kuppel > 0 and A.hp == hp)
	-- Hof: unzerstörbar und eng am Kern
	leer()
	for _, id in { "mauer", "nachladen", "schrott", "hoflager", "reichweite" } do kauf(id) end
	local spalt = {}
	for id, h in RK.zustand()[A.i + 1].hof do
		local s = math.abs(h.modell.Position.Z - A.pos.Z) - h.modell.Size.Z / 2 - RD.KERNBREITE / D.MASS / 2
		if math.abs(s) > 0.2 then table.insert(spalt, id .. " " .. s) end
	end
	pruefe("Die fünf Kästen stehen ohne Spalt am Kern", #spalt == 0, table.concat(spalt, ", "))
	local eng = {}
	for a, h in RK.zustand()[A.i + 1].hof do
		for c, g in RK.zustand()[A.i + 1].hof do
			local d = h.modell.Position - g.modell.Position
			if a < c and math.abs(d.X) < 2.6 and math.abs(d.Z) < 2.6 then table.insert(eng, a .. "/" .. c) end
		end
	end
	pruefe("… und keiner steckt im anderen", #eng == 0, table.concat(eng, ", "))
	pruefe("Mehr Schrott: +1 je Sekunde für jeden", RK.plus(ki) == 1 and RK.plus(kg) == 0)
	pruefe("Größeres Lager: Haufen bringen 25 % mehr", RK.haufen(ki) == 1.25 and RK.haufen(kg) == nil)
end)

abschnitt("Nachladen", function()
	leer()
	Kampf.ausruestung(ki)
	local w = table.clone(ki.werte)
	kauf("nachladen")
	local w1 = table.clone(ki.werte)
	Kampf.ausruestung(ki)
	local w2 = ki.werte
	local anders = {}
	for f, v in w do
		if f ~= "reload" and type(v) == "number" and (w1[f] ~= v or w2[f] ~= v) then table.insert(anders, f) end
	end
	pruefe("Schnelleres Nachladen: sofort und auch nach dem nächsten Ausrüsten 8 % kürzer", math.abs(w1.reload / w.reload - 0.92) < 1e-6 and math.abs(w2.reload / w.reload - 0.92) < 1e-6, w1.reload / w.reload)
	pruefe("… Schaden, Feuerrate und alles andere an der Waffe bleibt", #anders == 0, table.concat(anders, ", "))
end)

abschnitt("Reichweite", function()
	leer()
	Kampf.ausruestung(ki)
	local R = holen("shared/Regeln")
	local w, fremd = table.clone(ki.werte), kg.werte.reichweite
	local soll, ist, anders = { 1.5, 2, 2.5 }, {}, {}
	kauf("reichweite")
	for n = 1, 3 do
		if n > 1 then
			ki.schrott, ki.rkKaufAb = 9000, 0
			RKs.kaufen(ki, Wa.AUSBAU + Wa.VON.reichweite.nr)
		end
		ist[n] = ki.werte.reichweite / w.reichweite
		for f, v in w do if f ~= "reichweite" and type(v) == "number" and ki.werte[f] ~= v then table.insert(anders, f) end end
	end
	pruefe("Größere Reichweite: Stufe 1 bis 3 geben +50, +100 und +150 %, sofort in der Hand", math.abs(ist[1] - soll[1]) < 1e-6 and math.abs(ist[2] - soll[2]) < 1e-6 and math.abs(ist[3] - soll[3]) < 1e-6, table.concat(ist, " / "))
	pruefe("… Schaden, Feuerrate und alles andere bleibt, die Gegner bekommen nichts davon", #anders == 0 and kg.werte.reichweite == fremd, table.concat(anders, ", "))
	Kampf.ausruestung(ki)
	pruefe("… auch nach dem nächsten Ausrüsten (Tod, Waffe gekauft) genau einmal gerechnet", math.abs(ki.werte.reichweite / w.reichweite - 2.5) < 1e-6, ki.werte.reichweite / w.reichweite)
	ki.schrott, ki.rkKaufAb = 9000, 0
	pruefe("… nach Stufe 3 ist Schluss", RKs.kaufen(ki, Wa.AUSBAU + Wa.VON.reichweite.nr) ~= "")
	-- Schrotflinte: auf jede alte Entfernung derselbe Schaden wie ohne die Verbesserung
	local vorher, nachher = R.waffe(4), R.waffe(4)
	RK.werte(ki, nachher)
	local mehr = 0
	for d = 0, vorher.reichweite, 2 do mehr = math.max(mehr, math.abs(R.schaden(nachher, d, false, 1, 1) - R.schaden(vorher, d, false, 1, 1))) end
	pruefe("… Schrot trifft auf die alten Entfernungen nicht härter", vorher.sg == true and nachher.reichweite > vorher.reichweite * 2.4 and mehr < 1e-6, mehr)
	leer()
end)

-- ---------- Raketen ----------
abschnitt("Raketen", function()
	RD.ABWEHR_TREFFER = { 0, 0, 0 }
	local function schiessen(id: string, wer: any): any
		wer.schrott, wer.rkKaufAb = 9000, 0
		local g = RKs.kaufen(wer, Wa.KAUF + Wa.VON[id].nr)
		return g
	end
	local gegner: any = nil -- ein Bot von drüben: seine Raketen fliegen von allein
	for _, k in Kampf.liste do if k.bot and k.team == B.i then gegner = k break end end
	local function landen() lauf(1) bis(function() return #RKs.raketen == 0 end, 40) lauf(0.5) end
	-- Streurakete
	leer()
	for _, id in { "mg", "abfang", "munition", "repstation", "heilung", "sandsack" } do kauf(id) end
	bau("abfang").still = 1e9
	local heil0 = {}
	for _, p in A.alle do if p.b then heil0[p.b] = p.b.hp end end
	local g = schiessen("streu", gegner)
	landen()
	local n = 0
	for b, h in heil0 do if b.hp < h then n += 1 end end
	pruefe("Streurakete: trifft mehrere Bauten auf einmal", g == "" and n >= 4, n .. " Bauten")
	pruefe("Streurakete: am Kern bleibt weniger als der volle Schaden", A.mhp - A.hp < 700, A.mhp - A.hp)
	-- Bunkerbrecher
	leer()
	kauf("mg") kauf("sandsack") kauf("taeusch") kauf("flammen")
	local stark = bau("taeusch")
	local h0 = stark.hp
	schiessen("bunker", gegner)
	landen()
	pruefe("Bunkerbrecher: fliegt auf den stärksten Bau und zerlegt ihn", stark.hp <= 0 or h0 - stark.hp > 350, stark.hp)
	leer()
	schiessen("bunker", gegner)
	landen()
	pruefe("Bunkerbrecher: am Kern nur halb so stark", A.mhp - A.hp > 150 and A.mhp - A.hp <= 360, A.mhp - A.hp)
	-- Störrakete
	leer()
	kauf("radar") kauf("kuppel") kauf("heilung")
	pruefe("Radar läuft", RK.radar(A) == true)
	schiessen("stoerung", gegner)
	landen()
	pruefe("Störrakete: Radar und Kuppel sind aus, der Kern bleibt heil", RK.radar(A) == false and RK.zustand()[A.i + 1].kuppel == 0 and A.hp == A.mhp)
	lauf(17)
	pruefe("… und nach 16 s laufen sie wieder", RK.radar(A) == true)
	-- Koloss
	leer()
	schiessen("koloss", gegner)
	local r = nil
	bis(function() r = RKs.raketen[1] return r ~= nil end, 5)
	pruefe("Koloss: fliegt lange und hält viel aus", r ~= nil and r.hp >= 8 and r.T >= 12, r and r.T)
	landen()
	local d = A.mhp - A.hp
	pruefe("Koloss: teuer und stark, aber ein voller Kern verliert höchstens ein gutes Drittel", d > 1400 and d < A.mhp * 0.4 and Wa.VON.koloss.p[1] >= 2800, d .. " von " .. A.mhp .. " für " .. Wa.VON.koloss.p[1] .. " Schrott")
	-- Kleiner Kern (Alle gegen alle): Auch Koloss und Titan reißen ihn nie mit einem Treffer
	do
		local RD2 = holen("shared/RaketenDaten")
		local voll, titan = A.mhp, 0
		for i, r in RD2.RAKETEN do if r.id == "titan" then titan = i end end
		leer()
		A.mhp, A.hp = 1500, 1500
		schiessen("koloss", gegner)
		landen()
		local k1 = 1500 - A.hp
		leer()
		A.mhp, A.hp = 1500, 1500
		gegner.schrott = 9000
		RKs.kaufen(gegner, 4 + titan)
		local bezahlt = 9000 - gegner.schrott
		landen()
		local k2 = 1500 - A.hp
		pruefe("Kleiner Kern (1.500): Koloss nimmt höchstens 60 %, Titan höchstens 50 %", k1 > 300 and k1 <= 901 and k2 > 300 and k2 <= 751, k1 .. " / " .. k2)
		pruefe("Titan: kostet mindestens 1.900 Schrott", titan > 0 and bezahlt >= 1900, bezahlt)
		A.mhp, A.hp = voll, voll
	end
	-- Täuschziel
	leer()
	Wa.VON.taeusch.lockt = { 1, 1, 1 }
	kauf("taeusch")
	local tz = bau("taeusch")
	h0 = tz.hp
	gegner.schrott = 9000
	RKs.kaufen(gegner, 4 + 2)
	landen()
	pruefe("Täuschziel: eine Rakete fällt darauf herein, der Kern bleibt heil", tz.hp < h0 and A.hp == A.mhp and ware("taeusch") == 1, A.mhp - A.hp)
	Wa.VON.taeusch.lockt = { 0.12, 0.15, 0.18 }
	-- Abfangrakete
	leer()
	local tr = Wa.VON.abfang.treff
	Wa.VON.abfang.treff = { 1, 1, 1 }
	kauf("abfang")
	bau("abfang").warte = 0
	gegner.schrott = 9000
	RKs.kaufen(gegner, 4 + 2)
	landen()
	pruefe("Abfangrakete: holt einen Hammer mit einem Schuss herunter", A.hp == A.mhp and (RM.zaehler.abfangrakete or 0) == 1, RM.zaehler.abfangrakete)
	Wa.VON.abfang.treff = tr
	leer()
	local tf = Wa.VON.schnellflak.treff
	Wa.VON.schnellflak.treff = { 1, 1, 1 }
	kauf("schnellflak")
	gegner.schrott = 9000
	RKs.kaufen(gegner, 4 + 1)
	landen()
	pruefe("Flak: holt einen Spatz herunter", A.hp == A.mhp and kamen("rkFlak") >= 1, A.mhp - A.hp)
	Wa.VON.schnellflak.treff = tf
	-- lenken: ein Mensch startet die neuen
	leer()
	ki.schrott, ki.rkKaufAb = 9000, 0
	tun(ich, "rkKauf", Wa.KAUF + Wa.VON.koloss.nr)
	lauf(1)
	pruefe("Auch ein Mensch startet den Koloss über seine Nummer", #RKs.raketen > 0 and ki.schrott < 9100 - Wa.VON.koloss.p[1])
	for _, q in RKs.raketen do q.tot = true end
end)

-- ---------- Bots ----------
abschnitt("EMP-Gewitter", function()
	leer()
	local z = RM.zustand()
	z.plan, z.angesagt = { { ab = RKs.t + 0.2, art = "strom" } }, false
	local schlag: any = nil
	bis(function()
		schlag = z.kreise[1] and z.kreise[1].tun
		return schlag ~= nil
	end, 20)
	-- ab hier schlägt nur noch die Prüfung selbst ein: Das echte Gewitter lief sonst weiter und traf den MG-Turm manchmal noch einmal (Startwert 2)
	z.plan, z.jetzt = {}, nil
	table.clear(z.kreise)
	local dunkel, sofort, aus, stehen = {}, {}, 0, 0
	for _, id in { "minen", "draht", "sandsack", "drohne", "kuppel", "mg" } do
		kauf(id)
		local b = bau(id)
		if not b or not schlag then continue end
		stehen += 1
		schlag({ pos = b.pos, r = 10 })
		local stromlos = b.ware.flach or id == "sandsack"
		if b.modell:GetAttribute("Still") then if stromlos then table.insert(sofort, id) else aus += 1 end end
	end
	lauf(7)
	for _, p in A.alle do if p.b and p.b.modell:GetAttribute("Still") then table.insert(dunkel, p.b.ware.id) end end
	pruefe("Nach dem Schlag leuchtet alles wieder; Minen, Draht und Säcke gehen gar nicht erst aus", stehen == 6 and aus == 3 and #dunkel == 0 and #sofort == 0, stehen .. " gebaut, " .. aus .. " aus, bleibt dunkel: " .. table.concat(dunkel, " ") .. ", sofort: " .. table.concat(sofort, " "))
	z.plan, z.jetzt = {}, nil
	table.clear(z.kreise)
	leer()
end)

abschnitt("Bots und echte Spieler", function()
	leer()
	-- Im Team eines echten Spielers kaufen die Bots nichts, auch reich und mit leerer Basis; ein Team nur aus Bots kauft weiter
	local mein, fremd = nil :: any, nil :: any
	for _, q in Kampf.liste do
		if q.bot and q.team == A.i then mein = q elseif q.bot and q.team == B.i then fremd = q end
	end
	local menschB = {}
	for _, q in Kampf.liste do if q.spieler and q.team == B.i then menschB[q] = q.team end end
	for q in menschB do q.team = A.i end -- dort spielen jetzt nur noch Bots
	local ausgabe = { [A.i] = 0, [B.i] = 0 }
	local alt = RKs.kaufen
	RKs.kaufen = function(k: any, was: number): string
		local g = alt(k, was)
		if g == "" and k.bot then ausgabe[k.team] += 1 end
		return g
	end
	for _ = 1, 24 do
		for _, q in Kampf.liste do if q.bot and q.rk then q.schrott, q.rk.kaufAb, q.rk.danach = 1500, 0, nil end end
		lauf(0.5)
	end
	RKs.kaufen = alt
	for q, team in menschB do q.team = team end
	pruefe("Ist ein echter Spieler im Team, kaufen dessen Bots nichts; ein reines Bot-Team kauft weiter", mein ~= nil and fremd ~= nil and ausgabe[A.i] == 0 and ausgabe[B.i] > 0, ausgabe[A.i] .. " / " .. ausgabe[B.i])
	leer()
end)

abschnitt("Bots", function()
	leer()
	local k: any = nil
	for _, q in Kampf.liste do if q.bot and q.team == A.i then k = q end end
	k = k or gast
	-- Mehrmals mit leerer Basis: Eine Basis hat nicht Platz für alles, was dort zuerst steht, entscheidet der Zufall
	local gekauft, arten = 0, {}
	for _ = 1, 70 do
		leer()
		RKs.werkzeug.hinstellen(A, 1, 1, k)
		RKs.werkzeug.hinstellen(A, 3, 2, k)
		for _ = 1, 60 do
			k.schrott, k.rk.danach = 1500, nil
			local vor = k.schrott
			RK.botKauf(k)
			if k.schrott < vor then gekauft += 1 end
		end
		for _, p in A.alle do if p.b and p.b.ware then arten[p.b.ware.id] = true end end
		for id in RK.zustand()[A.i + 1].hof do arten[id] = true end
	end
	local fehlt = {}
	for _, q in Wa.LISTE do if q.art ~= "rakete" and not arten[q.id] then table.insert(fehlt, q.id) end end
	pruefe("Bots kaufen von selbst alle Arten von Bauten und bauen sie aus", #fehlt <= 1 and gekauft > 30, gekauft .. " Käufe, nie: " .. table.concat(fehlt, ", "))
	leer()
	for _, id in { "mg", "flammen", "schnellflak", "munition", "heilung", "repstation", "kuppel", "radar" } do kauf(id) end -- eine volle Basis
	local w = {}
	for i = 1, #RD.RAKETEN do w[i] = 1 end
	k.schrott = 3000
	RK.botWahl(k, A, w)
	pruefe("Bots wählen gegen eine volle Basis Streurakete, Bunkerbrecher und Störrakete", w[Wa.VON.streu.rk] > 1 and w[Wa.VON.bunker.rk] >= 0.5 and w[Wa.VON.stoerung.rk] >= 0, table.concat(w, " "))
end)

-- Ein Verteidiger, dessen Wachpunkt in einem Warnkreis liegt: einmal hinaus und davor warten, bis es eingeschlagen hat – nicht am Rand hin und her
abschnitt("Warnkreis", function()
	leer()
	alleWeg()
	local k: any = nil
	for _, q in Kampf.liste do if q.bot and q.team == A.i then k = q end end
	local vorn = if A.pos.X < 0 then 1 else -1
	local mitte = Karten.endpunkt(A.pos + V3.new(vorn * 26, 0, 0))
	local z = RM.zustand()
	table.clear(z.kreise)
	Kampf.versetzen(k, V3.new(mitte.X + vorn * 5, 3.2, mitte.Z))
	k.rk.rolle, k.rk.rolleBis, k.rk.wp, k.rk.wacheBis, k.rk.wpEnde, k.rk.fern = "def", M.jetzt() + 99, V3.new(mitte.X, 0, mitte.Z), nil, M.jetzt() + 99, nil
	local stufe = k.stufe
	k.stufe = "mittel"
	table.insert(z.kreise, { pos = mitte, r = 8, bis = RKs.t + 6, tun = function() end, art = "strom" })
	local wenden, alt, drin, weg = 0, nil :: any, 0, k.wurzel.Position
	local strecke = 0
	M.lauf(5, function()
		k.stunBis, k.rk.kaufAb = 0, 1e9
		for _, q in Kampf.liste do if q ~= k and q.bot then q.stunBis = 1e9 end end
		local l = k.hum._p._lauf
		if l and l.Magnitude > 0.1 then
			if alt and alt:Dot(l) < -0.5 then wenden += 1 end
			alt = l
		end
		strecke += (k.wurzel.Position - weg).Magnitude
		weg = k.wurzel.Position
		if M.jetzt() and (k.wurzel.Position - V3.new(mitte.X, k.wurzel.Position.Y, mitte.Z)).Magnitude < 8 then drin += 1 end
	end)
	local raus = (k.wurzel.Position - V3.new(mitte.X, k.wurzel.Position.Y, mitte.Z)).Magnitude
	pruefe("Bots warten vor einem Warnkreis, statt an seinem Rand hin und her zu laufen", raus > 8 and wenden <= 2 and strecke < 30, string.format("%d Kehrtwenden in 5 s, %.0f Studs gelaufen, %.1f Studs von der Mitte", wenden, strecke, raus))
	table.clear(z.kreise)
	local ab, weit2 = k.wurzel.Position, 0
	M.lauf(4, function()
		k.stunBis, k.rk.kaufAb = 0, 1e9
		weit2 = math.max(weit2, (k.wurzel.Position - ab).Magnitude)
	end)
	local da = (k.wurzel.Position - V3.new(mitte.X, k.wurzel.Position.Y, mitte.Z)).Magnitude
	pruefe("… und gehen weiter, sobald er vorbei ist", weit2 > 3, string.format("%.1f Studs weit gegangen, %.1f → %.1f von der Mitte", weit2, raus, da))
	-- Zwei Kreise dicht beieinander: Wer aus dem ersten flieht und dabei in den zweiten gerät, bleibt dort nicht stehen
	local schlimm, faelle = 0, 0
	for i = 0, 7 do
		local w = i * math.pi / 4
		table.clear(z.kreise)
		local ort = V3.new(mitte.X, 3.2, mitte.Z)
		Kampf.versetzen(k, ort)
		k.rk.wp, k.rk.wacheBis, k.rk.wpEnde, k.rk.kreis = V3.new(mitte.X, 0, mitte.Z), nil, M.jetzt() + 99, nil
		local erster = { pos = V3.new(mitte.X - math.cos(w) * 3, 0, mitte.Z - math.sin(w) * 3), r = 5, bis = RKs.t + 9, tun = function() end, art = "strom" }
		local zweiter = { pos = V3.new(mitte.X + math.cos(w) * 7, 0, mitte.Z + math.sin(w) * 7), r = 5, bis = RKs.t + 9, tun = function() end, art = "strom" }
		table.insert(z.kreise, erster)
		table.insert(z.kreise, zweiter)
		M.lauf(4, function()
			k.stunBis, k.rk.kaufAb = 0, 1e9
			for _, q in Kampf.liste do if q ~= k and q.bot then q.stunBis = 1e9 end end
		end)
		faelle += 1
		for _, q in { erster, zweiter } do
			local p = k.wurzel.Position
			if (V3.new(p.X, 0, p.Z) - V3.new(q.pos.X, 0, q.pos.Z)).Magnitude < q.r then schlimm += 1 end
		end
	end
	pruefe("Bots laufen auch aus einem zweiten Warnkreis hinaus, in den sie auf der Flucht geraten sind", schlimm == 0, schlimm .. " von " .. faelle .. "-mal nach 4 s noch in einem Kreis")
	table.clear(z.kreise)
	k.stufe = stufe
	alleWeg()
end)

pruefe("Kein Zubehör ist abgestürzt", Zusatz.fehler == 0, Zusatz.fehler)
fehlerZeigen("rkkauf")
print(if ok then "rkkauf: alle " .. n .. " Prüfungen bestanden" else "rkkauf: FEHLER")
if not ok then error("rkkauf: nicht alle Prüfungen bestanden", 0) end
