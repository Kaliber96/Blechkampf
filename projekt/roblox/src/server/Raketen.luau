--!strict
-- Raketenkrieg: zwei Teams, jedes mit einer Basis. Schrott verdienen, Verteidigung bauen, Raketen auf den Kern des Gegners schießen.
-- Oder „Alle gegen alle“ (RK.alle, Orte und Zahlen in shared/RkAlle.luau): bis zu acht Seiten mit je einem Kämpfer und einer kleinen eigenen Stellung.
-- Regeln und Zahlen stehen in Shared/RaketenDaten (erzeugt aus Blechduell.html). Längen dort in Spiel-Einheiten, hier in Studs.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local R = require(RS.Shared.Regeln)
local RD: any = require(RS.Shared.RaketenDaten)
local X = require(RS.Shared.RkZusatz)
local Wa = require(RS.Shared.RkWaren)
local F = require(RS.Shared.RkFeld)
local A = require(RS.Shared.RkAlle)
local RkWege = require(script.Parent.RkWege)
local Bau = require(RS.Shared.Bau)
local Netz = require(RS.Shared.Netz)
local Karten = require(script.Parent.Karten)
local Sprengung = require(script.Parent.Sprengung) -- Löcher in Wänden, Trichter im Boden
local Kampf = require(script.Parent.Kampf)
local Regelwerk = require(script.Parent.Rundenregeln)

local Effekt = Netz.holen("Effekt")
local Meldung = Netz.holen("Meldung")
local E = 1 / D.MASS -- Spiel-Einheiten → Studs

local RK = {}
RK.an = false
RK.vorbei = false
RK.vorbeiAb = 0
RK.NACHSPIEL = 4.6 -- fällt ein Kern, läuft das Match noch so lange weiter: Alle sehen zu, wie er explodiert (Basenbild.kernfall), erst dann kommt das Siegertreppchen
RK.siegerTeam = nil :: number?
RK.seiten = {} :: { any }
RK.raketen = {} :: { any }
RK.schuesse = {} :: { any } -- Geschosse der Raketenabwehr
RK.feuer = {} :: { any }
RK.haufen = {} :: { any }
RK.staender = {} :: { any }
RK.funk = nil :: any
RK.t = 0
RK.bis = 0 -- Ende der Spielzeit (Uhr des Servers)
RK.zeit = RD.ZEIT
RK.ohneKnall = false
RK.ueber = false -- Überstunde (Rkmehr.luau): keine Schilde, keine Reparatur
RK.NAMEN = { "Rot", "Blau" }
RK.alle = false -- Alle gegen alle: Jede Seite gehört genau einem Kämpfer, k.team ist ihre Nummer (0 bis 7)
local teile: { [Instance]: any } = {}
local nr = 0
local haufenAb, kaufAb = 0, 0

local function ort(x: number, y: number, h: number?): Vector3
	local m = D.RAKETENKARTE
	return Vector3.new(x * E - m.w / 2, h or 0, y * E - m.h / 2)
end

local TIEF = F.DECKE - 3 -- wessen Mitte tiefer liegt, ist im Tunnel: Dort kommt kein Feuer von oben hin (in einen Graben schon)
local function flach(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function effekte(): Instance
	return workspace:FindFirstChild("Effekte") or workspace
end

local function seiteVon(k: any): any
	return if k and k.team ~= nil then RK.seiten[k.team + 1] else nil
end
RK.seiteVon = seiteVon

local function gegner(k: any, s: any): boolean
	return k ~= nil and s ~= nil and k.team ~= s.i
end

local function leute(s: any): { any }
	local l = {}
	for _, k in Kampf.liste do
		if not k.zombie and k.team == s.i then table.insert(l, k) end
	end
	return l
end

-- Wie heißt diese Seite in Meldungen? Alle gegen alle: nach dem, dem sie gehört
function RK.seitenName(i: number): string
	if not RK.alle then return "Team " .. RK.NAMEN[i + 1] end
	local k = leute({ i = i })[1]
	return if k then k.name else A.FARBNAMEN[i + 1]
end

-- ---------- Ziel ----------
local function lohnt(s: any, k: any): boolean -- kann k diese Seite gerade angreifen?
	return s ~= nil and not s.raus and not s.leer and s.i ~= k.team
end
local function punkteVon(s: any): number
	local k = leute(s)[1]
	return if k then k.punkte else 0
end
-- Alle gegen alle, wenn niemand gewählt ist: wer am meisten Punkte hat, bei Gleichstand der Nächste
local function vonSelbst(k: any): any
	local my, best, bw = seiteVon(k), nil, -math.huge
	for _, s in RK.seiten do
		if lohnt(s, k) then
			local w = punkteVon(s) - (if my then flach(s.pos, my.pos) / 1000 else 0)
			if w > bw then best, bw = s, w end
		end
	end
	return best
end
-- Auf wen gehen seine Raketen? Im Team-Spiel immer auf die andere Basis. nil = gerade gibt es kein Ziel
function RK.gegenueber(k: any): any
	if k.team == nil then return nil end
	if not RK.alle then return RK.seiten[2 - k.team] end
	local w = if k.bot then k.rk and k.rk.feind else k.rkZiel
	local s = if w ~= nil then RK.seiten[w + 1] else nil
	return if lohnt(s, k) then s else vonSelbst(k)
end
-- Ein Spieler wählt sein Ziel (Nummer der Seite, 0 bis 7; false = von selbst). Alles andere gilt nicht
function RK.zielen(k: any, i: any): boolean
	if not RK.an or not RK.alle or k.team == nil then return false end
	if i == false then
		k.rkZiel = nil
		return true
	end
	if type(i) ~= "number" or i ~= i or i % 1 ~= 0 or i < 0 or i >= #RK.seiten or i == k.team or RK.seiten[i + 1].leer then return false end
	k.rkZiel = i
	return true
end

local function stufe(s: any, art: any): number
	return math.clamp(s.lv[art] or 1, 1, 3)
end

local function zahl(s: any, art: number): number
	local n = 0
	for _, q in s.alle do
		if q.b and q.b.art == art then n += 1 end
	end
	return n
end

function RK.rest(): number
	return math.max(0, RK.bis - os.clock())
end

function RK.endspurt(): boolean
	return RK.an and R.rkEndspurt(RK.rest(), RK.zeit)
end

-- ---------- Schrott ----------
function RK.geben(k: any, n: number, pos: Vector3?)
	if not k or n <= 0 then return end
	local vor = k.schrott or 0
	k.schrott = math.min(RD.SCHROTT_MAX, vor + n)
	k.rkVerdient = (k.rkVerdient or 0) + k.schrott - vor
	if k.spieler then Effekt:FireClient(k.spieler, "schrott", { n = n, pos = pos }) end
end

local function zahlen(k: any, n: number): boolean
	if (k.schrott or 0) < n then return false end
	k.schrott -= n
	return true
end

local function jemandVon(s: any, lieber: any): any
	if lieber and table.find(Kampf.liste, lieber) then return lieber end
	return leute(s)[1]
end

-- Schrottpressen zahlen ihrem Erbauer; ist er weg, dem Ersten im Team
local function pressen(k: any): number
	local n = 0
	for _, s in RK.seiten do
		for _, q in s.slots do
			if q.b and q.b.art == 4 and jemandVon(s, q.b.eigner) == k then n += RD.PRESSE[stufe(s, 4)] end
		end
	end
	return n
end

local function funkEinkommen(k: any): number
	local f = RK.funk
	return if f and f.o >= 0 and f.o == k.team then RD.FUNKTURM.inc else 0
end

-- Schrott pro Sekunde für diesen Kämpfer (ohne Endspurt)
function RK.einkommen(k: any): number
	local n, mal = RD.EINKOMMEN + pressen(k) + funkEinkommen(k) + (Kampf.zusatz("rkPlus", k) or 0), Regelwerk.wert("einkommen")
	return if mal == 100 then n else n * mal / 100
end

-- ---------- Bauen ----------
local BAUFARBE = { Color3.fromRGB(120, 128, 140), Color3.fromRGB(96, 122, 104), Color3.fromRGB(86, 120, 168), Color3.fromRGB(150, 118, 70), Color3.fromRGB(120, 128, 140), Color3.fromRGB(104, 92, 132) }
local BAUNAME = { "Geschuetzturm", "Raketenabwehr", "Schildgenerator", "Schrottpresse", "", "Stoersender" }

local function teamFarbe(i: number): Color3
	return Bau.farbe(D.TEAMFARBEN[i + 1][1])
end

local function block(eltern: Instance, name: string, size: Vector3, pos: Vector3, farbe: Color3, mat: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.Position = pos
	p.Color = farbe
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = eltern
	return p
end

-- Alles Feste der beiden Basen liegt in einem eigenen Ordner der Karte. Hier stehen nur einfache Klötze: Sie halten Kugeln auf, man stößt daran an, und
-- was sie abbekommen, zählt als Schaden. Wie eine Basis wirklich aussieht, baut jeder Rechner selbst (client/Basenbild.luau): Er findet die Klötze hier an
-- ihrem Attribut „Basis“, macht sie bei sich unsichtbar und stellt ein ausführliches Modell hinein.
local function basen(): Instance
	local k = Karten.ordner or workspace
	local o = k:FindFirstChild("Basen")
	if not o then
		o = Instance.new("Folder")
		o.Name = "Basen"
		o.Parent = k
	end
	return o :: Instance
end
-- Attribut nur schicken, wenn es sich ändert (sonst ginge bei jeder Kugel eine Nachricht an alle)
local function merken(teil: Instance, name: string, wert: any)
	if teil:GetAttribute(name) ~= wert then teil:SetAttribute(name, wert) end
end
local function lebenMerken(teil: Instance, hp: number, mhp: number)
	merken(teil, "Leben", math.clamp(math.ceil(hp / mhp * 20) / 20, 0, 1))
end

-- „bau“ in der Nachricht sagt jedem Rechner: nicht einfach wegräumen, sondern in Stücke fliegen lassen (ein Attribut kurz vor dem Löschen käme nicht mehr an)
-- still: Sein Kern ist gefallen („fall“ in der Nachricht). Dann zeigt jeder Rechner, wie es mit der ganzen Basis untergeht (client/Rkfinale.luau)
local function bauWeg(b: any, von: any, rakete: boolean?, still: boolean?)
	local s = RK.seiten[b.seite + 1]
	if s.alle[b.platz].b == b then s.alle[b.platz].b = nil end
	b.hp = 0
	b.ziel.lebt = false
	teile[b.modell] = nil
	if b.sperre then Karten.freigeben(b.sperre) end
	if not b.leise then Effekt:FireAllClients("explosion", { pos = b.pos + Vector3.new(0, 3, 0), r = 7, bau = b.pos, fall = if still then true else nil }) end -- leise: abgelaufen oder verbraucht, nicht zerstört
	Kampf.zusatz("rkBauWeg", s, b)
	b.modell:Destroy()
	if not still and von and gegner(von, s) then
		RK.geben(von, RD.BAUWERK_SCHROTT[if rakete then 2 else 1], b.pos)
		von.punkte += 2
		von.rkBauten = (von.rkBauten or 0) + 1
	end
end

-- Liegt der Punkt mehr als 0,5 Studs tief in einem Kern oder Bauwerk? Dann behandelt ihn der Schummel-Schutz wie eine Mauer (Kampf.inBauwerk) –
-- sonst stünde man unverwundbar im Kern und zerstörte ihn von innen. Zerstörtes steht nicht mehr in „teile“.
-- Ein Bauwerk kann entstehen, wo gerade jemand steht. Dafür kann er nichts: In den ersten 3 s kommt als zweiter Wert die freie Stelle daneben.
-- So lange kann es dauern, bis sein Rechner davon weiß und nicht mehr die alte Stelle meldet.
local NEU_SEK = 3
local function freiNeben(pos: Vector3): Vector3?
	local e = Karten.endpunkt(pos)
	return if e then Vector3.new(e.X, pos.Y, e.Z) else nil
end
local feste: { { ort: Vector3, halb: Vector3, rund: boolean } } = {} -- Startschacht, Startturm, Lager, Funkturm: fest, aber unzerstörbar
local function inBauwerk(pos: Vector3): (boolean, Vector3?)
	for m: any, e in teile do
		local v: Vector3, g: Vector3 = pos - m.Position, m.Size / 2
		if math.abs(v.X) < g.X - 0.5 and math.abs(v.Z) < g.Z - 0.5 and math.abs(v.Y) < g.Y - 0.3 then
			return true, if e.bau and os.clock() - e.bau.seit < NEU_SEK then freiNeben(pos) else nil
		end
	end
	for _, f in feste do
		local v, g = pos - f.ort, f.halb
		if math.abs(v.Y) < g.Y - 0.3 and (if f.rund then v.X * v.X + v.Z * v.Z < (g.X - 0.5) ^ 2 else math.abs(v.X) < g.X - 0.5 and math.abs(v.Z) < g.Z - 0.5) then return true, nil end
	end
	return false, nil
end

local function hinstellen(s: any, platz: number, art: number, k: any)
	local q = s.alle[platz]
	local B = RD.BAUWERKE[art]
	if not q or q.b then return end
	local mh = RD.STUFEN[art].hp[stufe(s, art)]
	nr += 1
	local w, h = B.w * E, B.h * E
	-- Waren aus RkWaren haben ihre eigenen Maße: lang und schmal (Sandsäcke), flach zum Darüberlaufen (Minen, Draht) oder in der Luft (Drohne)
	local g: Vector3 = if not B.gr then Vector3.new(w, h, w) elseif q.quer then B.gr else Vector3.new(B.gr.Z, B.gr.Y, B.gr.X)
	local m = block(basen(), BAUNAME[art] or B.id, g, q.pos + Vector3.new(0, h / 2, 0), (BAUFARBE[art] or BAUFARBE[1]):Lerp(teamFarbe(s.i), 0.25), Enum.Material.Metal)
	if B.flach then m.CanCollide, m.CastShadow = false, false end
	m:SetAttribute("Team", s.i)
	m:SetAttribute("Stufe", stufe(s, art))
	m:SetAttribute("Leben", 1)
	m:SetAttribute("Neu", true) -- gerade gebaut: Er fährt aus dem Boden. Wer erst später dazukommt, sieht ihn gleich fertig
	m:SetAttribute("Basis", B.id) -- zuletzt: Sobald das da ist, baut der Client
	os.spaeter(3, function()
		if m.Parent then m:SetAttribute("Neu", nil) end
	end)
	if not B.flach then
		local band = block(m, "Band", Vector3.new(g.X + 0.1, 0.4, g.Z + 0.1), q.pos + Vector3.new(0, h - 0.6, 0), teamFarbe(s.i), Enum.Material.Neon)
		band.CanCollide = false
		band.CanQuery = false
	end
	local b: any = { u = nr, art = art, seite = s.i, platz = platz, pos = q.pos, hp = mh, mhp = mh, warte = 0.6, eigner = k, modell = m, hoch = h, seit = os.clock() }
	b.ziel = { lebt = true, wurzel = m, pseudo = true, bau = b }
	teile[m] = { bau = b }
	q.b = b
	if not B.flach and not B.luft then b.sperre = Karten.sperren(q.pos.X - g.X / 2, q.pos.X + g.X / 2, q.pos.Z - g.Z / 2, q.pos.Z + g.Z / 2) end
	-- Wer gerade hier steht (auch ein Bot), kommt daneben ins Freie, sonst steckte er im Bauwerk fest
	for _, z in Kampf.liste do
		local p: Vector3? = if z.lebt and z.wurzel then z.wurzel.Position else nil
		if p and b.sperre and p.Y < h + 2 and math.abs(p.X - q.pos.X) < g.X / 2 + 1.3 and math.abs(p.Z - q.pos.Z) < g.Z / 2 + 1.3 then
			local frei = freiNeben(p)
			if frei then Kampf.versetzen(z, frei) end
		end
	end
	Effekt:FireAllClients("rkBau", { pos = q.pos + Vector3.new(0, h / 2, 0), team = s.i, wer = if k and k.spieler then k.spieler.UserId else nil, id = B.id })
end

local function freierPlatz(s: any, art: number): number?
	-- Türme nach vorne (Richtung Mitte), alles andere lieber nach hinten
	for _, i in if art == 1 then { 1, 2, 3, 4, 5, 6 } else { 5, 6, 3, 4, 1, 2 } do
		if s.slots[i] and not s.slots[i].b then return i end
	end
	return nil
end

-- ---------- Schaden an Kern und Bauwerken ----------
local function schildAn(s: any): boolean
	return not s.raus and s.emp <= 0 and not RK.ueber and zahl(s, 3) > 0
end

local function kernFaellt(s: any, von: any)
	if s.raus then return end
	s.raus = true
	s.hp, s.sh = 0, 0
	for _, q in s.alle do
		if q.b then bauWeg(q.b, nil, false, true) end
	end
	Effekt:FireAllClients("rkKern", { pos = s.pos, team = s.i, alle = if RK.alle then true else nil, sek = if RK.alle then A.WIEDER else nil })
	teile[s.modell], teile[s.licht] = nil, nil
	if s.schild then
		s.schild:Destroy()
		s.schild = nil
	end
	s.ziel.lebt = false
	Karten.freigeben(s.sperre)
	s.modell:Destroy()
	if von and gegner(von, s) then
		RK.geben(von, RD.KERN_ZERSTOERT[1], s.pos)
		von.punkte += RD.KERN_ZERSTOERT[2]
	end
	if RK.alle then
		-- Niemand scheidet aus: Der Besitzer kämpft weiter, sein Kern steht bald neu da
		s.wiederAb = RK.t + A.WIEDER
		Kampf.zusatz("rkKernWeg", s)
		local wen = RK.seitenName(s.i)
		for _, k in Kampf.liste do
			if not k.spieler then continue end
			if k.team == s.i then
				Meldung:FireClient(k.spieler, "Dein Kern ist gefallen! In " .. A.WIEDER .. " s steht ein neuer.", false)
			elseif von and k == von then
				Meldung:FireClient(k.spieler, "Kern zerstört: " .. wen, true)
			end
		end
		return
	end
	-- Es gibt genau zwei Seiten: Fällt ein Kern, hat die andere gewonnen
	RK.vorbei, RK.vorbeiAb = true, os.clock()
	Kampf.laeuft = false -- entschieden: Solange die Kamera den Kern zeigt, kann niemand etwas tun – also schießt und trifft auch niemand mehr
	RK.siegerTeam = 1 - s.i
end

RK.KUGELN_AM_KERN = 0.4 -- Kugeln kratzen am Kern nur: Fallen soll er durch Raketen (gegen Kämpfer zählt der volle Schaden)
-- durch: geht an jedem Schild vorbei (Bohrer); die Schilde bleiben dabei, wie sie sind
function RK.kernSchaden(s: any, betrag: number, von: any, durch: boolean?)
	if not s or s.raus or betrag <= 0 or RK.vorbei or not RK.an then return end
	if s.schutzBis and RK.t < s.schutzBis then return end -- gerade neu aufgebaut
	betrag = Kampf.zusatz("rkKern", s, betrag, von) or betrag
	if betrag <= 0 then return end
	if s.extra > 0 and not durch then -- Zusatzschild aus der Versorgungskiste: zuerst
		local a = math.min(s.extra, betrag)
		s.extra -= a
		betrag -= a
		if betrag <= 0 then return end
	end
	if schildAn(s) and s.sh > 0 and not durch then
		local a = math.min(s.sh, betrag)
		s.sh -= a
		betrag -= a
		s.shPause = RD.SCHILD_PAUSE
		if betrag <= 0 then return end
	end
	betrag = math.min(betrag, s.hp)
	s.hp -= betrag
	lebenMerken(s.modell, s.hp, s.mhp)
	s.shPause = RD.SCHILD_PAUSE
	if von and gegner(von, s) then
		-- Je 100 Schaden am Kern ein Punkt
		von.rkSchaden = (von.rkSchaden or 0) + betrag
		local n = math.floor(von.rkSchaden / 100) - (von.rkPunkte or 0)
		if n > 0 then
			von.rkPunkte = (von.rkPunkte or 0) + n
			von.punkte += n
		end
	end
	if s.hp <= 0 then kernFaellt(s, von) end
end

function RK.bauSchaden(b: any, betrag: number, von: any, rakete: boolean?)
	if not b or b.hp <= 0 or betrag <= 0 or RK.vorbei or not RK.an then return end
	betrag = Kampf.zusatz("rkBauSchaden", b, betrag, von) or betrag -- stärkere Mauern, Schutzkuppel
	if betrag <= 0 then return end
	b.hp -= betrag
	lebenMerken(b.modell, b.hp, b.mhp)
	if b.hp <= 0 then bauWeg(b, von, rakete) end
end

-- Explosion (Granate, Sprengkugel): auch Bauwerke und Kerne der Gegner in der Nähe nehmen Schaden
local function knall(pos: Vector3, radius: number, schaden: number, von: any)
	if not RK.an or RK.ohneKnall or RK.vorbei then return end
	for _, s in RK.seiten do
		if not s.raus and (not von or gegner(von, s)) then
			local dc = math.max(0, flach(s.pos, pos) - RD.KERNBREITE * E / 2)
			if dc < radius then RK.kernSchaden(s, schaden * (1 - 0.5 * dc / radius), von) end
			for _, q in s.alle do
				local b = q.b
				if b then
					local d = math.max(0, flach(b.pos, pos) - RD.BAUWERKE[b.art].w * E / 2)
					if d < radius then RK.bauSchaden(b, schaden * (1 - 0.5 * d / radius), von) end
				end
			end
		end
	end
end

-- Wer untätig war und wiederkommt, ist ein neuer Kämpfer: Seine Bauten gehören ihm weiter
function RK.uebergeben(alt: any, neu: any)
	for _, s in RK.seiten do
		for _, q in s.alle do
			if q.b and q.b.eigner == alt then q.b.eigner = neu end
		end
	end
end

-- ---------- Raketen ----------
local function raketeOrt(r: any): (Vector3, number)
	return R.rkOrt(r.p0, r.p1, r.T, r.t, RD.RAKETEN[r.art].lo)
end

-- Tarnkappe: Die Abwehr sieht sie erst im letzten Fünftel der Flugbahn – mit Radar (Abwehr auf Stufe 3) schon ab 62 %
local function getarnt(r: any, q: number): boolean
	if not RD.RAKETEN[r.art].st then return false end
	local ts = RK.seiten[r.nach + 1]
	return q < (if ts and ((stufe(ts, 2) >= 3 and zahl(ts, 2) > 0) or Kampf.zusatz("rkRadar", ts)) then RD.TARN_AB[2] else RD.TARN_AB[1])
end

RK.getarnt = getarnt
function RK.treffMal(s: any, b: any): number return Kampf.zusatz("rkTreff", s, b) or 1 end

-- Vom Kauf bis zum Abheben: Die Luke klappt auf, der Dampf geht ab, das Triebwerk zündet. Die Flugzeit bleibt, wie sie ist.
RK.VORLAUF = 0.8

-- ---------- Selbst lenken ----------
-- Kauft ein Spieler eine Rakete, lenkt er sie selbst (Regeln: R.RK_LENK). Alles steht an der Salve, denn bei mehreren führt er die erste und die
-- anderen folgen ihr. l.k = wer gerade lenkt (nil: Sie fliegt allein und verliert Wirkung). Bots zielen wie immer auf den Kern.
local L = R.RK_LENK
RK.lenkt = {} :: { [any]: any } -- Kämpfer → seine Salve; jeder lenkt höchstens eine

local function verb(s: any, i: number): any
	return if s and s.rkv[i] then R.RK_VERB[i] else nil
end

local function lenkBeginn(k: any, salve: any, ziel: any, art: number)
	if not k.spieler then return end
	salve.wirkung = L.allein
	if RK.lenkt[k] or not k.lebt then -- er führt schon eine oder hat gerade keine Figur: Sagen, dass diese allein fliegt
		Effekt:FireClient(k.spieler, "rkFrei", { salve = salve.nr, grund = "zweite", allein = true, nr = art })
		return
	end
	local karte = Karten.aktuell
	local halb = if karte then Vector3.new(karte.w / 2 - 1, 0, karte.h / 2 - 1) else Vector3.new(1e4, 0, 1e4)
	local a, d = math.random() * math.pi * 2, L.start[1] + math.random() * (L.start[2] - L.start[1])
	-- der Anfang liegt auf der offenen Seite des Kerns, sonst klebte er an der Außenmauer
	local punkt = ziel.pos + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
	if punkt.X * ziel.pos.X + punkt.Z * ziel.pos.Z > ziel.pos.X ^ 2 + ziel.pos.Z ^ 2 then punkt = ziel.pos * 2 - punkt end
	salve.wirkung = 1
	salve.lenk = { k = k, ziel = R.rkFeld(punkt, ziel.pos, halb), v = Vector3.zero, wunsch = Vector3.zero, mitte = ziel.pos, halb = halb, seite = ziel, gelenkt = false,
		meldung = os.clock(), zahl = 0, sek = 0, dreh = math.random() * 6.28, stoer = 0, raus = 0 }
	RK.lenkt[k] = salve
end

-- Loslassen: Ab jetzt fliegt sie allein. grund nur für die Anzeige des Spielers (selbst, tot, still, weg)
local function freigeben(salve: any, grund: string)
	local l = salve.lenk
	if not l or not l.k then return end
	local k = l.k
	l.k, l.wunsch = nil, Vector3.zero
	RK.lenkt[k] = nil
	if (l.rest or 99) > L.fest then salve.wirkung = L.allein end
	if k.spieler and k.spieler.Parent then Effekt:FireClient(k.spieler, "rkFrei", { salve = salve.nr, grund = grund, allein = salve.wirkung < 1 }) end
end

-- Unten oder ganz abgeschossen: Es gibt nichts mehr zu lenken, der Spieler darf die nächste führen
local function lenkEnde(salve: any)
	local l = salve.lenk
	if l and l.k then
		if RK.lenkt[l.k] == salve then RK.lenkt[l.k] = nil end
		l.k = nil
	end
end

-- Meldung vom Rechner eines Spielers: gewünschte Richtung (zwei Zahlen) oder false = loslassen. Sie gilt immer nur für die eigene Rakete.
function RK.lenken(k: any, x: any, z: any)
	local salve = k and RK.lenkt[k]
	if not salve or not RK.an or RK.vorbei then return end
	if x == false then return freigeben(salve, "selbst") end
	if type(x) ~= "number" or type(z) ~= "number" or x ~= x or z ~= z or math.abs(x) > 1.01 or math.abs(z) > 1.01 then return end
	local l, jetzt = salve.lenk, os.clock()
	-- höchstens 20 je Sekunde; was darüber ist, geht verloren
	if jetzt - l.sek >= 1 then l.sek, l.zahl = jetzt, 0 end
	l.zahl += 1
	if l.zahl > 20 then return end
	l.meldung = jetzt
	l.wunsch = Vector3.new(x, 0, z)
	if l.wunsch.Magnitude > 0.15 then l.gelenkt = true end
end

-- Alle gelenkten Salven einen Schritt weiter. Die Störung ist ein langsames Ziehen in wechselnder Richtung, stärker, wenn eine Abwehr am Ziel steht.
local function lenkSchritt(dt: number)
	for _, r in RK.raketen do
		local salve = r.salve
		local l = salve.lenk
		if r.tot or not l or l.schritt == RK.t or salve.unten then continue end
		l.schritt = RK.t -- nur die erste, die noch fliegt: Sie führt
		l.rest = r.T - r.t
		local k = l.k
		if k then
			if not table.find(Kampf.liste, k) then
				freigeben(salve, "weg")
			elseif not k.lebt then
				freigeben(salve, "tot")
			elseif r.t > 0 and (os.clock() - l.meldung > L.stumm or (r.t > L.still and not l.gelenkt)) then
				freigeben(salve, "still")
			end
		end
		local zug = Vector3.zero
		local vorher = l.ziel
		if r.t > 0 then
			local s = l.seite
			local wunsch, mal = l.wunsch, 1
			local besser = verb(RK.seiten[r.von + 1], 1)
			if l.k then
				if besser then mal = besser.mal end
				l.stoer = if not s.raus and s.emp <= 0 and zahl(s, 2) > 0 then 1 else 0
				local w = l.dreh + r.t * 1.1
				zug = Vector3.new(math.cos(w), 0, math.sin(w * 0.7 + 1)) * (L.stoer[l.stoer + 1] * (if besser then besser.stoer else 1))
			elseif salve.wirkung < 1 then
				local heim = l.mitte - l.ziel -- allein sucht sie den Kern
				wunsch, l.stoer = Vector3.new(heim.X, 0, heim.Z) / 6, 0
			end
			l.ziel, l.v = R.rkLenken(l.ziel, l.v, wunsch, zug, mal, l.mitte, l.halb, dt)
		end
		for _, q in RK.raketen do
			if q.salve == salve and not q.tot then q.p1 = R.rkFeld(l.ziel + q.neben, l.mitte, l.halb) end
		end
		-- höchstens zehnmal je Sekunde an alle, und nur wenn sich der Zielpunkt bewegt hat
		-- (oder gerade am Rand stehen geblieben ist: Sonst rechneten die Bilder der Spieler mit dem alten Tempo weiter)
		local tempo = (l.ziel - vorher) / math.max(dt, 1e-3) -- was er wirklich zurücklegt, nicht was er am Rand gern würde
		if not l.sah or flach(l.sah, l.ziel) > 0.1 or (l.sahV.Magnitude > 2 and tempo.Magnitude < 1) then
			l.sah, l.sahV = l.ziel, tempo
			Effekt:FireAllClients("rkZiel", { salve = salve.nr, p = l.ziel, v = tempo, zug = zug, st = l.stoer })
		end
	end
end

local function startBrief(r: any): any
	local Rk = RD.RAKETEN[r.art]
	return { id = r.id, art = r.art, p0 = r.p0, p1 = r.p1, T = r.T, t = r.t, von = r.von, nach = r.nach, tarn = Rk.st ~= nil, flach = Rk.lo, i = r.i, vor = RK.VORLAUF,
		lv = r.salve.lv, salve = r.salve.nr, neben = r.neben, feld = if r.salve.lenk then { r.salve.lenk.mitte, r.salve.lenk.halb } else nil, lenk = if r.salve.lenk and r.salve.lenk.k then r.salve.lenk.k.spieler.UserId else nil }
end
-- Wer mitten im Match dazukommt, hat diese Nachrichten verpasst: Er bekommt alles, was gerade fliegt und brennt, mit dem Stand von jetzt
function RK.nachreichen(sp: Player)
	if not RK.an or RK.vorbei then return end
	for _, r in RK.raketen do
		if not r.tot then Effekt:FireClient(sp, "rkStart", startBrief(r)) end
	end
	for _, z in RK.feuer do Effekt:FireClient(sp, "rkFeuer", { pos = z.pos, r = z.r, sek = z.T - z.t }) end
end

local function starten(k: any, s: any, ziel: any, art: number)
	local Rk = RD.RAKETEN[art]
	k.rkGestartet = (k.rkGestartet or 0) + 1
	local streu = (Rk.streu or RD.STREUUNG[if art == 3 then 3 elseif art == 1 then 1 else 2]) * E
	local abstand = Rk.abst or RD.ABSTAND
	local salve = { zahl = Rk.k or 1, offen = Rk.k or 1, schaden = 0, abgefangen = 0, nr = nr + 1, wirkung = 1 } :: any -- alle Raketen eines Kaufs
	if Rk.ware then salve.lv = stufe(s, "r" .. art) end -- ausgebaute Rakete: Man sieht es ihr an
	lenkBeginn(k, salve, ziel, art)
	local laenger = Kampf.zusatz("rkFlug", ziel) or 0 -- Störsender am Ziel
	local mitte: Vector3 = if salve.lenk then salve.lenk.ziel else ziel.pos
	-- Wohin sonst? Streurakete und Bunkerbrecher suchen sich Bauten; ungelenkte Raketen fallen manchmal auf ein Täuschziel herein (server/RkKauf.luau)
	local stellen: { Vector3 }? = if Rk.ware or not salve.lenk then Kampf.zusatz("rkZiele", ziel, art, salve.lenk ~= nil) else nil
	for i = 0, salve.zahl - 1 do
		local a, w = math.random() * math.pi * 2, math.random()
		-- Eine Salve kleiner Raketen geht nie ganz daneben: Die erste und die fünfte fallen dicht am Kern, die anderen rundherum.
		-- Im Schnitt ist das gleich viel Schaden wie rein gewürfelt (127), nur ohne die Niete, die sonst 1 von 110 Salven war.
		if Rk.kl then w = if i % 4 == 0 then w * 0.16 else 0.27 + 0.73 * w end
		local d = math.sqrt(w) * streu
		nr += 1
		local neben = Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		if stellen then neben += stellen[i % #stellen + 1] - ziel.pos end
		local r = { id = nr, art = art, von = s.i, nach = ziel.i, eigner = k, p0 = s.silo, p1 = mitte + neben, neben = neben,
			T = Rk.T + laenger + (if Rk.abst then 0 else i * abstand), t = -RK.VORLAUF - i * abstand, hp = Rk.hp, tot = false, salve = salve, i = i }
		table.insert(RK.raketen, r)
		Effekt:FireAllClients("rkStart", startBrief(r))
	end
	for _, q in Kampf.liste do
		if q.spieler then
			if q.team == ziel.i and not Rk.st then
				Meldung:FireClient(q.spieler, "ALARM! " .. Rk.n .. " im Anflug!", false)
			elseif q.team == s.i then
				Meldung:FireClient(q.spieler, Rk.n .. " gestartet! Ziel: " .. RK.seitenName(ziel.i), true)
			end
		end
	end
end

-- Eine Rakete ist unten (schaden) oder abgefangen (nil). Eine Salve meldet sich nur einmal, wenn die letzte erledigt ist –
-- sonst kämen beim Schwarm sechs und beim Heuler acht Meldungen in zwei Sekunden.
local function melden(r: any, schaden: number?, still: boolean?)
	local a, Rk = r.salve, RD.RAKETEN[r.art]
	a.offen -= 1
	if a.offen <= 0 then lenkEnde(a) end
	if still then return end
	if schaden then a.schaden += schaden else a.abgefangen += 1 end
	if a.offen > 0 or not r.eigner or not r.eigner.spieler then return end
	local text = if a.abgefangen >= a.zahl then Rk.n .. " abgefangen!" else Rk.n .. " trifft: " .. a.schaden .. " Schaden"
	if a.abgefangen > 0 and a.abgefangen < a.zahl then text ..= " (" .. a.abgefangen .. " von " .. a.zahl .. " abgefangen)" end
	Meldung:FireClient(r.eigner.spieler, text, a.schaden > 0) -- rot nur, wenn gar nichts ankam
end

local function abgefangen(r: any, von: any)
	r.tot = true
	local pos = raketeOrt(r)
	Effekt:FireAllClients("rkWeg", { id = r.id, pos = pos, art = r.art })
	-- Aufgaben und Erfolge zählen von einer Salve kleiner Raketen nur die erste (acht auf einmal wären geschenkt)
	if von and not (RD.RAKETEN[r.art].kl and r.salve.abgefangen > 0) then von.rkAbgefangen = (von.rkAbgefangen or 0) + 1 end
	melden(r, nil)
end

local function summe(ohne: number): number
	local n = 0
	for _, s in RK.seiten do
		if s.i ~= ohne then
			n += math.max(0, s.hp) + math.max(0, s.sh) + math.max(0, s.extra)
			for _, q in s.alle do
				if q.b then n += math.max(0, q.b.hp) end
			end
		end
	end
	return n
end

local function einschlag(r: any)
	local Rk = RD.RAKETEN[r.art]
	local quelle = jemandVon(RK.seiten[r.von + 1], r.eigner)
	local pos = r.p1
	local radius = Rk.r * E
	local wirkung: number = r.salve.wirkung
	local plus: number = Kampf.zusatz("rkRakete", r) or 1 -- Ausbau der neuen Raketen
	local kopf = verb(RK.seiten[r.von + 1], 3)
	local dmg = Rk.dmg * (if kopf then kopf.mal else 1) * plus
	-- Das Fangnetz über dem Kern hat sie: kein Einschlag, kein Schaden
	local netz = Kampf.zusatz("rkNetz", r)
	if netz then
		abgefangen(r, if netz ~= true and table.find(Kampf.liste, netz) then netz else nil)
		return
	end
	r.salve.unten = true
	local gelenkt = r.salve.lenk ~= nil and wirkung >= 1
	Kampf.zusatz("rkEinschlag", r)
	lenkEnde(r.salve) -- ab dem ersten Einschlag steht das Ziel der Salve fest
	Effekt:FireAllClients("rkEinschlag", { id = r.id, pos = pos, r = radius, art = r.art })
	if Rk.nebel then
		if r.eigner and r.eigner.spieler then Meldung:FireClient(r.eigner.spieler, "Nebelwerfer: Rauch über der Basis!", true) end
		return melden(r, nil, true)
	end
	if Rk.stoert then
		local n = Kampf.zusatz("rkStoerung", r, Rk.stoert * wirkung * plus, radius) or 0
		if r.eigner and r.eigner.spieler then Meldung:FireClient(r.eigner.spieler, if n > 0 then "Störrakete trifft: Technik ausgeschaltet" else "Störrakete verfehlt", n > 0) end
		return melden(r, nil, true)
	end
	if Rk.id == "emp" then
		local n = 0
		for _, s in RK.seiten do
			if not s.raus and s.i ~= r.von and flach(s.pos, pos) < radius + RD.KERNBREITE * E / 2 then
				s.emp = math.max(s.emp, RD.EMP * wirkung)
				s.sh = 0
				n += 1
			end
		end
		if r.eigner and r.eigner.spieler then Meldung:FireClient(r.eigner.spieler, if n > 0 then "EMP trifft: Abwehr lahmgelegt" else "EMP verfehlt", n > 0) end
		return
	end
	Sprengung.knall(pos + Vector3.new(0, 1, 0), math.min(Rk.r, 300) * E, "rakete")
	local vorher = summe(r.von)
	for _, s in RK.seiten do
		if not s.raus and s.i ~= r.von then
			local dc = math.max(0, flach(s.pos, pos) - RD.KERNBREITE * E / 2)
			if dc < radius then
				local n = dmg * wirkung * (if Rk.bunker then 0.5 else 1) * (1 - 0.5 * dc / radius)
				RK.kernSchaden(s, if Rk.kernTeil then math.min(n, s.mhp * Rk.kernTeil) else n, quelle, Rk.bohrt ~= nil)
			end
			for _, q in s.alle do
				local b = q.b
				if b then
					local d = math.max(0, flach(b.pos, pos) - RD.BAUWERKE[b.art].w * E / 2)
					if d < radius then RK.bauSchaden(b, dmg * (if Rk.bunker or Rk.bauten then 1 elseif d <= 0 and gelenkt then L.genau else RD.BAUTEN_ANTEIL) * (1 - 0.5 * d / radius), quelle, true) end
				end
			end
		end
	end
	local schaden = math.floor(vorher - summe(r.von) + 0.5)
	if quelle and not RK.vorbei then
		-- Spieler in der Nähe: kleinere Explosion (höchstens 300 weit, höchstens 95 Schaden)
		RK.ohneKnall = true
		pcall(Kampf.explosion, pos + Vector3.new(0, 1, 0), math.min(Rk.r, 300) * E, Rk.sp or math.min(Rk.dmg * 0.25, 95), quelle, nil, nil, true, true) -- Richtung: zum Einschlag; das Bild dazu macht schon „rkEinschlag“
		RK.ohneKnall = false
	end
	if Rk.fire and not RK.vorbei then
		table.insert(RK.feuer, { pos = pos, r = radius, t = 0, T = Rk.fire, takt = RD.FEUER.tick, von = r.von, eigner = r.eigner, wirkung = wirkung })
		Effekt:FireAllClients("rkFeuer", { pos = pos, r = radius, sek = Rk.fire })
	end
	if Rk.mg and not RK.vorbei then
		-- Magnet: nimmt jedem Spieler der getroffenen Seite die Hälfte seines Schrotts ab (höchstens 500); alles bekommt, wer ihn gestartet hat
		local ts = RK.seiten[r.nach + 1]
		local sum = 0
		for _, q in leute(ts) do
			local n = math.min(RD.MAGNET_MAX, math.floor((q.schrott or 0) * Rk.mg * wirkung))
			if n > 0 then
				q.schrott -= n
				sum += n
				if q.spieler then Meldung:FireClient(q.spieler, "Magnet! −" .. n .. " Schrott", false) end
			end
		end
		if quelle and sum > 0 then RK.geben(quelle, sum, pos) end
	end
	melden(r, schaden)
end

-- ---------- Türme und Abwehr ----------
local function geschuetz(s: any, b: any)
	if b.warte > 0 then return end -- in der Schusspause gar nicht erst nach Zielen suchen (spart die Sichtprüfungen)
	local weit = RD.TURM_WEIT[stufe(s, 1)] * E * (Kampf.zusatz("rkSicht", s, b) or 1) -- Sandsturm und Rauch
	if weit <= 0 then return end
	local jetzt = os.clock()
	local oben = b.pos + Vector3.new(0, b.hoch + 0.4, 0)
	local best: any, bd = nil, weit
	for _, z in Kampf.liste do
		if z.lebt and z.wurzel and not z.zombie and z.team ~= s.i and z.schutzBis < jetzt then
			local d = flach(z.wurzel.Position, b.pos)
			-- Der Blick beginnt am Rand des Turms in Richtung Ziel – sonst stünde ihm bei nahen Gegnern das eigene Gehäuse im Weg
			local zp = z.wurzel.Position
			local hin = Vector3.new(zp.X - b.pos.X, 0, zp.Z - b.pos.Z)
			local rand = RD.BAUWERKE[1].w * E * 0.75
			if d < bd and (d <= rand or Kampf.sicht(oben + hin.Unit * rand, zp + Vector3.new(0, 1.2, 0))) then best, bd = z, d end
		end
	end
	if not best then return end
	b.warte = RD.TURM_TAKT[stufe(s, 1)]
	local eigner = jemandVon(s, b.eigner)
	if not eigner then return end
	local pos = best.wurzel.Position
	Effekt:FireAllClients("spur", { von = oben, nach = { pos }, wi = 1, bau = b.modell }) -- „bau“: dieser Turm dreht sich zum Ziel und schießt aus seinen Rohren
	Kampf.schaden(best, RD.TURM_SCHADEN * best.werte.ruestung, eigner, false, pos, { quelle = oben }) -- Richtung: zum Turm, nicht zu seinem Besitzer
end

local function abwehr(s: any, b: any)
	local best: any, bd, bp = nil, 1e9, nil
	local bk = false -- ist das beste Ziel bisher eine kleine Rakete? Jede große geht vor, auch wenn sie weiter weg ist
	local ganz = RD.ABWEHR_WEIT * RD.KARTENMASS * E
	for _, r in RK.raketen do
		if not r.tot and r.nach == s.i and r.t > 0 then
			local p, q = raketeOrt(r)
			local weit = if RK.alle then ganz * math.clamp(flach(r.p0, r.p1) / A.WEG, 0.3, 1) else ganz
			if q >= RD.ABWEHR_AB and not getarnt(r, q) then
				local d = flach(p, b.pos)
				local klein = RD.RAKETEN[r.art].kl ~= nil
				if d <= weit and (if best == nil then true elseif klein ~= bk then bk else d < bd) then
					local n = 0
					for _, f in RK.schuesse do
						if f.rid == r.id then n += 1 end
					end
					if n < r.hp then best, bd, bp, bk = r, d, p, klein end
				end
			end
		end
	end
	if not best or b.warte > 0 then return end
	b.warte = RD.ABWEHR_TAKT[stufe(s, 2)]
	local hoch = (bp :: Vector3).Y - 170 * E
	local d3 = math.sqrt(bd * bd + hoch * hoch) / E
	table.insert(RK.schuesse, { rid = best.id, t = 0, T = math.clamp(d3 / 2600, 0.2, 0.8), p = RD.ABWEHR_TREFFER[stufe(s, 2)] * (Kampf.zusatz("rkTreff", s, b) or 1), eigner = b.eigner, ziel = best.p1 })
	Effekt:FireAllClients("rkFlak", { von = b.pos + Vector3.new(0, b.hoch, 0), nach = bp, id = best.id, sek = math.clamp(d3 / 2600, 0.2, 0.8), bau = b.modell })
end

-- ---------- Kaufen ----------
-- nr wie im Browser-Spiel: 0–3 Bauwerke (Turm, Abwehr, Schild, Presse), 4 Reparatur, 5–13 Raketen (nur in Roblox: 14 Heuler, 15 Bohrer, 16 Nebelwerfer,
-- 17 Zwilling), 20–23 Ausbau, 24–26 Verbesserungen der Raketen, 30 Störsender, 31 Fangnetz, ab 101 die Waren aus shared/RkWaren.luau (201 …: ihr Ausbau).
-- Antwort: "" = geht, sonst der Grund (aus, geld, voll, platz, warte, keins, ueber).
function RK.erlaubt(id: string): boolean -- private Runden dürfen einzelne Raketen sperren
	if X.NEU[id] and not Regelwerk.extras() then return false end -- ohne Extras nur die Raketen von früher
	local l = Regelwerk.wert("raketen")
	return l == true or l[id] == true
end
-- Was diese Rakete gerade für diesen Kämpfer kostet (Funkturm, Kiste)
function RK.preis(k: any, i: number): number
	local p: number = RD.RAKETEN[i].p
	local mal = Regelwerk.wert("rkPreis")
	if mal ~= 100 then p = math.floor(p * mal / 1000 + 0.5) * 10 end
	return Kampf.zusatz("rkPreis", k, p) or p
end
function RK.warum(k: any, was: number): string
	local s = seiteVon(k)
	if not RK.an or RK.vorbei or not s then return "aus" end
	if s.raus then return if RK.alle and not s.leer then "kern" else "aus" end
	if was >= 30 then return Kampf.zusatz("rkWarum", k, was) or "aus" end -- Zusatz.luau: 30 bis 59
	if was > 23 then
		local V = R.RK_VERB[was - 23]
		if not V then return "aus" end
		return if s.rkv[was - 23] then "voll" elseif (k.schrott or 0) < V.p then "geld" else ""
	end
	if was >= 20 then
		local art = was - 19
		local L = RD.STUFEN[art]
		if not L then return "aus" end
		if zahl(s, art) == 0 then return "keins" end
		local lv = stufe(s, art)
		return if lv >= 3 then "voll" elseif (k.schrott or 0) < L.p[lv] then "geld" else ""
	end
	if was >= 0 and was < 5 then
		local B = RD.BAUWERKE[was + 1]
		if B.id == "rep" then
			if RK.ueber then return "ueber" end
			if s.rep > 0 then return "warte" end
			if s.hp >= s.mhp then return "voll" end
		else
			if zahl(s, was + 1) >= B.max then return "voll" end
			if not freierPlatz(s, was + 1) then return "platz" end
		end
		return if (k.schrott or 0) < B.p then "geld" else ""
	end
	local Rk = RD.RAKETEN[was - 4]
	if not Rk or Rk.rb or Rk.ware or not RK.erlaubt(Rk.id) then return "aus" end -- die Robo-Kapsel gibt es in der Roblox-Fassung noch nicht; Raketen aus RkWaren haben ihre eigene Kauf-Nummer
	if RK.alle and not RK.gegenueber(k) then return "ziel" end
	return if (k.schrott or 0) < RK.preis(k, was - 4) then "geld" else ""
end

local function kaufen(k: any, was: number): string
	local grund = RK.warum(k, was)
	if grund ~= "" then return grund end
	if was >= 30 then return Kampf.zusatz("rkKaufen", k, was) or "aus" end
	local s = seiteVon(k)
	if was > 23 then
		zahlen(k, R.RK_VERB[was - 23].p)
		s.rkv[was - 23] = true
		return ""
	end
	if was >= 20 then
		local art = was - 19
		local lv = stufe(s, art)
		zahlen(k, RD.STUFEN[art].p[lv])
		s.lv[art] = lv + 1
		-- Neue Stufe: Bauwerke dieser Art bekommen mehr Leben (der Zuwachs kommt gleich obendrauf)
		local m = RD.STUFEN[art].hp[lv + 1]
		for _, q in s.slots do
			local b = q.b
			if b and b.art == art then
				b.hp = math.min(m, b.hp + math.max(0, m - b.mhp))
				b.mhp = m
				lebenMerken(b.modell, b.hp, b.mhp)
				merken(b.modell, "Stufe", lv + 1)
			end
		end
		return ""
	end
	if was < 5 then
		local B = RD.BAUWERKE[was + 1]
		zahlen(k, B.p)
		if B.id == "rep" then
			s.hp = math.min(s.mhp, s.hp + RD.REPARATUR)
			s.rep = RD.REPARATUR_PAUSE
			lebenMerken(s.modell, s.hp, s.mhp)
		else
			hinstellen(s, freierPlatz(s, was + 1) :: number, was + 1, k)
		end
		return ""
	end
	zahlen(k, RK.preis(k, was - 4))
	Kampf.zusatz("rkGestartet", k, was - 4)
	starten(k, s, RK.gegenueber(k), was - 4)
	return ""
end
function RK.kaufen(k: any, was: number): string
	local vor = k.schrott or 0
	local grund = kaufen(k, was)
	if grund == "" then Kampf.zusatz("rkGekauft", k, was, vor - (k.schrott or 0)) end -- was ein Team ausgibt, hebt die Stufe seiner Basis
	return grund
end

-- Taste E: nah an einem Waffenständer die Waffe kaufen, sonst am eigenen Kern heilen
function RK.heilGrund(k: any): string
	local s = seiteVon(k)
	if not RK.an or RK.vorbei or not s or s.raus or not k.lebt or not k.wurzel then return "aus" end
	local p = k.wurzel.Position
	if math.max(math.abs(p.X - s.pos.X), math.abs(p.Z - s.pos.Z)) >= (RD.KERNBREITE / 2 + RD.HEILEN.r) * E then return "aus" end
	if k.hp >= k.maxHp - 0.5 then return "voll" end
	if (k.rkHeilAb or 0) > os.clock() then return "warte" end
	return if (k.schrott or 0) < R.rkHeilPreis(k.maxHp - k.hp) then "geld" else ""
end

function RK.staenderNah(k: any): any
	if not k.lebt or not k.wurzel then return nil end
	local best, bd = nil, RD.STAENDER_NAH * E
	for _, q in RK.staender do
		local d = flach(q.pos, k.wurzel.Position)
		if d < bd then best, bd = q, d end
	end
	return best
end

function RK.benutzen(k: any): string
	if not RK.an or RK.vorbei then return "aus" end
	local q = RK.staenderNah(k)
	if q then
		if k.wi == q.wi then return "hast" end
		if not zahlen(k, q.p) then return "geld" end
		k.rkWaffe = q.wi
		Kampf.ausruestung(k)
		return ""
	end
	local grund = RK.heilGrund(k)
	if grund ~= "" then return grund end
	zahlen(k, R.rkHeilPreis(k.maxHp - k.hp))
	k.hp = k.maxHp
	if k.hum then k.hum.Health = k.hp end
	k.rkHeilAb = os.clock() + RD.HEILEN.cd
	return ""
end

-- ---------- Treffer mit der Waffe ----------
-- Kommt auf der Bahn vom Auge zum gemeldeten Punkt als Erstes dieses Teil? Der Punkt muss am Teil liegen. Zwei Strahlen, einer reicht: durch den Punkt
-- hindurch und zu der Stelle 0,3 Studs unter der Oberfläche (genau auf einer Kante ginge der erste manchmal vorbei).
local function bahnTrifft(auge: Vector3, punkt: Vector3, teil: BasePart): boolean
	local v, g = punkt - teil.Position, teil.Size / 2
	if math.abs(v.X) > g.X + 1 or math.abs(v.Y) > g.Y + 1 or math.abs(v.Z) > g.Z + 1 then return false end
	local innen = teil.Position + Vector3.new(math.clamp(v.X, 0.3 - g.X, g.X - 0.3), math.clamp(v.Y, 0.3 - g.Y, g.Y - 0.3), math.clamp(v.Z, 0.3 - g.Z, g.Z - 0.3))
	for _, weg in { innen - auge, if (punkt - auge).Magnitude > 0.01 then (punkt - auge) + (punkt - auge).Unit * 2 else innen - auge } do
		local hit = workspace:Raycast(auge, weg, Karten.strahlKarte())
		if hit and hit.Instance == teil then return true end
	end
	return false
end
-- Wie weit liegt ein gemeldeter Treffer neben der Rakete? Der Spieler sieht sie um seine Leitung verzögert, darum zählt auch, wo sie in den letzten 0,32 s war.
-- Kurz vor dem Ziel fliegt sie beim Spieler höher als hier gerechnet: Sie schlägt sichtbar auf dem Dach des Kerns ein, nicht im Boden darunter.
local function daneben(r: any, pos: Vector3): number
	local nah = math.huge
	for i = 0, 4 do
		local t = r.t - i * 0.08
		if t <= 0 then break end
		local p, q = R.rkOrt(r.p0, r.p1, r.T, t, RD.RAKETEN[r.art].lo)
		local d = pos - p
		local dach = if q > 0.8 then 20 * ((q - 0.8) / 0.2) ^ 2 else 0
		nah = math.min(nah, Vector3.new(d.X, d.Y - math.clamp(d.Y, 0, dach), d.Z).Magnitude)
	end
	return nah
end

-- Kugel trifft etwas, das kein Kämpfer ist: Kern oder Bauwerk des Gegners, oder (vom Spieler gemeldet) eine tief fliegende Rakete
-- auge: nur bei Schüssen von Spielern – von hier aus ist die Bahn zum gemeldeten Punkt frei
function RK.treffer(k: any, teil: Instance?, pos: Vector3, betrag: number, meldung: any, auge: Vector3?)
	if not RK.an or RK.vorbei then return end
	local e = teil and teile[teil]
	if e then
		-- Der Treffpunkt muss wirklich am Teil liegen (der Spieler meldet Teil und Punkt selbst)
		if teil and teil:IsA("BasePart") and (pos - teil.Position).Magnitude > teil.Size.Magnitude / 2 + 6 then return end
		-- … und die Bahn muss dieses Teil treffen: Sonst zählte ein freier Punkt daneben, auch wenn Kern oder Turm ganz hinter einer Mauer lagen
		if auge and teil and teil:IsA("BasePart") and not bahnTrifft(auge, meldung.pos, teil) then return end
		if e.kern then
			if gegner(k, e.kern) then
				betrag *= RK.KUGELN_AM_KERN
				RK.kernSchaden(e.kern, betrag, k)
				if k.spieler then Effekt:FireClient(k.spieler, "treffer", { dmg = betrag, kopf = false, krit = false, tot = false, pos = pos, ziel = "kern" }) end
			end
		elseif e.bau and e.bau.seite ~= k.team then
			RK.bauSchaden(e.bau, betrag, k)
			if k.spieler then Effekt:FireClient(k.spieler, "treffer", { dmg = betrag, kopf = false, krit = false, tot = e.bau.hp <= 0, pos = pos, ziel = "bau" }) end
		end
		return
	end
	local rid = type(meldung) == "table" and meldung.rak
	if type(rid) == "number" then
		for _, r in RK.raketen do
			if r.id == rid and not r.tot and r.t > 0 and r.von ~= k.team then
				local p = raketeOrt(r)
				-- Die Rakete fliegt schnell: großzügig prüfen, aber nur tief fliegende zählen
				if p.Y <= 950 * E and daneben(r, pos) < 16 then
					-- Ein Schuss nimmt einer Rakete höchstens ein Leben: Sonst holte eine Schrotladung (8 Kugeln) den Titan auf einmal herunter
					if r.schuetze == k and r.schuss == k.letzterSchuss then return end
					r.schuetze, r.schuss = k, k.letzterSchuss
					r.hp -= 1
					-- Hält die Rakete mehr aus, meldet sich der Treffer trotzdem (Zeichen, Zahl und Ton wie bei Bauwerken)
					if r.hp > 0 and k.spieler then Effekt:FireClient(k.spieler, "treffer", { dmg = 1, kopf = false, krit = false, tot = false, pos = pos, ziel = "bau" }) end
					if r.hp <= 0 then
						abgefangen(r, k) -- zählt rkAbgefangen selbst
						RK.geben(k, RD.RAKETEN[r.art].lohn or RD.ABFANGEN, p)
					end
				end
				return
			end
		end
	end
end

-- ---------- Startpunkt ----------
function RK.startpunkt(k: any): Vector3
	local s = seiteVon(k)
	if not s then return Vector3.new(0, 3.2, 0) end
	-- Der Platz, der am weitesten vom nächsten Gegner weg ist; ab 90 Studs sind alle gleich gut, dann entscheidet der Zufall
	local p, weit = s.sp[1], -1
	for _, q in s.sp do
		local d = 90 + math.random()
		for _, g in Kampf.liste do
			if g.lebt and g.wurzel and Kampf.feind(k, g) then d = math.min(d, Vector3.new(g.wurzel.Position.X - q.X, 0, g.wurzel.Position.Z - q.Z).Magnitude) end
		end
		if d > weit then p, weit = q, d end
	end
	return Vector3.new(p.X + (math.random() - 0.5) * 3, 3.2, p.Z + (math.random() - 0.5) * 3)
end

-- ---------- Bots ----------
local BOT_TAKT: { [string]: number } = { leicht = 3.2, normal = 2, schwer = 1.2 }
local BOT_ANGRIFF: { [string]: number } = { leicht = 0.45, normal = 0.55, schwer = 0.65 }
local BOT_FUNK: { [string]: number } = { leicht = 0.2, normal = 0.35, schwer = 0.45 }
local BOT_AUSBAU: { [string]: number } = { leicht = 0.06, normal = 0.16, schwer = 0.26 }

-- Grundausstattung einer Basis, auf die Bots zuerst sparen: Geschützturm, Raketenabwehr, Schrottpresse (fliegt schon eine Rakete heran, die Abwehr zuerst)
local function botFehlt(s: any, anflug: boolean): number?
	local frei = false
	for _, q in s.slots do
		if not q.b then frei = true end
	end
	if not frei then return nil end
	for _, art in if anflug then { 2, 1, 4 } else { 1, 2, 4 } do
		if zahl(s, art) == 0 then return art end
	end
	return nil
end

local function botKauf(k: any)
	local s = seiteVon(k)
	if not s or s.raus or RK.vorbei then return end
	local jetzt = os.clock()
	local b = k.rk
	if b.kaufAb > jetzt then return end
	b.kaufAb = jetzt + (BOT_TAKT[k.stufe] or 2) * (0.7 + math.random() * 0.6)
	if Kampf.zusatz("rkBotKauf", k) then return end
	if k.lebt and k.hp < k.maxHp * 0.6 and RK.heilGrund(k) == "" and (k.schrott or 0) >= R.rkHeilPreis(k.maxHp - k.hp) + 120 and RK.benutzen(k) == "" then return end
	local c, T = k.schrott or 0, RK.t
	local frei, anflug = false, false
	for _, q in s.slots do
		if not q.b then frei = true end
	end
	for _, r in RK.raketen do
		if r.nach == s.i and not r.tot then anflug = true end
	end
	local function kauf(was: number): boolean
		return RK.kaufen(k, was) == ""
	end
	-- Nach einem EMP kommt kurz darauf der Hammer – er trifft, solange die Abwehr lahmliegt
	if b.danach and jetzt >= b.danach then
		b.danach = nil
		if kauf(Wa.nummer(b.danachNr or 2)) then return end
	elseif b.danach then
		return -- der Schrott ist für die zweite Rakete verplant
	end
	if s.hp < s.mhp * 0.5 and s.rep <= 0 and not RK.ueber and c >= RD.BAUWERKE[5].p and kauf(4) then return end
	local fehlt = botFehlt(s, anflug)
	if fehlt then
		if c >= RD.BAUWERKE[fehlt].p then kauf(fehlt - 1) end
		return
	end
	local ende = RK.endspurt()
	local spart = b.wunsch ~= nil and RD.RAKETEN[b.wunsch].id == "koloss" -- auf die größte Rakete muss er wirklich sparen
	if frei and not spart then
		local gefahr = false
		for _, z in Kampf.liste do
			if z.lebt and z.wurzel and not z.zombie and z.team ~= s.i and flach(z.wurzel.Position, s.pos) < 950 * E then gefahr = true end
		end
		if anflug and zahl(s, 2) < 2 and T > 120 and c >= RD.BAUWERKE[2].p and kauf(1) then return end
		if ende then gefahr = false end
		if gefahr and zahl(s, 1) < 2 and c >= RD.BAUWERKE[1].p and kauf(0) then return end
		if not ende then
			if zahl(s, 4) < 2 and T > 90 and not (RK.zeit > 0 and RK.rest() < 180) and c >= RD.BAUWERKE[4].p and kauf(3) then return end
			if zahl(s, 3) < 1 and T > 150 and c >= RD.BAUWERKE[3].p and math.random() < 0.4 and kauf(2) then return end
			if zahl(s, 1) < 2 and T > 200 and c >= RD.BAUWERKE[1].p + 150 and math.random() < 0.3 and kauf(0) then return end
		end
	end
	-- Ausbau: ab und zu die nächste Stufe, wenn genug Schrott übrig ist – zuerst die Presse, dann Abwehr und Türme, zuletzt der Schild
	if not ende and not spart and T > 90 and math.random() < (BOT_AUSBAU[k.stufe] or 0.16) then
		local function aus(art: number): boolean
			return zahl(s, art) > 0 and stufe(s, art) < 3 and c >= RD.STUFEN[art].p[stufe(s, art)] + 250 and kauf(19 + art)
		end
		if aus(4) or ((anflug or T > 150) and aus(2)) or aus(1) or (T > 200 and aus(3)) then return end
	end
	-- Verbesserungen der Raketen: der Sprengkopf, sonst die Hülle, wenn drüben eine Abwehr steht; die Lenkung nur, wenn ein Mensch im Team lenkt
	if not ende and not spart and T > 100 and math.random() < (BOT_AUSBAU[k.stufe] or 0.16) then
		local gs, mensch = RK.gegenueber(k), false
		for _, q in leute(s) do
			if q.spieler then mensch = true end
		end
		for _, i in { 3, 2, 1 } do
			if (i == 3 or (i == 2 and gs and zahl(gs, 2) > 0) or (i == 1 and mensch)) and c >= R.RK_VERB[i].p + 150 and kauf(23 + i) then return end
		end
	end
	local es = RK.gegenueber(k)
	if not es or es.raus or T < 40 then return end
	-- Raketenwahl: ein Ziel aussuchen (je nach Abwehr des Gegners) und darauf sparen
	if not b.wunsch then
		local ef, esh, eb, ecash = zahl(es, 2), zahl(es, 3) > 0, 0, 0
		for _, q in es.slots do
			if q.b then eb += 1 end
		end
		for _, q in leute(es) do ecash += q.schrott or 0 end
		local w: { number }
		if k.stufe == "leicht" then
			w = { 3, 2, 1, 0, if T > 240 then 1 else 0, if T > 120 then 0.6 else 0, 0, if T > 200 then 0.5 else 0, if T > 150 and ecash >= 600 then 0.6 else 0, 2, if esh then 0.8 else 0.2, 0, if T > 200 then 0.4 else 0 }
		else
			w = { if ef == 0 then 3 elseif ef == 1 then 1 else 0.3, if ef >= 2 then 1.5 else 3, if ef >= 1 then 3 else 1, if (ef >= 1 or esh) and T > 90 then 2 else 0, if T > 180 then 1.5 else 0,
				if ef >= 1 and T > 100 then 2 else 0.4, 0, if T > 120 then (if eb >= 4 then 2.4 elseif eb >= 2 then 1 else 0.2) else 0, if ecash >= 900 then 2.6 elseif ecash >= 500 then 1.1 else 0,
				if ef >= 1 then 1.4 else 0.8, -- Heuler: überlastet die Abwehr, macht aber wenig Schaden
				if es.sh + es.extra > 0 then 4 elseif esh then 2.4 elseif ef >= 1 and T > 90 then 1.2 else 0.5, 0, if c >= 1000 then 2.4 elseif T > 120 then 1.5 else 0 } -- Bohrer: am Schild vorbei · Nebel nur als Begleitung (unten) · Zwilling
		end
		for i = #w + 1, #RD.RAKETEN do w[i] = 0 end
		Kampf.zusatz("rkBotWahl", k, es, w) -- Gewichte der Raketen aus RkWaren
		for id, i in X.NEU do
			if not RK.erlaubt(id) then w[i] = 0 end
		end
		local sum = 0
		for _, v in w do sum += v end
		local r, i = math.random() * sum, 1
		while i < #w and r >= w[i] do
			r -= w[i]
			i += 1
		end
		b.wunsch, b.wunschSeit = i, jetzt
		-- Nebel voraus: Steht drüben eine Abwehr, spart er manchmal gleich für beide – der Rauch liegt über ihr, wenn die große Rakete kommt
		b.mitNebel = (i == 2 or i == 3 or i == 5 or i == X.NEU.doppel) and ef >= 1 and T > 90 and k.stufe ~= "leicht" and RK.erlaubt("nebel") and math.random() < 0.6
	end
	local g: number = b.wunsch
	local nebel = X.NEU.nebel
	if b.mitNebel and (zahl(es, 2) == 0 or jetzt - b.wunschSeit > 60) then b.mitNebel = false end -- die Abwehr ist weg, oder es dauert zu lange
	if c < RK.preis(k, g) + (if g == 4 then RD.RAKETEN[2].p elseif b.mitNebel then RK.preis(k, nebel) else 0) then
		-- Dauert das Sparen zu lange (Titan 150 s, Bohrer und Zwilling 80 s, sonst 45 s, im Endspurt 20 s), startet der Bot die teuerste Rakete, die er gerade bezahlen kann
		if jetzt - b.wunschSeit > (if ende then 20 elseif spart then 200 elseif g == 5 or c > 1200 then 150 elseif g == X.NEU.bohrer or g == X.NEU.doppel or b.mitNebel then 80 else 45) then
			for _, i in { 2, 9, 1 } do
				if c >= RK.preis(k, i) then
					if kauf(4 + i) then b.wunsch = nil end
					break
				end
			end
		end
		return
	end
	b.wunsch = nil
	if g == 4 then
		if kauf(8) then b.danach, b.danachNr = jetzt + 2, 2 end
		return
	end
	if b.mitNebel and kauf(4 + nebel) then
		if g == 5 then kauf(4 + g) else b.danach, b.danachNr = jetzt + 3, g end
		return
	end
	kauf(Wa.nummer(g))
end
RK.botKauf = botKauf
-- Spielt ein echter Spieler im Team, entscheiden allein die Menschen über den Schrott: Die Bots dieses Teams kaufen, bauen und starten dann nichts.
-- Wer untätig in der Lobby wartet, zählt nicht (dort vertritt ihn ein Bot).
function RK.botDarf(k: any): boolean
	for _, q in Kampf.liste do
		if q.spieler and q.team == k.team then return false end
	end
	return true
end

-- Liegt ein Ort in einem Brandfeld des Gegners (rand: so weit über den Rand hinaus zählt es mit; 2,5 = Grenze, ab der ein Bot flieht)?
local function imFeuer(p: Vector3, my: any, rand: number): boolean
	if p.Y < TIEF then return false end
	for _, z in RK.feuer do
		if z.von ~= my.i and flach(p, z.pos) < z.r + rand then return true end
	end
	return false
end
RK.imFeuer = imFeuer

-- Führt der gerade Weg von a nach b durch ein Brandfeld des Gegners, das höchstens 12 Studs entfernt beginnt? (Weiter weg lohnt das Warten nicht.)
local function feuerImWeg(a: Vector3, b: Vector3, my: any): boolean
	local v = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local l2 = math.max(v.X * v.X + v.Z * v.Z, 1e-6)
	for _, z in RK.feuer do
		if z.von ~= my.i and flach(a, z.pos) < z.r + 12 then
			local t = math.clamp(((z.pos.X - a.X) * v.X + (z.pos.Z - a.Z) * v.Z) / l2, 0, 1)
			if flach(a + v * t, z.pos) < z.r + 2.5 then return true end
		end
	end
	return false
end

-- Angreifer gehen nicht alle denselben Weg: Jeder nimmt einen der fünf aus RkFeld (Feld, Graben, Tunnel, Dorf, Wald) und läuft ihn Etappe für Etappe ab.
-- Wer schon weiter ist (Kampf, Schrott, Funkturm), überspringt, was hinter ihm liegt. Nach dem letzten Punkt geht es geradewegs zum Ziel.
RK.wege = {} :: { [string]: number } -- so oft wurde jeder Weg gewählt (für Prüfungen)
local function etappe(b: any, my: any, hier: Vector3): Vector3?
	local daheim = flach(hier, my.pos) < 48
	if not b.weg or (daheim and (b.etappe or 1) > 2) then
		-- den Weg nehmen, auf dem gerade die wenigsten aus dem Team unterwegs sind
		local voll: { number } = {}
		for i = 1, #F.ROUTEN do voll[i] = math.random() end
		for _, q in leute(my) do
			if q.rk and q.rk ~= b and q.rk.rolle == "atk" and q.rk.weg then voll[q.rk.weg] += 1.5 end
		end
		local best = 1
		for i, v in voll do if v < voll[best] then best = i end end
		b.weg, b.etappe = best, 1
		RK.wege[F.ROUTEN[best].id] = (RK.wege[F.ROUTEN[best].id] or 0) + 1
	end
	local l = F.route(b.weg, my.i)
	local s = if my.i == 0 then 1 else -1
	while b.etappe <= #l do
		local p = l[b.etappe]
		if (hier.X - p.X) * s < 4 and flach(hier, p) > 7 then return p end
		-- (erst weiter, wenn er auch auf der richtigen Höhe ist oder klar vorbei)
		b.etappe += 1
	end
	return nil
end

-- Alle gegen alle: Wen greift dieser Bot an (zu Fuß und mit Raketen)? Nahe und führende Gegner öfter; er bleibt eine Weile dabei
local function feindWaehlen(k: any, my: any, b: any, jetzt: number)
	local s = if b.feind ~= nil then RK.seiten[b.feind + 1] else nil
	if lohnt(s, k) and jetzt < (b.feindBis or 0) then return end
	local l: { any }, sum = {}, 0
	local spitze = 0
	for _, q in RK.seiten do spitze = math.max(spitze, punkteVon(q)) end
	for _, q in RK.seiten do
		if lohnt(q, k) then
			local w = 200 / math.max(100, flach(q.pos, my.pos)) * (if spitze > 0 and punkteVon(q) == spitze then 1.6 else 1) * (if q.hp < q.mhp * 0.5 then 1.5 else 1)
			table.insert(l, { q.i, w })
			sum += w
		end
	end
	b.feind, b.feindBis = nil, jetzt + 50 + math.random() * 40
	local r = math.random() * sum
	for _, q in l do
		b.feind = q[1]
		r -= q[2]
		if r <= 0 then break end
	end
end

-- Wohin läuft ein Bot, wenn er gerade keinen Gegner sieht? Antwort: { ziel = Bauwerk/Kern zum Beschießen, abstand } oder { wp = Wegpunkt }
local function botPlan(k: any): any
	local my = seiteVon(k)
	if not RK.an or RK.vorbei or not my or (my.raus and not RK.alle) or not k.wurzel then return nil end
	local jetzt = os.clock()
	local b = k.rk
	if RK.alle then feindWaehlen(k, my, b, jetzt) end
	local hier: Vector3 = k.wurzel.Position
	if b.rolleBis <= jetzt then
		local hatAngriff, hatAbwehr, hatFunk = false, false, false
		for _, q in leute(my) do
			if q ~= k and q.bot and q.rk then
				if q.rk.rolle == "atk" then hatAngriff = true elseif q.rk.rolle == "def" then hatAbwehr = true elseif q.rk.rolle == "cap" then hatFunk = true end
			end
		end
		b.rolle = if hatAngriff then (if math.random() < 0.3 then "atk" else "def") elseif hatAbwehr then "atk" elseif math.random() < (BOT_ANGRIFF[k.stufe] or 0.55) then "atk" else "def"
		b.rolleBis = jetzt + (if b.rolle == "atk" then 35 + math.random() * 20 + (RD.KARTENMASS - 1) * 20 else 15 + math.random() * 10)
		local f = RK.funk
		if f and f.o ~= my.i and not hatFunk and math.random() < (BOT_FUNK[k.stufe] or 0.35) then
			b.rolle = "cap"
			b.rolleBis = jetzt + 25 + math.random() * 15
		end
		b.wp, b.wacheBis, b.fern = nil, nil, nil
	end
	-- Brandfeld: raus aus dem Feuer – und zwar bis fast zum Fluchtpunkt (6 Studs vor dem Rand), nicht nur knapp über die Grenze.
	-- Früher endete die Flucht schon 2,5 Studs vor dem Rand: Der nächste Plan zeigte wieder ins Feuer (Wachpunkt), der übernächste
	-- wieder hinaus – der Bot stand bis zu 10 s am Rand des Brandfelds und kippte bei jedem Denkschritt um (Raketenfeld, Basis).
	-- Die Verlängerung gilt höchstens 1,5 s: Kurz vor dem Fluchtpunkt bleibt der Bot stehen (1,2 Studs davor gilt er als angekommen),
	-- und eine Mauer kann ihn aufhalten – ohne Frist stand er dann, bis das Feuer aus war.
	for _, z in RK.feuer do
		local d = flach(hier, z.pos)
		if hier.Y > TIEF and z.von ~= my.i and (d < z.r + 2.5 or (b.flucht == z and d < z.r + 6 and jetzt < (b.fluchtBis or 0))) then
			if d < z.r + 2.5 then b.fluchtBis = jetzt + 1.5 end
			b.flucht = z
			local weg = Vector3.new(hier.X - z.pos.X, 0, hier.Z - z.pos.Z)
			if weg.Magnitude < 0.1 then weg = Vector3.new(1, 0, 0) end
			return { wp = z.pos + weg.Unit * (z.r + 7), eilig = true }
		end
	end
	b.flucht = nil
	-- Eindringlinge an der eigenen Basis gehen vor
	local dHeim = flach(hier, my.pos)
	local gefahr: any, gd = nil, 950 * E
	for _, z in Kampf.liste do
		if z.lebt and z.wurzel and not z.zombie and z.team ~= my.i then
			local d = flach(z.wurzel.Position, my.pos)
			if d < gd then gefahr, gd = z, d end
		end
	end
	-- Entscheidungen an einer Entfernungs-Grenze bleiben kurz gültig. Sonst kippt der Plan mit jedem Schritt um, wenn der Weg zum neuen
	-- Ziel erst einmal von ihm wegführt (um eine Mauer herum): Der Bot lief dann an der Grenze hin und her.
	if my.raus then gefahr = nil end -- (alle gegen alle: Der Kern baut sich erst wieder auf, da gibt es nichts zu verteidigen)
	if gefahr and (b.rolle == "def" or dHeim < 1500 * E or jetzt < (b.gefahrBis or 0)) then
		if dHeim < 1500 * E then b.gefahrBis = jetzt + 3 end
		-- Steht der Eindringling im Feuer oder dahinter, wartet er davor, bis es aus ist (10 s). Sonst lief er hinein, floh, lief wieder hinein.
		if feuerImWeg(hier, gefahr.wurzel.Position, my) then return { wp = Vector3.new(hier.X, 0, hier.Z) } end
		return { wp = gefahr.wurzel.Position }
	end
	-- Schrott in der Nähe einsammeln: Der einmal gewählte Haufen bleibt das Ziel, bis er weg ist oder deutlich zu weit (1,6-fache Grenze)
	local grenze = (if b.rolle == "def" then 650 else 520) * E
	local sc, sd = nil, grenze
	if b.haufen and table.find(RK.haufen, b.haufen) and flach(b.haufen.pos, hier) < grenze * 1.6 and not imFeuer(b.haufen.pos, my, 2.5) then
		sc = b.haufen
	else
		for _, q in RK.haufen do
			local d = flach(q.pos, hier) + (if math.abs(q.pos.Y + 3.2 - hier.Y) > 5 then 26 else 0) -- im Tunnel darunter oder oben drüber: weiter, als es aussieht
			if d < sd and not imFeuer(q.pos, my, 2.5) then sc, sd = q, d end
		end
		b.haufen = sc
	end
	if sc then return { wp = sc.pos } end
	if b.rolle == "cap" then
		local f = RK.funk
		if not f then
			b.rolleBis = 0
			return nil
		end
		if f.o == my.i and f.p >= 1 and not f.umkaempft and b.rolleBis > jetzt + 6 then b.rolleBis = jetzt + 3 + math.random() * 3 end
		local rr = RD.FUNKTURM.r * E
		-- Im Kreis stehen reicht zum Einnehmen: am Punkt 1 bis 3 s bleiben, dann den nächsten suchen (früher lief der Bot ohne Pause
		-- kreuz und quer um den Turm). Gewürfelt wird bis 0,75 des Kreises, verworfen erst ab 0,9 – das Einrasten aufs freie Feld
		-- verschiebt den Punkt um bis zu einem Feld und darf ihn nicht gleich wieder ungültig machen.
		if b.wp and not b.wacheBis and flach(b.wp, hier) < 2 then
			b.wacheBis = jetzt + 1 + math.random() * 2
			b.wpEnde = b.wacheBis + 1
		end
		if not b.wp or b.wp.Magnitude > rr * 0.9 or jetzt > (b.wpEnde or 0) or (b.wacheBis ~= nil and jetzt > b.wacheBis) then
			for _ = 1, 10 do
				local a, r = math.random() * math.pi * 2, (150 * E) + math.random() * (rr * 0.75 - 150 * E)
				b.wp = Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
				if Karten.frei(b.wp.X, b.wp.Z, 2) then break end
			end
			b.wp = Karten.endpunkt(b.wp) or b.wp -- immer ein freies Feld (siehe Verteidiger)
			b.wacheBis, b.wpEnde = nil, jetzt + 12
		end
		return { wp = b.wp }
	end
	if b.rolle == "atk" then
		local es = RK.gegenueber(k)
		if not es or es.raus then return nil end
		local st, bd = nil, 1e9
		for _, q in es.alle do
			local o = q.b
			if o and o.hp > 0 then
				local d = flach(o.pos, hier)
				local B = RD.BAUWERKE[o.art]
				if d < bd and not B.egal and d < (if B.nah then B.nah elseif o.art == 1 then 1100 * E else 500 * E) then st, bd = o, d end
			end
		end
		local ziel = if st then st.ziel else es.ziel
		local mitte: Vector3 = ziel.wurzel.Position
		local d = flach(mitte, hier)
		if d <= math.min(k.werte.reichweite * 0.9, 60) then
			local p = Karten.strahlKarte()
			local von = hier + Vector3.new(0, 1.45, 0)
			local hit = workspace:Raycast(von, mitte - von, p)
			if not hit or hit.Instance == ziel.wurzel then return { ziel = ziel, abstand = d } end
		end
		return { wp = (if RK.alle then nil else etappe(b, my, hier)) or mitte } -- (die fünf Wege führen nur von Basis zu Basis)
	end
	-- Verteidiger: in der Nähe der eigenen Basis bleiben
	-- Brennt die eigene Basis, wartet er in ihrer Nähe dort, wo er steht (aus dem Feuer ist er schon – siehe Flucht oben), bis es aus ist.
	-- Sonst lag jeder neue Wachpunkt auf einem schmalen Ring ums Feuer, und der gerade Weg dorthin führte oft quer hindurch:
	-- hinein, fliehen, wieder hinein.
	if flach(hier, my.pos) < 600 * E and imFeuer(my.pos, my, 520 * E) then
		b.wp, b.wacheBis, b.wpEnde = Vector3.new(hier.X, 0, hier.Z), nil, jetzt + 12
		return { wp = b.wp }
	end
	-- Am Wachpunkt bleibt er kurz stehen (1,5–4 s) und sucht sich dann den nächsten. Früher würfelte er schon 6 Studs davor neu
	-- und rannte ohne Pause kreuz und quer durch die Basis. Nach 12 s ohne Ankunft gibt er den Punkt auf.
	if b.wp and not b.wacheBis and flach(b.wp, hier) < 2 then
		b.wacheBis = jetzt + 1.5 + math.random() * 2.5
		b.wpEnde = b.wacheBis + 1 -- angekommen: Ab jetzt zählt nur noch die Wache
	end
	-- Wird genau auf dem Wachpunkt etwas gebaut (Turm, Presse …), gilt er sofort nicht mehr.
	local verbaut = false
	if b.wp then
		local e = Karten.endpunkt(b.wp)
		verbaut = e ~= nil and flach(e, b.wp) > 1.2
	end
	-- Ein Wachpunkt im Brandfeld gilt ebenso nicht mehr (der Bot würde sonst ins Feuer zurücklaufen, sobald er draußen ist).
	-- Gewürfelt wird mit 4 Studs Abstand zum Rand, verworfen erst ab 2,5 – das Einrasten aufs freie Feld verschiebt den Punkt noch ein Stück.
	if not b.wp or verbaut or imFeuer(b.wp, my, 2.5) or (not b.fern and flach(b.wp, my.pos) > 520 * E) or jetzt > (b.wpEnde or 0) or (b.wacheBis ~= nil and jetzt > b.wacheBis) then
		-- Vier von zehn Malen geht er auf einen festen Posten: in einen der Räume, an ein Tor, in einen Bunker oder den Graben davor
		b.fern = nil
		if not RK.alle and math.random() < 0.4 then
			-- den Posten, auf dem sein Team in diesem Match am seltensten war: So kommt jeder Raum an die Reihe
			local war = my.posten or {}
			my.posten = war
			local nr, wenig = 1, math.huge
			for i = 1, #F.WACHEN do
				local n = (war[i] or 0) + math.random() * 0.9
				if n < wenig then nr, wenig = i, n end
			end
			local q = F.WACHEN[nr]
			local p = Vector3.new(if my.i == 0 then q[1] else -q[1], q[3] or 0, q[2])
			if not imFeuer(p, my, 4) and not feuerImWeg(hier, p, my) then -- (auch nicht quer durch ein Feuer zum Posten dahinter)
				b.fern = p
				war[nr] = (war[nr] or 0) + 1
			end
		end
		for _ = 1, 12 do
			if b.fern then
				b.wp = b.fern
				break
			end
			local a, r = my.f + (math.random() - 0.5) * 2.8, (200 + math.random() * 260) * E
			b.wp = Vector3.new(my.pos.X + math.cos(a) * r, 0, my.pos.Z + math.sin(a) * r)
			if Karten.frei(b.wp.X, b.wp.Z, 2) and not imFeuer(b.wp, my, 4) then break end
		end
		-- Immer ein freies Feld des Wegenetzes: Lag der Punkt in einem Hindernis, blieb der Bot am Feld davor stehen
		-- und wartete für immer darauf, „nah genug“ zu sein.
		b.wp = Karten.endpunkt(b.wp) or b.wp
		-- Findet er keinen Punkt draußen (weiter weg von der Basis, die brennt), wartet er, wo er steht (dort brennt es nicht – sonst wäre
		-- er oben schon geflohen), und würfelt nach der Wache neu. Früher blieb der letzte Versuch stehen, auch mitten im Feuer.
		-- Geprüft erst nach dem Einrasten aufs freie Feld – das kann den Punkt noch ins Feuer schieben.
		if imFeuer(b.wp, my, 2.5) then b.wp = Vector3.new(hier.X, 0, hier.Z) end
		b.wacheBis, b.wpEnde = nil, jetzt + (if b.fern then 6 + flach(b.wp, hier) / 9 else 12)
	end
	return { wp = b.wp }
end
RK.botPlan = botPlan

-- ---------- Ablauf ----------
-- Start-Schrott: Wer spät dazukommt, bekommt 2 je vergangener Sekunde dazu (höchstens 1.200). Je Spieler und Match nur beim ersten Mal,
-- sonst lohnte es sich, zu gehen und wiederzukommen.
RK.SPAET = { je = 2, max = 1200 }
local schonDa: { [number]: boolean } = {} -- wer in diesem Match schon Start-Schrott bekam (UserId)
local function startSchrott(k: any): number
	local start = if Regelwerk.wert("startSchrott") == Regelwerk.vorgabe("startSchrott") then RD.START else Regelwerk.wert("startSchrott")
	if not k.spieler then return start end
	local id: number = k.spieler.UserId
	if schonDa[id] then return start end
	schonDa[id] = true
	return math.max(start, math.min(RK.SPAET.max, math.floor(start + RK.SPAET.je * RK.t)))
end

-- ---------- Alle gegen alle: Stellungen vergeben ----------
-- Eine Stellung steht nur, solange jemand sie hat. Wer kommt, bekommt die freie, die am weitesten von allen anderen weg ist.
local kernStellen: (s: any) -> ()
local nebenbauten: (s: any) -> ()
local function belegen(k: any)
	local best: any, weit = nil, -1
	for _, s in RK.seiten do
		if not s.leer then continue end
		local nah = 1000 + math.random()
		for _, q in RK.seiten do
			if not q.leer then nah = math.min(nah, flach(q.pos, s.pos)) end
		end
		if nah > weit then best, weit = s, nah end
	end
	k.rkZiel = nil
	k.team = if best then best.i else nil
	if not best then return end
	local s = best
	s.leer, s.raus, s.hp, s.sh, s.extra, s.emp, s.rep, s.shPause = false, false, s.mhp, 0, 0, 0, 0, 0
	s.lv, s.rkv, s.wiederAb, s.schutzBis, s.posten = { 1, 1, 1, 1 }, {}, nil, RK.t + A.SCHUTZ, nil
	kernStellen(s)
	nebenbauten(s)
	Kampf.zusatz("rkStellung", s)
end
-- Er geht: Alles, was ihm gehörte, verschwindet ohne Knall, auch was gerade fliegt – sonst gälte es für den Nächsten auf diesem Platz
function RK.geht(k: any)
	local s = seiteVon(k)
	if not RK.alle or not s or s.leer or leute(s)[1] ~= k then return end
	for _, q in s.alle do
		if q.b then
			q.b.leise = true
			bauWeg(q.b, nil, false, true)
		end
	end
	for _, f in s.fest or {} do
		Karten.freigeben(f.sperre)
		f.modell:Destroy()
		local i = table.find(feste, f.stein)
		if i then table.remove(feste, i) end
	end
	s.fest = {}
	if not s.raus then
		teile[s.modell], teile[s.licht] = nil, nil
		s.ziel.lebt = false
		Karten.freigeben(s.sperre)
		s.modell:Destroy()
		if s.schild then s.schild:Destroy() end
		s.schild = nil
	end
	s.leer, s.raus, s.hp, s.sh, s.extra, s.wiederAb = true, true, 0, 0, 0, nil
	for _, r in RK.raketen do
		if not r.tot and (r.von == s.i or r.nach == s.i) then
			r.tot = true
			Effekt:FireAllClients("rkWeg", { id = r.id, pos = raketeOrt(r), art = r.art })
			r.salve.offen -= 1
			if r.salve.offen <= 0 then lenkEnde(r.salve) end
		end
	end
	for _, z in RK.feuer do
		if z.von == s.i then z.t = z.T + 1 end
	end
	if RK.funk and (RK.funk.o == s.i or RK.funk.c == s.i) then RK.funk.o, RK.funk.c, RK.funk.p = -1, -1, 0 end
	for _, q in Kampf.liste do
		if q.rkZiel == s.i then q.rkZiel = nil end
	end
end
-- Ein Mensch kommt, aber alle Stellungen sind vergeben: Der schwächste Bot macht Platz
function RK.platzMachen(weg: (any) -> ())
	if not RK.alle then return end
	local bot: any = nil
	for _, s in RK.seiten do
		if s.leer then return end
	end
	for _, k in Kampf.liste do
		if k.bot and k.team ~= nil and (not bot or k.punkte < bot.punkte) then bot = k end
	end
	if bot then weg(bot) end
end

-- Neuer Kämpfer (Spieler oder Bot): Start-Schrott und Zähler
function RK.dazu(k: any)
	if RK.alle then belegen(k) end
	k.schrott, k.schrottRest = startSchrott(k), 0
	k.rkGestartet, k.rkAbgefangen, k.rkSchaden, k.rkPunkte, k.rkBauten, k.rkTurm = 0, 0, 0, 0, 0, 0
	k.rkWaffe, k.rkHeilAb = nil, 0
	k.rkKaufAb, k.rkMuniAb, k.rkWund = 0, 0, 0
	k.rk = { rolle = "def", rolleBis = 0, kaufAb = os.clock() + 2 + math.random() * 2, wp = nil, wunsch = nil, wunschSeit = 0, danach = nil }
end

-- Was zu jeder Basis gehört und nicht kaputtgeht: der gläserne Startschacht am Silo, daneben der Startturm, in der Ecke das Raketenlager.
-- Alle drei sind fest (man stößt daran, Kugeln bleiben hängen); wie sie aussehen, steht in client/Basenbild.luau.
RK.SCHACHT = { d = 9, h = 11 } -- so breit, dass auch der Titan mit seinen Zusatzraketen hineinpasst
RK.STARTTURM = { b = 2.2, h = 15, weg = 6.8 } -- weg: so weit von der Mitte des Schachts, auf der Seite, die vom Kern wegzeigt
RK.LAGER = { b = 12.6, h = 8.2, t = 5.2 }
function nebenbauten(s: any)
	local o, team = basen(), teamFarbe(s.i)
	s.fest = {}
	local function fest(name: string, art: string, groesse: Vector3, x: number, z: number, farbe: Color3, mat: Enum.Material): Part
		local p = block(o, name, groesse, Vector3.new(x, groesse.Y / 2, z), farbe, mat)
		local stein = { ort = p.Position, halb = groesse / 2, rund = art == "silo" }
		table.insert(feste, stein)
		table.insert(s.fest, { modell = p, stein = stein, sperre = Karten.sperren(x - groesse.X / 2, x + groesse.X / 2, z - groesse.Z / 2, z + groesse.Z / 2) })
		p:SetAttribute("Team", s.i)
		p:SetAttribute("Basis", art)
		return p
	end
	local M = RK.SCHACHT
	local rohr = fest("Startschacht", "silo", Vector3.new(M.d, M.h, M.d), s.silo.X, s.silo.Z, Color3.fromRGB(190, 220, 235), Enum.Material.Glass)
	rohr.Shape = Enum.PartType.Cylinder
	rohr.Size = Vector3.new(M.h, M.d, M.d)
	rohr.Orientation = Vector3.new(0, 0, 90)
	rohr.Transparency = 0.7
	rohr.CastShadow = false
	local weg = Vector3.new(s.silo.X - s.pos.X, 0, s.silo.Z - s.pos.Z).Unit * RK.STARTTURM.weg
	fest("Startturm", "mast", Vector3.new(RK.STARTTURM.b, RK.STARTTURM.h, RK.STARTTURM.b), s.silo.X + weg.X, s.silo.Z + weg.Z, team:Lerp(Color3.fromRGB(90, 96, 108), 0.6), Enum.Material.Metal)
	-- Das Lager steht mit dem Rücken an der Außenmauer, in der Halle hinter dem Schacht; es schaut zum Schacht
	local k = Karten.aktuell
	if k and not RK.alle then
		local L = RK.LAGER
		fest("Raketenlager", "lager", Vector3.new(L.t, L.h, L.b), math.sign(s.pos.X) * (k.w / 2 - 1.5 - L.t / 2 - 0.15), s.pos.Z, Color3.fromRGB(120, 122, 124), Enum.Material.Concrete)
	end
end

function RK.abbauen()
	RK.an = false
	for _, q in RK.haufen do q.modell:Destroy() end
	for _, q in RK.staender do
		Karten.freigeben(q.sperre)
		if q.modell then q.modell:Destroy() end
	end
	for _, s in RK.seiten do
		if s.schild then s.schild:Destroy() end
		for _, f in s.fest or {} do
			Karten.freigeben(f.sperre)
			f.modell:Destroy()
		end
		for _, q in s.alle do
			if q.b then
				q.b.ziel.lebt = false
				if q.b.sperre then Karten.freigeben(q.b.sperre) end
				q.b.modell:Destroy()
				q.b = nil
			end
		end
		if not s.raus then
			s.ziel.lebt = false
			Karten.freigeben(s.sperre)
			s.modell:Destroy()
		end
	end
	if RK.funk then RK.funk.modell:Destroy() end
	RK.seiten, RK.raketen, RK.schuesse, RK.feuer, RK.haufen, RK.staender, RK.funk = {}, {}, {}, {}, {}, {}, nil
	RK.lenkt = {}
	teile, feste = {}, {}
	RK.alle = false
	Kampf.rkAlle = false
end

RK.STAENDER = { b = 2.2, h = 1.3 } -- Sockel eines Waffenständers
-- Was der Client vom Funkturm malt: wer ihn hält, wer ihn gerade einnimmt und wie weit (in Vierzigsteln, sonst ginge zehnmal je Sekunde eine Nachricht an alle)
function RK.funkMerken()
	local T = RK.funk
	merken(T.modell, "Haelt", T.o)
	merken(T.modell, "Nimmt", T.c)
	merken(T.modell, "Stand", math.floor(T.p * 40 + 0.5) / 40)
end

-- Ein Kern mit Licht und Schild; auch der neue nach einem gefallenen
function kernStellen(s: any)
	local i, kw = s.i, RD.KERNBREITE * E
	local m = block(basen(), "Kern", Vector3.new(kw, 11, kw), s.pos + Vector3.new(0, 5.5, 0), Color3.fromRGB(70, 76, 88):Lerp(teamFarbe(i), 0.2), Enum.Material.DiamondPlate)
	m:SetAttribute("Team", i)
	local l = block(m, "Licht", Vector3.new(kw * 0.5, 3, kw * 0.5), s.pos + Vector3.new(0, 12.5, 0), teamFarbe(i), Enum.Material.Neon) -- fest wie der Kern selbst: Kugeln gehen nicht hindurch, Treffer zählen
	l:SetAttribute("Team", i)
	m:SetAttribute("Richtung", s.f) -- dorthin schaut die Basis: zum Gegner
	m:SetAttribute("Leben", 1)
	if RK.alle then m:SetAttribute("Stellung", true) end
	m:SetAttribute("Basis", "kern")
	s.modell, s.licht = m, l
	s.ziel = { lebt = true, wurzel = m, pseudo = true, kern = s }
	teile[m] = { kern = s }
	teile[l] = teile[m]
	s.sperre = Karten.sperren(s.pos.X - kw / 2, s.pos.X + kw / 2, s.pos.Z - kw / 2, s.pos.Z + kw / 2)
	local sch = block(effekte(), "Schild", Vector3.new(kw * 1.9, kw * 1.9, kw * 1.9), s.pos + Vector3.new(0, 4, 0), Color3.fromRGB(110, 200, 255), Enum.Material.ForceField)
	sch.Shape = Enum.PartType.Ball
	sch.CanCollide = false
	sch.CanQuery = false
	sch.Transparency = 1
	s.schild = sch
	if not RK.alle then return end
	-- Wer gerade dort steht (im Trümmerfeld), kommt daneben ins Freie
	for _, z in Kampf.liste do
		local p: Vector3? = if z.lebt and z.wurzel then z.wurzel.Position else nil
		if p and p.Y < 14 and math.max(math.abs(p.X - s.pos.X), math.abs(p.Z - s.pos.Z)) < kw / 2 + 1.3 then
			local frei = freiNeben(p)
			if frei then Kampf.versetzen(z, frei) end
		end
	end
end
-- Alle gegen alle: Gefallene Kerne stehen nach einer Weile neu
local function kerneNeu()
	for _, s in RK.seiten do
		if s.wiederAb and RK.t >= s.wiederAb and not s.leer then
			s.wiederAb, s.schutzBis, s.raus = nil, RK.t + A.SCHUTZ, false
			s.hp, s.sh, s.extra, s.emp, s.rep, s.shPause = s.mhp, 0, 0, 0, 0, 0
			kernStellen(s)
			Kampf.zusatz("rkKernNeu", s)
			for _, k in Kampf.liste do
				if k.spieler and k.team == s.i then Meldung:FireClient(k.spieler, "Dein neuer Kern steht.", true) end
			end
		end
	end
end

-- Nach Karten.bauen aufrufen: Kerne, Waffenständer und Funkturm hinstellen. teamGroesse: 2 oder 3 (Leben des Kerns)
function RK.aufbauen(teamGroesse: number, bis: number, zeit: number)
	RK.abbauen()
	schonDa = {}
	RK.vorbei, RK.siegerTeam, RK.t, RK.bis, RK.zeit, RK.ueber = false, nil, 0, bis, zeit, false
	haufenAb, kaufAb = 4, 0.5
	local mhp = R.rkKern(teamGroesse)
	if Regelwerk.wert("kern") ~= 100 then mhp = math.floor(mhp * Regelwerk.wert("kern") / 100 + 0.5) end
	RK.alle = Regelwerk.wert("rkArt") == "alle"
	Kampf.rkAlle = RK.alle
	if RK.alle then
		mhp = math.floor(A.KERN * Regelwerk.wert("kern") / 100 + 0.5)
		for i, o in A.ORTE do
			local s: any = { i = i - 1, pos = o.pos, f = o.f, hp = 0, mhp = mhp, sh = 0, extra = 0, extraBis = 0, shPause = 0, emp = 0, rep = 0, lv = { 1, 1, 1, 1 }, rkv = {}, slots = {}, sp = o.sp, silo = o.silo, raus = true, leer = true, fest = {} }
			for j, p in o.slots do s.slots[j] = { pos = p, b = nil } end
			s.alle = table.clone(s.slots)
			RK.seiten[i] = s
		end
	end
	for i = 0, if RK.alle then -1 else 1 do
		local B = RD.BASEN[i + 1]
		local s: any = { i = i, pos = ort(B.x, B.y), f = B.f, hp = mhp, mhp = mhp, sh = 0, extra = 0, extraBis = 0, shPause = 0, emp = 0, rep = 0, lv = { 1, 1, 1, 1 }, rkv = {}, slots = {}, sp = {}, raus = false }
		for j, q in B.slots do s.slots[j] = { pos = ort(q[1], q[2]), b = nil } end
		-- Der Störsender steht nie auf einem der sechs Bauplätze: Er ist der siebte in „alle“, hier wird Schaden verteilt und aufgeräumt
		s.alle = table.clone(s.slots)
		s.sonder = { pos = if i == 0 then X.STOER_ORT else F.spiegel(X.STOER_ORT), b = nil }
		table.insert(s.alle, s.sonder)
		for j, q in B.sp do s.sp[j] = ort(q[1], q[2]) end
		s.silo = ort(B.silo[1], B.silo[2], 1)
		kernStellen(s)
		nebenbauten(s)
		RK.seiten[i + 1] = s
	end
	for _, q in RD.STAENDER do
		local W = RD.STAENDER_WAFFEN[q.k + 1]
		local pos = ort(q.x, q.y)
		-- Sockel, darüber schwebt die Waffe (client/Feldbild.luau). Er ist fest wie alles, was man sieht; Bots gehen außen herum
		local g = RK.STAENDER
		local m = block(basen(), "Waffenstaender", Vector3.new(g.b, g.h, g.b), pos + Vector3.new(0, g.h / 2, 0), Bau.farbe(W.c), Enum.Material.Metal)
		m:SetAttribute("Waffe", W.wi + 1)
		m:SetAttribute("Preis", W.p)
		m:SetAttribute("Basis", "stand")
		table.insert(RK.staender, { pos = pos, wi = W.wi + 1, p = W.p, modell = m, sperre = Karten.sperren(pos.X - g.b / 2, pos.X + g.b / 2, pos.Z - g.b / 2, pos.Z + g.b / 2) })
	end
	-- Funkturm: Der Mast steht auf dem Steinblock in der Kartenmitte, unten breiter als oben
	local dach = RD.FUNKTURM.h * E
	local mast = block(basen(), "Funkturm", Vector3.new(3.4, 7, 3.4), Vector3.new(0, dach + 3.5, 0), Color3.fromRGB(150, 156, 168), Enum.Material.Metal)
	block(mast, "Funkmast", Vector3.new(2, 10.6, 2), Vector3.new(0, dach + 7 + 5.3, 0), Color3.fromRGB(150, 156, 168), Enum.Material.Metal)
	table.insert(feste, { ort = mast.Position, halb = mast.Size / 2, rund = false })
	-- o = Seite, die ihn hält (-1 niemand), c = Seite, die gerade einnimmt, p = Stand 0…1
	RK.funk = { o = -1, c = -1, p = 0, umkaempft = false, modell = mast }
	RK.funkMerken()
	mast:SetAttribute("Basis", "funk")
	RK.an = true
end

local function imFunkkreis(k: any): boolean
	if not k.lebt or not k.wurzel or k.zombie then return false end
	return k.wurzel.Position.Y < 3.2 + 150 * E and flach(k.wurzel.Position, Vector3.zero) < (RD.FUNKTURM.r + 11) * E
end

local function funkSchritt(dt: number)
	local T = RK.funk
	if not T then return end
	local n: { number } = {}
	for i = 1, #RK.seiten do n[i] = 0 end
	for _, k in Kampf.liste do
		if imFunkkreis(k) and k.team ~= nil then
			n[k.team + 1] += 1
			-- Zeit am Funkturm, solange er dem eigenen Team gehört (zählt am Matchende)
			if T.o == k.team then k.rkTurm = (k.rkTurm or 0) + dt end
		end
	end
	local drin, si = 0, 0
	for i, v in n do
		if v > 0 then drin, si = drin + 1, i - 1 end
	end
	T.umkaempft = drin > 1
	if drin == 1 then
		local v = (1 + 0.5 * (n[si + 1] - 1)) / RD.FUNKTURM.T * dt
		if T.c == si or T.c < 0 then
			T.c = si
			if T.p < 1 then
				T.p = math.min(1, T.p + v)
				if T.p >= 1 and T.o ~= si then
					T.o = si
					Kampf.zusatz("rkFunk", si)
					-- Eingenommen: Belohnung für alle der Seite, die im Kreis stehen
					for _, k in Kampf.liste do
						if k.team == si and imFunkkreis(k) then
							RK.geben(k, RD.FUNKTURM.bonus, k.wurzel.Position)
							k.punkte += 2
						end
						if k.spieler then Meldung:FireClient(k.spieler, RK.seitenName(si) .. " hält den Funkturm", k.team == si) end
					end
				end
			end
		else
			T.p = math.max(0, T.p - v)
			if T.p <= 0 then
				T.o = -1
				T.c = si
			end
		end
	elseif drin == 0 then
		if T.o >= 0 then
			if T.p < 1 then T.p = math.min(1, T.p + RD.FUNKTURM.back * dt) end
		elseif T.p > 0 then
			T.p = math.max(0, T.p - RD.FUNKTURM.back * dt)
			if T.p <= 0 then T.c = -1 end
		end
	end
	RK.funkMerken()
end

-- Zum Einsammeln, nicht zum Anstoßen: Er ist weg, bevor man ihn berührt
function RK.haufenLegen(pos: Vector3, v: number)
	local y = if RkWege.an then RkWege.bodenBei(pos) else 0 -- auch in Gräben, Trichtern und im Tunnel
	local m = block(basen(), "Schrott", Vector3.new(1.6, 1, 1.6), Vector3.new(pos.X, y + 0.5, pos.Z), Color3.fromRGB(255, 210, 58), Enum.Material.Metal)
	m.CanCollide, m.CanQuery, m.CanTouch = false, false, false
	m:SetAttribute("Wert", v)
	m:SetAttribute("Basis", "haufen")
	table.insert(RK.haufen, { pos = Vector3.new(pos.X, y, pos.Z), v = v, modell = m })
end

local function haufenNeu()
	local k = RD.KARTENMASS
	if #RK.haufen >= math.floor(RD.HAUFEN_ZAHL * math.min(1.7, k) + 0.5) then return end
	local stellen: { any } = {}
	for _, q in RD.SCHROTT do table.insert(stellen, { q[1], q[2], false, q[3] or 0 }) end
	-- Die beiden unbenutzten Basen der Karte: dort liegt mehr
	for i = 3, #RD.BASEN do table.insert(stellen, { RD.BASEN[i].x, RD.BASEN[i].y, true, 0 }) end
	for _ = 1, 12 do
		local c = stellen[math.random(1, #stellen)]
		local pos = ort(c[1] + (math.random() - 0.5) * 140, c[2] + (math.random() - 0.5) * 140, c[4])
		local ok = Karten.frei(pos.X, pos.Z, 40 * E, c[4])
		for _, q in RK.haufen do
			if flach(q.pos, pos) < 220 * E then ok = false end
		end
		for _, z in Kampf.liste do
			if z.lebt and z.wurzel and flach(z.wurzel.Position, pos) < 150 * E then ok = false end
		end
		if RK.alle then -- nicht mitten in einer Stellung: Dort läge er in einem Bauwerk
			for _, s in RK.seiten do
				if flach(s.pos, pos) < 26 then ok = false end
			end
		end
		if ok then
			local H = RD.HAUFEN
			local v = if c[3] then math.random(H[1], H[2]) else math.random(H[3], H[4])
			RK.haufenLegen(pos, v)
			return
		end
	end
end

function RK.schritt(dt: number)
	if not RK.an or RK.vorbei or not Kampf.laeuft then return end
	RK.t += dt
	if RK.alle then kerneNeu() end
	local mal = if RK.endspurt() then 2 else 1
	for _, k in Kampf.liste do
		local s = seiteVon(k)
		if s and (not s.raus or RK.alle) and not k.zombie and k.schrott then
			k.schrottRest += dt * RK.einkommen(k) * mal
			if k.schrottRest >= 1 then
				local n = math.floor(k.schrottRest)
				k.schrottRest -= n
				local vor = k.schrott
				k.schrott = math.min(RD.SCHROTT_MAX, vor + n)
				k.rkVerdient = (k.rkVerdient or 0) + k.schrott - vor
			end
		end
	end
	for _, s in RK.seiten do
		if not s.raus then
			if s.emp > 0 then s.emp -= dt end
			if s.rep > 0 then s.rep -= dt end
			if s.shPause > 0 then s.shPause -= dt end
			if schildAn(s) then
				if s.shPause <= 0 then s.sh = math.min(RD.SCHILD[stufe(s, 3)], s.sh + RD.SCHILD_LADEN[stufe(s, 3)] * dt) end
			else
				s.sh = 0
			end
			if s.extra > 0 and (RK.ueber or os.clock() >= s.extraBis) then s.extra = 0 end
			s.schild.Transparency = if s.sh + s.extra > 0 then 0.55 else 1
			merken(s.modell, "Emp", s.emp > 0)
			merken(s.modell, "Schild", s.sh + s.extra > 0)
			for _, q in s.alle do
				local b = q.b
				if b then
					if b.warte > 0 then b.warte -= dt end
					if b.still and os.clock() >= b.still then b.still = nil end -- vom EMP-Gewitter getroffen: so lange tut es nichts
					if not RD.BAUWERKE[b.art].ware then merken(b.modell, "Still", b.still ~= nil) end -- (Waren: server/RkKauf.luau)
					if s.emp <= 0 and not b.still then
						if b.art == 1 then geschuetz(s, b) elseif b.art == 2 then abwehr(s, b) end
					end
				end
			end
		end
	end
	-- Raketen
	lenkSchritt(dt)
	for _, r in table.clone(RK.raketen) do
		if not r.tot then
			r.t += dt
			if r.t >= r.T then
				r.tot = true
				einschlag(r)
				if RK.vorbei then return end
			end
		end
	end
	-- Geschosse der Abwehr
	for _, f in RK.schuesse do
		f.t += dt
		if f.t >= f.T then
			f.tot = true
			for _, r in RK.raketen do
				if r.id == f.rid and not r.tot then
					-- Wer lenkt, kann ausweichen; und die dicke Hülle hält manchen Treffer aus
					local l, huelle = r.salve.lenk, verb(RK.seiten[r.von + 1], 2)
					local treff = f.p * (if l and l.k and flach(r.p1, f.ziel) * select(2, raketeOrt(r)) > L.haken[1] then L.haken[2] else 1)
					if math.random() < treff * (1 - (if huelle then huelle.ab else 0)) then
						r.hp -= f.nimmt or 1 -- (die Abfangrakete nimmt mehrere Leben auf einmal)
						if r.hp <= 0 then abgefangen(r, if f.eigner and table.find(Kampf.liste, f.eigner) then f.eigner else nil) end
					end
					break
				end
			end
		end
	end
	for i = #RK.schuesse, 1, -1 do
		if RK.schuesse[i].tot then table.remove(RK.schuesse, i) end
	end
	for i = #RK.raketen, 1, -1 do
		if RK.raketen[i].tot then table.remove(RK.raketen, i) end
	end
	-- Brandfelder (Inferno): Kern, Bauwerke und Gegner darin nehmen im Takt Schaden
	for _, z in RK.feuer do
		z.t += dt
		z.takt -= dt
		if z.takt <= 0 and z.t <= z.T + 0.01 then
			z.takt += RD.FEUER.tick
			local k = RD.FEUER.tick
			local quelle = jemandVon(RK.seiten[z.von + 1], z.eigner)
			for _, s in RK.seiten do
				if not s.raus and s.i ~= z.von then
					if math.max(0, flach(s.pos, z.pos) - RD.KERNBREITE * E / 2) < z.r then RK.kernSchaden(s, RD.FEUER.core * k * z.wirkung, quelle) end
					if RK.vorbei then return end
					for _, q in s.alle do
						local b = q.b
						if b and math.max(0, flach(b.pos, z.pos) - RD.BAUWERKE[b.art].w * E / 2) < z.r then RK.bauSchaden(b, RD.FEUER.b * k, quelle, true) end
					end
				end
			end
			if quelle then
				for _, p in table.clone(Kampf.liste) do
					if p.lebt and p.wurzel and not p.zombie and p.team ~= z.von and p.wurzel.Position.Y < 3.2 + 120 * E and p.wurzel.Position.Y > TIEF and flach(p.wurzel.Position, z.pos) < z.r + 22 * E then
						Kampf.schaden(p, RD.FEUER.p * k, quelle, false, nil, { neben = true, quelle = z.pos })
					end
				end
			end
		end
	end
	for i = #RK.feuer, 1, -1 do
		if RK.feuer[i].t >= RK.feuer[i].T then table.remove(RK.feuer, i) end
	end
	funkSchritt(dt)
	-- Schrotthaufen: auftauchen und einsammeln
	haufenAb -= dt
	if haufenAb <= 0 then
		haufenAb = (RD.HAUFEN_TAKT[1] + math.random() * (RD.HAUFEN_TAKT[2] - RD.HAUFEN_TAKT[1])) / math.min(1.5, RD.KARTENMASS)
		haufenNeu()
	end
	for i = #RK.haufen, 1, -1 do
		local q = RK.haufen[i]
		for _, k in Kampf.liste do
			if k.lebt and k.wurzel and not k.zombie and k.schrott and flach(k.wurzel.Position, q.pos) < 70 * E and k.wurzel.Position.Y - q.pos.Y < 3.2 + 80 * E and k.wurzel.Position.Y > q.pos.Y - 1 then
				RK.geben(k, math.floor(q.v * (Kampf.zusatz("rkHaufen", k) or 1) + 0.5), q.pos)
				q.modell:Destroy()
				table.remove(RK.haufen, i)
				break
			end
		end
	end
	-- Bots kaufen ein
	kaufAb -= dt
	if kaufAb <= 0 then
		kaufAb = 0.5
		for _, k in table.clone(Kampf.liste) do
			if k.bot and k.rk and not k.zombie and RK.botDarf(k) then
				local ok, f = pcall(botKauf, k)
				if not ok then warn("[Blechduell] Raketenkrieg-Bot:", f) end
				if RK.vorbei then return end
			end
		end
	end
end

-- Zeit um: Die Basis mit dem meisten Leben (in Prozent) gewinnt; bei Gleichstand unentschieden
function RK.zeitUm(): number?
	local a, b = RK.seiten[1], RK.seiten[2]
	if not a or not b then return nil end
	RK.vorbei = true
	if RK.alle then return nil end -- wer gewonnen hat, sagen die Punkte (Main: oberster in der Tafel)
	local pa, pb = a.hp / a.mhp, b.hp / b.mhp
	RK.siegerTeam = if math.abs(pa - pb) < 0.001 then nil elseif pa > pb then 0 else 1
	return RK.siegerTeam
end

-- Abschuss: 50 Schrott; die am Ständer gekaufte Waffe ist weg
function RK.tod(opfer: any, taeter: any)
	opfer.rkWaffe = nil
	if RK.an and taeter and taeter ~= opfer and seiteVon(opfer) and gegner(taeter, seiteVon(opfer)) then
		RK.geben(taeter, RD.ABSCHUSS, opfer.totPos)
		if RK.alle then taeter.punkte += A.PUNKTE.abschuss end
	end
end

-- Anzeige für einen Spieler
function RK.stand(k: any): any
	local l = {}
	for i, s in RK.seiten do
		if s.leer then
			l[i] = { leer = true, hp = 0, mhp = s.mhp, sh = 0, emp = 0, rep = 0, bau = {}, raus = true, rkv = {} } :: any
			continue
		end
		local bau = {}
		for art = 1, 4 do bau[art] = { n = zahl(s, art), lv = stufe(s, art) } end
		l[i] = { hp = math.max(0, math.ceil(s.hp)), mhp = s.mhp, sh = math.floor(s.sh + s.extra), emp = math.max(0, math.ceil(s.emp)), rep = math.max(0, math.ceil(s.rep)), bau = bau, raus = s.raus, rkv = { s.rkv[1] == true, s.rkv[2] == true, s.rkv[3] == true } } :: any
	end
	local wen: any = nil
	if RK.alle then
		for i, s in RK.seiten do
			local q = if s.leer then nil else leute(s)[1]
			if q then
				l[i].name, l[i].punkte, l[i].id = q.name, q.punkte, q.id
				l[i].neu = if s.wiederAb then math.max(0, math.ceil(s.wiederAb - RK.t)) else nil
				l[i].schutz = if s.schutzBis and s.schutzBis > RK.t then math.ceil(s.schutzBis - RK.t) else nil
			end
		end
		wen = if k then RK.gegenueber(k) else nil
	end
	local f = RK.funk
	local gruende = {}
	if k then
		for was = 0, 4 + #RD.RAKETEN do
			local Rk = RD.RAKETEN[was - 4]
			if not (Rk and Rk.ware) then gruende[tostring(was)] = RK.warum(k, was) end
		end
		for was = 20, 23 + #R.RK_VERB do gruende[tostring(was)] = RK.warum(k, was) end
		for was = 30, 59 do -- Angebote des Zusatzes; nur, was es wirklich gibt
			local g = Kampf.zusatz("rkWarum", k, was)
			if g then gruende[tostring(was)] = g end
		end
	end
	return { seiten = l, team = k and k.team, alle = if RK.alle then true else nil, ziel = if wen then wen.i else nil, wahl = if RK.alle and k then k.rkZiel else nil, schrott = k and k.schrott or 0, plus = if k and k.schrott then RK.einkommen(k) * (if RK.endspurt() then 2 else 1) else 0, endspurt = RK.endspurt(),
		funk = if f then { o = f.o, c = f.c, p = f.p } else nil, raketen = #RK.raketen, warum = gruende, heilen = if k then RK.heilGrund(k) else "aus",
		heilPreis = if k and k.lebt then R.rkHeilPreis(k.maxHp - k.hp) else 0 }
end

-- für Rkmehr.luau: dieselben Handgriffe wie hier, damit neue Raketen und Bauten nicht eigene Rechnungen brauchen
RK.werkzeug = { E = E, ort = ort, flach = flach, seiteVon = seiteVon, leute = leute, zahlen = zahlen, starten = starten, block = block, basen = basen, teamFarbe = teamFarbe, imFunkkreis = imFunkkreis, imFeuer = imFeuer,
	bauWeg = bauWeg, fest = function(p: BasePart): any
		local stein = { ort = p.Position, halb = p.Size / 2, rund = false }
		table.insert(feste, stein)
		return stein
	end,
	zahl = zahl, stufe = stufe, merken = merken, lebenMerken = lebenMerken, hinstellen = hinstellen, freiNeben = freiNeben, jemandVon = jemandVon, raketeOrt = raketeOrt }

function RK.start()
	Kampf.beiTeil = function(k: any, teil: Instance?, pos: Vector3, betrag: number, meldung: any, auge: Vector3?)
		if Kampf.modus == "rk" then RK.treffer(k, teil, pos, betrag, meldung, auge) end
	end
	Kampf.inBauwerk = function(pos: Vector3): (boolean, Vector3?)
		if Kampf.modus == "rk" then return inBauwerk(pos) end
		return false, nil
	end
	Kampf.beiExplosion = function(pos: Vector3, radius: number, schaden: number, von: any)
		if Kampf.modus == "rk" then knall(pos, radius, schaden, von) end
	end
	Kampf.botPlan = function(k: any)
		if Kampf.modus == "rk" and k.rk then return botPlan(k) end
		return nil
	end
	task.spawn(function()
		local zuletzt = os.clock()
		while true do
			task.wait(0.1)
			if os.steht() then continue end
			local jetzt = os.clock()
			local dt = math.min(0.5, jetzt - zuletzt)
			zuletzt = jetzt
			local ok, f = pcall(RK.schritt, dt)
			if not ok then warn("[Blechduell] Raketenkrieg:", f) end
		end
	end)
end

return RK
