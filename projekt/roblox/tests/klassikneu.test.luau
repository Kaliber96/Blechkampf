-- ===== Mehr für Klassik: Regeln am echten Server (Klmehr.luau) und Anzeige (Klmehrbild.luau) =====
M.studio = true
workspace:SetAttribute("TestModus", "kl")
workspace:SetAttribute("TestKarte", 2)
workspace:SetAttribute("PauseStart", 3)
local Sp = game:GetService("Players")
local V3 = M.Vector3
local Instance, Enum = { new = function(art: string, eltern: any?): any return M.inst(art, art, eltern) end }, M.Enum
local R, D, P, KP, Fe = holen("shared/Regeln"), holen("shared/Daten"), holen("shared/PerkDaten"), holen("shared/KlPerks"), holen("shared/Regelfelder")
local stand: { [any]: any } = {}
local effekte: { [string]: number } = {}
local letzter: { [string]: any } = {}
do
	local alt, alle = M.meta.METH.FireClient, M.meta.METH.FireAllClients
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, b: any, ...)
		if self.Name == "Stand" then stand[sp] = a end
		if self.Name == "Effekt" and type(a) == "string" then effekte[a], letzter[a] = (effekte[a] or 0) + 1, b end
		return alt(self, sp, a, b, ...)
	end
	M.meta.METH.FireAllClients = function(self: any, a: any, b: any, ...)
		if self.Name == "Effekt" and type(a) == "string" then effekte[a], letzter[a] = (effekte[a] or 0) + 1, b end
		return alle(self, a, b, ...)
	end
end
local function abschnitt(name: string, f: () -> ())
	local gut, warum = xpcall(f, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not gut then pruefe("Abschnitt „" .. name .. "“ läuft durch", false, warum) end
end
local function nah(a: number, b: number, tol: number?): boolean return math.abs(a - b) <= (tol or 0.01) end

-- ---------- 1) Listen ----------
abschnitt("Listen", function()
	pruefe("Sechs neue Fähigkeiten hängen hinten an der Liste", #KP.NEU == 6 and #P.LISTE == 50 and P.VON.start ~= nil and P.VON.koeder ~= nil, #P.LISTE)
	local gut = true
	for _, c in KP.KOMBOS do gut = gut and P.VON[c.a] ~= nil and P.VON[c.b] ~= nil end
	pruefe("Acht Kombos aus Fähigkeiten, die es gibt", gut and #KP.KOMBOS == 8, #KP.KOMBOS)
	local PB = holen("client/PerkBild")
	local fehlt = ""
	for _, s in KP.SONDER do
		if not PB.MODELLE["r_" .. s.id] then fehlt ..= s.id .. " " end
		for id, v in s.regeln or {} do
			local satz = Fe.sauber({ modus = "kl", [id] = v })
			if satz[id] ~= v then fehlt ..= s.id .. "/" .. id .. " " end
		end
	end
	for _, u in KP.NEU do if not PB.MODELLE[u.id] then fehlt ..= u.id .. " " end end
	pruefe("Neun Sonderrunden: jede hat ein Bild, alle Werte sind auch privat einstellbar", #KP.SONDER == 9 and fehlt == "", fehlt)
	local k1, p1 = KP.kombo({ slow = 1 }, "chain")
	pruefe("Kombo-Hinweis: Kettenblitz zu Frost ergibt Eissturm, ohne Frost nichts", k1 ~= nil and k1.id == "eis" and p1 == "slow" and KP.kombo({}, "chain") == nil and KP.kombo({ slow = 1, chain = 1 }, "chain") == nil)
	KP.imTopf(false)
	local da = false
	for _ = 1, 60 do for _, id in R.perkAngebot({}, 4) do if P.VON[id].aus or table.find({ "start", "reserve", "sammler", "wall", "beben", "koeder" }, id) then da = true end end end
	pruefe("Ohne Extras liegt keine neue Fähigkeit im Topf", not da)
end)

skript("server/Main", sv)
local Kampf, Netz, Karten, G, Zu, Kl = geladen["server/Kampf"], geladen["shared/Netz"], geladen["server/Karten"], geladen["server/Rundenregeln"], geladen["server/Zusatz"], geladen["server/Klmehr"]
M.karte = function() return Karten.ordner end
local Aktion = Netz.holen("Aktion")
local function dazu(name: string, id: number): any
	local sp = M.spieler(name, id, false)
	Sp.PlayerAdded:Fire(sp)
	return sp
end
local ich = dazu("Eins", 4001)
local botsFrei = false
local function ruhe()
	for _, k in Kampf.liste do
		if k.spieler then k.stillSek = 0 end
		if k.bot and not botsFrei then k.stunBis = 1e9 end
		if k.bot and k.lebt and k.wurzel then
			local p = k.wurzel.Position
			if k.hum.FloorMaterial == Enum.Material.Air then
				k.probeLuft = k.probeLuft or { ab = M.jetzt(), y = p.Y }
				local t = math.clamp((M.jetzt() - k.probeLuft.ab) / 0.9, 0, 1)
				k.wurzel.CFrame += V3.new(0, k.probeLuft.y + (k.hum.JumpHeight or 6) * math.sin(t * math.pi) - p.Y, 0)
				k.wurzel.AssemblyLinearVelocity = V3.new(0, 40 * math.cos(t * math.pi), 0)
			elseif k.probeLuft then
				k.wurzel.CFrame += V3.new(0, k.probeLuft.y - p.Y, 0)
				k.probeLuft = nil
			end
		end
	end
end
local function lauf(sek: number, je: (() -> ())?)
	M.lauf(sek, function()
		ruhe()
		if je then je() end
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
local function ichK(): any return Kampf.von(ich) end
local function bots(): { any }
	local l = {}
	for _, k in Kampf.liste do if k.bot then table.insert(l, k) end end
	return l
end
local function gib(k: any, ups: any)
	k.ups = ups
	Kampf.aufstellen(k, k.wurzel.Position)
	k.schutzBis = 0
end
local function hin(k: any, x: number, z: number) k.figur:PivotTo(M.CFrame.new(x, 2.6, z)) k.wurzel.AssemblyLinearVelocity = V3.zero end
-- bringt die Runde zu Ende (sieger = nil: der Mensch) und nimmt in der Wahl immer die erste Karte
local function weiter(sieger: any?): boolean
	local s = sieger or ichK()
	for _, k in table.clone(Kampf.liste) do if k ~= s and k.lebt then Kampf.tot(k, s, false) end end
	return bis(function() return stand[ich].klPhase == "wahl" end, 6)
end
local function waehlen(): boolean
	local nr = Kl.runde_ and Kl.runde_.nr or 0
	return bis(function()
		if stand[ich].klWahl then Aktion.OnServerEvent:Fire(ich, "perk", 1) end
		return Kl.runde_ and Kl.runde_.nr > nr and stand[ich].klPhase == "kampf"
	end, 40)
end
pruefe("Klassik beginnt", bis(function() return stand[ich] and stand[ich].phase == "spiel" and stand[ich].modus == "kl" and #Kampf.liste > 0 end, 90))
lauf(0.5)
for _, k in Kampf.liste do k.schutzBis = 0 end

abschnitt("Runde 1", function()
	local m = stand[ich].mehr
	pruefe("Runde 1 ist eine gewöhnliche Runde", m ~= nil and m.nr == 1 and m.sonder == nil and Kl.runde_.sonder == nil and workspace.Gravity == 93.75 and ichK().maxHp == 100)
	pruefe("Im Match liegen die neuen Fähigkeiten im Topf", P.VON.start.aus == nil)
end)

-- ---------- 2) Neue Fähigkeiten ----------
abschnitt("Fähigkeiten", function()
	local k, b = ichK(), bots()[1]
	hin(k, 0, 0)
	hin(b, 6, 0)
	gib(k, { start = 1 })
	lauf(0.15)
	local t1 = k.figur:GetAttribute("Tempo")
	Kampf.schaden(k, 20, b, false, nil, { fx = true })
	local hp1 = k.hp
	lauf(6.2)
	pruefe("Blitzstart: 6 s lang 30 % schneller und 40 % weniger Schaden, danach normal", nah(t1, 1.3, 0.02) and k.figur:GetAttribute("Tempo") == 1 and nah(hp1, 88), string.format("%.2f, %.1f Leben", t1, hp1))
	gib(k, { reserve = 1 })
	k.ammo = 0
	lauf(0.15)
	local voll = k.ammo == k.werte.mag
	k.ammo = 0
	lauf(0.5)
	local leer = k.ammo < k.werte.mag
	pruefe("Reservemagazin: leer wird sofort voll, dann erst wieder nach 8 s", voll and leer and (effekte.kl_reserve or 0) == 1)
	gib(k, { sammler = 2 })
	local opfer = bots()[3]
	Kampf.tot(opfer, k, false)
	pruefe("Schrottsammler Stufe 2: Ein Abschuss gibt 20 Leben dazu", k.maxHp == 120 and k.hp == 120 and k.hum.MaxHealth == 120, k.maxHp)
	gib(k, {})
	pruefe("Schrottsammler: In der nächsten Runde ist es wieder normal", k.maxHp == 100)
	gib(k, { wall = 1 })
	k.hp = 40
	Kampf.schaden(k, 20, b, false, nil, { fx = true })
	local nach1 = k.hp
	lauf(3.2)
	Kampf.schaden(k, 10, b, false, nil, { fx = true })
	pruefe("Notpanzer: unter 30 % Leben halber Schaden für 3 s, nur einmal", nah(nach1, 30) and nah(k.hp, 20) and k.figur:GetAttribute("Notpanzer") == nil, nach1 .. ", " .. k.hp)
	gib(k, { koeder = 1 })
	local vorher = effekte.kl_koeder or 0
	Kampf.schaden(k, 40, b, false, nil, { fx = true })
	lauf(0.05)
	local frueh = (effekte.kl_koeder or 0) - vorher
	Kampf.schaden(k, 20, b, false, nil, { fx = true })
	lauf(0.1)
	local da = nil
	for _, m in workspace:GetChildren() do if m:GetAttribute("Koeder") then da = m end end
	local eins = (effekte.kl_koeder or 0) - vorher
	Kampf.schaden(k, 5, b, false, nil, { fx = true })
	lauf(4.4)
	local noch = nil
	for _, m in workspace:GetChildren() do if m:GetAttribute("Koeder") then noch = m end end
	pruefe("Köder: Beim ersten Treffer unter halbem Leben bleibt ein falscher Roboter 4 s stehen, nur einmal", frueh == 0 and eins == 1 and da ~= nil and noch == nil and (effekte.kl_koeder or 0) - vorher == 1)
end)

abschnitt("Nachbeben", function()
	local k, l = ichK(), bots()
	local b, fern = l[1], l[2]
	gib(b, {})
	gib(fern, {})
	local function sprung(hoch: number)
		k.hum.FloorMaterial = Enum.Material.Air
		for i = 0, 6 do
			k.figur:PivotTo(M.CFrame.new(0, 2.6 + hoch * math.sin(i / 6 * math.pi), 0))
			k.wurzel.AssemblyLinearVelocity = V3.new(0, if i < 3 then 30 else -30, 0)
			k.hum.FloorMaterial = Enum.Material.Air
			Kl.schritt(0.05)
		end
		k.figur:PivotTo(M.CFrame.new(0, 2.6, 0))
		k.wurzel.AssemblyLinearVelocity = V3.zero
		k.hum.FloorMaterial = Enum.Material.Concrete
		Kl.schritt(0.05)
	end
	gib(k, { beben = 1 })
	hin(b, 5, 0)
	hin(fern, 14, 0)
	b.hp, fern.hp = 100, 100
	sprung(2)
	local niedrig = b.hp
	sprung(5)
	local ein = b.hp
	sprung(5)
	pruefe("Nachbeben: Sprung ab 3 Höhe, 25 Schaden bis 8 Studs, alle 4 s; ein Hüpfer reicht nicht", niedrig == 100 and nah(ein, 75) and nah(b.hp, 75) and fern.hp == 100, niedrig .. ", " .. ein .. ", " .. b.hp)
	gib(k, { beben = 1, triple = 1 })
	b.hp = 100
	hin(fern, 10, 0)
	sprung(5)
	pruefe("Kombo Meteor: 45 Schaden bis 12 Studs", nah(b.hp, 55) and nah(fern.hp, 55), b.hp .. ", " .. fern.hp)
end)

abschnitt("Nachbeben am Stachelpanzer", function()
	local l = bots()
	local k, stachel, noch = l[3], l[1], l[2]
	local function auf(q: any, ups: any)
		q.ups = ups
		Kampf.aufstellen(q, V3.new(0, 3, 0))
		q.schutzBis = 0
	end
	auf(stachel, { thorns = 2 })
	auf(noch, {})
	auf(k, { beben = 1, sprint = 1 })
	hin(ichK(), 0, 30)
	hin(k, 0, 0)
	hin(stachel, 4, 0)
	hin(noch, -4, 0)
	stachel.hp, noch.hp, k.hp, k.klBebenAb = 100, 100, 1, 0
	local reihe = table.clone(Kampf.liste)
	table.remove(Kampf.liste, table.find(Kampf.liste, stachel) :: number)
	table.insert(Kampf.liste, 1, stachel) -- der mit den Stacheln ist zuerst dran, danach kommt noch einer
	local fehler = Zu.fehler
	k.klHoch, k.klTief, k.klFaellt = 12, 2.6, true
	k.hum.FloorMaterial = Enum.Material.Concrete
	lauf(0.15)
	pruefe("Nachbeben: Wer dabei am Stachelpanzer fällt, bringt nichts durcheinander", not k.lebt and Zu.fehler == fehler, tostring(k.lebt) .. " / " .. (Zu.fehler - fehler))
	for i, q in reihe do Kampf.liste[i] = q end
	auf(k, {})
	auf(stachel, {})
end)

-- ---------- 3) Kombos ----------
abschnitt("Kombos", function()
	local k, l = ichK(), bots()
	local b, c = l[1], l[2]
	effekte.kl_kombo = 0
	k.klGesehen = nil
	gib(k, { slow = 1, chain = 1 })
	gib(k, { slow = 1, chain = 1 })
	pruefe("Kombo: Die große Ansage kommt nur beim ersten Mal", effekte.kl_kombo == 1 and letzter.kl_kombo.id == "eis", effekte.kl_kombo)
	gib(b, {})
	gib(c, {})
	hin(b, 6, 0)
	hin(c, 9, 0)
	b.langsamBis, c.langsamBis = 0, 0
	Kampf.schaden(c, 10, k, false, nil, { fest = true, quelle = b.wurzel.Position, neben = true })
	pruefe("Eissturm: Der überspringende Blitz bremst", (c.langsamBis or 0) > M.jetzt() + 1)
	gib(k, { leech = 1, lastst = 1 })
	k.hp = 20
	Kampf.schaden(b, 20, k, false, nil, { fx = true })
	local einfach = k.hp - 20
	lauf(0.05)
	pruefe("Ölrausch: unter 30 % Leben heilt der Vampirkern doppelt", einfach > 0 and nah(k.hp - 20, einfach * 2, 0.6), einfach .. " → " .. (k.hp - 20))
	k.hp = 80
	Kampf.schaden(b, 20, k, false, nil, { fx = true })
	einfach = k.hp - 80
	lauf(0.05)
	pruefe("Ölrausch: darüber nicht", nah(k.hp - 80, einfach, 0.01))
	gib(b, { giant = 1, tank = 1 })
	hin(b, 6, 0)
	gib(k, {})
	b.klRuhe = nil
	local vor = b.hp
	Kampf.schaden(b, 20, k, false, nil, { fx = true })
	local erst = vor - b.hp
	Kampf.schaden(b, 20, k, false, nil, { fx = true })
	local zweit = vor - erst - b.hp
	pruefe("Festung: Nach 5 s Ruhe zählt der erste Treffer nur halb, der nächste ganz", erst > 0 and nah(erst * 2, zweit, 0.05), erst .. ", " .. zweit)
	gib(k, { knock = 1 })
	local kn = k.werte.p.knock
	b.wurzel.AssemblyLinearVelocity = V3.zero
	Kampf.schaden(b, 5, k, false, nil, { fx = true })
	local v = b.wurzel.AssemblyLinearVelocity.Magnitude
	lauf(0.05)
	pruefe("Festung: kein Rückstoß, und der Angreifer behält seinen Vorschlaghammer", v < 0.5 and kn > 0 and k.werte.p.knock == kn, v)
	gib(b, {})
	hin(b, 6, 0)
	gib(k, { spd = 1, boots = 1 })
	hin(k, 0, 0)
	for _ = 1, 24 do
		k.wurzel.AssemblyLinearVelocity = V3.new(k.hum.WalkSpeed * 1.35, 0, 0)
		Kl.schritt(0.1)
	end
	b.wurzel.AssemblyLinearVelocity = V3.zero
	Kampf.schaden(b, 5, k, false, nil, { fx = true })
	local v1 = b.wurzel.AssemblyLinearVelocity.X
	b.wurzel.AssemblyLinearVelocity = V3.zero
	Kampf.schaden(b, 5, k, false, nil, { fx = true })
	pruefe("Überschall: Nach 2 s Sprint stößt nur der erste Treffer weg", v1 > 20 and b.wurzel.AssemblyLinearVelocity.Magnitude < 1, v1)
	gib(k, { mag = 1, rel = 1 })
	k.ladenBis = M.jetzt() + 0.05
	local t0 = k.figur:GetAttribute("Tempo")
	lauf(0.25)
	local t1 = k.figur:GetAttribute("Tempo")
	lauf(2.3)
	pruefe("Trommelfeuer: nach dem Laden 2 s lang 15 % schneller", nah(t1 / t0, 1.15, 0.01) and nah(k.figur:GetAttribute("Tempo"), t0, 0.01), t1 / t0)
	-- Giftwolke: nur bei eigenen Schüssen mit Sprengköpfen
	gib(k, { poison = 1, boom = 1 })
	hin(b, 6, 0)
	hin(c, 30, 0)
	b.hp = 100
	k.imSchuss = true
	Kl.knall(b.wurzel.Position, k.werte.p.explode / 16, 10, k)
	Kl.knall(b.wurzel.Position, k.werte.p.explode / 16, 10, k)
	k.imSchuss = nil
	local gleich = b.hp
	lauf(0.45)
	local ab = b.hp
	lauf(3.5)
	pruefe("Giftwolke: erst nach einer halben Sekunde Warnung, dann 4 je halbe Sekunde, 3 s lang, nie zwei auf einmal", gleich == 100 and ab >= 96 and b.hp <= 80 and b.hp >= 72, gleich .. ", " .. ab .. ", " .. b.hp)
	-- Minenfeld
	gib(c, { mines = 1, dbomb = 1 })
	hin(c, 0, 12)
	gib(k, {})
	hin(k, 0, -12)
	table.clear(Kampf.minen)
	Kampf.tot(c, k, false)
	local zahl, meine = 0, true
	for _, m in Kampf.minen do
		if m.von == c then zahl += 1 end
	end
	pruefe("Minenfeld: Beim Zerfallen bleiben Minen zurück, höchstens drei", zahl >= 1 and zahl <= 3 and meine, zahl)
	table.clear(Kampf.minen)
end)

-- ---------- 4) Karten-Wahl ----------
abschnitt("Karten-Wahl", function()
	pruefe("Runde 1 endet, die Wahl beginnt", weiter())
	lauf(0.1)
	local s, k = stand[ich], ichK()
	pruefe("Während der Wahl steht die Sonderrunde schon fest", Kl.naechste ~= nil and s.mehr.naechste == Kl.naechste and s.mehr.sonder == nil, Kl.naechste)
	local alt = table.concat((function() local l = {} for _, u in s.klWahl do table.insert(l, u.id) end return l end)(), ",")
	Aktion.OnServerEvent:Fire(ich, "mehr", "mischen")
	lauf(0.05)
	s = stand[ich]
	local doppelt = 0
	for _, u in s.klWahl do if string.find("," .. alt .. ",", "," .. u.id .. ",", 1, true) then doppelt += 1 end end
	pruefe("Neu mischen: ebenso viele, lauter andere Karten, der Vorrat sinkt", s.mehr.mischen == 0 and doppelt == 0 and #s.klWahl > 0, alt)
	local jetzt = s.klWahl[1].id
	Aktion.OnServerEvent:Fire(ich, "mehr", "mischen")
	lauf(0.05)
	pruefe("Neu mischen: Ohne Vorrat ändert sich nichts", stand[ich].klWahl[1].id == jetzt and stand[ich].mehr.mischen == 0)
	-- Goldkarte
	Kl.WERTE.gold = 1
	k.ups = {}
	local a = Kl.angebot(k, 3)
	Kl.WERTE.gold = 0
	Kl.welt.Z.kl.angebot[k] = a
	Kl.welt.senden(ich)
	local g = stand[ich].mehr.gold
	pruefe("Goldkarte: Eine Karte ist golden, und nur eine mit zwei freien Stufen", g ~= nil and P.VON[a[g]].max >= 2, g)
	local id = a[g]
	Aktion.OnServerEvent:Fire(ich, "perk", g)
	lauf(0.05)
	pruefe("Goldkarte: Sie gibt zwei Stufen", k.ups[id] == 2 and stand[ich].mehr.gold == nil, k.ups[id])
	-- Pechschutz
	local treffer = true
	for _ = 1, 40 do
		local x = { ups = {}, ohneSelten = 3 }
		local l = Kl.angebot(x, 4)
		local gut = false
		for _, i in l do local r = P.VON[i].r gut = gut or r == "r" or r == "e" or r == "l" end
		treffer = treffer and gut and x.ohneSelten == 0
	end
	pruefe("Pechschutz: Nach dreimal nichts Seltenem ist sicher etwas dabei", treffer)
	-- Bots
	local n, falsch = 0, 0
	for _ = 1, 300 do
		local x = { ups = { slow = 1 }, bot = true, neuMischen = 0 }
		local l = Kl.angebot(x, 4)
		if table.find(l, "chain") then
			if #l == 1 then n += 1 else falsch += 1 end
		end
	end
	pruefe("Bots nehmen die Karte, die eine Kombo ergibt", n > 0 and falsch == 0, n .. ", falsch " .. falsch)
end)

-- ---------- 5) Alle Sonderrunden ----------
abschnitt("Sonderrunden", function()
	local folge, zuletzt = {}, nil
	if stand[ich].klPhase == "kampf" then weiter() end -- je nach Takt hat die Runde nach der letzten Wahl schon begonnen
	-- Das Ziel hoch genug, damit keine Entscheidung dazwischenkommt: Punkte immer zurücksetzen
	for _, so in KP.SONDER do
		Kl.fest = so.id
		Kl.naechste = so.id
		if not waehlen() then
			pruefe("Sonderrunde " .. so.id .. " beginnt", false)
			return
		end
		lauf(0.2)
		gib(ichK(), {}) -- die eben gewählte Karte darf die Zahlen nicht verschieben
		lauf(0.1)
		local k, b = ichK(), bots()[1]
		local m = stand[ich].mehr
		local r: any = so.regeln or {}
		local gut = m.sonder == so.id
			and nah(workspace.Gravity, 93.75 * (r.schwerkraft or 100) / 100, 0.5)
			and k.maxHp == (r.leben or 100)
			and (r.munition ~= "endlos" or k.werte.endlos == true)
			and Kampf.sichtWeit == (so.sicht or 160)
			and (r.tempo == nil or k.hum.WalkSpeed ~= 0)
		pruefe("Sonderrunde " .. so.n .. ": gilt für alle und steht im Stand", gut, string.format("%s, Schwerkraft %.1f, %d Leben, Sicht %d", tostring(m.sonder), workspace.Gravity, k.maxHp, Kampf.sichtWeit))
		if so.id == "dick" then
			local kopf = k.figur:FindFirstChild("Head")
			pruefe("Dickschädel: Die Trefferfläche ist 1,6-mal so groß", kopf ~= nil and nah(kopf.Size.X, 1.5 * 1.6 * (k.groesse or 1), 0.05) and k.kopfMal == 1.6, kopf and kopf.Size.X)
		end
		if so.id == "kopf" then
			b.schutzBis = 0
			local hp = b.hp
			Kampf.schaden(b, 10, k, false, nil, { fx = true })
			pruefe("Nur Kopf: Ein Treffer am Körper zählt nicht", b.hp == hp)
		end
		-- dazwischen eine gewöhnliche Runde: alles zurück
		k.punkte = 0
		Kl.fest = nil
		Kl.runde_.nr = 2
		weiter()
		for _, q in Kampf.liste do q.punkte = 0 end
		Kl.naechste = nil
		waehlen()
		lauf(0.2)
		local n = ichK()
		local heil = workspace.Gravity == 93.75 and n.maxHp - 25 * (n.ups.hp or 0) <= 100 + 100 and Kampf.sichtWeit == 160 and n.kopfMal == nil and not n.werte.endlos and stand[ich].mehr.sonder == nil and G.wert("leben") == 100 and G.wert("tempo") == 100
		if not heil then pruefe("Nach " .. so.n .. " ist alles wieder normal", false, workspace.Gravity .. ", " .. n.maxHp .. ", " .. Kampf.sichtWeit) end
		zuletzt = heil
		for _, q in Kampf.liste do q.ups = {} end
		weiter()
		for _, q in Kampf.liste do q.punkte = 0 end
		if not zuletzt then return end
	end
	pruefe("Nach jeder Sonderrunde ist die nächste wieder ganz normal", zuletzt == true)
end)
abschnitt("Plan der Sonderrunden", function()
	Kl.fest = nil
	Kl.beginn()
	local da, doppelt, ungerade = {}, false, false
	local runde = Kl.runde_
	for nr = 2, 19 do
		for _, q in Kampf.liste do q.punkte = 0 end
		Kl.runde_ = { nr = nr - 1 }
		Kl.rundeAus(nil)
		local n = Kl.naechste
		if nr % 2 == 1 and n then ungerade = true end
		if n then
			if da[n] then doppelt = true end
			da[n] = true
			Kl.runde(nr)
		end
	end
	local zahl = 0
	for _ in da do zahl += 1 end
	pruefe("Sonderrunden nur in geraden Runden, keine zweimal, alle neun kommen dran", not doppelt and not ungerade and zahl == 9, zahl)
	Kl.runde_ = runde
	G.auflegen(nil)
	Kampf.sichtWeit = 160
end)

-- ---------- 6) Ring, Zweikampf, Rache, Entscheidung ----------
abschnitt("Schrottring", function()
	Kl.naechste = nil
	waehlen()
	lauf(0.2)
	for _, k in Kampf.liste do k.schutzBis = 0 gib(k, {}) end
	local ab = Kl.runde_.ab
	effekte.kl_ring = 0
	bis(function() return Kl.ring ~= nil end, 50)
	local vor = Kl.ring and Kl.ring.ab - M.jetzt() or 0
	pruefe("Schrottring: 8 s vorher ist die Mitte zu sehen", Kl.ring ~= nil and nah(M.jetzt() - ab, 37, 0.6) and nah(vor, 8, 0.6) and effekte.kl_ring == 1, vor)
	local g = Kl.ring
	pruefe("Schrottring: Mitte höchstens 20 Studs von der Kartenmitte und begehbar", g.mitte.Magnitude <= 20.1 and Karten.frei(g.mitte.X, g.mitte.Z, 1))
	local alle0 = true
	for _, k in Kampf.liste do if k.lebt and (k.wurzel.Position - g.mitte).Magnitude > g.r0 + 2 then alle0 = false end end
	pruefe("Schrottring: Am Anfang steht niemand draußen", alle0)
	bis(function()
		for _, q in Kampf.liste do q.hp = q.maxHp end -- die Bots stehen hier still: Der Ring soll niemanden erledigen, ehe er zu ist
		return M.jetzt() >= g.ab + g.dauer + 0.2
	end, 60)
	pruefe("Schrottring: nach 45 s Radius 14", nah(Kl.ringRadius(), 14, 0.01) and g.dauer == 45)
	local k, b, taeter = ichK(), bots()[1], bots()[2]
	if not b.lebt then Kampf.aufstellen(b, V3.new(0, 3, 0)) b.schutzBis = 0 end
	if not k.lebt then Kampf.aufstellen(k, V3.new(0, 3, 0)) k.schutzBis = 0 end
	if not taeter.lebt then Kampf.aufstellen(taeter, V3.new(0, 3, 0)) taeter.schutzBis = 0 end
	k.hp, k.maxHp, b.hp, b.maxHp, taeter.hp, taeter.maxHp = 100, 100, 100, 100, 1000, 1000
	hin(k, g.mitte.X, g.mitte.Z)
	hin(taeter, g.mitte.X + 3, g.mitte.Z)
	hin(b, g.mitte.X + 24, g.mitte.Z)
	lauf(2)
	pruefe("Schrottring: Drinnen passiert nichts, draußen kostet es Leben (4 je s, alle 10 s 2 mehr, höchstens 12)", k.hp == 100 and b.hp < 82 and b.hp > 70, k.hp .. ", " .. b.hp)
	hin(b, g.mitte.X + 24, g.mitte.Z)
	Kl.zahl.botAusRing = 0
	b.ki.deck = nil
	lauf(0.1)
	-- Der erste Schritt darf seitlich um eine Ecke führen. Dafür muss er, immer seinem Ziel nach, wirklich im Ring ankommen
	local ausRing, schritte, rest = Kl.zahl.botAusRing, 0, 24
	while b.ki.deck and rest > 13 and schritte < 25 do
		hin(b, b.ki.deck.X, b.ki.deck.Z)
		b.hp, b.ki.deck = 100, nil
		schritte += 1
		lauf(0.1)
		rest = V3.new(b.wurzel.Position.X - g.mitte.X, 0, b.wurzel.Position.Z - g.mitte.Z).Magnitude
	end
	pruefe("Schrottring: Ein Bot draußen geht Richtung Mitte, auch mitten im Gefecht, und kommt im Ring an", ausRing > 0 and schritte > 0 and rest <= 13, string.format("%d-mal, %d Schritte, noch %.1f Studs", ausRing, schritte, rest))
	hin(b, g.mitte.X + 24, g.mitte.Z)
	b.hp = 100
	local abschuesse = taeter.k
	Kampf.schaden(b, 5, taeter, false, nil, { fx = true })
	b.hp = 3
	lauf(0.8)
	pruefe("Schrottring: Der Tod zählt für den letzten Gegner, der getroffen hat", not b.lebt and taeter.k == abschuesse + 1, taeter.k - abschuesse)
	for _, q in Kampf.liste do q.punkte = 0 end
end)
abschnitt("Rache und Zweikampf", function()
	local k = ichK()
	for _, q in table.clone(Kampf.liste) do if q ~= k and q.lebt then Kampf.tot(q, k, false) end end
	bis(function() return stand[ich].klPhase == "wahl" end, 6)
	for _, q in Kampf.liste do q.punkte = 0 q.klRache = nil end
	local boese = bots()[1]
	k.klRache = boese
	Kl.naechste = nil
	waehlen()
	lauf(0.3)
	pruefe("Rache: Der letzte Zerstörer ist in der nächsten Runde markiert, nur für mich", stand[ich].mehr.rache == boese.id and boese.klRacheZiel == nil)
	k.neuMischen = 1
	effekte.kl_zwei = 0
	Kl.ring = nil
	Kampf.tot(boese, k, false)
	lauf(0.05)
	pruefe("Rache: Geglückt, einmal öfter neu mischen, höchstens zwei auf Vorrat", k.neuMischen == 2 and (effekte.kl_rache or 0) == 1 and stand[ich] ~= nil, k.neuMischen)
	k.klRacheZiel = bots()[2]
	Kampf.tot(bots()[2], k, false)
	pruefe("Rache: Mehr als zwei gibt es nicht", k.neuMischen == 2)
	local uebrig = 0
	for _, q in table.clone(Kampf.liste) do
		if q ~= k and q.lebt then
			uebrig += 1
			if uebrig > 1 then Kampf.tot(q, k, false) end
		end
	end
	lauf(0.3)
	pruefe("Zweikampf: Sind nur noch zwei übrig, kommt die Tafel und sofort der Ring", (effekte.kl_zwei or 0) == 1 and letzter.kl_zwei.a ~= nil and Kl.ring ~= nil and Kl.ring.ab - M.jetzt() <= 3.1, effekte.kl_zwei)
end)
abschnitt("Entscheidung", function()
	local k, l = ichK(), bots()
	Kl.fest = "mond"
	k.punkte = 0
	for _, b in l do b.punkte = 0 end
	l[1].punkte = 3
	local lebt = l[1]
	if not lebt.lebt then Kampf.aufstellen(lebt, V3.new(0, 3, 0)) end
	for _, q in table.clone(Kampf.liste) do if q ~= lebt and q.lebt then Kampf.tot(q, lebt, false) end end
	bis(function() return stand[ich].klPhase == "wahl" end, 6)
	pruefe("Entscheidung: Vor ihr wird keine Sonderrunde angesagt, auch wenn eine dran wäre", Kl.naechste == nil and stand[ich].mehr.naechste == nil and l[1].punkte == 4, l[1].punkte)
	local vor = 0
	for _, x in k.ups do vor += x end
	lauf(0.1)
	Aktion.OnServerEvent:Fire(ich, "perk", 1)
	lauf(0.3)
	local zweite = stand[ich].klWahl ~= nil and stand[ich].klPhase == "wahl"
	Aktion.OnServerEvent:Fire(ich, "perk", 1)
	lauf(0.3)
	local dritte = stand[ich].klWahl ~= nil and stand[ich].klPhase == "wahl"
	local nach = 0
	for _, x in k.ups do nach += x end
	pruefe("Entscheidung: Wer höchstens einen Sieg hat, bekommt vorher eine zweite Karte, keine dritte", zweite and not dritte and nach == vor + 2, nach - vor)
	bis(function() return stand[ich].klPhase == "kampf" end, 40)
	local ab = Kl.runde_.ab
	pruefe("Entscheidung: Sie ist nie eine Sonderrunde", Kl.runde_.entsch == true and Kl.runde_.sonder == nil and stand[ich].mehr.entsch == true)
	for _, q in Kampf.liste do q.schutzBis = 0 end
	bis(function() return Kl.ring ~= nil end, 30)
	pruefe("Entscheidung: Der Ring beginnt schon nach 20 s", nah(Kl.ring.ab - ab, 20, 0.6), Kl.ring.ab - ab)
	Kl.fest = nil
	-- Matchende
	for _, q in table.clone(Kampf.liste) do if q ~= l[1] and q.lebt then Kampf.tot(q, l[1], false) end end
	if not l[1].lebt then return end
	pruefe("Das Match endet mit dem fünften Sieg", bis(function() return stand[ich].phase == "ende" end, 8), stand[ich].phase)
	bis(function() return stand[ich].phase == "pause" end, 60)
	pruefe("Danach bleibt nichts zurück: Regeln, Sicht, Topf, Ring", Kl.ring == nil and Kampf.sichtWeit == 160 and workspace.Gravity == 93.75 and P.VON.start.aus == true and Kl.runde_ == nil and Zu.fehler == 0, Zu.fehler)
end)

-- ---------- 7) Bots: ein Match ganz allein, jede Neuerung kommt vor ----------
abschnitt("Bots", function()
	botsFrei = true
	table.clear(Kl.zahl)
	bis(function() return stand[ich].phase == "spiel" and #Kampf.liste > 0 end, 90)
	-- jeder Bot fängt mit einer anderen Kombo an; dazu die neuen Fähigkeiten
	local neue = { "start", "reserve", "sammler", "wall", "beben", "koeder" }
	local nr = 0
	local gesehen: any = nil
	local ende = M.jetzt() + 1500
	local seit, langsam = M.jetzt(), 0
	local vorher = nil
	while M.jetzt() < ende and Kl.runde_ and Kl.runde_.nr < 13 do
		local rd = Kl.runde_
		if rd ~= gesehen then
			gesehen = rd
			if vorher then langsam = math.max(langsam, M.jetzt() - seit) end
			seit, vorher = M.jetzt(), rd
			for i, k in Kampf.liste do
				local c = KP.KOMBOS[(nr + i - 1) % 8 + 1]
				nr += 0
				k.ups = { [c.a] = 1, [c.b] = 1, [neue[(i + rd.nr) % 6 + 1]] = 1 }
				if k.lebt then Kampf.aufstellen(k, k.wurzel.Position) end
				k.punkte = 0
			end
			nr += 3
		end
		local k = ichK()
		if k and k.lebt and M.jetzt() - rd.ab > 4 then k.schutzBis = 0 k.hp = math.min(k.hp, 30) end
		if stand[ich].klWahl then Aktion.OnServerEvent:Fire(ich, "perk", 1) end
		lauf(0.5)
	end
	local fehlt, wieviele = "", 0
	for _, id in { "ring", "zweikampf", "start", "reserve", "sammler", "wall", "beben", "koeder", "getaeuscht", "wolke", "wolkeTreffer", "eis", "oel", "burg", "meteor", "trommel", "feld" } do
		if (Kl.zahl[id] or 0) == 0 then
			fehlt ..= id .. " "
			wieviele += 1
		end
	end
	local liste = {}
	for id, n in Kl.zahl do table.insert(liste, id .. "=" .. n) end
	table.sort(liste)
	print("    Nutzung: " .. table.concat(liste, " "))
	-- Jede einzeln ist oben fest geprüft. Hier zählt, dass Bots sie von allein benutzen; eine der seltenen darf in 12 Runden durch Zufall ausbleiben
	pruefe("Bots allein: Die Neuerungen kommen in 12 Runden vor (höchstens eine fehlt)", wieviele <= 1 and Kl.runde_ ~= nil and Kl.runde_.nr >= 13, fehlt)
	pruefe("Bots allein: keine Runde hängt (mit Wahl höchstens 150 + 40 s)", langsam < 195, langsam)
end)
pruefe("Kein Fehler im Server-Teil", #M.fehler == 0 and Zu.fehler == 0, M.fehler[1])

-- ---------- 8) Anzeige ----------
abschnitt("Anzeige", function()
	local lokal = M.spieler("Lokal", 4009, true)
	local L, Li, KB3 = holen("client/Leistung"), game:GetService("Lighting"), holen("client/Klmehrbild")
	local wahl = Instance.new("Frame")
	wahl.Visible = false
	wahl.Size = M.UDim2.fromOffset(900, 300)
	local karten: { any } = {}
	local gemeldet = 0
	local Gf: any = { wahlFenster = wahl, wahlTitel = Instance.new("TextLabel"), wahlKarten = function() return karten end, eingabe = function() return "tastatur" end, meldung = function() gemeldet += 1 end, menuOffen = false, touch = false }
	KB3.start(Gf)
	local cam = workspace.CurrentCamera
	cam.CFrame = M.CFrame.new(0, 4, 0)
	cam.ViewportSize = M.Vector2.new(1280, 720)
	local function bild(sek: number)
		local e = M.jetzt() + sek
		while M.jetzt() < e do
			KB3.bild(0.05, cam, nil)
			M.lauf(0.05)
		end
	end
	local function st(m: any, mehr: any?): any
		local s: any = { modus = "kl", phase = "spiel", klPhase = "kampf", ups = {}, mehr = m }
		for a, b in mehr or {} do s[a] = b end
		return s
	end
	for stufe = 3, 1, -1 do
		L.stufe = stufe
		for _, so in KP.SONDER do
			geladen["client/Kartenlicht"].pruefen() -- die Grafikstufe ist eben umgestellt: erst das Licht, das zu ihr gehört
			local hell0, grund0 = Li.Brightness, Li:GetAttribute("Grundlicht") -- der Server läuft weiter: Baut er mittendrin eine andere Karte, gilt danach deren Licht
			KB3.stand(nil, st({ nr = stufe * 100 + #so.id + string.byte(so.id), sonder = so.id }))
			bild(2.6)
			if Li:GetAttribute("Grundlicht") ~= grund0 and so.licht then -- genau jetzt kam eine andere Karte: noch einmal, mit deren Licht
				KB3.stand(nil, st({ nr = 0 }, { klPhase = "vorbei" }))
				bild(1.4)
				geladen["client/Kartenlicht"].pruefen()
				hell0, grund0 = Li.Brightness, Li:GetAttribute("Grundlicht")
				KB3.stand(nil, st({ nr = stufe * 1000 + #so.id + string.byte(so.id), sonder = so.id }))
				bild(2.6)
			end
			if stufe == 3 then
				pruefe("Tafel " .. so.n .. ": groß im Bild, daneben das Schild an der Uhr", KB3.tafel.Visible and KB3.tafelTitel.Text == so.n and KB3.tafelSatz.Text == so.d and KB3.schild.Visible, KB3.tafelTitel.Text)
			end
			if so.licht == "dunkel" then pruefe("Finsternis Stufe " .. stufe .. ": dunkel, aber nie schwarz", Li.Brightness <= 0.13 and Li.Ambient.R > 0.1, Li.Brightness) end
			if so.licht == "nebel" then pruefe("Nebelbank Stufe " .. stufe .. ": Sicht bis 46", nah(Li.FogEnd, 46, 1), Li.FogEnd) end
			bild(2.6)
			pruefe("Tafel ist nach gut 2,5 s wieder weg", not KB3.tafel.Visible)
			KB3.stand(nil, st({ nr = 0 }, { klPhase = "vorbei" }))
			bild(1.4)
			if so.licht then pruefe("Nach " .. so.n .. " ist das Licht wieder wie vorher (Stufe " .. stufe .. ")", (nah(Li.Brightness, hell0, 0.01) or Li:GetAttribute("Grundlicht") ~= grund0) and KB3.licht.basis == nil and #KB3.licht.waende == 0, Li.Brightness .. " statt " .. hell0) end
		end
		-- Ring und Wirkungen
		KB3.stand(nil, st({ nr = 7777 + stufe }))
		KB3.effekt("kl_ring", { x = 5, z = -3, r0 = 60, r1 = 14, vor = 3, dauer = 5 })
		KB3.effekt("kl_wolke", { pos = V3.new(3, 0, 3), r = 5, vor = 0.5, sek = 1 })
		KB3.effekt("kl_beben", { pos = V3.new(3, 0, 3), r = 12, meteor = true, u = 4009 })
		KB3.effekt("kl_stoss", { pos = V3.new(3, 2, 3), v = V3.new(1, 0, 0) })
		KB3.effekt("kl_wall", { pos = V3.new(3, 2, 3), u = 4009 })
		KB3.effekt("kl_zwei", { a = "Welle", b = "Zwei" })
		KB3.effekt("kl_kombo", { id = "eis" })
		bild(1)
		local da = workspace:FindFirstChild("KlMehr")
		pruefe("Ring Stufe " .. stufe .. ": Wand und Bodenleuchte stehen, der Radius schrumpft", da ~= nil and da:FindFirstChild("Schrottring") ~= nil and #KB3.rad.teile >= 18 and nah(KB3.ringRadius(), 60, 0.1), #KB3.rad.teile)
		bild(7.5)
		pruefe("Ring Stufe " .. stufe .. ": am Ende 14, Wolke und Beben sind weggeräumt", nah(KB3.ringRadius(), 14, 0.01) and #KB3.wirkungen == 0 and da:FindFirstChild("Giftwolke") == nil)
		KB3.stand(nil, { modus = "kl", phase = "ende" })
		bild(0.2)
		pruefe("Nach dem Match ist alles weg (Stufe " .. stufe .. ")", da:FindFirstChild("Schrottring") == nil and not KB3.tafel.Visible and not KB3.schild.Visible and not KB3.weg.Visible)
	end
	-- Endet die Runde, während „Schrottring“ über dem Fadenkreuz steht, blieb das Zeichen bis in die Lobby stehen (gemeldet am 30.12.)
	do
		KB3.stand(nil, st({ nr = 8801 }))
		KB3.effekt("kl_ring", { x = 5, z = -3, r0 = 60, r1 = 14, vor = 3, dauer = 5 })
		KB3.effekt("kl_reserve", { u = 4009 })
		bild(0.5)
		local da = KB3.zeichen.r_ring ~= nil
		KB3.stand(nil, st({ nr = 8801 }, { klPhase = "vorbei" }))
		bild(0.2)
		local gleich = KB3.zeichen.r_ring ~= nil
		bild(5)
		pruefe("Schrottring: Nach der Runde steht er nicht mehr über mir, auch die übrigen Zeichen laufen ab", da and not gleich and next(KB3.zeichen) == nil, tostring(da) .. " / " .. tostring(gleich) .. " / " .. tostring(next(KB3.zeichen)))
		KB3.stand(nil, { modus = "kl", phase = "ende" })
	end
	-- Dickschädel: sichtbarer Kopf genau so viel größer
	do
		local f = holen("shared/Bau").roboter({ name = "Kopf", farbe = M.Color3.new(1, 0, 0), akzent = M.Color3.new(0, 1, 1), arm = M.Color3.new(0.3, 0.3, 0.3), waffe = 1 })
		f:SetAttribute("KopfMal", 1.6)
		f.Parent = workspace
		local kup = f:FindFirstChild("Kuppel")
		local vor = kup.Size.X
		KB3.kopfGross(f)
		KB3.kopfGross(f)
		pruefe("Dickschädel: Der sichtbare Kopf wächst genauso, auch bei zweimal Ansehen", nah(kup.Size.X / vor, 1.6, 0.01), kup.Size.X / vor)
		f:Destroy()
	end
	-- Karten: Kombo-Band, Goldrahmen, neu mischen
	for i = 1, 4 do
		local b = Instance.new("TextButton")
		local bu = Instance.new("Frame")
		bu.Name, bu.Position, bu.Size, bu.Parent = "Buehne", M.UDim2.fromOffset(9, 24), M.UDim2.fromOffset(100, 100), b
		b.Parent = wahl
		karten[i] = b
	end
	wahl.Visible = true
	KB3.stand(nil, st({ nr = 1, mischen = 1, gold = 2, naechste = "dunkel" }, { klPhase = "wahl", ups = { slow = 1 }, klWahl = { { id = "chain" }, { id = "hp" }, { id = "spd" }, { id = "mag" } } }))
	bild(0.2)
	local mi, nae = wahl:FindFirstChild("Mischen"), wahl:FindFirstChild("Naechste")
	pruefe("Karten: Kombo-Band auf der passenden, Goldrahmen auf der goldenen, sonst nichts", karten[1]:FindFirstChild("Kombo") ~= nil and karten[2]:FindFirstChild("Gold") ~= nil and karten[3]:FindFirstChild("Kombo") == nil and karten[1]:FindFirstChild("Gold") == nil)
	pruefe("Kombo-Band: oben, was dabei herauskommt, darunter womit", karten[1].Kombo.Wort.Text == "Kombo: Eissturm" and karten[1].Kombo:FindFirstChild("Mit") ~= nil and karten[1].Kombo.Mit.Text == "+ " .. P.VON.slow.n, karten[1].Kombo.Wort.Text)
	pruefe("Karten: „Neu mischen (1)“ und die nächste Sonderrunde stehen dabei", mi.Visible and string.find(mi.Wort.Text, "Neu mischen (1)", 1, true) ~= nil and nae.Visible and nae.Wort.Text == "Finsternis", mi.Wort.Text)
	pruefe("Taste E mischt, danach ist sie verbraucht; Erklärung nur beim ersten Mal", KB3.taste(Enum.KeyCode.E) == true and KB3.taste(Enum.KeyCode.F) == nil and gemeldet == 2, gemeldet)
	KB3.stand(nil, st({ nr = 1, mischen = 0 }, { klPhase = "wahl", klWahl = { { id = "chain" } } }))
	bild(0.1)
	pruefe("Ohne Vorrat ist der Knopf weg, und E tut nichts", not mi.Visible and KB3.taste(Enum.KeyCode.E) == nil and not nae.Visible)
	-- Am kleinsten Handy: echte Oberfläche, Überschrift zwischen den Schildern, Meldungen unter den Karten
	cam.ViewportSize = M.Vector2.new(568, 320)
	local G2, H2 = holen("client/Gui"), holen("client/Hud")
	G2.touch = true
	G2.menu(false)
	G2.anordnen()
	Gf.wahlTitel.Size = M.UDim2.new(1, 0, 0, 26)
	wahl.Size = M.UDim2.new(0.92, 0, 0, 250)
	KB3.stand(nil, st({ nr = 1, mischen = 1, naechste = "dunkel" }, { klPhase = "wahl", klWahl = { { id = "chain" } } }))
	bild(0.1)
	local tl, frei = Gf.wahlTitel, 0
	frei = nae.Position.X.Offset + nae.Size.X.Offset
	pruefe("Handy: Die Überschrift bleibt zwischen „Nächste Runde“ und „Neu mischen“", tl.Position.X.Offset >= frei and -tl.Size.X.Offset - tl.Position.X.Offset >= mi.Size.X.Offset + 8, tl.Position.X.Offset .. " ab " .. frei)
	local vier = { { id = "chain", n = "A", d = "B", farbe = "ffffff", selten = "gewöhnlich", stufe = 1, max = 3 }, { id = "hp", n = "C", d = "D", farbe = "ffffff", selten = "gewöhnlich", stufe = 1, max = 3 } }
	local feld = H2.teile.meldungen
	local vorher = feld.Position.Y.Offset
	local function gemerkt() for _, e in { "Visible", "AnchorPoint", "Size" } do G2.wahlFenster:GetPropertyChangedSignal(e):Fire() end end -- der Nachbau meldet Änderungen nicht von selbst
	for _, rest in { 0, 30 } do
		G2.klWahl(nil)
		gemerkt()
		G2.klWahl(vier, if rest > 0 then rest else nil)
		M.lauf(0.5)
		gemerkt()
		local w2 = G2.wahlFenster
		local min = w2:FindFirstChildOfClass("UISizeConstraint").MinSize.Y
		local hoch = math.max(min, w2.Size.Y.Offset)
		local unten = w2.Position.Y.Scale * 320 + w2.Position.Y.Offset + hoch * (1 - w2.AnchorPoint.Y)
		G2.meldung("Runde 1: Bolzen gewinnt", true)
		G2.meldung("Passt keine Karte? Du kannst neu mischen.", true)
		local l, h = 0, 0
		for _, x in feld:GetChildren() do if x:IsA("TextLabel") then l += 1 h = x.Size.Y.Offset end end
		local da = feld.Position.Y.Offset
		pruefe(if rest > 0 then "Handy, Runde vorbei: Die Meldung steht unter den Karten und passt noch ins Bild" else "Handy, andere kämpfen noch: ebenso", da >= unten and da + h <= 320 and h > 0 and l == 1 and G2.eigeneText.Visible == false, string.format("Karten bis %.0f, Meldung %d bis %d, %d Stück", unten, da, da + h, l))
	end
	G2.klWahl(nil)
	gemerkt()
	pruefe("Nach der Wahl stehen Meldungen wieder am alten Platz", feld.Position.Y.Offset == vorher and G2.eigeneText.Visible == true, feld.Position.Y.Offset)
end)
pruefe("Kein Fehler in der Anzeige", #M.fehler == 0, M.fehler[1])
fehlerZeigen("Klassik neu")
print(if ok then "\nKlassik neu: alles in Ordnung (" .. n .. " Prüfungen)" else "\nKlassik neu: FEHLER")
if not ok then error("Klassik neu: rot") end
