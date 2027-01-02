--!strict
-- Granaten im Zombie-Modus: Wurf, Bahn und Wirkung. Der Spieler-Teil schickt nur die Richtung (Aktion „zmWurf“); von wo sie fliegt, wohin und was sie trifft, rechnet der Server.
-- Bahn, Zahlen und Texte stehen in shared/ZmWaren.luau (dieselbe Rechnung zeigt vor dem Wurf die Linie). Mitspieler trifft keine Granate. Außerhalb von Zombies gibt es keine.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local RS = game:GetService("ReplicatedStorage")
local W = require(RS.Shared.ZmWaren)
local Netz = require(RS.Shared.Netz)
local Karten = require(script.Parent.Karten)
local Sprengung = require(script.Parent.Sprengung)
local Kampf: any = require(script.Parent.Kampf)

local G = {}
local Effekt = Netz.holen("Effekt")
local an: () -> boolean = function() return false end
local von: (any) -> any = function(k) return k.zm end
local menschen: () -> { any } = function() return {} end
G.wirkt = false -- wahr, solange gerade eine Granate Schaden austeilt (ZmZiele zählt damit Abschüsse durch Granaten)
local st = { match = 0, felder = {} :: { any }, magnete = {} :: { any }, wurf = {} :: { [any]: number }, nr = 0 }
G.zustand = st

function G.einrichten(o: any)
	an, von, menschen = o.an, o.von, o.menschen
end
-- Der Arm geht wieder herunter (Merkmal „Ausholen“, siehe G.halten)
local function armWeg(k: any)
	if k.figur and k.figur:GetAttribute("Ausholen") ~= nil then k.figur:SetAttribute("Ausholen", nil) end
end
function G.beginn()
	st.match += 1
	table.clear(st.felder)
	table.clear(st.magnete)
	table.clear(st.wurf)
	for _, k in Kampf.liste do armWeg(k) end
end
function G.aus() G.beginn() end

-- Erste feste Fläche der Karte auf einer Strecke
local function strahl(p: Vector3, weg: Vector3): (Vector3?, Vector3?)
	local t = workspace:Raycast(p, weg, Karten.strahlKarte())
	if t then return t.Position, t.Normal end
	return nil, nil
end
G.strahl = strahl

-- Liegt der Körper frei zur Wirkung? Wände, Decken und Böden schützen
local function trifft(mitte: Vector3, z: any): boolean
	local hin: Vector3 = z.wurzel.Position - mitte
	return hin.Magnitude < 1.5 or not Kampf.gedeckt(mitte, hin)
end
local function abstand(mitte: Vector3, z: any): number return math.max(0, (z.wurzel.Position - mitte).Magnitude - 1.3 * (z.groesse or 1)) end
local function zombies(mitte: Vector3, r: number): { any }
	local l = {}
	for _, z in Kampf.liste do
		if z.zombie and z.lebt and z.wurzel and abstand(mitte, z) <= r and trifft(mitte, z) then table.insert(l, z) end
	end
	return l
end

-- ---------- Einfrieren und Locken ----------
function G.frieren(z: any, sek: number)
	if z.istBoss or not z.lebt then return end
	z.eisBis = math.max(z.eisBis or 0, os.clock() + sek)
	z.zuendAb = nil -- ein eingefrorener Zünder zählt nicht weiter
	if z.figur then z.figur:SetAttribute("Eis", true) end
end
-- Wegschleudern (Stoßgranate, Federpanzer, Schleuderplatte): waagerecht in diese Richtung, dazu nach oben; danach ist er kurz langsam. Bosse stehen fest
function G.stossen(z: any, richtung: Vector3, weit: number, hoch: number, lahm: number)
	if z.istBoss or not z.lebt or not z.wurzel then return end
	local flach = Vector3.new(richtung.X, 0, richtung.Z)
	z.wurzel.AssemblyLinearVelocity = (if flach.Magnitude > 0.1 then flach.Unit else Vector3.xAxis) * weit + Vector3.new(0, hoch, 0)
	z.zmLahm = math.max(z.zmLahm or 0, os.clock() + lahm)
	z.zuendAb = nil -- aus dem Tritt: Er muss neu zünden
	if z.ki then z.ki.hieb = math.max(z.ki.hieb or 0, os.clock()) end -- frühestens in einer Sekunde schlägt er wieder zu
end
-- Vor jedem Denkschritt eines Zombies: wahr = er steht still, „selbst“ = er läuft schon woandershin, nil = er denkt wie immer
function G.denken(z: any): any
	local jetzt = os.clock()
	if z.eisBis then
		if jetzt < z.eisBis then return true end
		z.eisBis = nil
		if z.figur then z.figur:SetAttribute("Eis", nil) end
	end
	-- Dampf bremst: jeder zweite Denkschritt steht
	if z.zmLahm and jetzt < z.zmLahm then
		z.zmLahmTakt = not z.zmLahmTakt
		if z.zmLahmTakt then return true end
	end
	if #st.magnete == 0 or z.istBoss then return nil end
	local best, bd = nil, W.LOCKWEITE
	for _, m in st.magnete do
		local d = (m.pos - z.wurzel.Position).Magnitude
		if jetzt < m.bis and d < bd and math.abs(m.pos.Y - z.wurzel.Position.Y) < 9 then best, bd = m, d end
	end
	if not best then return nil end
	if bd < 2.6 then return true end
	local hin: Vector3 = Kampf.wegZu(z, best.pos)
	Kampf.steuern(z, hin, Vector3.new(hin.X, 0, hin.Z).Magnitude)
	return "selbst"
end

-- ---------- Wirkung ----------
-- einmal: Punkte je Treffer wie bei einer Kugel. Bei Feuer (viele kleine Takte) zählt nur der letzte, der ihn zerlegt – sonst wäre jede Flamme zehn Punkte wert
local function schaden(z: any, anteil: number, boss: number, wer: any, ort: Vector3, einmal: boolean)
	local n = z.maxHp * (if z.istBoss then boss else anteil)
	G.wirkt = true
	Kampf.schaden(z, n, if wer and (einmal or n >= z.hp) then wer else nil, false, z.wurzel.Position, { quelle = ort, kette = true, neben = true })
	G.wirkt = false
end
local function gueltig(k: any): any return if table.find(Kampf.liste, k) then k else nil end
local function knall(g: W.Granate, pos: Vector3, k: any)
	for _, z in zombies(pos, g.r) do schaden(z, W.anteil(g, abstand(pos, z)), g.boss, gueltig(k), pos, true) end
end
local function wirken(g: W.Granate, pos: Vector3, k: any)
	Effekt:FireAllClients("zmWirkung", { art = g.id, pos = pos, r = g.r, sek = g.sek })
	if g.id == "splitter" then
		knall(g, pos, k)
		Sprengung.knall(pos + Vector3.new(0, 0.3, 0), g.r, "granate")
	elseif g.id == "kaelte" then
		for _, z in zombies(pos, g.r) do
			schaden(z, g.mitte, g.boss, gueltig(k), pos, true)
			G.frieren(z, g.sek)
		end
	elseif g.id == "brand" then
		table.insert(st.felder, { g = g, pos = pos, bis = os.clock() + g.sek, takt = os.clock(), k = k })
	elseif g.id == "flick" then
		for _, m in menschen() do
			if m.lebt and m.wurzel and abstand(pos, m) <= g.r and trifft(pos + Vector3.new(0, 0.5, 0), m) then
				m.hp = math.min(m.maxHp, m.hp + m.maxHp * (g.heil or 0))
				if m.hum then m.hum.Health = m.hp end
			end
		end
	elseif g.id == "stoss" then
		for _, z in zombies(pos + Vector3.new(0, 0.5, 0), g.r) do G.stossen(z, z.wurzel.Position - pos, 70, 26, g.sek) end
	elseif g.id == "magnet" then
		local m = { pos = pos, bis = os.clock() + g.sek }
		table.insert(st.magnete, m)
		local match = st.match
		os.spaeter(g.sek, function()
			local i = table.find(st.magnete, m)
			if i then table.remove(st.magnete, i) end
			if match ~= st.match or not an() then return end
			Effekt:FireAllClients("explosion", { pos = pos, r = g.r })
			knall(g, pos, k)
			Sprengung.knall(pos + Vector3.new(0, 0.3, 0), g.r, "granate")
		end)
	end
end
G.wirken = wirken

-- Brennende Stellen (alle 0,25 s von ZmKauf.schritt)
function G.schritt()
	local jetzt = os.clock()
	for _, k in Kampf.liste do
		if not k.lebt then armWeg(k) end
	end
	for i = #st.felder, 1, -1 do
		local f = st.felder[i]
		if jetzt >= f.bis then
			table.remove(st.felder, i)
		elseif jetzt >= f.takt then
			f.takt += f.g.takt
			for _, z in zombies(f.pos + Vector3.new(0, 0.5, 0), f.g.r) do
				-- Feuer liegt am Boden: Wer auf einem Dach darüber steht, brennt nicht
				if math.abs(z.wurzel.Position.Y - 2.3 * (z.groesse or 1) - f.pos.Y) < 5 then schaden(z, f.g.mitte, f.g.boss, gueltig(f.k), f.pos, false) end
			end
		end
	end
end

-- ---------- Ausholen ----------
-- Nur fürs Bild der anderen: Der Roboter hebt den Arm. An Wurf, Vorrat und Schaden ändert das nichts, auch nicht, wenn jemand lange hält
function G.halten(sp: Player, haelt: any)
	local k = Kampf.von(sp)
	if not k or not k.figur then return end
	if haelt ~= true or not an() or not k.lebt then
		armWeg(k)
		return
	end
	local z = von(k)
	if z and W.GRANATE[z.art] and z.n > 0 and k.figur:GetAttribute("Ausholen") ~= z.art then k.figur:SetAttribute("Ausholen", z.art) end
end

-- ---------- Wurf ----------
local function zahl(x: number): boolean return x == x and math.abs(x) < 1e3 end
-- Wahr, wenn eine Granate geflogen ist
function G.werfen(sp: Player, richtung: any): boolean
	if not an() or typeof(richtung) ~= "Vector3" then return false end
	local r: Vector3 = richtung
	if not (zahl(r.X) and zahl(r.Y) and zahl(r.Z)) or r.Magnitude < 0.5 or r.Magnitude > 2 then return false end
	local k = Kampf.von(sp)
	if not k or not k.lebt or not k.wurzel or not table.find(Kampf.liste, k) then return false end
	armWeg(k) -- auch wenn daraus kein Wurf wird
	local z, jetzt = von(k), os.clock()
	local g = W.GRANATE[z.art]
	if not g or z.n <= 0 or jetzt - (st.wurf[k] or -9) < W.WURF_PAUSE then return false end
	z.n -= 1
	st.wurf[k] = jetzt
	st.nr += 1
	local auge: Vector3 = k.wurzel.Position + Vector3.new(0, 1.45, 0)
	-- Steht er mit der Nase an der Wand, beginnt der Wurf vor der Wand und nicht in ihr
	local punkte, stoesse = W.flug(auge, r, g, strahl)
	Effekt:FireAllClients("zmGranate", { nr = st.nr, art = g.id, punkte = punkte, stoss = stoesse, id = sp.UserId })
	Effekt:FireClient(sp, "zmVorrat", { art = z.art, n = z.n })
	local match = st.match
	local ende = punkte[#punkte]
	os.spaeter((#punkte - 1) * W.BAHN_TAKT, function()
		if match == st.match and an() then wirken(g, ende, k) end
	end)
	return true
end

return G
