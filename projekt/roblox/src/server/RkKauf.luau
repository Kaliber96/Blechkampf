--!strict
-- Raketenkrieg: die Waren aus shared/RkWaren.luau – kaufen, ausbauen, wirken, abräumen, und wie Bots damit umgehen.
-- Bauten stehen als weitere Plätze in s.alle: Schaden, Zerstören, EMP und Aufräumen laufen damit wie bei Turm und Schildgenerator (Raketen.luau).
-- Alles entscheidet der Server; wer kauft, schickt nur eine Nummer. Gerufen wird dieses Modul von Rkmehr.luau. Ereignisse für die Anzeige heißen „rk_ware“.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local RS = game:GetService("ReplicatedStorage")
local RD: any = require(RS.Shared.RaketenDaten)
local W = require(RS.Shared.RkWaren)
local F = require(RS.Shared.RkFeld)
local Netz = require(RS.Shared.Netz)
local Karten = require(script.Parent.Karten)
local Kampf: any = require(script.Parent.Kampf)
local Raketen: any = require(script.Parent.Raketen)
local RkWege = require(script.Parent.RkWege)

local K = {}
local WZ = Raketen.werkzeug
local flach = WZ.flach :: (Vector3, Vector3) -> number
local E: number = WZ.E
local Effekt = Netz.holen("Effekt")
local L, VON = W.LISTE, W.VON
local TIEF = F.DECKE - 3 -- darunter ist der Tunnel: Was oben steht, wirkt dort nicht
local H: any = nil -- Handgriffe aus Rkmehr: kreis, zeigen, heilen, offen, zaehle, anAlle, sicht

-- je Seite: stoer = bis dahin sind Radar, Kuppel, Stationen und Täuschziele aus (Störrakete), frei = ab dann darf die Ware wieder gekauft werden
type Seite = { stoer: number, frei: { [string]: number }, hof: { [string]: any }, kuppel: number, kuppelAb: number, heilAb: number }
local z: { Seite }? = nil

local function meine(i: any): Seite? return if z and type(i) == "number" then z[i + 1] else nil end
local function seite(i: any): any return if type(i) == "number" then Raketen.seiten[i + 1] else nil end
local function stufe(s: any, q: any): number
	return WZ.stufe(s, if q.bau then q.bau elseif q.rk then "r" .. q.rk else q.id)
end
local function setzeStufe(s: any, q: any, n: number)
	s.lv[if q.bau then q.bau elseif q.rk then "r" .. q.rk else q.id] = n
end
local function zahl(s: any, q: any): number
	return if q.bau then WZ.zahl(s, q.bau) else 0
end
-- Stufe einer Verbesserung für das ganze Team, 0 = nicht gekauft
local function hof(i: any, id: string): number
	local m, s = meine(i), seite(i)
	return if m ~= nil and s ~= nil and not s.raus and m.hof[id] ~= nil then stufe(s, VON[id]) else 0
end
-- Arbeitet dieser Bau gerade? EMP und Gewitter schalten alles ab, die Störrakete nur die Technik
local function an(s: any, b: any): boolean
	return s.emp <= 0 and not b.still
end
local function technik(s: any, b: any): boolean
	local m = meine(s.i)
	return m ~= nil and an(s, b) and (Raketen.t :: number) >= m.stoer
end
local function einer(s: any, id: string): any -- der erste arbeitende Bau dieser Ware
	local art = VON[id].bau
	for _, p in s.alle do
		if p.b and p.b.art == art and technik(s, p.b) then return p.b end
	end
	return nil
end
local function gegnerDa(k: any, s: any): any
	return k.lebt and k.wurzel ~= nil and not k.zombie and k.team ~= nil and k.team ~= s.i and k.schutzBis < os.clock()
end
local function melde(b: any, was: string, e: any?)
	local n: any = e or {}
	n.was, n.pos, n.bau, n.team = was, n.pos or b.pos, b.modell, b.seite
	H.anAlle("rk_ware", n)
end

-- ---------- Kaufen und Ausbauen ----------
-- Welcher Platz ist der nächste freie? nil = keiner
local function freierPlatz(s: any, q: any): number?
	for i, p in s.alle do
		if p.ware == q.id and not p.b then return i end
	end
	return nil
end
local function ware(nr: any): (any, boolean)
	if type(nr) ~= "number" or nr ~= nr or nr % 1 ~= 0 then return nil, false end
	if nr > W.AUSBAU then return L[nr - W.AUSBAU], true end
	return L[nr - W.KAUF], false
end
-- Was kostet der nächste Schritt? nil = gibt es nicht mehr
function K.preis(k: any, q: any, aus: boolean): number?
	local s = seite(k.team)
	if not s then return nil end
	if not aus and q.art ~= "hof" then return if q.rk then Raketen.preis(k, q.rk) else q.p[1] end
	if q.art == "hof" and hof(k.team, q.id) == 0 then return q.p[1] end
	return q.p[stufe(s, q) + 1]
end
-- „“ = geht, sonst der Grund: aus, geld, voll, platz, warte, keins, ueber
function K.warum(k: any, nr: number): string
	local q, aus = ware(nr)
	local s, m = seite(k.team), meine(k.team)
	if not q or not s or not m or Raketen.vorbei or not Raketen.an then return "aus" end
	if s.raus then return if Raketen.alle and not s.leer then "kern" else "aus" end
	if Raketen.alle and q.bau then return "aus" end -- eine kleine Stellung hat nur ihre vier Bauplätze, keine Plätze für diese Waren
	if q.rk and not Raketen.erlaubt(q.id) then return "aus" end
	if q.art == "hof" then
		-- eine Nummer genügt: Der erste Kauf stellt den Kasten hin, jeder weitere baut ihn aus
		if aus and hof(s.i, q.id) == 0 then return "keins" end
		if not aus and hof(s.i, q.id) > 0 then return "voll" end
		if aus and stufe(s, q) >= 3 then return "voll" end
	elseif aus then
		if q.bau and zahl(s, q) == 0 then return "keins" end
		if stufe(s, q) >= 3 then return "voll" end
	elseif q.bau then
		if zahl(s, q) >= q.max then return "voll" end
		if (m.frei[q.id] or 0) > Raketen.t then return "warte" end
		if not freierPlatz(s, q) then return "platz" end
	end
	if Raketen.alle and q.rk and not aus and not Raketen.gegenueber(k) then return "ziel" end
	return if (k.schrott or 0) < (K.preis(k, q, aus) or math.huge) then "geld" else ""
end
local function hofBauen(s: any, m: Seite, q: any)
	local o = W.hofOrt(q, s.pos)
	local g: Vector3 = q.gr
	local p = WZ.block(WZ.basen(), q.id, g, o + Vector3.new(0, g.Y / 2, 0), Color3.fromRGB(120, 128, 140):Lerp(WZ.teamFarbe(s.i), 0.25), Enum.Material.Metal)
	p:SetAttribute("Team", s.i)
	p:SetAttribute("Stufe", 1)
	p:SetAttribute("Neu", true)
	p:SetAttribute("Basis", q.id)
	os.spaeter(3, function() if p.Parent then p:SetAttribute("Neu", nil) end end)
	m.hof[q.id] = { modell = p, stein = WZ.fest(p), sperre = Karten.sperren(o.X - g.X / 2, o.X + g.X / 2, o.Z - g.Z / 2, o.Z + g.Z / 2) }
	table.insert(s.fest, m.hof[q.id]) -- wird mit der Basis abgeräumt
	for _, k in Kampf.liste do -- wer gerade dort steht, kommt daneben ins Freie
		local v: Vector3? = if k.lebt and k.wurzel then k.wurzel.Position else nil
		if v and v.Y < g.Y + 2 and math.max(math.abs(v.X - o.X), math.abs(v.Z - o.Z)) < g.X / 2 + 1.3 then
			local frei = WZ.freiNeben(v)
			if frei then Kampf.versetzen(k, frei) end
		end
	end
	Effekt:FireAllClients("rkBau", { pos = p.Position, team = s.i, id = q.id })
end
-- Größere Reichweite: Schaden und Feuerrate bleiben. Schrot wird weiter nach der alten Entfernung schwächer, sonst träfe er auf halbem Weg härter
local function strecken(w: any, mal: number)
	if mal == 1 then return end
	w.abfall = w.abfall or w.reichweite
	w.reichweite *= mal
end
local function waffenNeu(i: number, vor: number, weitVor: number) -- schneller nachladen, weiter schießen: gleich für alle im Team, auch für die Waffe in der Hand
	local mal, weit = K.ladenMal(i), K.weitMal(i)
	for _, k in Kampf.liste do
		if k.team == i and k.werte and not k.zombie then
			k.werte.reload *= mal / vor
			strecken(k.werte, weit / weitVor)
			if k.lebt then Kampf.waffeSenden(k) end
		end
	end
end
function K.ladenMal(i: any): number
	local n = hof(i, "nachladen")
	return if n > 0 then VON.nachladen.mal[n] else 1
end
function K.weitMal(i: any): number
	local n = hof(i, "reichweite")
	return if n > 0 then VON.reichweite.mal[n] else 1
end
function K.kaufen(k: any, nr: number): string
	local jetzt = os.clock()
	if k.spieler then -- schneller drückt niemand: Der Rest geht verloren
		if jetzt < (k.rkKaufAb or 0) then return "eile" end
		k.rkKaufAb = jetzt + W.EILE
	end
	local grund = K.warum(k, nr)
	if grund ~= "" then return grund end
	local q, aus = ware(nr)
	local s, m = seite(k.team), meine(k.team) :: Seite
	local preis = K.preis(k, q, aus) :: number
	if not WZ.zahlen(k, preis) then return "geld" end
	H.zaehle((if aus then "ausbau " else "ware ") .. q.id)
	if q.art == "hof" then
		local vor, weitVor = K.ladenMal(s.i), K.weitMal(s.i)
		if aus then
			setzeStufe(s, q, stufe(s, q) + 1)
			WZ.merken(m.hof[q.id].modell, "Stufe", stufe(s, q))
		else
			setzeStufe(s, q, 1)
			hofBauen(s, m, q)
		end
		if q.id == "nachladen" or q.id == "reichweite" then waffenNeu(s.i, vor, weitVor) end
	elseif aus then
		local n = stufe(s, q) + 1
		setzeStufe(s, q, n)
		for _, p in s.alle do
			local b = p.b
			if b and b.art == q.bau then
				b.hp = math.min(q.hp[n], b.hp + math.max(0, q.hp[n] - b.mhp))
				b.mhp = q.hp[n]
				if q.id == "minen" then -- frisch aufgefüllt
					b.hp, b.weg = b.mhp, 0
					WZ.merken(b.modell, "Weg", 0)
				end
				if q.id == "drohne" then b.bis += q.dauer[n] - q.dauer[n - 1] end
				WZ.lebenMerken(b.modell, b.hp, b.mhp)
				WZ.merken(b.modell, "Stufe", n)
			end
		end
	elseif q.bau then
		local i = freierPlatz(s, q) :: number
		WZ.hinstellen(s, i, q.bau, k)
		local b = s.alle[i].b
		b.ware = q
		if q.id == "drohne" then b.bis = Raketen.t + q.dauer[stufe(s, q)] end
		if q.id == "kuppel" then m.kuppel = q.halt[stufe(s, q)] end
		if q.id == "moerser" or q.id == "abfang" then b.warte = 3 end
	else
		Kampf.zusatz("rkGestartet", k, q.rk)
		WZ.starten(k, s, Raketen.gegenueber(k), q.rk)
	end
	return ""
end

-- ---------- Antworten für Raketen.luau ----------
-- Minen und Draht verschwinden Stück für Stück, die Drohne braucht nach dem Absturz eine Pause
function K.bauWeg(s: any, b: any)
	local m, q = meine(s.i), W.BAU[b.art]
	if m and q and q.pause and q.id == "drohne" then m.frei[q.id] = Raketen.t + q.pause end
end
function K.bauSchaden(b: any, betrag: number, _von: any): number?
	local s, m = seite(b.seite), meine(b.seite)
	if not s or not m then return nil end
	local n = hof(b.seite, "mauer")
	if n > 0 then betrag *= 1 - VON.mauer.weniger[n] end
	if m.kuppel > 0 and not (b.ware and b.ware.id == "drohne") and flach(b.pos, s.pos) < 110 and einer(s, "kuppel") then
		local a = math.min(m.kuppel, betrag)
		m.kuppel -= a
		m.kuppelAb = Raketen.t + VON.kuppel.pause
		betrag -= a
		if m.kuppel <= 0 then H.anAlle("rk_ware", { was = "kuppelweg", pos = s.pos, team = s.i }) end
	end
	return betrag
end
function K.radar(s: any): boolean return einer(s, "radar") ~= nil end
function K.treffMal(s: any): number
	return if s and z and einer(s, "radar") then 1 + VON.radar.plus[stufe(s, VON.radar)] else 1 -- mit Radar trifft die ganze Luftabwehr etwas öfter
end
function K.raketenMal(r: any): number?
	local q = W.RAKETE[r.art]
	return if q then q.mal[r.salve.lv or 1] else nil
end
-- Wohin fallen die Sprengköpfe? nil = wie immer auf den Kern
function K.ziele(ziel: any, art: number, gelenkt: boolean): { Vector3 }?
	local Rk = RD.RAKETEN[art]
	if not z then return nil end
	local bauten: { any } = {}
	for _, p in ziel.alle do
		local b = p.b
		if b and b.hp > 0 and not RD.BAUWERKE[b.art].luft and flach(b.pos, ziel.pos) < (if gelenkt then 40 else 130) then table.insert(bauten, b) end
	end
	if Rk.bauten then
		if #bauten == 0 then return nil end
		-- die teuersten zuerst, jeder Sprengkopf ein anderer Bau; sind es weniger, gehen die übrigen auf den Kern
		table.sort(bauten, function(a, b) return RD.BAUWERKE[a.art].p > RD.BAUWERKE[b.art].p end)
		local l: { Vector3 } = {}
		for i = 1, Rk.k do l[i] = if bauten[i] then bauten[i].pos else ziel.pos end
		return l
	end
	if Rk.bunker then
		if gelenkt then return nil end -- er zielt selbst
		local best: any = nil
		for _, b in bauten do
			if not RD.BAUWERKE[b.art].egal and (not best or b.hp > best.hp) then best = b end
		end
		return if best then { best.pos } else nil
	end
	if gelenkt then return nil end -- wer lenkt, fällt nicht darauf herein
	local q = VON.taeusch
	local p = q.lockt[stufe(ziel, q)]
	for _, b in bauten do
		if b.art == q.bau and technik(ziel, b) and math.random() < p then
			H.zaehle("getaeuscht")
			melde(b, "taeusch")
			return { b.pos }
		end
	end
	return nil
end
function K.stoerung(r: any, sek: number, radius: number): number
	local n = 0
	for i = 0, #Raketen.seiten - 1 do
		local s, m = seite(i), meine(i)
		if s and m and not s.raus and i ~= r.von and math.max(0, flach(s.pos, r.p1) - RD.KERNBREITE * E / 2) < radius then
			m.stoer = math.max(m.stoer, Raketen.t + sek)
			n += 1
			H.anAlle("rk_ware", { was = "stoerung", pos = s.pos, team = i, sek = sek })
		end
	end
	return n
end
function K.haufen(k: any): number?
	local n = hof(k.team, "hoflager")
	return if n > 0 then 1 + VON.hoflager.mehr[n] else nil
end
function K.plus(k: any): number
	local n = hof(k.team, "schrott")
	return if n > 0 then VON.schrott.plus[n] else 0
end
-- Waffenwerte beim Austeilen: nur Nachladen und Reichweite, Schaden und Feuerrate bleiben
function K.werte(k: any, w: any)
	local mal = K.ladenMal(k.team)
	if mal ~= 1 then w.reload *= mal end
	strecken(w, K.weitMal(k.team))
end
function K.treffer(ziel: any): nil
	ziel.rkWund = os.clock() -- die Heilstation wartet nach einem Treffer
	return nil
end

-- ---------- Wirkung ----------
local function schaden(s: any, b: any, k: any, n: number, von: Vector3)
	local wer = WZ.jemandVon(s, b.eigner)
	if wer then Kampf.schaden(k, n * k.werte.ruestung, wer, false, k.wurzel.Position, { quelle = von }) end
end
-- Der nächste Gegner in Reichweite mit freier Schussbahn (Blick beginnt am Rand des Baus, sonst stünde sein eigenes Gehäuse im Weg)
local function ziel(s: any, b: any, weit: number, hoch: number): any
	local best: any, bd = nil, weit
	local oben = b.pos + Vector3.new(0, hoch, 0)
	for _, k in Kampf.liste do
		if gegnerDa(k, s) then
			local p: Vector3 = k.wurzel.Position
			local d = flach(p, b.pos)
			local hin = Vector3.new(p.X - b.pos.X, 0, p.Z - b.pos.Z)
			local rand = b.ware.gr.X * 0.75
			if d < bd and p.Y > TIEF and (d <= rand or Kampf.sicht(oben + hin.Unit * rand, p + Vector3.new(0, 1.2, 0))) then best, bd = k, d end
		end
	end
	return best
end
local WIRKT: { [string]: (any, any, any, number, number) -> () } = {
	mg = function(s, b, q, n, dt)
		if b.warte > 0 then return end
		local weit = q.weit[n] * (H.sicht(s, b) or 1)
		local k = if weit > 0 then ziel(s, b, weit, b.hoch) else nil
		if not k then
			b.warte = 0.3 -- niemand da: nicht zehnmal je Sekunde suchen
			return
		end
		-- Der Server rechnet in Schritten von gut 0,1 s: Was dazwischen liegt, wird mitgezählt, damit die Rate stimmt
		b.rest = (b.rest or 0) + dt / q.takt[n]
		local schuss = math.floor(b.rest)
		if schuss < 1 then return end
		b.rest -= schuss
		local oben = b.pos + Vector3.new(0, b.hoch + 0.2, 0)
		Effekt:FireAllClients("spur", { von = oben, nach = { k.wurzel.Position }, wi = 1, bau = b.modell })
		schaden(s, b, k, q.schaden * schuss, oben)
	end,
	flammen = function(s, b, q, n)
		if b.warte > 0 then return end
		b.warte += 0.25 -- dazuzählen: Der Rest aus dem Servertakt (0,1 s) ginge sonst verloren und er wäre schwächer als angeschrieben
		local weit = q.weit[n] * (H.sicht(s, b) or 1)
		local k = if weit > 0 then ziel(s, b, weit, b.hoch) else nil
		WZ.merken(b.modell, "Feuer", if k then k.wurzel.Position else nil)
		if k then schaden(s, b, k, q.sek[n] * 0.25, b.pos + Vector3.new(0, b.hoch, 0)) end
	end,
	moerser = function(s, b, q, n)
		if b.warte > 0 then return end
		b.warte = 1
		if (H.sicht(s, b) or 1) <= 0 then return end
		local l: { any } = {}
		for _, k in Kampf.liste do
			local p: Vector3? = if gegnerDa(k, s) then k.wurzel.Position else nil
			if p and p.Y > TIEF and flach(p, b.pos) > q.von and flach(p, b.pos) < q.weit and H.offen(p) then table.insert(l, k) end
		end
		if #l == 0 then return end
		b.warte = q.takt[n]
		local p: Vector3 = l[math.random(1, #l)].wurzel.Position
		local da = Vector3.new(p.X, if RkWege.an then RkWege.bodenBei(p) else 0, p.Z) -- im Graben schlägt es unten ein
		melde(b, "moerser", { nach = da, sek = q.warn })
		H.kreis("moerser", da, q.r, q.warn, function()
			H.anAlle("explosion", { pos = da + Vector3.new(0, 1, 0), r = q.r })
			for _, k in table.clone(Kampf.liste) do
				local v: Vector3? = if gegnerDa(k, s) then k.wurzel.Position else nil
				if v and v.Y > TIEF and v.Y < 9 and flach(v, da) <= q.r - 0.5 then schaden(s, b, k, q.schaden[n], da) end
			end
		end)
	end,
	draht = function(s, b, q, n)
		local g: Vector3 = b.modell.Size / 2
		b.drahtAb = (b.drahtAb or 0) - 0.1
		local tut = b.drahtAb <= 0
		if tut then b.drahtAb = 0.5 end
		for _, k in Kampf.liste do
			local p: Vector3? = if gegnerDa(k, s) then k.wurzel.Position else nil
			if p and p.Y < 5 and p.Y > 0 and math.abs(p.X - b.pos.X) < g.X + 0.6 and math.abs(p.Z - b.pos.Z) < g.Z + 0.6 then
				k.langsamBis = math.max(k.langsamBis or 0, os.clock() + 0.35)
				Kampf.tempo(k)
				if tut then schaden(s, b, k, q.sek[n] * 0.5, b.pos) end
			end
		end
	end,
	minen = function(s, b, q, n)
		local da = K.minen(b)
		for _, k in table.clone(Kampf.liste) do
			local p: Vector3? = if gegnerDa(k, s) then k.wurzel.Position else nil
			if not p or p.Y > 5 or p.Y < 0 or flach(p, b.pos) > 9 or (k.rkMineAb or 0) > os.clock() then continue end
			for i, o in da do
				if flach(o, p) < q.tritt then
					H.anAlle("explosion", { pos = o + Vector3.new(0, 0.6, 0), r = q.r })
					melde(b, "mine", { pos = o })
					H.zaehle("mine")
					for _, g in table.clone(Kampf.liste) do
						local v: Vector3? = if gegnerDa(g, s) then g.wurzel.Position else nil
						if v and flach(v, o) < q.r and math.abs(v.Y - 3) < 6 and (g.rkMineAb or 0) <= os.clock() then
							g.rkMineAb = os.clock() + 1 -- höchstens eine Mine je Sekunde: Wer in ein Feld gerät, kann noch heraus
							schaden(s, b, g, q.schaden[n] * (1 - 0.5 * flach(v, o) / q.r), o)
						end
					end
					b.weg = (b.weg or 0) + 2 ^ (i - 1)
					WZ.merken(b.modell, "Weg", b.weg)
					-- eine Mine weniger; nach der letzten ist das Feld leer
					b.hp -= b.mhp / q.zahl[n]
					if b.hp <= 1 then
						b.leise = true
						WZ.bauWeg(b, nil, false, true)
					else
						WZ.lebenMerken(b.modell, b.hp, b.mhp)
					end
					return
				end
			end
		end
	end,
	radar = function(s, b, q, n)
		if b.warte > 0 or not technik(s, b) then return end
		b.warte = q.takt[n]
		if H.zeigen(s.i, s.pos, q.weit[n], q.sek, 6, "radar") > 0 then H.zaehle("radar") end
	end,
	drohne = function(s, b, q, n)
		if Raketen.t >= b.bis then
			b.leise = true
			WZ.bauWeg(b, nil, false, true)
			return
		end
		if b.warte > 0 then return end
		b.warte = q.takt
		if H.zeigen(s.i, b.pos, q.weit[n], q.sek, 6, "drohne") > 0 then H.zaehle("drohne") end
	end,
	repstation = function(s, b, q, n, dt)
		if not technik(s, b) or Raketen.ueber then return end
		local arm: any = nil
		for _, p in s.alle do
			local o = p.b
			if o and o ~= b and o.hp < o.mhp and not RD.BAUWERKE[o.art].luft and o.art ~= VON.minen.bau and (not arm or o.hp / o.mhp < arm.hp / arm.mhp) then arm = o end
		end
		WZ.merken(b.modell, "Feuer", if arm then arm.pos else nil)
		if not arm then return end
		arm.hp = math.min(arm.mhp, arm.hp + q.sek[n] * dt)
		WZ.lebenMerken(arm.modell, arm.hp, arm.mhp)
	end,
	heilung = function(s, b, q, n, dt)
		if not technik(s, b) then return end
		local wer = false
		for _, k in Kampf.liste do
			if k.lebt and k.wurzel and k.team == s.i and k.hp < k.maxHp and os.clock() - (k.rkWund or 0) > q.ruhe and flach(k.wurzel.Position, b.pos) <= q.r and math.abs(k.wurzel.Position.Y - 3) < 6 then
				H.heilen(k, q.sek[n] * dt)
				wer = true
			end
		end
		WZ.merken(b.modell, "Feuer", if wer then b.pos else nil)
	end,
	munition = function(s, b, q, n)
		if not technik(s, b) then return end
		for _, k in Kampf.liste do
			if k.lebt and k.wurzel and k.team == s.i and k.werte and k.ammo < k.werte.mag and (k.rkMuniAb or 0) <= os.clock() and flach(k.wurzel.Position, b.pos) <= q.r and math.abs(k.wurzel.Position.Y - 3) < 6
				and (k.ladenBis > 0 or k.ammo <= k.werte.mag * 0.5) then
				k.rkMuniAb = os.clock() + q.pause[n]
				k.ammo, k.ladenBis = k.werte.mag, 0
				Kampf.waffeSenden(k)
				H.zaehle("munition")
				melde(b, "munition", { wer = k.figur })
			end
		end
	end,
	-- Abfangrakete: nur gegen große, dafür nimmt ein Treffer mehrere Leben auf einmal
	abfang = function(s, b, q, n)
		if b.warte > 0 then return end
		b.warte = 0.3
		local best: any, bq = nil, 0
		for _, r in Raketen.raketen do
			if not r.tot and r.nach == s.i and r.t > 0 and not RD.RAKETEN[r.art].kl then
				local _, u = WZ.raketeOrt(r)
				if u > 0.55 and u < 0.93 and not Raketen.getarnt(r, u) and r.hp > bq and r.gejagt ~= b then best, bq = r, r.hp end
			end
		end
		if not best then return end
		b.warte = q.takt[n]
		best.gejagt = b -- jede jagt dieselbe nur einmal
		local p = WZ.raketeOrt(best)
		Effekt:FireAllClients("rkFlak", { von = b.pos + Vector3.new(0, b.hoch, 0), nach = p, id = best.id, sek = 0.8, bau = b.modell })
		H.zaehle("abfangrakete")
		table.insert(Raketen.schuesse, { rid = best.id, t = 0, T = 0.8, p = q.treff[n] * (Raketen.treffMal(s, b)), eigner = b.eigner, ziel = best.p1, nimmt = q.nimmt[n] })
	end,
	schnellflak = function(s, b, q, n)
		if b.warte > 0 then return end
		local best: any, bd, bp = nil, q.weit, nil
		for _, r in Raketen.raketen do
			if not r.tot and r.nach == s.i and r.t > 0 then
				local p, u = WZ.raketeOrt(r)
				local d = flach(p, b.pos)
				if u > 0.6 and not Raketen.getarnt(r, u) and d < bd then best, bd, bp = r, d, p end
			end
		end
		if not best then return end
		b.warte += q.takt[n] -- (wie beim Flammenwerfer)
		Effekt:FireAllClients("rkFlak", { von = b.pos + Vector3.new(0, b.hoch, 0), nach = bp, id = best.id, sek = 0.25, bau = b.modell })
		table.insert(Raketen.schuesse, { rid = best.id, t = 0, T = 0.25, p = q.treff[n] * Raketen.treffMal(s, b), eigner = b.eigner, ziel = best.p1 })
	end,
}
K.WIRKT = WIRKT
-- Wo liegen noch Minen? Fester Kreis (W.mineOrt), dazu merkt sich das Feld als Zahl aus Zweierpotenzen, welche schon hochgingen (Attribut „Weg“, client/Kaufbau.luau)
function K.minen(b: any): { [number]: Vector3 }
	local l: { [number]: Vector3 } = {}
	local n = b.ware.zahl[stufe(seite(b.seite), b.ware)]
	for i = 1, n do
		if math.floor((b.weg or 0) / 2 ^ (i - 1)) % 2 == 0 then l[i] = b.pos + W.mineOrt(i, n) end
	end
	return l
end

function K.schritt(dt: number)
	if not z or not Raketen.an or Raketen.vorbei then return end
	for i, m in z do
		local s = Raketen.seiten[i]
		if not s or s.raus then continue end
		for _, p in s.alle do
			local b = p.b
			local q = b and b.ware
			-- Leuchten aus, solange der Strom fehlt (auch bei Waren ohne eigene Wirkung im Takt). Minen, Draht und Säcke haben keinen
			if q and b.hp > 0 and not q.flach and q.id ~= "sandsack" then
				WZ.merken(b.modell, "Still", if q.id == "drohne" then b.still ~= nil elseif q.gruppe == 2 then not an(s, b) else not technik(s, b))
			end
			local f = q and WIRKT[q.id]
			if f and b.hp > 0 then
				-- Draht und Minen brauchen keinen Strom
				if q.flach or an(s, b) then f(s, b, q, stufe(s, q), dt) elseif b.modell:GetAttribute("Feuer") then WZ.merken(b.modell, "Feuer", nil) end
			end
		end
		-- Schutzkuppel: lädt sich nach einer Pause wieder auf
		local ku = einer(s, "kuppel")
		if ku and not Raketen.ueber then
			local q, n = VON.kuppel, stufe(s, VON.kuppel)
			if Raketen.t >= m.kuppelAb then m.kuppel = math.min(q.halt[n], m.kuppel + q.laden[n] * dt) end
		else
			m.kuppel = 0
		end
		if ku then WZ.merken(ku.modell, "Schirm", m.kuppel > 0) end
	end
end

-- ---------- Ablauf ----------
local function leer(): Seite return { stoer = 0, frei = {}, hof = {}, kuppel = 0, kuppelAb = 0, heilAb = 0 } end
function K.neueSeite(i: number) -- alle gegen alle: Jemand Neues hat diese Stellung
	if z then z[i + 1] = leer() end
end
function K.beginn(hilf: any)
	H = hilf
	local l: { Seite } = {}
	z = l
	for i = 0, #Raketen.seiten - 1 do
		local s = Raketen.seiten[i + 1]
		l[i + 1] = leer()
		if Raketen.alle then continue end -- dort gibt es nur Raketen und Verbesserungen am Kern
		for _, q in L do
			if q.art == "bau" then
				for j = 1, q.max do
					local o, quer = W.ort(q, j, i)
					if o then table.insert(s.alle, { pos = o, b = nil, ware = q.id, quer = quer }) end
				end
			end
		end
	end
end
function K.weg() z = nil end
-- Für die Anzeige, je Ware: { Anzahl, Stufe, warum kein Kauf, warum kein Ausbau, wieder in … Sekunden }
function K.stand(k: any): any
	local s, m = seite(k.team), meine(k.team)
	if not s or not m then return nil end
	local l = {}
	for i, q in L do
		local n = if q.art == "hof" then hof(s.i, q.id) else zahl(s, q)
		l[i] = { if q.art == "hof" then math.min(1, n) else n, if q.art == "hof" then n else stufe(s, q), K.warum(k, W.KAUF + i), K.warum(k, W.AUSBAU + i), math.max(0, math.ceil((m.frei[q.id] or 0) - Raketen.t)) }
	end
	return { waren = l, stoer = math.max(0, math.ceil(m.stoer - Raketen.t)), kuppel = math.floor(m.kuppel) }
end
K.zustand = function(): any return z end -- für die Prüfungen

-- ---------- Bots ----------
local TEIL: { [string]: number } = { leicht = 0.06, normal = 0.12, schwer = 0.18 } -- so oft denkt ein Bot beim Einkaufen an diese Waren
K.nur = nil :: any -- für Messungen: { seite = 0, waren = { mg = true } } – nur diese Seite kauft, und nur das; die andere kauft gar nichts davon
-- Wie dringend braucht die Basis das? 0 = jetzt nicht
local function wert(s: any, g: any, q: any, lage: any): number
	local da, T = zahl(s, q), Raketen.t
	local id = q.id
	if id == "abfang" then return (if lage.grosse > 0 then 3 else 0.7) * (if da > 0 then 0.4 else 1) end
	if id == "schnellflak" then return (if lage.kleine > 0 then 3 else 0.6) * (if da > 0 then 0.4 else 1) end
	if id == "kuppel" then return if lage.bauten >= 5 and T > 90 then 1.2 else 0 end
	if id == "radar" then return if lage.nah > 0 then 0.9 else 0.4 end
	if id == "taeusch" then return if da < 2 then 0.8 else 0.3 end
	if id == "mg" then return (if lage.nah > 0 then 3 else 0.6) * (if da > 0 then 0.5 else 1) end
	if id == "flammen" then return (if lage.nah > 0 then 1.6 else 0.35) * (if da > 0 then 0.4 else 1) end
	if id == "moerser" then return if da > 0 then 0.4 else 0.9 end
	if id == "sandsack" then return if da < 2 then 1 else 0.4 end
	if id == "draht" then return if da < 2 then 0.7 else 0.3 end
	if id == "minen" then return if da < 2 then 0.9 else 0.4 end
	if id == "repstation" then return if lage.kaputt > 0 then 2 elseif lage.bauten >= 4 then 0.4 else 0 end
	if id == "munition" then return if da < 1 then 0.7 else 0.2 end
	if id == "heilung" then return if lage.wund > 0 then 1.4 elseif da < 1 then 0.6 else 0.2 end
	if id == "drohne" then return if T > 40 then 0.6 else 0 end
	if id == "mauer" then return if lage.bauten >= 5 then 0.8 else 0.1 end
	if id == "nachladen" then return 0.6 end
	if id == "reichweite" then return 0.8 end -- auf dem großen Feld hilft das jedem
	if id == "schrott" then return if Raketen.rest() > 150 then 1.8 else 0 end
	if id == "hoflager" then return if Raketen.rest() > 120 then 0.7 else 0 end
	return 0
end
function K.botKauf(k: any): boolean?
	local s = seite(k.team)
	local g = Raketen.gegenueber(k)
	if not s or not g or not meine(k.team) then return nil end
	local nur = K.nur
	if nur and nur.seite ~= s.i then return nil end
	local T, c = Raketen.t, k.schrott or 0
	-- erst die Grundausstattung: ein Turm, eine Abwehr, eine Presse (darum kümmert sich botKauf in Raketen.luau)
	if T < 25 or Raketen.endspurt() or Raketen.ueber or (WZ.zahl(s, 1) == 0 or WZ.zahl(s, 2) == 0) and T < 90 then return nil end
	if k.rk.danach or k.rk.wunsch == VON.koloss.rk or math.random() > (if nur then 0.5 else TEIL[k.stufe] or 0.2) then return nil end
	local lage = { grosse = 0, kleine = 0, nah = 0, kaputt = 0, wund = 0, bauten = 0 }
	for _, r in Raketen.raketen do
		if not r.tot and r.nach == s.i then
			if RD.RAKETEN[r.art].kl then lage.kleine += 1 elseif r.hp >= 2 then lage.grosse += 1 end
		end
	end
	for _, p in s.alle do
		if p.b then
			lage.bauten += 1
			if p.b.hp < p.b.mhp * 0.6 then lage.kaputt += 1 end
		end
	end
	for _, q in Kampf.liste do
		if q.lebt and q.wurzel and q.team ~= nil and q.team ~= s.i and flach(q.wurzel.Position, s.pos) < 75 then lage.nah += 1 end
		if q.lebt and q.team == s.i and q.hp < q.maxHp * 0.5 then lage.wund += 1 end
	end
	-- Auswahl nach Dringlichkeit; Ausbau nur, wenn genug übrig ist
	local l: { { nr: number, w: number } }, sum = {}, 0
	for i, q in L do
		if q.art == "rakete" or (nur and not nur.waren[q.id]) then continue end
		local w = if nur then 1 else wert(s, g, q, lage)
		if w <= 0 then continue end
		if K.warum(k, W.KAUF + i) == "" and c >= (K.preis(k, q, false) or q.p[1]) + 60 then
			table.insert(l, { nr = W.KAUF + i, w = w })
			sum += w
		elseif K.warum(k, W.AUSBAU + i) == "" and c >= (K.preis(k, q, true) or 0) + (if nur then 60 else 200) and (q.art == "hof" or zahl(s, q) > 0) then
			table.insert(l, { nr = W.AUSBAU + i, w = w * 0.6 })
			sum += w * 0.6
		end
	end
	if sum <= 0 then return nil end
	local w = math.random() * sum
	for _, e in l do
		w -= e.w
		if w <= 0 then return if Raketen.kaufen(k, e.nr) == "" then true else nil end
	end
	return nil
end
-- Gewichte der vier Raketen für die Wahl in Raketen.luau
function K.botWahl(k: any, es: any, w: { number })
	local V, nur = VON, K.nur
	local T, c = Raketen.t, k.schrott or 0
	local bauten, stark = 0, 0
	for _, p in es.alle do
		if p.b and not RD.BAUWERKE[p.b.art].egal then
			bauten += 1
			stark = math.max(stark, p.b.hp)
		end
	end
	local technikDa = 0
	for _, id in { "radar", "kuppel", "taeusch", "repstation", "heilung", "munition" } do technikDa += zahl(es, V[id]) end
	w[V.streu.rk] = if bauten >= 6 then 1.8 elseif bauten >= 4 then 0.9 else 0
	w[V.bunker.rk] = if stark >= 450 then 1.2 elseif stark >= 350 then 0.5 else 0
	w[V.stoerung.rk] = if technikDa >= 3 and k.stufe ~= "leicht" then 0.8 else 0
	w[V.koloss.rk] = if c >= 2200 and T > 120 then 2.5 elseif c >= 1500 and T > 120 and Raketen.rest() > 150 then 0.8 else 0
	if nur then
		for _, q in W.LISTE do
			if q.rk then w[q.rk] = if nur.seite == k.team and nur.waren[q.id] then (if q.id == "koloss" then (if T < 200 then 4 else 0) else 4) else 0 end
		end
	end
end
-- Wohin, wenn eine Ware gerade hilft? nil = der gewöhnliche Plan gilt
function K.botPlan(k: any, my: any, hier: Vector3): any
	local m = meine(my.i)
	if not m or hier.Y < TIEF then return nil end
	local jetzt, b = os.clock(), k.rk
	-- eine Drohne des Gegners in Schussweite und Sicht: herunterholen
	local gs = Raketen.gegenueber(k)
	if gs and not Raketen.alle then
		for _, p in gs.alle do
			local o = p.b
			if o and RD.BAUWERKE[o.art].luft and flach(o.pos, hier) < 45 and k.ammo > 0 and Kampf.sicht(hier + Vector3.new(0, 1.45, 0), o.modell.Position - Vector3.new(0, 1.2, 0)) then return { ziel = o.ziel, abstand = flach(o.pos, hier) } end
		end
	end
	-- angeschlagen und die Heilstation ist nah: hin, bis er wieder heil ist (höchstens 9 s)
	local will = k.hp < k.maxHp * 0.5 or (b.heilt and k.hp < k.maxHp * 0.9 and jetzt < b.heilt)
	if will then
		if not b.heilt and jetzt >= (b.heiltAb or 0) then b.heilt = jetzt + 9 end
		if b.heilt and jetzt < b.heilt then
			local best: any, bd = nil, 55
			for _, p in my.alle do
				local o = p.b
				if o and o.ware and o.ware.id == "heilung" and technik(my, o) and flach(o.pos, hier) < bd and not WZ.imFeuer(o.pos, my, 4) then best, bd = o, flach(o.pos, hier) end
			end
			if best then
				if bd <= best.ware.r - 1.5 then return { wp = Vector3.new(hier.X, 0, hier.Z) } end
				-- ein freier Punkt neben der Station: erst auf seiner Seite, dann rundherum
				local w0 = math.atan2(hier.Z - best.pos.Z, hier.X - best.pos.X)
				for i = 0, 7 do
					local w = w0 + math.ceil(i / 2) * (if i % 2 == 0 then 1 else -1) * math.pi / 4
					local p = best.pos + Vector3.new(math.cos(w), 0, math.sin(w)) * 4.2
					if Karten.frei(p.X, p.Z, 1.3) then return { wp = p, eilig = true } end
				end
				b.heilt, b.heiltAb = nil, jetzt + 20 -- rundherum verbaut: nicht davor stehen bleiben
			end
		end
	end
	if b.heilt and (not will or jetzt >= b.heilt) then b.heilt, b.heiltAb = nil, jetzt + 15 end
	return nil
end

return K
