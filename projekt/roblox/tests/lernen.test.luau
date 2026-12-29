-- ===== Lernende Bots (wird von tests/lernen.sh gestartet) =====
-- 1) Messwerk an künstlichen Menschen   2) Wer nicht zählt   3) Stile und Mischung   4) Speicher   5) Wege   6) Bots messen   7) Rechenzeit   8) Bots spielen nach ihrem Stil   (dazwischen: je Fund der Prüfer eine feste Prüfung)   9) ganzes Match mit dem echten Server
local V3, CF = M.Vector3, M.CFrame
local Karten, Kampf, Lernen, Spielstand, R, D, Netz = holen("server/Karten"), holen("server/Kampf"), holen("server/Lernen"), holen("server/Spielstand"), holen("shared/Regeln"), holen("shared/Daten"), holen("shared/Netz")
local Sp = game:GetService("Players")
local Z = Lernen.ZAHLEN
local uhr = os.clock -- echte Uhr (das Spiel selbst sieht nur die der Nachbildung)
Netz.anlegen()
M.inst("Folder", "Effekte").Parent = workspace
workspace.Gravity = 93.75
M.karte = function() return Karten.ordner end
M.budget = 1000 -- (hier sind viele Spieler zugleich da; knapp wird es nur, wo es geprüft wird)
local LAGER, STUDIO = Lernen.LAGER, Lernen.LAGER_STUDIO
local function abschnitt(name: string, f: () -> ())
	local gut, warum = xpcall(f, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not gut then pruefe("Abschnitt „" .. name .. "“ läuft durch", false, warum) end
	fehlerZeigen(name)
end
local function waffeNr(id: string): number
	for i, w in D.WAFFEN do if w.id == id then return i end end
	error("Waffe fehlt: " .. id)
end
local nr = 500000
local function mensch(kn: number?): any
	nr += 1
	local sp = M.spieler("Geheimname" .. nr, nr)
	Spielstand.laden(sp)
	local p = Spielstand.von(sp)
	p.xp, p.kn = 1e5, kn or 1
	return sp
end

-- Inhalt einer Tabelle als Text (Reihenfolge fest)
local function text(v: any): string
	if type(v) ~= "table" then return tostring(v) end
	local k = {}
	for x in v do table.insert(k, x) end
	table.sort(k, function(a, b) return tostring(a) < tostring(b) end)
	local t = {}
	for _, x in k do table.insert(t, tostring(x) .. ":" .. text(v[x])) end
	return "{" .. table.concat(t, ",") .. "}"
end

local function teil1()
Kampf.start()
M.lauf(0.1)
-- ---------- 1) Künstliche Menschen ----------
-- Jeder steht in einer eigenen Bahn (Mauern dazwischen). Sein Gegner taucht alle paar Sekunden frei vor ihm auf und verschwindet wieder hinter einer
-- Mauer. Die Puppe führt Buch, was sie wirklich tut („wahr“); das Messwerk sieht nur, was der Server sieht.
local BAHN, WEIT = 34, 150
local function feld(bahnen: number)
	local parts = {}
	for i = 1, bahnen - 1 do table.insert(parts, { 4, i * BAHN - 0.5, WEIT - 8, 1, 0, 12 }) end
	for i = 0, bahnen - 1 do table.insert(parts, { 120, i * BAHN + 1, 1, BAHN - 2, 0, 12 }) end -- dahinter verschwindet der Gegner
	Karten.bauen(1, { n = "Prüffeld", th = "hall", big = false, w = WEIT, h = bahnen * BAHN, parts = parts })
end
local HOCH = 3
local function puppe(bahn: number, bahnen: number, o: any): any
	local sp = mensch(o.kn)
	local k = Kampf.neu({ name = sp.Name, spieler = sp, team = 0 })
	k.ups = {}
	local mz = (bahn - 0.5) * BAHN - bahnen * BAHN / 2
	local zx = 110 - WEIT / 2
	Kampf.aufstellen(k, V3.new(zx - o.weit, HOCH, mz))
	Kampf.waffeSetzen(k, waffeNr(o.waffe))
	local z = Kampf.neu({ name = "Ziel", team = 1 })
	z.ups = {}
	Kampf.aufstellen(z, V3.new(zx + 25, HOCH, mz))
	z.maxHp, z.hp, z.schutzBis, k.schutzBis = 1e9, 1e9, 0, 0
	local P: any = { k = k, sp = sp, z = z, o = o, w = {}, ort = V3.new(zx - o.weit, HOCH, mz) }
	local fuss = V3.new(0, 0, 0)
	do -- Höhe, in der die Figur steht (wie sie das Spiel selbst rechnet)
		fuss = V3.new(0, k.wurzel.Size.Y / 2 + k.hum.HipHeight, 0)
	end
	local w = { gefecht = 0, seit = 0, sprung = 0, duck = 0, steht = 0, rennt = 0, zeit = 0, abstand = 0, drang = 0, schuss = 0, schau = 0, ruhig = 0, laden = 0, ladenVoll = 0, ladenGedeckt = 0, abst = {}, bin = {} }
	P.w = w
	local da, ab, seite, seiteAb, naechst = false, 0, 1, 0, 0
	local x, q, blick = zx - o.weit, 0, 0
	local feuerAb, erst, ruhigDa, sprungAb, duckBis, rueck = 0, 0, false, -9, 0, 0
	local sprungBei, duckBei, nrSicht = 0, 0, 0
	local restS, restD = 0, 0
	local phaseBis = M.jetzt() + 1 + math.random()
	P.schuss = 0
	local function stossEnde() -- auch ein abgebrochener Feuerstoß (Gegner weg, Magazin leer) ist einer
		if P.schuss > 0 then
			w.stoss, w.stossZahl = (w.stoss or 0) + P.schuss / k.werte.rate, (w.stossZahl or 0) + 1
			P.schuss = 0
		end
	end
	function P.bild(dt: number)
		if not k.lebt or not k.wurzel then return end
		local jetzt = M.jetzt()
		w.zeit += dt
		if jetzt >= phaseBis then
			da = not da
			ab = jetzt
			phaseBis = jetzt + (if da then 4.5 else o.versteckt or 3)
			if da then
				nrSicht += 1
				z.wurzel.CFrame = CF.new(zx, HOCH, mz)
				feuerAb, erst, ruhigDa = jetzt + o.reaktion * (0.8 + 0.4 * math.random()) + (M.ping or 0), 0, false
				w.reaktion = (w.reaktion or 0) + (feuerAb - ab - (M.ping or 0))
				w.sichten = nrSicht
				seite, naechst = if q > 0 then -1 else 1, jetzt + o.seitAb(math.random())
				if o.rueckzug and nrSicht % 2 == 0 then rueck = jetzt + 2 end
			else
				z.wurzel.CFrame = CF.new(zx + 25, HOCH, mz)
				stossEnde()
			end
		end
		local tempo, vx, vz, soll = 0, 0, 0, 0
		if da then
			w.gefecht += dt
			local d = zx - x
			w.abstand += math.sqrt(d * d + q * q) * dt
			if o.schritt > 0 then
				if jetzt >= naechst or q * seite > 11 then
					seite = -seite
					w.seit += 1
					if seiteAb >= ab then table.insert(w.abst, jetzt - seiteAb) end
					seiteAb = jetzt
					naechst = jetzt + o.seitAb(math.random())
				end
				vz = seite * o.schritt
			end
			if o.vor and x < zx - 9 then vx = o.vor end
			if rueck > 0 and jetzt >= rueck then
				if jetzt < rueck + dt * 1.5 then
					k.hp = k.maxHp * o.rueckzug
					k.letzterSchaden = jetzt
				end
				vx, vz = -12, 0
				if jetzt > rueck + 1 then rueck = 0 end
			end
			restS += dt
			restD += dt
			if o.sprung > 0 and restS >= sprungBei and jetzt < phaseBis - 0.7 then
				sprungAb, restS, sprungBei = jetzt, 0, 60 / o.sprung * (0.7 + math.random() * 0.6)
				w.sprung += 1
			end
			if o.duck > 0 and restD >= duckBei and jetzt < phaseBis - 0.7 and jetzt > sprungAb + 0.7 then
				duckBis, restD, duckBei = jetzt + 0.5, 0, 60 / o.duck * (0.7 + math.random() * 0.6)
				w.duck += 1
			end
			w.drang += -(vx * (x - zx) + vz * q) / math.max(0.5, d) / (16.9 * k.werte.spd) * dt
		else
			-- kein Gegner: zurück zum Ausgangspunkt rennen, dann stehen und sich umsehen
			local rest = o.rueckX or (zx - o.weit)
			local dx, dz = rest - x, -q
			local r = math.sqrt(dx * dx + dz * dz)
			if r > 0.7 then
				soll = math.atan2(dz, dx)
				if math.abs((soll - blick + math.pi) % (2 * math.pi) - math.pi) < 0.3 then vx, vz = dx / r * o.lauf, dz / r * o.lauf end -- erst umdrehen, dann loslaufen
			elseif o.schau > 0 then
				w.ruhigStehend = (w.ruhigStehend or 0) + dt
				if jetzt - ab > 1.7 and jetzt - ab < 2.4 then soll = math.rad(80) end
			end
			-- Blick woandershin als bisher (beim Laufen gilt die Laufrichtung als „bisher“)
			if vx ~= 0 or vz ~= 0 then P.bisher, P.weg = soll, nil end
			local weg = math.abs((soll - (P.bisher or 0) + math.pi) % (2 * math.pi) - math.pi) > 0.79
			if jetzt - ab > 1 then
				w.ruhig += dt
				if weg and not P.weg then w.schau += 1 end
			end
			if weg then
				P.weg = P.weg or jetzt
				if jetzt - P.weg > 1 then P.bisher, P.weg = soll, nil end
			else
				P.weg = nil
			end
		end
		local v = math.sqrt(vx * vx + vz * vz)
		if v < 2.5 then w.steht += dt elseif v > 16.9 * k.werte.spd * 1.15 then w.rennt += dt end
		x += vx * dt
		q += vz * dt
		if da then soll = math.atan2(-q, zx - x) end
		local dw = math.clamp((soll - blick + math.pi) % (2 * math.pi) - math.pi, -math.rad(o.drehen) * dt, math.rad(o.drehen) * dt)
		blick += dw
		local hoch = 0
		local ts = jetzt - sprungAb
		if ts < 0.573 then hoch = 26.87 * ts - 46.875 * ts * ts elseif jetzt < duckBis then hoch = -0.5 end
		P.ort = V3.new(x, fuss.Y + math.max(-0.5, hoch), mz + q)
		k.wurzel.CFrame = CF.lookAt(P.ort, P.ort + V3.new(math.cos(blick), 0, math.sin(blick)))
		k.hp = if rueck > 0 and jetzt >= rueck then k.hp else k.maxHp
		-- Schießen: Feuerstöße, Fehler genau nach Vorgabe
		if da and jetzt >= feuerAb and k.ladenBis <= jetzt and jetzt < phaseBis - 0.1 then
			if k.ladenBis > 0 or k.ammo > 0 then
				local takt = 1 / k.werte.rate
				if erst == 0 then erst, P.faellig = jetzt, jetzt end
				if jetzt >= P.faellig then
					P.schuss += 1
					P.faellig += takt
					if P.schuss >= o.stoss then
						stossEnde()
						P.faellig += o.pause
					end
					local auge = P.ort + V3.new(0, 1.5 + (k.wurzel.Size.Y - 2) / 2, 0)
					local hin = z.wurzel.Position + V3.new(0, 0.3, 0) - auge
					local trifft, grad = false, o.vorbei
					if jetzt - erst < 0.01 then grad = o.zielErst
					elseif not ruhigDa and jetzt - erst >= 0.35 then grad, ruhigDa = o.zielRuhig, true
					elseif math.random() < o.quote then trifft, grad = true, 0 end
					local g = math.rad(grad) * (if math.random() < 0.5 then -1 else 1)
					local c, s = math.cos(g), math.sin(g)
					local r = V3.new(hin.X * c - hin.Z * s, hin.Y, hin.X * s + hin.Z * c)
					local bin = if hin.Magnitude < 18 then "trefferNah" elseif hin.Magnitude < 40 then "trefferMittel" else "trefferWeit"
					w.bin[bin] = w.bin[bin] or { 0, 0 }
					w.bin[bin][1] += if trifft then 1 else 0
					w.bin[bin][2] += 1
					w.schuss += 1
					if P.falsch then k.wurzel.CFrame = CF.lookAt(P.ort, P.ort + V3.new(-1, 0, 0.01)) end
					Netz.holen("Schuss").OnServerEvent:Fire(sp, { { teil = if trifft then z.figur:FindFirstChild("Rumpf") else nil, pos = auge + r } }, k.wi)
				end
			end
		end
		-- Nachladen: beim gewünschten Rest, je nach Art gleich oder erst, wenn der Gegner weg ist
		if k.ladenBis == 0 and k.ammo <= k.werte.mag * o.laden and (o.offen or (not da and jetzt - ab > 0.8)) then
			stossEnde()
			w.laden += 1
			w.ladenVoll += k.ammo / k.werte.mag
			if not da then w.ladenGedeckt += 1 end
			Kampf.nachladen(k)
		elseif k.ladenBis > 0 and jetzt >= k.ladenBis then
			k.ladenBis, k.ammo = 0, k.werte.mag
		end
	end
	function P.wahr(): { [string]: number }
		local function quote(bin: string): number?
			local b = w.bin[bin]
			return if b and b[2] >= 12 then b[1] / b[2] else nil
		end
		local mittel, quadrat = 0, 0
		for _, a in w.abst do mittel += a / #w.abst end
		for _, a in w.abst do quadrat += (a - mittel) ^ 2 / #w.abst end
		return { reaktion = w.reaktion / w.sichten, zielErst = o.zielErst, zielRuhig = o.zielRuhig, stoss = w.stoss / w.stossZahl, pause = o.pause, seitwechsel = w.seit / w.gefecht,
			seitUnruhe = if #w.abst >= 5 then math.sqrt(quadrat) / mittel else nil, spruenge = w.sprung * 60 / w.gefecht, ducken = w.duck * 60 / w.gefecht, abstand = w.abstand / w.gefecht, drang = w.drang / w.gefecht,
			rueckzug = o.rueckzug, laden = if w.laden > 0 then w.ladenVoll / w.laden else nil, ladenDeckung = if w.laden > 0 then w.ladenGedeckt / w.laden else nil, stehen = w.steht / w.zeit, rennen = w.rennt / w.zeit,
			umsehen = if w.ruhig > 0 then w.schau * 60 / w.ruhig else nil,
			trefferNah = quote("trefferNah"), trefferMittel = quote("trefferMittel"), trefferWeit = quote("trefferWeit") }
	end
	return P
end
local function gleich(mittel: number, streu: number): (number) -> number
	return function(z: number) return mittel * (1 + streu * (z * 2 - 1)) end
end
local ARTEN: { any } = {
	{ n = "Stürmer", waffe = "mp5", weit = 30, vor = 5, reaktion = 0.4, zielErst = 7, zielRuhig = 4, vorbei = 5, quote = 0.4, stoss = 10, pause = 0.35, schritt = 14, seitAb = gleich(0.9, 0.35), sprung = 8, duck = 0, lauf = 21.5, drehen = 300, schau = 0, laden = 0.1, offen = true, abstand = "abstandNah" },
	{ n = "Springer", waffe = "ak47", weit = 25, reaktion = 0.35, zielErst = 9, zielRuhig = 5, vorbei = 6, quote = 0.25, stoss = 5, pause = 0.45, schritt = 14, seitAb = gleich(0.6, 0.6), sprung = 26, duck = 0, lauf = 20.5, drehen = 360, schau = 0, laden = 0.25, abstand = "abstandMittel" },
	{ n = "Lauerer", waffe = "m4", weit = 34, reaktion = 0.5, zielErst = 4, zielRuhig = 2, vorbei = 4, quote = 0.5, stoss = 3, pause = 0.6, schritt = 0, seitAb = gleich(9, 0), sprung = 0, duck = 14, lauf = 15, drehen = 150, schau = 1, laden = 0.5, versteckt = 4, abstand = "abstandMittel" },
	{ n = "Vorsichtiger", waffe = "blaster", weit = 40, reaktion = 0.7, zielErst = 6, zielRuhig = 3, vorbei = 4, quote = 0.3, stoss = 2, pause = 0.5, schritt = 8, seitAb = gleich(1.6, 0.2), sprung = 0, duck = 8, lauf = 15, drehen = 200, schau = 1, laden = 0.5, versteckt = 4, rueckzug = 0.55, abstand = "abstandMittel" },
}
-- Toleranzen: a = um so viel daneben, r = um diesen Anteil daneben (das Größere gilt). 5 Blicke je Sekunde sind grob, dafür kosten sie fast nichts
local TOL: { [string]: { number } } = { reaktion = { 0.06, 0.12 }, zielErst = { 0.7, 0.1 }, zielRuhig = { 0.7, 0.15 }, stoss = { 0.05, 0.12 }, pause = { 0.08, 0.15 }, seitwechsel = { 0.1, 0.2 }, seitUnruhe = { 0.12, 0.3 },
	spruenge = { 1, 0.15 }, ducken = { 1, 0.15 }, abstand = { 1, 0.05 }, drang = { 0.06, 0.1 }, rueckzug = { 0.06, 0 }, laden = { 0.04, 0 }, ladenDeckung = { 0.1, 0 }, stehen = { 0.05, 0 }, rennen = { 0.06, 0 }, umsehen = { 2, 0.25 }, trefferNah = { 0.05, 0.15 }, trefferMittel = { 0.05, 0.15 }, trefferWeit = { 0.05, 0.15 } }
local gemessen: { [string]: { [string]: number } } = {}
abschnitt("Messwerk", function()
	math.randomseed(4711 + (0))
	M.ping = 0.08
	feld(#ARTEN)
	Kampf.modus, Kampf.laeuft = "tdm", true
	local puppen = {}
	for i, o in ARTEN do puppen[i] = puppe(i, #ARTEN, o) end
	M.lauf(150, function()
		for _, p in puppen do p.bild(0.03) end
	end)
	for i, p in puppen do
		local ist, soll = Lernen.kennzahlen(p.k), p.wahr()
		gemessen[p.o.n] = ist
		local daneben, zahl, zeile = {}, 0, {}
		for id, s in soll do
			local t = TOL[id]
			local v = ist[if id == "abstand" then p.o.abstand else id]
			zahl += 1
			table.insert(zeile, string.format("%s %.2f/%.2f", id, v or -1, s))
			if not v or math.abs(v - s) > math.max(t[1], math.abs(s) * t[2]) then table.insert(daneben, string.format("%s %.3f statt %.3f", id, v or -1, s)) end
		end
		table.sort(zeile)
		pruefe("Messwerk: " .. p.o.n .. " – " .. zahl .. " Kennzahlen stimmen mit dem überein, was er wirklich tat", #daneben == 0 and zahl >= 14, if #daneben > 0 then table.concat(daneben, "; ") else table.concat(zeile, ", "))
		pruefe("Messwerk: " .. p.o.n .. " darf gelernt werden", Lernen.tauglich(p.k) == nil, Lernen.tauglich(p.k))
	end
	M.ping = 0
end)

-- ---------- 2) bis 5): Auswerten und Speichern, ohne Gefecht ----------
-- Ein „Server“ für sich: eigenes Lernen-Modul und eigene Liste der Kämpfer, der Speicher ist derselbe
local function server(): any
	local K2 = { liste = {}, modus = "tdm", laeuft = false, koennen = function(sp: any) return Spielstand.von(sp).kn end, feind = Kampf.feind, sicht = Kampf.sicht }
	local L2 = MOD["server/Lernen"]()
	L2.start(K2, Spielstand)
	M.lauf(0.1)
	return { K = K2, L = L2 }
end
local FAELLE = { "reaktion", "zielErst", "zielRuhig", "trefferNah", "trefferMittel", "trefferWeit", "stoss", "pause", "schussTempo", "abstandNah", "abstandMittel", "abstandWeit", "drang", "rueckzug", "laden", "ladenDeckung", "stehen", "rennen", "drehen" }
-- Ein Mensch, dessen Messblatt genau diese Kennzahlen ergibt
local function blattFuer(s: any, sp: any, w: { [string]: number }): any
	local k: any = { spieler = sp, name = sp.Name, lebt = true }
	s.L.messen(k)
	k.lernenImmer = nil
	local m = k.lernen
	m.spielzeit, m.gefecht, m.umfeld, m.ruhig, m.schuesse = 200, 60, 100, 60, 100
	for _, id in FAELLE do m.zahl[id], m.summe[id] = 100, w[id] * 100 end
	m.zahl.seit, m.zahl.sprung, m.zahl.duck, m.zahl.wechsel, m.zahl.schau = w.seitwechsel * 60, w.spruenge, w.ducken, w.zielwechsel, w.umsehen
	m.zahl.seitAb, m.summe.seitAb, m.seitQuadrat = 100, 100, 100 * (1 + w.seitUnruhe ^ 2)
	m.hinter = w.deckung * 100
	table.insert(s.K.liste, k)
	return k
end
local function art(nrGrund: number, anders: { [string]: number }?, streu: number?): { [string]: number }
	local w = {}
	for _, x in Lernen.MERKMALE do
		w[x.id] = math.clamp(x.grund[nrGrund] + (math.random() * 2 - 1) * x.skala * (streu or 0), math.max(x.min, 0.001), x.max)
		if x.id == "drang" then w[x.id] = x.grund[nrGrund] end
	end
	for id, v in (anders or {}) :: any do w[id] = v end
	return w
end
local function spielen(s: any, leute: { any }, w: (number) -> { [string]: number }, warten: number?)
	s.K.liste = {}
	for i, sp in leute do blattFuer(s, sp, w(i)) end
	s.L.matchEnde()
	if warten ~= 0 then M.lauf(warten or 8) end
end
local function leute(zahl: number, kn: number?): { any }
	local l = {}
	for i = 1, zahl do l[i] = mensch(kn) end
	return l
end
local function weg(l: { any }) for _, sp in l do sp.Parent = nil end end
-- Was die Bots eines Servers im Schnitt gelernt haben (nil = nichts), und wie viel Prozent von ihnen
local function abgeschaut(s: any, gruppe: number, id: string): (number?, number)
	local summe, zahl = 0, 0
	for _ = 1, 2000 do
		local st = s.L.stil(gruppe)
		if st.gelernt then summe, zahl = summe + st.werte[id], zahl + 1 end
	end
	return if zahl > 0 then summe / zahl else nil, zahl / 20
end
local function speicherLeer()
	M.lagerNach[LAGER], M.lagerNach[STUDIO] = {}, {}
	-- (die Namen bleiben dieselben Tabellen für neue Zugriffe: GetDataStore sucht nach dem Namen)
end
abschnitt("Wer nicht zählt", function()
	local s = server()
	local sp = mensch(1)
	local function grund(f: (any, any) -> ()): string?
		s.K.liste = {}
		local k = blattFuer(s, sp, art(1))
		f(k, k.lernen)
		return s.L.tauglich(k)
	end
	local faelle: { any } = {
		{ "ganz normal", nil, function() end },
		{ "nur 50 s dabei", "kurz", function(_, m) m.spielzeit = 50 end },
		{ "kaum im Gefecht", "kurz", function(_, m) m.gefecht = 5 end },
		{ "ein Drittel der Zeit untätig", "untaetig", function(_, m) m.still = 110 end },
		{ "12 Schüsse", "schuesse", function(_, m) m.schuesse = 12 end },
		{ "Schuss-Sperre vom Schummel-Schutz", "schummel", function(_, m) m.sperren = 1 end },
		{ "10 verdächtige Schüsse", "schummel", function(k) k.verdacht = 10 end },
		{ "ein einziger verdächtiger Schuss (Leitung)", nil, function(k) k.verdacht = 1 end },
		{ "Reaktion 0,06 s", "unmoeglich", function(_, m) m.summe.reaktion = 6 end },
		{ "99 % Treffer auf weite Entfernung", "unmoeglich", function(_, m) m.summe.trefferWeit = 99 end },
		{ "Wert ist keine Zahl (0/0)", "unmoeglich", function(_, m) m.summe.stoss = 0 / 0 end },
		{ "fast nichts gemessen", "wenig", function(_, m) m.zahl, m.summe = {}, {} end },
	}
	local falsch = {}
	for _, f in faelle do
		local g = grund(f[3])
		if g ~= f[2] then table.insert(falsch, f[1] .. ": " .. tostring(g) .. " statt " .. tostring(f[2])) end
	end
	pruefe("Wer nicht zählt: " .. #faelle .. " Fälle (zu kurz, untätig, Schummel-Schutz, unmögliche Werte …) werden richtig einsortiert", #falsch == 0, table.concat(falsch, "; "))
	-- und zwar im echten Gefecht: Einer steht nur herum, einer schießt ständig in die falsche Richtung
	feld(3)
	Kampf.modus, Kampf.laeuft = "tdm", true
	Kampf.liste = {}
	local p1, p2, p3 = puppe(1, 3, ARTEN[1]), puppe(2, 3, ARTEN[1]), puppe(3, 3, ARTEN[1])
	local jetzt0 = M.jetzt()
	M.lauf(75, function()
		p1.bild(0.03)
		p2.falsch = (M.jetzt() - jetzt0) % 6 < 3 -- die halbe Zeit schießt er, wohin er gar nicht schaut
		p2.bild(0.03)
		if M.jetzt() - jetzt0 < 20 then p3.bild(0.03) end
	end)
	local a, b, c = Lernen.tauglich(p1.k), Lernen.tauglich(p2.k), Lernen.tauglich(p3.k)
	pruefe("Wer nicht zählt: Im laufenden Gefecht fällt der Schummler auf und der Untätige heraus, der Ehrliche zählt", a == nil and b == "schummel" and c == "untaetig", string.format("%s, %s (%s verdächtige Schüsse), %s", tostring(a), tostring(b), tostring(p2.k.verdacht), tostring(c)))
	Kampf.laeuft = false
	Kampf.liste = {}
end)

abschnitt("Spielstile", function()
	math.randomseed(77)
	local s = server()
	-- ohne Daten
	local namen, zahl, schlecht = {}, 0, 0
	local function inGrenzen(st: any): boolean
		for _, x in Lernen.MERKMALE do
			local v = st.werte[x.id]
			if type(v) ~= "number" or v ~= v or v < x.von or v > x.bis then return false end
		end
		return true
	end
	for i = 1, 600 do
		local st = s.L.stil((i - 1) % 3 + 1)
		if not namen[st.name] then namen[st.name], zahl = true, zahl + 1 end
		if st.gelernt or not inGrenzen(st) then schlecht += 1 end
	end
	pruefe("Ohne Daten: Alle sechs Grundstile kommen vor, jeder Wert liegt in seinen Grenzen", zahl == 6 and schlecht == 0, zahl .. " Stile, " .. schlecht .. " schlechte")
	-- eine ganz eigene Art: springt 40-mal je Minute, wechselt 1,6-mal je Sekunde die Seite, reagiert in 0,25 s
	local EIGEN = { spruenge = 40, seitwechsel = 1.6, reaktion = 0.25, abstandMittel = 12 }
	local mittlere: { number }, anteile: { number } = {}, {}
	local function messen(): (number, number)
		local summe, gelernt = 0, 0
		for _ = 1, 3000 do
			local st = s.L.stil(2)
			summe += st.werte.spruenge
			if st.gelernt then gelernt += 1 end
			if not inGrenzen(st) then schlecht += 1 end
		end
		return summe / 3000, gelernt / 3000
	end
	local STUFEN = { 0, 19, 20, 40, 80, 160 }
	local da = 0
	for i, ziel in STUFEN do
		while da < ziel do
			local l = leute(math.min(8, ziel - da), 1)
			spielen(s, l, function() return art(3, EIGEN, 0.3) end, 0)
			da += #l
			M.lauf(8)
			weg(l)
		end
		mittlere[i], anteile[i] = messen()
	end
	local sanft, steigt = true, true
	for i = 2, #STUFEN do
		if mittlere[i] < mittlere[i - 1] - 0.6 then steigt = false end
		if mittlere[i] - mittlere[i - 1] > 0.4 * (40 - mittlere[1]) then sanft = false end
	end
	local zeile = {}
	for i, z in STUFEN do table.insert(zeile, string.format("%d: %.1f (%d %%)", z, mittlere[i], math.round(anteile[i] * 100))) end
	pruefe("Mehr Daten, mehr Gelerntes: Der Übergang vom Grundstil zum Gelernten ist sanft, kein Sprung über 40 %", steigt and sanft and mittlere[#STUFEN] > 30, "Sprünge je Minute nach Beiträgen " .. table.concat(zeile, ", "))
	pruefe("Unter 20 Beiträgen gilt nichts Gelerntes, ab 20 schon", anteile[2] == 0 and math.abs(anteile[3] - 1 / 3) < 0.05 and s.L.uebersicht().stile == 1, string.format("%.2f, %.2f", anteile[2], anteile[3]))
	local fremd = 0
	for i = 1, 400 do
		if s.L.stil(if i % 2 == 0 then 1 else 3).gelernt then fremd += 1 end
	end
	pruefe("Die Können-Gruppen bleiben getrennt: Anfänger und Profis übernehmen nichts von den Mittleren", fremd == 0, fremd)
	-- Stärke bleibt gleich: Im Mittel ist das Verhältnis 1
	local v = 0
	for _ = 1, 3000 do v += s.L.verhaeltnis(s.L.stil(2), "reaktion") / 3000 end
	pruefe("Ein Stil macht die Bots im Mittel weder stärker noch schwächer (Verhältnis der Reaktionszeit)", math.abs(v - 1) < 0.06, string.format("%.3f", v))
	-- Extremes wird gestutzt
	local s2 = server()
	speicherLeer()
	s2.L.loeschen()
	M.lauf(3)
	for _ = 1, 5 do
		local l = leute(8, 2.5)
		spielen(s2, l, function() return art(6, { reaktion = 0.09, spruenge = 89, drehen = 900 }) end)
		weg(l)
	end
	local klein, hoch, gel = 9, 0, 0
	for _ = 1, 500 do
		local st = s2.L.stil(3)
		if st.gelernt then gel += 1 end
		klein, hoch = math.min(klein, st.werte.reaktion), math.max(hoch, st.werte.drehen)
		if not inGrenzen(st) then schlecht += 1 end
	end
	pruefe("Grenzen: Auch wenn Menschen Extremes vormachen, reagiert kein Bot unter 0,12 s, alle Werte bleiben im Rahmen", gel > 100 and klein >= 0.12 and hoch <= 600 and schlecht == 0, string.format("kürzeste Reaktion %.2f s, %d-mal gelernt, %d daneben", klein, gel, schlecht))
	-- Zwei Arten von Spielern werden zwei Stile, nie mehr als sechs
	local s3 = server()
	speicherLeer()
	s3.L.loeschen()
	M.lauf(3)
	for _ = 1, 8 do
		local l = leute(8, 1)
		spielen(s3, l, function(i) return art(if i % 2 == 0 then 1 else 6, nil, 0.4) end)
		weg(l)
	end
	local zwei = s3.L.uebersicht().stile
	pruefe("Stürmer und Scharfschützen gemischt: daraus werden zwei Stile, nicht ein verwaschener", zwei == 2, zwei .. " Stile")
	for r = 1, 20 do
		local l = leute(8, 1)
		spielen(s3, l, function(i) return art((i + r) % 6 + 1, { abstandMittel = math.random(5, 100), ducken = math.random(0, 60), spruenge = math.random(0, 60) }, 3) end, 7)
		weg(l)
	end
	local bunt = s3.L.uebersicht().stile
	pruefe("Bunt gemischte Spieler: höchstens sechs Stile je Gruppe", bunt <= 6 and bunt >= 4, bunt)
	-- Verblassen: Die Leute spielen inzwischen anders
	local s4 = server()
	speicherLeer()
	s4.L.loeschen()
	M.lauf(3)
	local function sprung(): number return (abgeschaut(s4, 2, "spruenge")) or 0 end
	for _ = 1, 25 do local l = leute(8, 1); spielen(s4, l, function() return art(2, { spruenge = 4 }) end, 7); weg(l) end
	local vor = sprung()
	for _ = 1, 25 do local l = leute(8, 1); spielen(s4, l, function() return art(2, { spruenge = 12 }) end, 7); weg(l) end
	pruefe("Altes verblasst: Nach 200 neuen Beiträgen gilt fast nur noch das Neue", math.abs(vor - 4) < 0.3 and sprung() > 11.3, string.format("%.1f, dann %.1f (neu 12)", vor, sprung()))
end)

abschnitt("Datenschutz", function()
	speicherLeer()
	local s = server()
	s.L.loeschen()
	M.lauf(3)
	-- Einer allein spielt 30 Matches
	local einer = leute(1, 1)
	for _ = 1, 30 do spielen(s, einer, function() return art(4) end, 7) end
	local d = M.lagerNach[LAGER].stile
	pruefe("Einer allein prägt keinen Stil: Von 30 Matches zählen fünf, es gilt weiter nur der Grundstil", d.gr[2].n == 5 and s.L.uebersicht().stile == 0, d.gr[2].n .. " Beiträge, " .. s.L.uebersicht().stile .. " Stile")
	local vier = leute(4, 1)
	for _ = 1, 8 do spielen(s, vier, function() return art(4) end, 7) end
	d = M.lagerNach[LAGER].stile
	pruefe("In jedem gültigen Stil stecken mindestens vier Menschen", d.gr[2].n == 25 and s.L.uebersicht().stile == 1, d.gr[2].n .. " Beiträge von fünf Menschen")
	weg(einer)
	weg(vier)
end)

abschnitt("Speicher", function()
	speicherLeer()
	math.randomseed(5)
	local warnVor = #M.warnungen
	local a, b = server(), server()
	a.L.loeschen()
	M.lauf(3)
	b.L.stileLaden()
	-- Zwei Server zur selben Zeit
	local la, lb = leute(8, 1), leute(8, 1)
	local lc, ld = leute(4, 1), leute(4, 1)
	spielen(a, la, function() return art(1) end, 0)
	spielen(b, lb, function() return art(1) end, 0)
	M.lauf(9)
	spielen(a, lc, function() return art(1) end, 0)
	spielen(b, ld, function() return art(1) end, 0)
	M.lauf(9)
	a.L.stileLaden()
	local d = M.lagerNach[LAGER].stile
	pruefe("Zwei Server zugleich: Kein Beitrag geht verloren, beide kennen danach alles", d.m == 4 and d.gr[2].n == 24 and a.L.uebersicht().stile == 1 and b.L.uebersicht().stile == 1 and a.L.uebersicht().matches == 4, d.m .. " Matches, " .. d.gr[2].n .. " Beiträge")
	-- Schreibgrenze
	M.anfragen = {}
	local l = leute(8, 1)
	spielen(a, l, function() return art(1) end, 30)
	pruefe("Schreibgrenze: je Matchende ein einziger Schreibvorgang für die Stile", M.anfragen[LAGER .. "/schreiben"] == 1, M.anfragen[LAGER .. "/schreiben"])
	M.anfragen = {}
	M.budget = 12
	local l2 = leute(8, 1)
	spielen(a, l2, function() return art(1) end, 30)
	local knapp = M.anfragen[LAGER .. "/schreiben"] or 0
	M.budget = 1000
	local l3 = leute(8, 1)
	spielen(a, l3, function() return art(1) end, 10)
	d = M.lagerNach[LAGER].stile
	pruefe("Sind die Anfragen knapp, geht der Spielstand vor: nichts geschrieben, beim nächsten Matchende alles nachgeholt", knapp == 0 and d.m == 7 and M.anfragen[LAGER .. "/schreiben"] == 1, knapp .. " Schreibvorgänge, danach " .. d.m .. " Matches")
	-- Spielstände werden noch gespeichert: erst danach
	local altUnterwegs = Spielstand.unterwegs
	local nochViele = 1
	Spielstand.unterwegs = function() return nochViele end
	M.anfragen = {}
	local l4 = leute(8, 1)
	spielen(a, l4, function() return art(1) end, 12)
	local waehrend = M.anfragen[LAGER .. "/schreiben"] or 0
	nochViele = 0
	M.lauf(1)
	pruefe("Solange Spielstände unterwegs sind, wartet das Lernen", waehrend == 0 and M.anfragen[LAGER .. "/schreiben"] == 1, waehrend .. ", dann " .. tostring(M.anfragen[LAGER .. "/schreiben"]))
	Spielstand.unterwegs = altUnterwegs
	-- Störung
	local vorStoerung = #M.warnungen
	M.nachFehler = LAGER
	for _ = 1, 3 do local x = leute(8, 1); spielen(a, x, function() return art(1) end); weg(x) end
	local gemerkt = a.L.uebersicht().matches
	local warnungen = #M.warnungen - vorStoerung
	M.nachFehler = nil
	local x = leute(8, 1)
	spielen(a, x, function() return art(1) end)
	weg(x)
	d = M.lagerNach[LAGER].stile
	pruefe("Speicher gestört: eine Warnung, das Gelernte gilt weiter und steht danach vollständig im Speicher", warnungen == 1 and gemerkt == 11 and d.m == 12, warnungen .. " Warnungen, " .. gemerkt .. " gemerkt, danach " .. d.m .. " im Speicher")
	-- Kein Name, keine Nummer: jedes Wort im Speicher muss bekannt sein
	local ERLAUBT = { v = true, g = true, aus = true, m = true, nr = true, gr = true, st = true, w = true, n = true, l = true, nx = true, nz = true, z = true, r = true, rn = true, neu = true }
	for _, m in Lernen.MERKMALE do ERLAUBT[m.id] = true end
	local fremdes, nummern = {}, 0
	local function suchen(t: any)
		for k, y in t do
			if type(k) == "string" and not ERLAUBT[k] then table.insert(fremdes, k) end
			if type(y) == "table" then suchen(y) elseif type(y) == "string" then table.insert(fremdes, y) elseif type(y) == "number" and y >= 500000 and y <= nr then nummern += 1 end
		end
	end
	for key, y in M.lagerNach[LAGER] do
		if key ~= "stile" and not string.find(key, "^karte_%w+$") then table.insert(fremdes, key) end
		suchen(y)
	end
	pruefe("Im Speicher steht kein Name, keine Konto-Nummer und kein Text, nur Merkmale und Zahlen", #fremdes == 0 and nummern == 0 and not string.find(text(M.lagerNach[LAGER]), "Geheim", 1, true), table.concat(fremdes, ", ") .. " / " .. nummern)
	-- Studio
	local echt = text(M.lagerNach[LAGER])
	M.studio = true
	local st = server()
	for _ = 1, 2 do local y = leute(8, 1); spielen(st, y, function() return art(5) end); weg(y) end
	st.L.loeschen()
	M.lauf(20)
	M.studio = false
	pruefe("Studio hat einen eigenen Speicher: Auch „Gelerntes löschen“ ändert die echten Daten nicht", text(M.lagerNach[LAGER]) == echt and M.lagerNach[STUDIO].stile ~= nil and M.lagerNach[STUDIO].stile.g == 1, "Studio: Löschungen " .. tostring(M.lagerNach[STUDIO].stile and M.lagerNach[STUDIO].stile.g))
	-- Studio ohne Zugriff, Spiel nie veröffentlicht
	M.studio = true
	M.nachFehler, M.ladenText = STUDIO, "You must publish this place to the web to access DataStore."
	local vorOhne = #M.warnungen
	local o = server()
	for _ = 1, 4 do local y = leute(8, 1); spielen(o, y, function() return art(5) end); weg(y) end
	M.nachFehler, M.ladenText, M.studio = nil, nil, false
	local u = o.L.uebersicht()
	pruefe("Ganz ohne Speicher: keine Warnung, gelernt wird, bis der Server endet", #M.warnungen == vorOhne and u.stile == 1 and u.matches == 4 and u.speicher == false, u.matches .. " Matches, " .. u.stile .. " Stil")
	-- Kaputte Daten
	local gut = M.lagerNach[LAGER].stile
	local NAN = 0 / 0
	local w1 = {}
	for id, e in gut.gr[2].neu[1].w do w1[id] = e end
	w1.reaktion = { NAN, 0.1, 5 }
	w1.stoss = { "viel", 0, 5 }
	w1.pause = { 99, 0, 5 }
	w1.drehen = 7
	local KAPUTT: { any } = { "Unsinn", 12, true, {}, { v = 1 }, { v = 1, gr = 5 }, { v = 0, gr = gut.gr, m = 5 }, { v = NAN, gr = {} }, { v = 1, g = -5, m = "x", nr = {}, gr = { {}, { n = 40, st = { 1, "x", { n = 30 }, { n = NAN, w = {} }, { nr = 1, n = 30, l = 0, w = { reaktion = { 0.3, 0, 3 } } } } }, false } },
		{ v = 1, g = 0, m = 9, nr = 3, gr = { [2] = { n = 40, st = { { nr = 1, n = 40, l = 40, w = w1 }, { nr = 2, n = math.huge, l = 1, w = w1 } } } } } }
	local fehl, brauchbar = {}, 0
	for i, roh in KAPUTT do
		M.lagerNach[LAGER].stile = roh
		local k = server()
		local gutGelaufen, warum = pcall(function()
			for _ = 1, 60 do
				local stil = k.L.stil(2)
				if stil.gelernt then brauchbar += 1 end
				for _, m in Lernen.MERKMALE do
					local z = stil.werte[m.id]
					assert(z == z and z >= m.von and z <= m.bis, m.id)
				end
			end
		end)
		if not gutGelaufen then table.insert(fehl, i .. ": " .. tostring(warum)) end
		local y = leute(2, 1)
		spielen(k, y, function() return art(1) end)
		weg(y)
		local neu = M.lagerNach[LAGER].stile
		if type(neu) ~= "table" or neu.v ~= 1 or neu.gr[2].n < 2 then table.insert(fehl, i .. ": danach nicht wieder heil") end
	end
	pruefe("Kaputte Daten (" .. #KAPUTT .. " Arten): kein Fehler, der heile Rest gilt weiter, beim nächsten Schreiben ist alles wieder in Ordnung", #fehl == 0 and brauchbar > 5 and #M.fehler == 0, table.concat(fehl, "; ") .. " " .. brauchbar)
	M.lagerNach[LAGER].stile = { v = 99, wer = "neuere Fassung" }
	local n2 = server()
	local y = leute(4, 1)
	spielen(n2, y, function() return art(1) end)
	weg(y)
	pruefe("Daten einer neueren Fassung des Spiels werden nicht überschrieben", M.lagerNach[LAGER].stile.v == 99 and M.lagerNach[LAGER].stile.wer ~= nil)
	M.lagerNach[LAGER].stile = gut
	for _, q in { la, lb, lc, ld, l, l2, l3, l4 } do weg(q) end
	pruefe("Bis hierher nur die erwarteten Warnungen", #M.warnungen - warnVor <= 1, table.concat(M.warnungen, " | ", warnVor + 1))
end)

abschnitt("Löschen und Ausschalten", function()
	speicherLeer()
	local a, b = server(), server()
	a.L.loeschen()
	M.lauf(3)
	b.L.stileLaden()
	local stamm = leute(8, 1)
	for _ = 1, 5 do spielen(a, stamm, function() return art(3) end) end
	b.L.stileLaden()
	local vorher = b.L.uebersicht().stile
	M.lagerNach[LAGER].karte_Werkhalle = { v = 1 }
	-- b hat noch etwas Offenes von vor dem Löschen
	M.budget = 5
	local alte = leute(4, 1)
	spielen(b, alte, function() return art(3) end)
	M.budget = 1000
	a.L.loeschen()
	local sofort = a.L.uebersicht()
	M.lauf(25)
	b.L.stileLaden()
	M.lauf(1)
	local frisch = leute(4, 1)
	spielen(b, frisch, function() return art(1) end)
	local d = M.lagerNach[LAGER].stile
	pruefe("Gelerntes löschen: gilt sofort und auf allen Servern, auch noch offene Beiträge und die Wege sind weg", vorher == 1 and sofort.stile == 0 and sofort.matches == 0 and d.m == 1 and d.gr[2].n == 4 and M.lagerNach[LAGER].karte_Werkhalle == nil, string.format("vorher %d Stil, danach %d Beiträge", vorher, d.gr[2].n))
	spielen(a, stamm, function() return art(3) end)
	pruefe("Nach dem Löschen zählen auch die alten Spieler wieder", M.lagerNach[LAGER].stile.gr[2].n == 12, M.lagerNach[LAGER].stile.gr[2].n)
	a.L.schalten(false)
	M.lauf(2)
	local vor = text(M.lagerNach[LAGER])
	local ahnungslos = b.L.uebersicht().an -- b hat davon noch nichts gehört und will sein Match eintragen
	spielen(b, leute(4, 1), function() return art(1) end)
	pruefe("Lernen aus: Auch ein Server, der es noch nicht weiß, trägt nichts mehr ein und weiß es danach", ahnungslos and text(M.lagerNach[LAGER]) == vor and not b.L.uebersicht().an)
	b.L.stileLaden()
	spielen(a, frisch, function() return art(1) end)
	spielen(b, alte, function() return art(1) end)
	local aus = not a.L.uebersicht().an and not b.L.uebersicht().an and text(M.lagerNach[LAGER]) == vor
	a.L.schalten(true)
	M.lauf(2)
	b.L.stileLaden()
	spielen(b, alte, function() return art(1) end)
	pruefe("Lernen aus: Auf keinem Server kommt etwas dazu; wieder an, geht es weiter", aus and a.L.uebersicht().an and M.lagerNach[LAGER].stile.gr[2].n == 16, M.lagerNach[LAGER].stile.gr[2].n)
	-- Server schließt gleich nach dem Match
	local neue = leute(4, 1)
	local vorN = M.lagerNach[LAGER].stile.gr[2].n
	spielen(a, neue, function() return art(1) end, 0)
	M.task.spawn(M.schliessen)
	M.lauf(3)
	pruefe("Server schließt gleich nach dem Match: Die Beiträge kommen noch in den Speicher", M.lagerNach[LAGER].stile.gr[2].n == vorN + 4, M.lagerNach[LAGER].stile.gr[2].n - vorN)
	weg(stamm)
	weg(alte)
	weg(frisch)
	weg(neue)
end)

abschnitt("Wege", function()
	speicherLeer()
	math.randomseed(9)
	Karten.bauen(1)
	local a = Karten.aktuell
	local s = server()
	s.L.loeschen()
	M.lauf(3)
	s.L.takt() -- (lädt die Karte)
	M.lauf(0.5)
	local nx, nz = math.ceil(a.w / Z.FELD), math.ceil(a.h / Z.FELD)
	-- Alle laufen auf einem Streifen in der Mitte nach rechts; einer steht zusätzlich lange in der Ecke
	local reihe = math.floor(nz / 2)
	local function lauf(k: any, ecke: boolean)
		local w: any = { w = a.w, h = a.h, nx = nx, nz = nz, zeit = 100, a = {}, dx = {}, dz = {} }
		for x = 3, nx - 4 do
			local c = reihe * nx + x + 1
			w.a[c], w.dx[c], w.dz[c] = 2 + math.random(), 2, 0.1
		end
		if ecke then w.a[1] = 500 end
		k.lernen.wege["karte_" .. string.gsub(a.n, "[^%w]", "")] = w
	end
	local mitte = V3.new(0, 3, (reihe + 0.5) * Z.FELD - a.h / 2)
	local vor12: number
	for r = 1, 3 do
		local l = leute(8, 1)
		s.K.liste = {}
		for i, sp in l do lauf(blattFuer(s, sp, art(5)), i == 1) end
		s.L.matchEnde()
		M.lauf(8)
		if r == 1 then vor12 = s.L.wegWert(mitte) end
		weg(l)
	end
	local wert, daneben = s.L.wegWert(mitte), s.L.wegWert(mitte + V3.new(0, 0, 24))
	local ecke = s.L.wegWert(V3.new(-a.w / 2 + 2, 3, -a.h / 2 + 2))
	local ri = s.L.wegRichtung(mitte)
	pruefe("Wege: Der beliebte Weg ist wiederzuerkennen, seine Richtung auch; unter 12 Beiträgen gilt nichts", vor12 == 0 and wert > 0.4 and daneben == 0 and ri and ri.X > 0.7 and math.abs(ri.Z) < 0.1,
		string.format("vorher %.2f, auf dem Weg %.2f, daneben %.2f, Richtung %.2f/%.2f", vor12, wert, daneben, ri and ri.X or 0, ri and ri.Z or 0))
	pruefe("Wege: Wer ewig in der Ecke steht, macht sie nicht zum beliebtesten Ort", ecke < wert, string.format("Ecke %.2f, Weg %.2f", ecke, wert))
	local gut = 0
	for _ = 1, 200 do
		local z = s.L.wegZiel(mitte, 60)
		if z and (z - mitte).Magnitude < 68 and math.abs(z.Z - mitte.Z) < 5 then gut += 1 end
	end
	pruefe("Wege: Ein beliebter Ort in der Nähe liegt wirklich auf dem Weg", gut == 200, gut .. " von 200")
	local key = "karte_" .. string.gsub(a.n, "[^%w]", "")
	local heil = M.lagerNach[LAGER][key]
	local laedt = server()
	laedt.L.takt()
	M.lauf(0.5)
	local geladenWert = laedt.L.wegWert(mitte)
	local schlecht = {}
	for i, roh in { "x", { v = 1 }, { v = 1, g = heil.g, n = 20, nx = nx, nz = nz, z = { 1, 0 / 0, 2, 3, "a", {}, 5, 6, 9e9, 1, 1, 1, 3, 100, 1e9, 0 } }, { v = 1, g = heil.g, n = 20, nx = nx + 1, nz = nz, z = heil.z }, { v = 1, g = heil.g + 7, n = 20, r = 1, rn = 1, nx = nx, nz = nz, z = heil.z } } :: { any } do
		M.lagerNach[LAGER][key] = roh
		local k = server()
		k.L.takt()
		M.lauf(0.5)
		local fein, was = pcall(function() return k.L.wegWert(mitte) + #tostring(k.L.wegZiel(mitte, 60)) end)
		if not fein or k.L.wegWert(mitte) ~= 0 then table.insert(schlecht, i .. ": " .. tostring(was)) end
	end
	pruefe("Wege: Ein neuer Server lädt sie; kaputte, fremde oder gelöschte Raster zählen nicht und stören nicht", math.abs(geladenWert - wert) < 0.01 and #schlecht == 0, string.format("%.2f; ", geladenWert) .. table.concat(schlecht, "; "))
	-- Größe je Schlüssel: jedes Feld der größten Karte belegt, alle Stile voll
	local voll = { v = 1, g = 3, n = 9999, r = 20000, rn = 9999, nx = 55, nz = 35, z = {} }
	for c = 1, 55 * 35 do for _, x in { c, 2345, -1234, 1234 } do table.insert(voll.z, x) end end
	local js = { v = 1, g = 3, aus = false, m = 99999, nr = 999, gr = {} }
	for g = 1, 3 do
		js.gr[g] = { n = 99999, r = 20000, rn = 99999, st = {}, neu = {} }
		for i = 1, Z.STILE + Z.HAUFEN do
			local w = {}
			for _, x in Lernen.MERKMALE do w[x.id] = { -123.4567, 1234.5678, 99999 } end
			table.insert(if i <= Z.STILE then js.gr[g].st else js.gr[g].neu, { nr = 999, n = 99999, w = w })
		end
	end
	local gross, grossStile = #text(voll) - 2 * 55 * 35, #text(js) * 1.3 -- (grob wie JSON: Anführungszeichen dazu)
	pruefe("Größe: Kein Schlüssel wird größer als 100 KB (Grenze von Roblox: 4 MB)", gross < 100000 and grossStile < 100000, string.format("größte Karte rund %.0f KB, alle Stile rund %.0f KB", gross / 1000, grossStile / 1000))
end)

-- >>> Funde A
-- ---------- Funde der unabhängigen Prüfer, jeder mit seiner festen Prüfung ----------
abschnitt("Runden", function()
	local TAG = 86400
	local vorZeit = M.zeitPlus or 0
	local function neu(): any
		speicherLeer()
		local s = server()
		s.L.loeschen()
		M.lauf(3)
		return s
	end
	-- a) Eine feste Schar von acht Leuten spielt über Wochen
	math.randomseed(41)
	local s = neu()
	local acht = leute(8, 1)
	for _ = 1, 8 do spielen(s, acht, function() return art(5, { spruenge = 4 }, 0.2) end, 7) end
	local erste = M.lagerNach[LAGER].stile.gr[2].n
	local vorher = (abgeschaut(s, 2, "spruenge")) or 0
	for _ = 1, 4 do
		M.zeitPlus = (M.zeitPlus or 0) + 7 * TAG
		for _ = 1, 8 do spielen(s, acht, function() return art(5, { spruenge = 20 }, 0.2) end, 7) end
	end
	local danach, wieviel = abgeschaut(s, 2, "spruenge")
	local zahl = M.lagerNach[LAGER].stile.gr[2].n
	pruefe("Eine feste Spielerschar: Je Woche zählen von jedem fünf Matches, und die Bots folgen ihr, wenn sie anders spielt", erste == 40 and zahl == 200 and vorher < 6 and danach ~= nil and danach > 16 and wieviel > 50,
		string.format("%d, nach fünf Wochen %d Beiträge; Sprünge je Minute %.1f, dann %.1f (Vorbild 4, dann 20), %.0f %% der Bots", erste, zahl, vorher, danach or -1, wieviel))
	-- b) Einer allein, jede Woche wieder
	s = neu()
	local einer = leute(1, 1)
	for _ = 1, 20 do
		M.zeitPlus += 7 * TAG
		for _ = 1, 6 do spielen(s, einer, function() return art(3) end, 7) end
	end
	pruefe("Einer allein prägt auch in zwanzig Wochen keinen Stil", s.L.uebersicht().stile == 0 and M.lagerNach[LAGER].stile.gr[2].n == 5, s.L.uebersicht().stile .. " Stile, " .. M.lagerNach[LAGER].stile.gr[2].n .. " Beiträge")
	-- c) Einer spielt ganz anders als die anderen sieben: Kein Stil wird sein Abbild
	s = neu()
	local schlimmst = 0
	for _ = 1, 12 do
		M.zeitPlus += 7 * TAG
		for _ = 1, 6 do spielen(s, acht, function(i) return if i == 1 then art(3, { spruenge = 60, stehen = 0.01, ducken = 60 }) else art(6, { spruenge = 0, ducken = 0 }) end, 7) end
		for _ = 1, 300 do
			local st = s.L.stil(2)
			if st.gelernt then schlimmst = math.max(schlimmst, st.werte.spruenge) end
		end
	end
	pruefe("Auch über Wochen steckt in keinem Stil mehr als ein Viertel eines Einzelnen", schlimmst < 60 / 4 + 4 and s.L.uebersicht().stile >= 1, string.format("höchstens %.1f Sprünge je Minute; der eine macht 60, die anderen 0", schlimmst))
	-- d) Vier ganz verschiedene Menschen: Gelernt wird ihr Mittel, nicht nichts
	s = neu()
	local vier = leute(4, 1)
	for _ = 1, 6 do spielen(s, vier, function(i) return art(({ 1, 2, 3, 6 })[i], nil, 0.3) end, 7) end
	pruefe("Vier ganz verschiedene Menschen genügen: Die Bots lernen ihr Mittel", s.L.uebersicht().stile == 1, s.L.uebersicht().stile)
	-- e) Beim Wechsel der Runde springt nichts
	s = neu()
	local viele = leute(24, 1)
	for r = 1, 15 do spielen(s, { table.unpack(viele, (r - 1) % 3 * 8 + 1, (r - 1) % 3 * 8 + 8) }, function(i) return art(if i % 2 == 0 then 3 else 6, nil, 0.4) end, 7) end
	local a1, p1 = abgeschaut(s, 2, "spruenge")
	M.zeitPlus += 1 * TAG
	spielen(s, { table.unpack(viele, 1, 8) }, function(i) return art(if i % 2 == 0 then 3 else 6, nil, 0.4) end, 7)
	local G = M.lagerNach[LAGER].stile.gr[2]
	local a2, p2 = abgeschaut(s, 2, "spruenge")
	pruefe("Neue Runde: Das Ergebnis der alten bleibt, für die Bots ändert sich dabei nichts", G.rn == 8 and #G.st == 2 and #G.neu >= 1 and a1 ~= nil and a2 ~= nil and math.abs(a1 - a2) < 1.5 and math.abs(p1 - p2) < 6, string.format("%s Beiträge in der neuen Runde, %s Stile; %.1f/%.1f Sprünge, %.0f/%.0f %%", tostring(G.rn), tostring(#G.st), a1 or -1, a2 or -1, p1, p2))
	-- f) Ein Server, der die neue Runde nicht mitbekam, trägt nichts Altes ein
	for r = 2, 3 do spielen(s, { table.unpack(viele, (r - 1) * 8 + 1, r * 8) }, function() return art(6) end, 7) end
	local alt = server()
	local x = leute(8, 1)
	M.budget = 5
	spielen(alt, x, function() return art(3) end, 7) -- (kommt vorerst nicht in den Speicher)
	M.budget = 1000
	M.zeitPlus += 7 * TAG
	for _ = 1, 3 do spielen(s, { table.unpack(viele, 1, 8) }, function() return art(6) end, 7) end
	local vorR = M.lagerNach[LAGER].stile.gr[2].n
	local altesG = M.lagerNach[LAGER].stile.gr[2].r
	M.task.spawn(M.schliessen)
	M.lauf(3)
	alt.L.stileLaden()
	local nachR = M.lagerNach[LAGER].stile.gr[2]
	spielen(alt, x, function() return art(3) end, 7)
	pruefe("Ein Server mit alter Runde: Sein Beitrag fällt weg, danach zählt er in der neuen", nachR.n == vorR and nachR.r == altesG and M.lagerNach[LAGER].stile.gr[2].n == vorR + 8, vorR .. ", " .. nachR.n .. ", " .. M.lagerNach[LAGER].stile.gr[2].n)
	-- g) Um Mitternacht gehen nicht alle Uhren gleich: Eine Runde von „morgen“ gilt, eine weit aus der Zukunft nicht
	local heute = Lernen.tag()
	local function probe(r: number): number
		local d = Lernen.pruefen({ v = 1, g = 0, m = 1, nr = 1, gr = { { n = 7, r = r, rn = 7, st = {}, neu = {} } } })
		return d.gr[1].rn
	end
	pruefe("Runde: Eine Uhr, die um Mitternacht etwas nachgeht, wirft nichts weg", probe(heute) == 7 and probe(heute + 1) == 7 and probe(heute + 9) == 0)
	for _, l in { acht, einer, vier, viele, x } do weg(l) end
	M.zeitPlus = vorZeit
end)

abschnitt("Vielfalt", function()
	-- Sechs Arten zu spielen, wie die Grundstile, gleich häufig und verschieden stark verrauscht
	local schlecht, zeilen = {}, {}
	for _, streu in { 0.3, 0.7, 1 } do
		math.randomseed(3)
		speicherLeer()
		local s = server()
		for r = 1, 30 do
			local l = leute(8, 1)
			spielen(s, l, function(i) return art((r * 8 + i) % 6 + 1, nil, streu) end, 7)
			weg(l)
		end
		local hoch = 0
		local je: { [string]: { number } } = {}
		for _ = 1, 4000 do
			local st = s.L.stil(2)
			if st.gelernt then
				local e = je[st.name] or { 0, 0 }
				je[st.name] = e
				e[1], e[2] = e[1] + st.werte.spruenge, e[2] + 1
			end
		end
		for _, e in je do hoch = math.max(hoch, e[1] / e[2]) end
		local stile = s.L.uebersicht().stile
		table.insert(zeilen, string.format("Streuung %.1f: %d Stile, der springende %.1f", streu, stile, hoch))
		if stile < 4 or hoch < 18 then table.insert(schlecht, streu) end
	end
	pruefe("Aus sechs verschiedenen Arten zu spielen werden mindestens vier Stile, und der Springer springt noch (über 18-mal je Minute)", #schlecht == 0, table.concat(zeilen, "; "))
	-- Einer belegt mit fünf ausgefallenen Matches keine Plätze
	math.randomseed(3)
	speicherLeer()
	local s = server()
	local einer = leute(1, 1)
	for r = 1, 5 do
		spielen(s, einer, function()
			local w = {}
			for i, x in Lernen.MERKMALE do w[x.id] = if (math.floor(i * r * 1.7) + r) % 2 == 0 then x.min + (x.max - x.min) * 0.02 else x.min + (x.max - x.min) * 0.6 end
			return w
		end, 7)
	end
	for r = 1, 25 do
		local l = leute(8, 1)
		spielen(s, l, function(i) return art((r * 8 + i) % 6 + 1, nil, 0.7) end, 7)
		weg(l)
	end
	weg(einer)
	pruefe("Fünf ausgefallene Matches eines Einzelnen nehmen den anderen keinen Platz weg", s.L.uebersicht().stile >= 4, s.L.uebersicht().stile .. " Stile")
end)

abschnitt("Wer darf Vorbild sein", function()
	speicherLeer()
	Karten.bauen(1)
	local s = server()
	local spiel: any = M.game
	local neulinge = leute(4, 1)
	for _, sp in neulinge do sp._p.AccountAge = 2 end
	for _ = 1, 6 do spielen(s, neulinge, function() return art(4) end, 7) end
	local vonNeuen = M.lagerNach[LAGER].stile
	-- und sie werden gar nicht erst gemessen
	s.K.liste = { { spieler = neulinge[1], name = "a", lebt = false } }
	s.L.takt()
	local blattNeu = s.K.liste[1].lernen
	local vier = leute(4, 1)
	spiel._p.PrivateServerId = "privat"
	for _ = 1, 6 do spielen(s, vier, function() return art(4) end, 7) end
	local vonPrivat = M.lagerNach[LAGER].stile
	local u = s.L.uebersicht()
	spiel._p.PrivateServerId = ""
	local unverbraucht = next(Spielstand.von(vier[1]).lz.z) == nil
	for _ = 1, 6 do spielen(s, vier, function() return art(4) end, 7) end
	local d = M.lagerNach[LAGER].stile
	pruefe("Frische Konten und private Server prägen die Bots nicht; danach zählen dieselben Leute ganz normal", vonNeuen == nil and blattNeu == nil and vonPrivat == nil and u.privat == true and unverbraucht and d ~= nil and d.gr[2].n == 20,
		string.format("%s, %s, %s, danach %s Beiträge", tostring(vonNeuen), tostring(blattNeu), tostring(vonPrivat), tostring(d and d.gr[2].n)))
	weg(neulinge)
	weg(vier)
end)

abschnitt("Mehrere Server und langsamer Speicher", function()
	speicherLeer()
	Karten.bauen(1)
	local KARTE = "karte_" .. string.gsub(Karten.aktuell.n, "[^%w]", "")
	local a, alt = server(), server()
	a.L.loeschen()
	M.lauf(25)
	local einer = leute(1, 1)
	local function n(): number return M.lagerNach[LAGER].stile.gr[2].n end
	for _ = 1, 6 do spielen(a, einer, function() return art(4) end, 7) end
	-- „alt“ weiß vom Löschen nichts und kann gerade nichts schreiben
	for _ = 1, 3 do
		M.budget = 5
		spielen(alt, einer, function() return art(4) end, 7)
		M.budget = 1000
		for _ = 1, 5 do spielen(a, einer, function() return art(4) end, 7) end
	end
	local gewechselt = n()
	-- ein Server, der beim Start nicht laden konnte
	M.nachFehler = LAGER
	local taub = server()
	spielen(taub, einer, function() return art(4) end, 7)
	local neuling = leute(1, 1)
	spielen(taub, neuling, function() return art(4) end, 7)
	local umsonst = next(Spielstand.von(neuling[1]).lz.z) ~= nil
	weg(neuling)
	M.nachFehler = nil
	for _ = 1, 5 do spielen(a, einer, function() return art(4) end, 7) end
	pruefe("Serverwechsel: Auch über Server, die das Löschen noch nicht kennen oder nicht laden konnten, zählt niemand öfter als fünfmal", gewechselt == 5 and n() == 5, gewechselt .. ", " .. n())
	M.lauf(70)
	local frisch = leute(4, 1)
	spielen(taub, frisch, function() return art(4) end, 7)
	pruefe("Konnte ein Server beim Start nicht laden, zählt dort vorerst niemand; nach einer Minute versucht er es wieder und lernt dann mit", n() == 9 and not umsonst, n() .. " " .. tostring(umsonst))
	weg(frisch)
	-- Langsamer Speicher
	local nx, nz = math.ceil(Karten.aktuell.w / Z.FELD), math.ceil(Karten.aktuell.h / Z.FELD)
	local function mitWeg(s: any, l: { any })
		s.L.takt()
		M.lauf(0.5)
		s.K.liste = {}
		for _, sp in l do
			local w: any = { w = Karten.aktuell.w, h = Karten.aktuell.h, nx = nx, nz = nz, zeit = 100, a = {}, dx = {}, dz = {} }
			for c = 50, 120 do w.a[c] = 1 end
			blattFuer(s, sp, art(5)).lernen.wege[KARTE] = w
		end
		s.L.matchEnde()
	end
	local l4 = leute(4, 1)
	local vor = n()
	M.lagerWarten = { stile = 3, [KARTE] = 4 }
	mitWeg(a, l4)
	M.lauf(10) -- Stile sind fertig, die Karte ist unterwegs
	local fertig = false
	M.task.spawn(function()
		M.schliessen()
		fertig = true
	end)
	M.lauf(20)
	local karte = M.lagerNach[LAGER][KARTE]
	pruefe("Schließt der Server, während die Wege noch unterwegs sind, stehen sie danach einmal im Speicher und nicht doppelt", fertig and karte ~= nil and karte.n == 4 and n() == vor + 4, tostring(karte and karte.n) .. ", " .. n() - vor)
	-- Das nächste Match endet, während die Wege des letzten noch unterwegs sind
	M.lagerWarten = { [KARTE] = 12 }
	local l8 = leute(8, 1)
	mitWeg(a, { table.unpack(l8, 1, 4) })
	M.lauf(8)
	mitWeg(a, { table.unpack(l8, 5, 8) })
	M.lauf(30)
	M.lagerWarten = nil
	mitWeg(a, {})
	M.lauf(8)
	pruefe("Endet das nächste Match, während die Wege des letzten noch unterwegs sind, zählt jeder Beitrag einmal", M.lagerNach[LAGER][KARTE].n == 12, M.lagerNach[LAGER][KARTE].n)
	weg(l8)
	vor = n() - 4
	M.lagerWarten = { stile = 3, [KARTE] = 4 }
	local l5 = leute(4, 1)
	spielen(a, l5, function() return art(5) end, 6.5) -- das Schreiben der Stile läuft gerade an
	local beiSchluss = -1
	M.task.spawn(function()
		M.schliessen()
		beiSchluss = n() -- was jetzt nicht da ist, ginge verloren
	end)
	M.lauf(25)
	pruefe("Schließt der Server mitten im Schreiben, wartet er, bis es ankommt", beiSchluss == vor + 8, beiSchluss - vor)
	-- Laden beginnt vor dem Schreiben und ist erst danach fertig
	local b = server()
	M.lauf(5)
	M.lagerWarten, M.leseWarten = nil, { stile = 5 }
	local l6 = leute(4, 1)
	local vorB = b.L.uebersicht().matches
	spielen(b, l6, function() return art(5) end, 5)
	M.task.spawn(b.L.stileLaden)
	M.lauf(8)
	M.leseWarten = nil
	pruefe("Überholt ein Schreiben das Laden, gilt danach der neuere Stand", b.L.uebersicht().matches == vorB + 1, vorB .. " Matches, dann " .. b.L.uebersicht().matches)
	-- Im Speicher steht etwas von einer neueren Fassung: Dann zählt auch niemand
	local gut = M.lagerNach[LAGER].stile
	M.lagerNach[LAGER].stile = { v = 99 }
	local c = server()
	local l7 = leute(2, 1)
	spielen(c, l7, function() return art(5) end, 7)
	pruefe("Neuere Fassung im Speicher: Die fünf Beiträge je Mensch werden nicht umsonst verbraucht", next(Spielstand.von(l7[1]).lz.z) == nil)
	M.lagerNach[LAGER].stile = gut
	for _, l in { einer, l4, l5, l6, l7 } do weg(l) end
end)

abschnitt("Kein Unsinn im Raster", function()
	speicherLeer()
	math.randomseed(8)
	feld(2)
	Kampf.liste = {}
	Kampf.modus, Kampf.laeuft = "tdm", true
	local p1, p2 = puppe(1, 2, ARTEN[1]), puppe(2, 2, ARTEN[1])
	local NAN, warnVor, ab = 0 / 0, #M.warnungen, M.jetzt()
	M.lauf(80, function()
		p1.bild(0.03)
		p2.bild(0.03)
		local t = M.jetzt() - ab
		if (t > 20 and t < 23) or (t > 30 and t % 1.3 < 0.03) then p1.k.wurzel.CFrame = CF.new(NAN, NAN, NAN) end -- 3 s lang und dann immer wieder ein Bild lang
		if t > 40 and t % 1.7 < 0.03 then p2.z.wurzel.CFrame = CF.new(NAN, 3, NAN) end -- auch der Gegner kann das melden
	end)
	local function unsinn(m: any): number
		local zahl = 0
		for _, t in { m.summe, m.zahl } do for _, v in t do if v ~= v then zahl += 1 end end end
		for _, w in m.wege do
			for _, t in { w.a, w.dx, w.dz } do for _, v in t do if v ~= v or math.abs(v) > 1e6 then zahl += 1 end end end
		end
		return zahl
	end
	local u1, u2 = unsinn(p1.k.lernen), unsinn(p2.k.lernen)
	Kampf.laeuft = false
	pruefe("Meldet jemand einen Ort, der keine Zahl ist, gibt es keine Warnung und nichts davon steht im Messblatt, auch nicht bei seinem Gegner", #M.warnungen == warnVor and u1 == 0 and u2 == 0 and Lernen.tauglich(p2.k) == nil,
		string.format("%d Warnungen, %d und %d unsinnige Werte, Gegner: %s", #M.warnungen - warnVor, u1, u2, tostring(Lernen.tauglich(p2.k))))
	-- und stünde doch etwas im Raster, käme es nicht in den Speicher
	Karten.bauen(1)
	local s = server()
	s.L.takt()
	M.lauf(0.5)
	local key = "karte_" .. string.gsub(Karten.aktuell.n, "[^%w]", "")
	local l = leute(2, 1)
	s.K.liste = {}
	for i, sp in l do
		local w: any = { w = Karten.aktuell.w, h = Karten.aktuell.h, nx = math.ceil(Karten.aktuell.w / Z.FELD), nz = math.ceil(Karten.aktuell.h / Z.FELD), zeit = 100, a = {}, dx = {}, dz = {} }
		for c = 50, 60 do w.a[c], w.dx[c], w.dz[c] = 1, 0.5, 0 end
		if i == 1 then w.dx[55] = NAN end
		blattFuer(s, sp, art(5)).lernen.wege[key] = w
	end
	s.L.matchEnde()
	M.lauf(8)
	local karte = M.lagerNach[LAGER][key]
	local faul = 0
	for _, v in (if karte then karte.z else {}) do if v ~= v then faul += 1 end end
	pruefe("Ein Raster mit einem Wert, der keine Zahl ist, kommt nicht in den Speicher", karte ~= nil and karte.n == 1 and faul == 0, tostring(karte and karte.n) .. " Beiträge, " .. faul .. " unsinnige Werte")
	-- Geht im Lernen doch etwas schief, steht das höchstens einmal je Minute im Protokoll
	local altTakt = Lernen.takt
	Lernen.takt = function() error("absichtlich") end
	warnVor = #M.warnungen
	Kampf.laeuft = true
	M.lauf(5)
	Kampf.laeuft = false
	Lernen.takt = altTakt
	pruefe("Ein Fehler beim Mitschreiben: eine Warnung, keine Flut", #M.warnungen == warnVor + 1, #M.warnungen - warnVor)
	while #M.warnungen > warnVor do table.remove(M.warnungen) end
	weg(l)
	Kampf.liste = {}
end)

-- <<< Funde A
-- ---------- 6) Dasselbe Messwerk an echten Bots, 7) Rechenzeit ----------
abschnitt("Bots messen und Rechenzeit", function()
	speicherLeer()
	math.randomseed(31)
	M.ping = 0.05
	Karten.bauen(1)
	Kampf.liste = {}
	Kampf.modus, Kampf.laeuft = "tdm", true
	local w = waffeNr("ak47")
	local alle: { any } = {}
	for i = 1, 16 do
		local k: any
		if i <= 8 then
			local sp = mensch(1)
			k = Kampf.neu({ name = sp.Name, spieler = sp, team = i % 2 })
		else
			k = Kampf.neu({ name = "Bot" .. i, bot = true, team = i % 2 })
			k.ki.stufe = "normal"
		end
		k.ups = {}
		Kampf.aufstellen(k, Karten.startpunkt())
		Kampf.waffeSetzen(k, w)
		k.schutzBis = 0
		alle[i] = k
	end
	-- Die Menschen laufen kreuz und quer und schießen auf den nächsten Gegner, den sie sehen
	-- Die Sichtlinien rechnet in Roblox die Engine; in der Nachbildung sind sie langsames Luau. Darum getrennt: eigene Rechnung in ms, Sichtlinien gezählt
	local zeit, takte, linien, linienZeit, meist = 0, 0, 0, 0, 0
	local altSicht = Kampf.sicht
	local zaehlt, imTakt = false, 0
	Kampf.sicht = function(a, b)
		if not zaehlt then return altSicht(a, b) end
		local ab = uhr()
		local frei = altSicht(a, b)
		linienZeit += uhr() - ab
		imTakt += 1
		return frei
	end
	local block: { number } = {}
	local alt, altSchuss = Lernen.takt, Lernen.schuss
	local bz, bn = 0, 0
	Lernen.takt = function()
		zaehlt, imTakt, linienZeit = true, 0, 0
		local ab = uhr()
		alt()
		local d = uhr() - ab - linienZeit
		zaehlt = false
		linien += imTakt
		meist = math.max(meist, imTakt)
		zeit += d
		takte += 1
		bz += d
		bn += 1
		if bn == 150 then
			table.insert(block, bz / bn)
			bz, bn = 0, 0
		end
	end
	Lernen.schuss = function(...)
		local ab = uhr()
		altSchuss(...)
		zeit += uhr() - ab
		bz += uhr() - ab
	end
	local ziel: { any } = {}
	local function spiel()
		local jetzt = M.jetzt()
		for i, k in alle do
			if not k.lebt then
				if (k.wiederBei or 0) == 0 then k.wiederBei = jetzt + 2 end
				if jetzt >= k.wiederBei then
					k.wiederBei = 0
					Kampf.aufstellen(k, Karten.startpunkt())
					k.schutzBis = 0
				end
				continue
			end
			if i > 8 then continue end
			local z = ziel[i] or { bis = 0, w = 0 }
			ziel[i] = z
			local p = k.wurzel.Position
			if jetzt >= z.bis then
				z.bis, z.w = jetzt + 0.4 + math.random(), math.random() * 6.28
				z.wen = nil
				local nah = 90
				for _, e in alle do
					if e.lebt and e.team ~= k.team and e.wurzel then
						local d = (e.wurzel.Position - p).Magnitude
						if d < nah and Kampf.sicht(p + V3.new(0, 1.45, 0), e.wurzel.Position) then nah, z.wen = d, e end
					end
				end
			end
			local q = M.schritt(p, math.cos(z.w) * 0.5, math.sin(z.w) * 0.5)
			if not Karten.erreichbar(q.X, q.Z) then
				q = p
				z.bis = 0
			end
			local e = z.wen
			local hin = if e and e.lebt and e.wurzel then e.wurzel.Position else p + V3.new(math.cos(z.w), 0, math.sin(z.w))
			if (hin - q).Magnitude > 0.5 then k.wurzel.CFrame = CF.lookAt(q, V3.new(hin.X, q.Y, hin.Z)) end
			if e and e.lebt and e.wurzel and jetzt >= (z.schuss or 0) then
				z.schuss = jetzt + 0.13
				if k.ammo <= 0 and k.ladenBis == 0 then Kampf.nachladen(k) end
				Netz.holen("Schuss").OnServerEvent:Fire(k.spieler, { { teil = if math.random() < 0.3 then e.figur:FindFirstChild("Rumpf") else nil, pos = hin + V3.new(math.random() - 0.5, 0, math.random() - 0.5) } }, k.wi)
			end
		end
	end
	M.lauf(32, spiel) -- wie im echten Spiel: gemessen werden nur die acht Menschen
	Lernen.takt, Lernen.schuss, Kampf.sicht = alt, altSchuss, altSicht
	for i = 9, 16 do Lernen.messen(alle[i]) end
	M.lauf(45, spiel)
	Kampf.laeuft = false
	M.ping = 0
	table.sort(block)
	local mitte = block[math.ceil(#block / 2)] * 1000
	pruefe("Rechenzeit: mit 8 Menschen und 8 Bots im Gefecht höchstens 0,1 ms eigene Rechnung je Servertakt (ruhigster von " .. #block .. " Abschnitten, denn nebenher rechnen andere), höchstens vier Sichtlinien", block[1] <= 0.0001 and mitte <= 0.25 and meist <= 4 and linien / takte < 4,
		string.format("%.3f ms in der Mitte, %.3f im ruhigsten, %.3f im Mittel; Sichtlinien je Takt %.2f, höchstens %d", mitte, block[1] * 1000, zeit / takte * 1000, linien / takte, meist))
	local gemessen, namen, zeilen, unsinn = 0, {}, {}, 0
	local summe: { [string]: { number } } = {}
	for i = 9, 16 do
		local w2, m = Lernen.kennzahlen(alle[i])
		local z = 0
		for id, v in w2 do
			z += 1
			summe[id] = summe[id] or { 0, 0 }
			summe[id][1] += v
			summe[id][2] += 1
			for _, x in Lernen.MERKMALE do
				if x.id == id and (v < x.min or v > x.max) then unsinn += 1 end
			end
		end
		if z >= 12 then gemessen += 1 end
	end
	for id, e in summe do table.insert(zeilen, string.format("%s %.2f", id, e[1] / e[2])) end
	table.sort(zeilen)
	pruefe("Dasselbe Messwerk misst auch Bots (nur zum Prüfen): genug Kennzahlen, keine unmöglichen", gemessen >= 6 and unsinn == 0, gemessen .. " von 8 Bots; Mittel: " .. table.concat(zeilen, ", "))
	local zuviel = 0
	for _, x in { "sitz", "name", "spieler" } do if (alle[1].lernen or {})[x] ~= nil then zuviel += 1 end end
	local zahlFelder = 0
	local function felder(t: any, tief: number)
		for _, v in t do
			zahlFelder += 1
			if type(v) == "table" and tief < 3 and v.wurzel == nil and v.parts == nil then felder(v, tief + 1) end
		end
	end
	felder(alle[1].lernen, 0)
	pruefe("Im Arbeitsspeicher liegt je Mensch nur ein kleines Messblatt, keine Aufzeichnung", zahlFelder < 2500 and zuviel == 0, zahlFelder .. " Einträge nach 77 s")
	Kampf.liste = {}
end)

-- ---------- 8) Bots spielen nach ihrem Stil ----------
local Weise = holen("server/Spielweise")
-- Freies Feld: Jeder Bot hat genau einen Gegner, der alle paar Sekunden auftaucht, seitwärts läuft und wieder verschwindet (Zielpuppe mit endlos Leben).
-- stile[i] = Spielstil oder false (Bot ohne Stil = Ausgangsstand). Antwort: je Bot seine Kennzahlen und der angerichtete Schaden und die Sekunden, in denen er seinen Gegner sah
local function duelle(stile: { any }, staerke: number, sek: number, waffe: string): ({ { [string]: number } }, { number }, { number })
	local n = #stile
	local hoehe = n * 14
	Karten.bauen(1, { n = "Duellfeld", th = "hall", big = false, w = WEIT, h = hoehe, parts = { { 120, 4, 1, hoehe - 8, 0, 12 } } })
	Kampf.alleWeg()
	Kampf.modus, Kampf.laeuft = "tdm", true
	local altFeind = Kampf.feind
	Kampf.feind = function(a: any, b: any): boolean return a.paar == b end
	local paare = {}
	for i, stil in stile do
		local k = Kampf.neu({ name = "Bot" .. i, bot = true, team = 0 })
		k.neigung, k.ups = staerke - 1, {}
		if stil then Weise.geben(k, staerke, stil) end
		local qz = (i - 0.5) * 14 - hoehe / 2
		local z = Kampf.neu({ name = "Ziel" .. i, team = 1 })
		z.ups = {}
		k.paar, z.paar = z, k
		Kampf.aufstellen(k, V3.new(75 - WEIT / 2, HOCH, qz))
		Kampf.waffeSetzen(k, waffeNr(waffe))
		Kampf.aufstellen(z, V3.new(130 - WEIT / 2, HOCH, qz))
		k.schutzBis, z.schutzBis, z.maxHp, z.hp = 0, 0, 1e9, 1e9
		Lernen.messen(k)
		paare[i] = { k = k, z = z, da = false, bis = M.jetzt() + 1 + math.random() * 3, seit = 0, dir = 1, sicht = 0, qz = qz }
	end
	M.lauf(sek, function()
		local jetzt = M.jetzt()
		for _, p in paare do
			if jetzt >= p.bis then
				p.da = not p.da
				p.bis = jetzt + (if p.da then 4.5 else 3)
				p.z.wurzel.CFrame = CF.new((if p.da then 110 else 130) - WEIT / 2, HOCH, p.qz)
			end
			if p.da then
				if p.k.ki.ziel == p.z then p.sicht += 0.03 end
				if jetzt >= p.seit then p.dir, p.seit = -p.dir, jetzt + 0.4 + math.random() * 0.8 end
				p.z.hum:Move(V3.new(0, 0, p.dir))
			else
				p.z.hum:Move(V3.zero)
			end
		end
	end)
	Kampf.laeuft = false
	Kampf.feind = altFeind
	local w, schaden, sicht = {}, {}, {}
	for i, p in paare do
		w[i] = Lernen.kennzahlen(p.k)
		schaden[i], sicht[i] = 1e9 - p.z.hp, p.sicht
	end
	Kampf.alleWeg()
	return w, schaden, sicht
end
abschnitt("Bots spielen nach ihrem Stil", function()
	math.randomseed(61)
	speicherLeer()
	-- a) Handgriffe für sich: Ein Stil verteilt die Stärke nur anders
	local k: any = { werte = {}, wurzel = { CFrame = CF.lookAt(V3.zero, V3.new(1, 0, 0)), Position = V3.zero } }
	Weise.geben(k, 1)
	local quer, hoch, mitte, t = 0, 0, 0, 0
	for _ = 1, 30000 do
		t += 0.12
		Weise.schritt(k, t)
		local a, b = Weise.hand(k)
		quer, hoch = quer + a * a, hoch + b * b
		if math.abs(b) < 0.1 then mitte += 1 end
	end
	quer, hoch, mitte = math.sqrt(quer / 30000 * 3), math.sqrt(hoch / 30000 * 3), mitte / 30000
	pruefe("Zielen: Die Hand wandert, aber im Schnitt so weit daneben wie die gewürfelte Streuung und nicht öfter genau in der Mitte", math.abs(quer - 0.92) < 0.04 and math.abs(hoch - 1) < 0.04 and math.abs(mitte - 0.1) < 0.012, string.format("quer %.2f, hoch %.2f (1 = wie gewürfelt), in der Mitte %.3f statt 0,100", quer, hoch, mitte))
	local uebers, zurueck = 0, 0
	for i = 1, 400 do
		k.weise.merktBis = 0
		local seite = if i % 2 == 0 then 1 else -1
		Weise.entdeckt(k, V3.new(0, 0, seite * 30), Kampf.botWerte({ stufe = "normal" }, nil), false, t)
		if Weise.hand(k) * seite > 0.4 then uebers += 1 end
		for _ = 1, 6 do
			t += 0.12
			Weise.schritt(k, t)
			if Weise.hand(k) * seite < 0 then
				zurueck += 1
				break
			end
		end
	end
	pruefe("Zielen: Nach einer Drehung schwingt die Hand über das Ziel hinaus und kommt binnen 0,7 s zurück", uebers == 400 and zurueck > 280, uebers .. " und " .. zurueck .. " von 400")
	local schief = {}
	for _, x in { { 3.2, 2.35 }, { 6, 1.75 }, { 9, 1.5 }, { 9.5, 1.2 }, { 1, 1.75 } } do
		local summe, kurz = 0, 99
		for _ = 1, 10000 do
			local d = Weise.takt(k, 1 / x[1], x[2] / x[1], false)
			summe, kurz = summe + d, math.min(kurz, d)
		end
		if math.abs(summe / 10000 * x[1] / x[2] - 1) > 0.02 or kurz < 1 / x[1] - 1e-6 then table.insert(schief, string.format("%.1f je s: Schnitt %.3f, kürzester %.3f", x[1], summe / 10000, kurz)) end
	end
	pruefe("Feuerstöße: Im Schnitt schießt er so oft wie bisher, nie schneller, als die Waffe kann", #schief == 0, table.concat(schief, "; "))
	local schlecht = 0
	for i = 1, 300 do
		local b: any = { werte = {}, wurzel = k.wurzel }
		Weise.geben(b, i % 4)
		for s = 0, 30 do
			local st = Kampf.botWerte({ neigung = s / 10 - 1 }, nil)
			local w = Weise.werte(b, st)
			if w.react < 0.12 or w.react > 1.2 or w.err < 0.03 or w.dm ~= st.dm or w.cool ~= st.cool then schlecht += 1 end
		end
	end
	pruefe("Grenzen: Kein Stil macht einen Bot schneller oder genauer als „meister“; Schaden und Feuerpausen bleiben", schlecht == 0, schlecht)

	-- b) Aus künstlichen Menschen lernen, dann spielen Bots so: dasselbe Messwerk an den Bots
	local gelernt: { [string]: any } = {}
	for wen, nrGrund in { Springer = 3, Lauerer = 2 } do
		local s = server()
		speicherLeer()
		s.L.loeschen()
		M.lauf(3)
		for _ = 1, 20 do
			local l = leute(8, 1)
			spielen(s, l, function() return art(nrGrund, gemessen[wen]) end) -- was am Menschen nicht zu messen war, füllt der Grundstil
			weg(l)
		end
		for _ = 1, 200 do
			local st = s.L.stil(2)
			if st.gelernt then
				gelernt[wen] = st
				break
			end
		end
	end
	speicherLeer()
	local stile: { any } = {}
	for i = 1, 12 do stile[i] = if i <= 4 then gelernt.Springer elseif i <= 8 then gelernt.Lauerer else false end
	-- Schüsse mitschreiben: wie weit daneben, und schaut er dabei hin?
	local METH = M.meta.METH
	local strahl = METH.Raycast
	local ab: { [boolean]: { number } } = { [true] = {}, [false] = {} }
	local blind = 0
	METH.Raycast = function(s: any, von: any, r: any, p: any)
		local figur = p and p.FilterType == M.Enum.RaycastFilterType.Exclude and p.FilterDescendantsInstances[1]
		local b = figur and Kampf.vonTeil(figur)
		if b and b.paar and b.ki.ziel == b.paar and (b.paar.wurzel.Position - von).Magnitude > 10 then -- (ganz nah zählt jeder Schritt zur Seite als großer Winkel)
			local soll, look = b.paar.wurzel.Position - von, b.wurzel.CFrame.LookVector
			local d = math.abs((math.atan2(r.Z, r.X) - math.atan2(soll.Z, soll.X) + math.pi) % (2 * math.pi) - math.pi)
			local e = ab[b.weise ~= nil]
			if b.weise then d /= b.weise.ziel end -- (der Stil selbst zielt genauer oder ungenauer als das Mittel: herausgerechnet)
			if M.jetzt() - b.ki.gesehen > 1.6 then table.insert(e, d) end
			if b.weise and math.acos(math.clamp((look.X * soll.X + look.Z * soll.Z) / math.sqrt(soll.X ^ 2 + soll.Z ^ 2) / math.sqrt(look.X ^ 2 + look.Z ^ 2), -1, 1)) > math.rad(40) then blind += 1 end
		end
		return strahl(s, von, r, p)
	end
	local w = duelle(stile, 1, 60, "ak47")
	local gezielt = ab
	-- Dreht er sich nur ganz langsam, wartet er mit dem Schuss, bis er hinschaut
	ab = { [true] = {}, [false] = {} }
	local altDreh = Weise.drehtempo
	Weise.drehtempo = function() return 0.6 end
	duelle({ gelernt.Springer, gelernt.Springer, gelernt.Springer, gelernt.Springer }, 3, 25, "ak47")
	Weise.drehtempo = altDreh
	METH.Raycast = strahl
	local function schnitt(von: number, bis: number, id: string): number
		local summe, zahl = 0, 0
		for i = von, bis do
			if w[i][id] then summe, zahl = summe + w[i][id], zahl + 1 end
		end
		return if zahl > 0 then summe / zahl else 0 / 0
	end
	local ids = { "spruenge", "ducken", "schussTempo", "seitwechsel", "stehen" }
	local function fern(von: number, wen: string): number -- mittlerer Abstand zum künstlichen Menschen, in „skala“
		local s = 0
		for _, id in ids do
			for _, x in Lernen.MERKMALE do
				if x.id == id then s += math.min(4, math.abs(schnitt(von, von + 3, id) - gemessen[wen][id]) / x.skala) / #ids end
			end
		end
		return s
	end
	local zeilen = {}
	for _, id in { "reaktion", "stoss", "pause", "spruenge", "ducken", "schussTempo", "seitwechsel", "stehen" } do
		table.insert(zeilen, string.format("%s %.2f/%.2f, %.2f/%.2f, ohne Stil %.2f", id, schnitt(1, 4, id), gemessen.Springer[id] or -1, schnitt(5, 8, id), gemessen.Lauerer[id] or -1, schnitt(9, 12, id)))
	end
	local verwechselt = {} -- jedes Merkmal für sich: näher am eigenen Vorbild als am anderen
	for _, id in { "spruenge", "ducken", "schussTempo", "seitwechsel", "stehen" } do
		local a, b = gemessen.Springer[id], gemessen.Lauerer[id]
		if math.abs(schnitt(1, 4, id) - a) > math.abs(a - b) * 0.75 or math.abs(schnitt(5, 8, id) - b) > math.abs(a - b) * 0.75 then table.insert(verwechselt, id) end
	end
	pruefe("Gelernt und nachgemacht: Springen, Ducken, Tempo beim Schießen, Seitwechsel und Stehen jedes für sich", #verwechselt == 0, table.concat(verwechselt, ", "))
	local ss, sl, so, ls, ll, lo = fern(1, "Springer"), fern(5, "Springer"), fern(9, "Springer"), fern(1, "Lauerer"), fern(5, "Lauerer"), fern(9, "Lauerer")
	pruefe("Gelernt und nachgemacht: Bots, die vom Springer lernten, spielen wie er; die vom Lauerer wie der (Bot/Mensch, je Springer, Lauerer)", ss < 1.5 and ll < 1.5 and ss < sl * 0.6 and ll < ls * 0.6 and ss < so * 0.8 and ll < lo * 0.8,
		string.format("Abstand zum Springer %.2f (Lauerer-Bots %.2f, ohne Stil %.2f), zum Lauerer %.2f (Springer-Bots %.2f, ohne %.2f); ", ss, sl, so, ll, ls, lo) .. table.concat(zeilen, "; "))
	table.sort(gezielt[true])
	table.sort(gezielt[false])
	local mit, ohne = gezielt[true][math.ceil(#gezielt[true] / 2)] or 0, gezielt[false][math.ceil(#gezielt[false] / 2)] or 0
	pruefe("Zielen im Gefecht: Wie genau ein Bot ist, bestimmt seine Stärke, nicht der Stil: ohne den Anteil des Stils so weit daneben wie ein Bot ohne", #gezielt[true] > 60 and #gezielt[false] > 30 and mit > ohne * 0.65 and mit < ohne * 2, string.format("%.1f statt %.1f Grad daneben in der Mitte (%d und %d Schüsse)", math.deg(mit), math.deg(ohne), #gezielt[true], #gezielt[false]))
	pruefe("Wer schießt, schaut auch hin (höchstens 40 Grad daneben)", blind == 0, blind)

	-- c) Wege: Beim Streifen laufen sie dort, wo Menschen laufen
	Kampf.alleWeg()
	speicherLeer()
	Lernen.stileLaden() -- (dieses Modul läuft seit Anfang mit und kennt sonst noch den Stand früherer Abschnitte)
	Karten.bauen(1)
	local a = Karten.aktuell
	local nx, nz = math.ceil(a.w / Z.FELD), math.ceil(a.h / Z.FELD)
	local name = "karte_" .. string.gsub(a.n, "[^%w]", "")
	local reihe = 0 -- die Reihe mit den meisten freien Feldern am Rand der Karte (in der Mitte laufen Bots auch ohne Vorbild oft)
	local frei = -1
	for r = 2, 4 do
		local f = 0
		for x = 1, nx - 2 do
			if Karten.erreichbar((x + 0.5) * Z.FELD - a.w / 2, (r + 0.5) * Z.FELD - a.h / 2) and not M.blockiert((x + 0.5) * Z.FELD - a.w / 2, (r + 0.5) * Z.FELD - a.h / 2) then f += 1 end
		end
		if f > frei then frei, reihe = f, r end
	end
	local grundlos = 0 -- Denkpausen mitten auf dem Weg
	local function streifen(sek: number, ungeduldig: boolean): number
		math.randomseed(5)
		Kampf.modus, Kampf.laeuft = "dm", true
		local alt = Kampf.feind
		Kampf.feind = function(): boolean return false end
		local dort, alles = 0, 0
		for i = 1, 8 do
			local b = Kampf.neu({ name = "Streuner" .. i, bot = true })
			b.neigung, b.ups = 0, {}
			Weise.geben(b, 1)
			Kampf.aufstellen(b, Karten.startpunkt())
		end
		M.lauf(sek, function()
			for _, b in Kampf.liste do
				if ungeduldig and b.wurzel then
					-- Der Weg dauert ihm zu lange (nach jeweils 2 s): Dann sucht er sich ein neues Ziel und bleibt nicht einfach stehen
					local steht = b.hum._p._lauf.Magnitude <= 0.1
					if steht and not b.stand and b.fern then grundlos += 1 end
					b.stand = steht
					local wp = b.ki.wp
					if wp then
						b.fern = (wp.X - b.wurzel.Position.X) ^ 2 + (wp.Z - b.wurzel.Position.Z) ^ 2 > 100
						b.ki.wpBis = math.min(b.ki.wpBis, M.jetzt() + 2)
					end
				end
				if b.wurzel and b.hum._p._lauf.Magnitude > 0.1 then
					alles += 1
					if math.abs(b.wurzel.Position.Z - ((reihe + 0.5) * Z.FELD - a.h / 2)) < Z.FELD * 1.5 then dort += 1 end
				end
			end
		end)
		Kampf.laeuft = false
		Kampf.feind = alt
		Kampf.alleWeg()
		return dort / math.max(1, alles)
	end
	local vorher = streifen(45, false)
	local altKoennen = Kampf.koennen
	for _ = 1, 8 do
		local l = leute(8, 1)
		for _, sp in l do
			local b = blattFuer({ K = Kampf, L = Lernen }, sp, art(5))
			local r: any = { w = a.w, h = a.h, nx = nx, nz = nz, zeit = 100, a = {}, dx = {}, dz = {} }
			for q = reihe - 1, reihe + 1 do -- ein breiter Streifen quer über die Karte
				for x = 1, nx - 2 do
					local c = q * nx + x + 1
					r.a[c], r.dx[c], r.dz[c] = 2, 2, 0
				end
			end
			b.lernen.wege[name] = r
		end
		Lernen.matchEnde()
		table.clear(Kampf.liste)
		M.lauf(8)
		weg(l)
	end
	Kampf.koennen = altKoennen
	local nachher = streifen(45, false)
	streifen(20, true)
	Lernen.loeschen()
	M.lauf(3)
	pruefe("Umsehen: Stehen bleibt er nur am Ziel, nicht mitten auf dem Weg, wenn der ihm zu lange dauert", grundlos == 0, grundlos)
	pruefe("Wege: Auf dem Weg, den Menschen gern laufen, sind streifende Bots deutlich öfter unterwegs als vorher", nachher > vorher * 1.3 and nachher > vorher + 0.08, string.format("%.0f %% statt %.0f %% der Laufzeit", nachher * 100, vorher * 100))
end)
-- >>> Funde B
abschnitt("Wege langsam einblenden", function()
	math.randomseed(23)
	speicherLeer()
	Kampf.alleWeg()
	Karten.bauen(1)
	Lernen.loeschen()
	M.lauf(3)
	Kampf.liste = {}
	Kampf.modus = "tdm"
	Lernen.takt()
	M.lauf(0.5)
	local a = Karten.aktuell
	local name = "karte_" .. string.gsub(a.n, "[^%w]", "")
	local nx, nz = math.ceil(a.w / Z.FELD), math.ceil(a.h / Z.FELD)
	local s = { K = Kampf, L = Lernen }
	local altKoennen = Kampf.koennen
	local function beitrag(l: { any }, felder: { number })
		for _, sp in l do
			local r: any = { w = a.w, h = a.h, nx = nx, nz = nz, zeit = 100, a = {}, dx = {}, dz = {} }
			for _, c in felder do r.a[c], r.dx[c], r.dz[c] = 1, 0, 0 end
			blattFuer(s, sp, art(4)).lernen.wege[name] = r
		end
		Lernen.matchEnde()
		table.clear(Kampf.liste)
		M.lauf(8)
	end
	-- Wie oft nimmt ein streifender Bot ein gelerntes Ziel?
	local bot: any = { wurzel = { Position = V3.new(-a.w / 2 + 40, 3, -a.h / 2 + 40), CFrame = CF.lookAt(V3.zero, V3.new(1, 0, 0)) } }
	local function wieOft(): number
		local z = 0
		for _ = 1, 3000 do if Weise.wegpunkt(bot) then z += 1 end end
		return z / 30
	end
	local ecke, breit = {}, {}
	for z = 0, 4 do for x = 0, 4 do table.insert(ecke, z * nx + x + 1) end end
	for z = 1, nz - 2 do for x = 1, nx - 2 do if (x + z) % 2 == 0 then table.insert(breit, z * nx + x + 1) end end end
	local vier = leute(4, 1)
	for _ = 1, 3 do beitrag(vier, ecke) end
	local n12 = wieOft()
	-- nach Wochen, immer nur dieselben vier in derselben Ecke
	local vorZeit = M.zeitPlus or 0
	for _ = 1, 8 do
		M.zeitPlus = (M.zeitPlus or 0) + 7 * 86400
		for _ = 1, 3 do beitrag(vier, ecke) end
	end
	local gespeichert = M.lagerNach[LAGER][name].n
	local lange = wieOft()
	pruefe("Wege: Vier Leute, die nur in einer Ecke laufen, locken die Bots kaum dorthin, auch nicht nach Wochen", n12 < 8 and lange < 15 and gespeichert == 108, string.format("%.0f %% der Streifziele nach 12 Beiträgen, %.0f %% nach %d", n12, lange, gespeichert))
	M.zeitPlus = vorZeit
	Lernen.loeschen()
	M.lauf(25)
	Kampf.liste = {}
	Lernen.takt()
	M.lauf(0.5)
	local zeile, da, vorigN, sanft = {}, 0, 0, true
	for _, ziel in { 8, 16, 32, 64, 104 } do
		while da < ziel do
			local l = leute(8, 1)
			beitrag(l, breit)
			weg(l)
			da += 8
		end
		local p = wieOft()
		if p - vorigN > 40 or p < vorigN - 3 then sanft = false end
		vorigN = p
		table.insert(zeile, string.format("%d: %.0f %%", ziel, p))
	end
	pruefe("Wege: Je mehr Menschen auf einer Karte liefen, desto öfter folgen ihnen die Bots; nichts springt", sanft and vorigN > 45, "Streifziele nach Beiträgen " .. table.concat(zeile, ", "))
	-- „Lernen aus“ auf einem Server, der erst danach startet
	Lernen.schalten(false)
	M.lauf(3)
	local spaeter = server()
	M.lauf(0.5)
	spaeter.L.takt()
	M.lauf(0.5)
	pruefe("Lernen aus: Auch ein Server, der erst danach startet, benutzt die gelernten Wege weiter", not spaeter.L.uebersicht().an and spaeter.L.wegWert(V3.new(-a.w / 2 + 12, 3, -a.h / 2 + 12)) > 0.3, string.format("%.2f", spaeter.L.wegWert(V3.new(-a.w / 2 + 12, 3, -a.h / 2 + 12))))
	Lernen.schalten(true)
	M.lauf(3)
	Lernen.loeschen()
	M.lauf(25)
	weg(vier)
	Kampf.koennen = altKoennen
end)

abschnitt("Stil und Stärke", function()
	-- Rennen: Wer viel rennt, rennt auch im Gefecht, wenn er gerade nicht schießen kann
	math.randomseed(19)
	local function grund(i: number, anders: { [string]: number }?): any
		local w = {}
		for _, x in Lernen.MERKMALE do w[x.id] = x.grund[i] end
		for id, v in (anders or {}) :: any do w[id] = v end
		return { name = Lernen.GRUNDSTILE[i].name, gelernt = false, gruppe = 2, werte = w }
	end
	local viel, wenig = grund(1), grund(1, { rennen = 0.05 })
	-- Dauerfeuer mit langen Stößen und langen Pausen: im Schnitt so viele Schüsse wie ohne Stil
	local lang = grund(1, { stoss = 4, pause = 1.5, stehen = 0.7, schussTempo = 0 })
	-- Schießstand: ein Gegner, der immer zu sehen ist. Antwort: je Bot seine Schüsse und der Anteil der Zeit, in der er rennt
	local function stand(stile: { any }, sek: number, endlos: boolean): ({ number }, { number })
		Karten.bauen(1, { n = "Schießstand", th = "hall", big = false, w = WEIT, h = 120, parts = {} })
		Kampf.alleWeg()
		Kampf.modus, Kampf.laeuft = "tdm", true
		local altFeind, altSchuss = Kampf.feind, Lernen.schuss
		Kampf.feind = function(x: any, y: any): boolean return x.paar == y end
		local bots: { any }, schuss: { number }, rennt: { number } = {}, {}, {}
		Lernen.schuss = function(k: any, ...)
			local i = table.find(bots, k)
			if i then schuss[i] += 1 end
			return altSchuss(k, ...)
		end
		for i, stil in stile do
			local k = Kampf.neu({ name = "S" .. i, bot = true, team = 0 })
			k.neigung, k.ups = 0, {}
			if stil then Weise.geben(k, 1, stil) end
			local z = Kampf.neu({ name = "Z" .. i, team = 1 })
			z.ups = {}
			k.paar, z.paar = z, k
			Kampf.aufstellen(k, V3.new(-15, HOCH, i * 14 - 63))
			Kampf.waffeSetzen(k, waffeNr("ak47"))
			Kampf.aufstellen(z, V3.new(10, HOCH, i * 14 - 63))
			k.schutzBis, z.schutzBis, z.maxHp, z.hp = 0, 0, 1e9, 1e9
			bots[i], schuss[i], rennt[i] = k, 0, 0
		end
		M.lauf(sek, function()
			for i, k in bots do
				if endlos then k.ammo = k.werte.mag end
				if k.ki.ziel and k.hum.WalkSpeed > 16.9 * k.werte.spd * 1.2 and k.hum._p._lauf.Magnitude > 0.1 then rennt[i] += 0.03 / sek end
			end
		end)
		Kampf.laeuft = false
		Kampf.feind, Lernen.schuss = altFeind, altSchuss
		Kampf.alleWeg()
		return schuss, rennt
	end
	local function haelften(l: { number }): (number, number) -- Mittel der ersten und der letzten vier
		return (l[1] + l[2] + l[3] + l[4]) / 4, (l[5] + l[6] + l[7] + l[8]) / 4
	end
	local _, rennt = stand({ viel, viel, viel, viel, wenig, wenig, wenig, wenig }, 60, false)
	local r1, r2 = haelften(rennt)
	pruefe("Rennen: Der Stil kommt auch mit einem Gegner vor Augen an", r1 > 0.15 and r1 > r2 * 3, string.format("%.0f %% der Zeit, wer viel rennt; %.0f %%, wer kaum rennt", r1 * 100, r2 * 100))
	local schuesse = stand({ lang, lang, lang, lang, false, false, false, false }, 150, true)
	local mit, ohne = haelften(schuesse)
	pruefe("Feuerstöße: Auch wer lange durchfeuert und lange Pausen macht, schießt im Schnitt so oft wie ein Bot ohne Stil", mit > ohne * 0.94 and mit < ohne * 1.06, string.format("%.0f gegen %.0f Schüsse", mit, ohne))
	-- Wie stark ein Bot ist, soll der Stil kaum mitbestimmen
	local weit, strafe = 0, 0
	for i = 1, 6 do
		local b: any = { werte = {}, wurzel = { CFrame = CF.new(V3.zero), Position = V3.zero } }
		local st = grund(i)
		for g = 1, 3 do
			st.gruppe = g
			Weise.geben(b, 1, st)
			weit = math.max(weit, math.abs(b.weise.ziel - 1), math.abs(b.weise.erst - 1))
			b.weise.ziel = 1
			strafe = math.max(strafe, Weise.werte(b, Kampf.botWerte({ neigung = -1 }, nil)).err / Kampf.botWerte({ neigung = -1 }, nil).err)
		end
	end
	pruefe("Stärke: Kein Stil zielt mehr als ein Viertel genauer oder ungenauer als das Mittel, und die schwächsten Bots zielen höchstens 15 % ungenauer als ohne Stil", weit <= 0.25 and strafe <= 1.15, string.format("höchstens %.0f %% neben dem Mittel, %.2f-mal so ungenau", weit * 100, strafe))
end)

abschnitt("Sparen", function()
	-- Fast leeres Magazin, Gegner in Sicht: Wer den Rest für die Deckung aufhebt, tut das nur kurz. Früher lief so ein Bot mehr als 10 s vor einem Menschen her, ohne zu schießen
	-- und ohne zu laden. Gemessen wird je Pause (bis zum nächsten Schuss oder Laden), wie lange er sparte, während er einen Gegner in Reichweite sah
	local laengste, wer, sparte, schuesse = 0, "", 0, 0
	local altModus = Kampf.modus
	local function runde(karte: number, saat: number, sek: number)
		math.randomseed(saat)
		Karten.bauen(karte)
		Kampf.alleWeg()
		Kampf.modus, Kampf.laeuft = "dm", true
		local bots: { any }, z: { any } = {}, {}
		for i, waffe in { "ak47", "mp5", "pump", "m4", "lmg", "m4", "glock", "deagle" } do
			local k = Kampf.neu({ name = "B" .. i, bot = true, stufe = "normal", botWaffe = waffeNr(waffe) })
			k.ups = {}
			Weise.geben(k, math.random() * 3)
			Kampf.aufstellen(k, Karten.startpunkt())
			bots[i], z[i] = k, { schuss = k.letzterSchuss, sek = 0, tot = 0 }
		end
		M.lauf(sek, function()
			local jetzt = M.jetzt()
			for i, k in bots do
				local e = z[i]
				if not k.lebt then
					e.sek = 0
					if e.tot == 0 then e.tot = jetzt + 1.5 elseif jetzt > e.tot then Kampf.aufstellen(k, Karten.startpunkt()) end
					continue
				end
				e.tot = 0
				if k.letzterSchuss ~= e.schuss then e.schuss, e.sek = k.letzterSchuss, 0 schuesse += 1 end
				if k.ladenBis > jetzt then e.sek = 0 end
				local ziel = k.ki.ziel
				if k.weise.spart == true and ziel and ziel.lebt and (ziel.wurzel.Position - k.wurzel.Position).Magnitude < k.werte.reichweite then
					e.sek += 0.03
					sparte += 0.03
					if e.sek > laengste then laengste, wer = e.sek, string.format("Karte %d, %s, %d von %d Kugeln", karte, D.WAFFEN[k.wi].n, k.ammo, k.werte.mag) end
				end
			end
		end)
		Kampf.laeuft = false
		Kampf.alleWeg()
	end
	for _, karte in { 8, 10, 12, 13 } do runde(karte, 8994 + karte, 40) end
	pruefe("Sparen: Ein Bot mit fast leerem Magazin läuft höchstens gut 2 s vor seinem Gegner her, ohne sich zu wehren", laengste < 2.6 and sparte > 5,
		string.format("längstens %.1f s (%s), zusammen %.0f s, %d Schüsse", laengste, wer, sparte, schuesse))
	-- Der ungünstigste Stil: Er spart immer und lädt von sich aus erst bei fast leerem Magazin nach. Allein gegen einen, der nur dasteht
	local pause, geschossen = 0, 0
	for saat = 1, 6 do
		math.randomseed(1000 + saat)
		Karten.bauen(3)
		Kampf.alleWeg()
		Kampf.modus, Kampf.laeuft = "dm", true
		local a, b
		repeat
			a, b = Karten.startpunkt(), Karten.startpunkt()
			local d = (a - b).Magnitude
		until d > 16 and d < 30 and Karten.geradeFrei(a, b) and Kampf.sicht(a + V3.new(0, 1.5, 0), b + V3.new(0, 1.5, 0))
		local st = Lernen.stil(2)
		st.werte = table.clone(st.werte)
		st.werte.laden, st.werte.ladenDeckung = 0.03, 1
		local k, z = Kampf.neu({ name = "Sparer", bot = true, stufe = "normal", botWaffe = waffeNr("ak47") }), Kampf.neu({ name = "Steht" })
		k.ups, z.ups = {}, {}
		Weise.geben(k, 0.5, st)
		Kampf.aufstellen(k, a)
		k.wurzel.CFrame = CF.lookAt(a, b)
		Kampf.aufstellen(z, b)
		z.maxHp, z.hp, z.schutzBis = 1e6, 1e6, 0
		k.ammo = math.floor(k.werte.mag * 0.15)
		local letzter, seit = k.letzterSchuss, M.jetzt()
		M.lauf(20, function()
			k.hp = k.maxHp
			if k.letzterSchuss ~= letzter then letzter, seit, geschossen = k.letzterSchuss, M.jetzt(), geschossen + 1 end
			pause = math.max(pause, M.jetzt() - seit)
		end)
		Kampf.laeuft = false
		Kampf.alleWeg()
	end
	pruefe("Sparen: Auch wer immer spart und spät nachlädt, hängt nicht zwischen Deckung und Gegner fest", pause < 6 and geschossen > 180, string.format("längste Pause mit Laden %.1f s, %d Schüsse in 120 s", pause, geschossen))
	Kampf.modus = altModus
end)

-- <<< Funde B
end

-- ---------- 9) Ein ganzes Match mit dem echten Server: Beitritt, Spielen, Ende, Speicher, Besitzer-Menü ----------
local function teil2()
abschnitt("Ganzes Match", function()
	math.randomseed(12)
	workspace:SetAttribute("TestModus", "tdm")
	workspace:SetAttribute("TestKarte", 1)
	workspace:SetAttribute("PauseStart", 3)
	workspace:SetAttribute("StillSek", 1e9)
	M.studio = true -- nur dort wirken die Test-Vorgaben; zum Matchende gilt wieder das echte Spiel
	skript("server/Main", sv)
	local phase = "pause"
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(s: any, sp: any, a: any, ...)
		if s._p.Name == "Stand" then phase = a.phase end
		return alt(s, sp, a, ...)
	end
	local da: { any } = {}
	for i = 1, 5 do
		nr += 1
		local sp = M.spieler("Geheimname" .. nr, nr)
		Sp.PlayerAdded:Fire(sp)
		M.lauf(0.1)
		Spielstand.von(sp).xp, Spielstand.von(sp).kn = 1e5, 1
		da[i] = sp
	end
	local ab = M.jetzt()
	Netz.holen("Aktion").OnServerEvent:Fire(da[1], "stimme", 1)
	while phase ~= "spiel" and M.jetzt() - ab < 60 do M.lauf(0.25) end
	pruefe("Ganzes Match: läuft mit fünf Menschen", phase == "spiel" and Kampf.laeuft, phase)
	M.studio = false
	-- Der letzte tut nichts, die anderen spielen
	local z: { any } = {}
	M.lauf(75, function()
		local jetzt = M.jetzt()
		for i = 1, 4 do
			local k = Kampf.von(da[i])
			if not k or not k.lebt or not k.wurzel then continue end
			k.hp = math.max(k.hp, k.maxHp * 0.5)
			local e = z[i] or { bis = 0, w = 0, schuss = 0 }
			z[i] = e
			local p = k.wurzel.Position
			if jetzt >= e.bis then
				e.bis, e.w, e.wen = jetzt + 0.4 + math.random(), math.random() * 6.28, nil
				local nah, naechster = 90, 999
				for _, g in Kampf.liste do
					if g ~= k and g.lebt and g.wurzel and Kampf.feind(k, g) then
						local hin: any = g.wurzel.Position - p
						local d = hin.Magnitude
						if d < naechster then naechster, e.w = d, math.atan2(hin.Z, hin.X) + (math.random() * 2 - 1) * (if d < 25 then 2 else 1) end
						if d < nah and Kampf.sicht(p + V3.new(0, 1.45, 0), g.wurzel.Position) then nah, e.wen = d, g end
					end
				end
			end
			local q = M.schritt(p, math.cos(e.w) * 0.5, math.sin(e.w) * 0.5)
			if not Karten.erreichbar(q.X, q.Z) then q, e.bis = p, 0 end
			local g = e.wen
			local hin = if g and g.lebt and g.wurzel then g.wurzel.Position else p + V3.new(math.cos(e.w), 0, math.sin(e.w))
			if (hin - q).Magnitude > 0.5 then k.wurzel.CFrame = CF.lookAt(q, V3.new(hin.X, q.Y, hin.Z)) end
			if g and g.lebt and g.wurzel and jetzt >= e.schuss then
				e.schuss = jetzt + 1 / k.werte.rate + 0.02
				if k.ammo <= 0 and k.ladenBis == 0 then Kampf.nachladen(k) end
				Netz.holen("Schuss").OnServerEvent:Fire(da[i], { { teil = nil, pos = hin + V3.new(math.random() - 0.5, 0.3, math.random() - 0.5) } }, k.wi)
			end
		end
	end)
	local gruende = {}
	for i = 1, 5 do
		local k = Kampf.von(da[i])
		gruende[i] = if k then Lernen.tauglich(k) or "zählt" else "weg"
	end
	local bots, botBlatt, ohneStil = 0, 0, 0
	for _, k in Kampf.liste do
		if not k.spieler then
			bots += 1
			if k.lernen then botBlatt += 1 end
			if not k.weise or not k.stil then ohneStil += 1 end
		end
	end
	pruefe("Ganzes Match: Bots werden im Spiel nicht gemessen", bots >= 1 and botBlatt == 0, botBlatt .. " von " .. bots)
	pruefe("Ganzes Match: Jeder Bot hat einen Spielstil", bots >= 1 and ohneStil == 0, ohneStil .. " von " .. bots .. " ohne")
	for _, k in Kampf.liste do k.k, k.punkte = 1000, 1000 end
	ab = M.jetzt()
	while phase ~= "ende" and M.jetzt() - ab < 90 do M.lauf(0.25) end
	M.lauf(10)
	local lager = M.lagerNach[LAGER] or {}
	local d = lager.stile
	local zaehlt = 0
	for _, g in gruende do if g == "zählt" then zaehlt += 1 end end
	pruefe("Ganzes Match: Am Ende steht je tauglichem Menschen genau ein Beitrag im Speicher, der Untätige zählt nicht", zaehlt >= 3 and gruende[5] ~= "zählt" and d ~= nil and d.m == 1 and d.gr[2].n + d.gr[1].n + d.gr[3].n == zaehlt, table.concat(gruende, ", ") .. "; " .. tostring(d and d.gr[2].n))
	local karte = lager["karte_" .. string.gsub(Karten.aktuell.n, "[^%w]", "")]
	local flaeche, quadrat = 0, 0
	for i = 2, (if karte then #karte.z else 0), 4 do flaeche, quadrat = flaeche + karte.z[i], quadrat + karte.z[i] ^ 2 end
	local breit = flaeche ^ 2 / math.max(1, quadrat) / (karte and karte.nx * karte.nz or 1)
	pruefe("Ganzes Match: Auch die Wege der Karte sind gespeichert, und sie verteilen sich weit genug, um zu zählen", karte ~= nil and karte.n == zaehlt and #karte.z > 80 and breit > Z.KARTE_BREIT * 0.5, -- ein einzelnes Match schwankt zwischen 9 und 23 % (20 Messungen am 29.12.: ohne die begehbaren Häuser im Mittel 15,5 %, mit ihnen rund 13 %)
		karte and string.format("%d Beiträge, %d Felder, gleichmäßig verteilt wären es %.0f %% der Karte", karte.n, #karte.z / 4, breit * 100))
	local gespeichert = 0
	for _, v in M.lager do
		if type(v) ~= "table" or type(v.lz) ~= "table" or not v.lz.z then continue end
		for g = 1, 3 do
			local e = v.lz.z["g" .. g]
			if e and e.n == 1 then gespeichert += 1 end
		end
	end
	pruefe("Ganzes Match: Wie oft jemand schon beitrug, steht nur in seinem eigenen Spielstand", gespeichert == zaehlt, gespeichert)
	-- Besitzer
	local spiel: any = M.game
	local Aktion = Netz.holen("Aktion")
	local profil: any = nil
	local alt2 = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(s: any, sp: any, a: any, ...)
		if s._p.Name == "Profil" then profil = a end
		return alt2(s, sp, a, ...)
	end
	spiel._p.CreatorId, spiel._p.CreatorType = da[1].UserId, M.Enum.CreatorType.User
	local vor = text(lager)
	Aktion.OnServerEvent:Fire(da[2], "besitzer", "lernen", false)
	Aktion.OnServerEvent:Fire(da[2], "besitzer", "lernenWeg")
	M.lauf(5)
	Spielstand.senden(da[2])
	local fremd = profil ~= nil and profil.lernen == nil
	pruefe("Besitzer-Schalter: Ein anderer Spieler kann weder ausschalten noch löschen und sieht nichts davon", text(lager) == vor and Lernen.uebersicht().an and fremd)
	local p = Spielstand.von(da[1])
	local coins = p.coins
	Spielstand.senden(da[1])
	local sieht = profil.lernen and profil.lernen.an and profil.lernen.matches == 1
	Aktion.OnServerEvent:Fire(da[1], "besitzer", "lernen", false)
	M.lauf(3)
	local aus = lager.stile.aus == true and profil.lernen.an == false
	Aktion.OnServerEvent:Fire(da[1], "besitzer", "lernen", "quatsch")
	Aktion.OnServerEvent:Fire(da[1], "besitzer", "lernen", true)
	M.lauf(3)
	local an = lager.stile.aus == false and lager.stile.m == 1
	Aktion.OnServerEvent:Fire(da[1], "besitzer", "lernenWeg")
	M.lauf(25)
	pruefe("Besitzer-Schalter: Der Besitzer sieht den Stand, schaltet aus und an und löscht; sein Spielstand bleibt unberührt", sieht and aus and an and lager.stile.m == 0 and lager.stile.g == 1 and profil.lernen.matches == 0 and p.bs == false and p.coins >= coins,
		string.format("%s %s %s, danach %d Matches", tostring(sieht), tostring(aus), tostring(an), lager.stile.m))
end)
end

if TEIL == 1 then teil1() else teil2() end
print(if ok then "Alle " .. n .. " Lern-Prüfungen bestanden" else "FEHLER in den Lern-Prüfungen")
if not ok then error("Lern-Prüfungen fehlgeschlagen") end
