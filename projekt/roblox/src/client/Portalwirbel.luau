--!strict
-- Portalwirbel (02.01., fünfte Fassung der Mitte): der Sog in der Öffnung eines Portals. Drei Scheiben aus gebogenen Lichtbahnen liegen hintereinander und werden nach hinten enger:
-- ein Trichter. Jede Scheibe ist EIN unsichtbarer Träger, an dem ihre Arme hängen. Gedreht wird nur der Träger, die Form der Arme rechnet Roblox – so kostet ein Portal drei
-- Bewegungen je Bild, und auch die fernen laufen ohne Rucken.
--   Winkel: aufaddiert (Tempo mal Zeit), nie aus einer Uhr mal einem Tempo gerechnet. Darum springt nichts, wenn das Tempo wechselt, und es ist bei 30, 60 und 120 Bildern gleich schnell.
--   Keine Schleife: Die drei Tempi stehen in keinem einfachen Verhältnis, dazu fließt auf jedem Arm die Maserung mit eigenem Tempo nach innen. Dasselbe Bild kommt nicht wieder.
--   Tiefe: Je weiter hinten, desto mehr rutscht eine Scheibe gegen den Blick (Portalbild rechnet die Wege). Schräg von der Seite sieht man in den Trichter hinein.
--   Dunkle Arme zwischen den hellen: Sie machen die Drehung sichtbar, ohne dass die Mitte überstrahlt.
-- Im selben Träger wohnen Teilchen (Portalbild): Was nach innen fliegt, während sich sein Träger dreht, zieht eine Spirale.
local ST = require(script.Parent.Portalstoff)
local W = {}
local V, PI = Vector3.new, math.pi
local reihe = ST.reihe

W.MITTE = 9.4 -- so hoch über dem Boden liegt das Auge des Wirbels
-- z: so weit hinter der Öffnung · r0, r1: Halbmesser außen und innen (außen verschwinden die Arme hinter den Randsteinen) · bogen: so weit läuft ein Arm herum (Grad)
-- tempo: Grad je Sekunde · b0, b1: Breite außen und innen · tiefe: 1 = rutscht wie das Ferne, 0 = gar nicht · arme je Stufe · vorn: Reihenfolge beim Zeichnen
export type Scheibe = { z: number, r0: number, r1: number, bogen: number, tempo: number, b0: number, b1: number, tiefe: number, arme: { number }, vorn: number }
W.SCHEIBEN = {
	{ z = 0.72, r0 = 9.4, r1 = 3.9, bogen = 128, tempo = 15.7, b0 = 5.2, b1 = 1.7, tiefe = 0.34, arme = { 3, 4, 6 }, vorn = -0.1 },
	{ z = 1.02, r0 = 6.9, r1 = 1.5, bogen = 150, tempo = 30.9, b0 = 3.9, b1 = 0.8, tiefe = 0.68, arme = { 3, 4, 5 }, vorn = -0.2 },
	{ z = 1.26, r0 = 3.9, r1 = 0.35, bogen = 168, tempo = 58.3, b0 = 2.5, b1 = 0.35, tiefe = 1.05, arme = { 0, 0, 4 }, vorn = -0.35 },
} :: { Scheibe }

export type Arm = { b: Beam, dunkel: boolean, scheibe: number, nr: number, hell: number }
export type Wirbel = { traeger: { BasePart }, winkel: { number }, arme: { Arm }, dreht: boolean, glanz: number, weit: number }

-- Ein Arm: Stück einer Spirale als eine Kurve. An beiden Enden zeigt die Bahn genau in Laufrichtung der Spirale
local function ende(an: BasePart, w: number, r: number, k: number, vorn: number): (Attachment, number)
	local a = Instance.new("Attachment")
	local c, s = math.cos(w), math.sin(w)
	local x = V(-k * c - s, -k * s + c, 0).Unit
	a.CFrame = CFrame.fromMatrix(V(c * r, s * r, vorn), x, V(-x.Y, x.X, 0))
	a.Parent = an
	return a, r * math.sqrt(1 + k * k)
end

-- leer, leerlage: fester Träger für „Niedrig“ und wo darin das Portal liegt (dort dreht sich nichts, nur die Maserung fließt)
function W.bauen(basis: CFrame, stufe: number, o: Instance, leer: BasePart, leerlage: CFrame): Wirbel
	local w: Wirbel = { traeger = {}, winkel = {}, arme = {}, dreht = stufe >= 2, glanz = -1, weit = -1 }
	for i, q in W.SCHEIBEN do
		local n = q.arme[stufe]
		if n == 0 then continue end
		local an: BasePart = leer
		if w.dreht then
			an = ST.traeger("Wirbelscheibe", basis * CFrame.new(0, W.MITTE, q.z), V(17, 17, 7), o)
			table.insert(w.traeger, an)
			table.insert(w.winkel, i * 41)
		end
		local weg = math.rad(q.bogen)
		local k = math.log(q.r0 / q.r1) / weg
		for j = 1, n do
			local von = (j - 1) * 2 * PI / n + i * 0.7
			local r0 = q.r0 * (1 - (j * 3 % 5) * 0.035) -- nicht alle gleich lang: sonst sähe man ein Rad
			local a, l0 = ende(an, von, r0, k, 0)
			local b, l1 = ende(an, von + weg, q.r1 * (1 + (j * 2 % 3) * 0.22), k, 0)
			if not w.dreht then
				a.CFrame = leerlage * CFrame.new(0, W.MITTE, q.z) * a.CFrame
				b.CFrame = leerlage * CFrame.new(0, W.MITTE, q.z) * b.CFrame
			end
			local s = Instance.new("Beam")
			s.Name = "Wirbelarm"
			s.Attachment0, s.Attachment1 = a, b
			s.CurveSize0, s.CurveSize1 = l0 * weg / 3, l1 * weg / 3
			s.Width0, s.Width1 = q.b0 * (0.85 + (j * 7 % 4) * 0.1), q.b1
			s.Segments = if stufe >= 3 then 10 else 7
			s.FaceCamera = true -- (die Bahn biegt sich weit herum: Nur so bleibt sie überall gleich breit)
			s.ZOffset = q.vorn
			s.LightInfluence = 0
			s.TextureMode = Enum.TextureMode.Stretch
			local dunkel = i < 3 and j % 3 == 0
			local art = if dunkel then ST.RAUCH elseif (i + j) % 2 == 0 then ST.FLAMME else ST.RAUCH
			s.Texture = art
			s.TextureLength = if art == ST.FLAMME then 1.35 else 1.1 + (j % 3) * 0.25
			s.TextureSpeed = 0.13 + i * 0.05 + (j * 5 % 4) * 0.021 -- fließt von außen nach innen (fest: Ein Wechsel im Lauf gäbe einen Sprung)
			s.Transparency = if dunkel then reihe(0, 1, 0.3, 0.1, 0.75, 0.2, 1, 1) else reihe(0, 1, 0.24, 0.05, 0.82, 0, 1, 1)
			s.LightEmission = if dunkel then 0 else 0.85
			s.Parent = an
			table.insert(w.arme, { b = s, dunkel = dunkel, scheibe = i, nr = j, hell = if art == ST.FLAMME then 4.2 else 2 })
		end
	end
	return w
end

-- Farben der Spielart: außen die Farbe des Randes, nach innen heller. Zwei Heere: Die Arme gehören abwechselnd zu ihnen
function W.faerben(w: Wirbel, st: ST.Stoff)
	for _, a in w.arme do
		local f: Color3 = if (a.nr + a.scheibe) % 2 == 0 then (st.arm or st.kante2 or st.kante) else st.kante
		if a.dunkel then
			a.b.Color = ST.farben(st.schatten:Lerp(f, 0.12), st.schatten)
		else
			local innen = f:Lerp(st.himmel[3], 0.2 + a.scheibe * 0.14)
			local flamme = a.b.Texture == ST.FLAMME -- (das Bild der Flamme ist selbst gelb: gegengefärbt)
			local function ton(x: Color3): Color3 return if flamme then ST.glutton(x) else x end
			a.b.Color = ST.farben(ton(f:Lerp(st.himmel[2], 0.4)), ton(f), ton(innen))
		end
	end
	w.glanz = -1
end

-- Wie kräftig die Arme leuchten (0,5 = in Ruhe). Gesetzt wird nur, wenn man den Unterschied sähe
function W.leuchten(w: Wirbel, glanz: number)
	local g = math.floor(glanz * 40 + 0.5) / 40
	if g == w.glanz then return end
	w.glanz = g
	for _, a in w.arme do
		if not a.dunkel then a.b.Brightness = a.hell * (0.45 + g * 0.55) end
	end
end

-- Ein Bild weiter. faktor: wievielfaches Tempo; lage: Blickseite; quer, hoeh: so weit ist das Ferne gerade verrutscht
function W.drehen(w: Wirbel, dt: number, faktor: number, zeit: number, lage: CFrame, quer: number, hoeh: number, setzen: (BasePart, CFrame) -> ())
	for i, t in w.traeger do
		local q = W.SCHEIBEN[i]
		local g = (w.winkel[i] + q.tempo * faktor * dt) % 360 -- (dorthin, wohin die Maserung fließt; von beiden Seiten gesehen gleich herum)
		w.winkel[i] = g
		-- dazu taumelt jede Scheibe kaum merklich: Das nimmt ihr das Flache
		setzen(t, lage * CFrame.new(quer * q.tiefe, W.MITTE + hoeh * q.tiefe, q.z) * CFrame.Angles(0.035 * math.sin(zeit * 0.43 + i * 2), 0.045 * math.sin(zeit * 0.31 + i), math.rad(g)))
	end
end

-- 0 = zu sehen, 1 = man schaut hindurch in die Halle dahinter
function W.oeffnen(w: Wirbel, wie: number)
	for _, a in w.arme do a.b.LocalTransparencyModifier = if a.dunkel then wie else wie * 0.82 end
end
return W
