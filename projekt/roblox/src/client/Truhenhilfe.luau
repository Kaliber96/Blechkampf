--!strict
-- Gemeinsame Bausteine des Öffnungsfilms: Teile, Anker, Kurven, Töne und Teilchen, dazu die Beschreibung des laufenden Films (Lauf).
-- Truhenfilm.luau (der Ablauf für alle Stufen) und Truhenszene1 bis Truhenszene5 (die besonderen Filmteile je Stufe) benutzen dieselben.
local RS = game:GetService("ReplicatedStorage")
local Truhen = require(RS.Shared.Truhen)
local Truhenbau = require(RS.Shared.Truhenbau)
local W = require(script.Parent.Werk)

local H = {}
local sin, cos, exp, clamp = math.sin, math.cos, math.exp, math.clamp
local CF = CFrame.new
local SCHWARZ = Color3.new(0, 0, 0)
local GLATT = Enum.Material.SmoothPlastic

-- kiste: Art der Kiste; rang: 0 = kein Teil dabei, 1 gewöhnlich … 5 legendär, 6 mythisch; farbeVon: Farbe eines Ranges; teil: { t, i } des besten Fundes;
-- wert: "gem", "c" oder "tok", wenn kein Teil dabei ist; oben, unten, marke: Schrift zum Fund; film: Fläche für Schrift und Blitz; titel: Name der Kiste
export type Wahl = {
	kiste: string, rang: number, farbeVon: (number) -> Color3, teil: { t: string, i: number }?, wert: string, wertFarbe: Color3, film: Frame, titel: any, profil: any, tempo: number,
	oben: string?, unten: string, marke: string?, markeFarbe: Color3, markeSchrift: Color3,
}
export type Phase = { name: string, ab: number, sek: number }
export type Muenze = { teil: Part, ort: Vector3, v: Vector3, w: Vector3, dreh: number, still: boolean, prall: number, legt: number, lage: CFrame, achse: Vector3, winkel: number }
export type Splitter = { teil: Part, ab: number, ort: Vector3, v: Vector3, g: Vector3, cf: CFrame, w: Vector3 }
export type Lauf = {
	o: Wahl, st: Truhen.Stufe, stufe: number, t: number, ende: number, tempo: number, halt: number, fertig: boolean, ruhig: boolean, phasen: { Phase }, ab: { [string]: number }, sek: { [string]: number },
	plan: { { zeit: number, tu: () -> () } }, planNr: number, ordner: Folder?, anker: { [string]: Part }, truhe: Truhenbau.Truhe?, spruehen: { [string]: ParticleEmitter }, strahlen: { any }, saeulen: { any },
	lampe: PointLight?, muenzen: { Muenze }, muenzLos: boolean, klirr: number, klirrAb: number, farbe: Color3, stufenNr: number, glut: number, glutAlt: number, farbeAlt: Color3?, halo: BasePart?,
	fund: any, fundOrt: Vector3?, ring: { Part }, blitz: Frame?, schau: Frame?, beutel: any, beben: number, zerfall: { { s: Truhenbau.Stueck, ab: number, g: Vector3, cf: CFrame, w: Vector3, gross: boolean, sagt: boolean } }?, splitter: { Splitter }, splitterZahl: number, anfang: number, farbAb: number, merk: any, kameraAn: boolean, letzte: CFrame?, letzteLage: string, gebaut: boolean, weg: boolean,
	form: Truhenbau.Form, szene: Szene, eigen: { [string]: any },
}
-- Die besonderen Filmteile einer Stufe. Alles darf fehlen; dann gilt der gemeinsame Film.
-- raum:    baut Boden, Wände, Podest und Lichtkranz selbst (statt der gemeinsamen Kammer); b.halo auf den Lichtkranz setzen, wenn es einen gibt
-- kammer:  zusätzlicher Schmuck in der Kammer (alles in b.ordner legen, dann räumt es der Film mit ab)
-- planen:  eigene Ereignisse: am(Filmzeit, tu); b.ab und b.sek nennen Anfang und Dauer jeder Phase
-- lage:    ändert Ort und Haltung der Truhe zur Filmzeit t; für eigene Gruppen lage.eigen = { name = CFrame } füllen
-- glut:    ändert, wie stark sie leuchtet (g = Wert des gemeinsamen Films)
-- kamera:  ändert Ort, Blickpunkt und Bildwinkel
-- bild:    läuft jedes Bild nach der Truhe, vor der Kamera (t = Filmzeit, dt = vergangene Zeit); nach dem Zerfall ist b.truhe noch da, nach dem Film nil
-- zerfall: k = 0 bis 1; true = er macht den Zerfall ganz selbst (sonst zerspringt sie wie die epische)
-- raeumen: aufräumen, was nicht in b.ordner liegt
-- Eigene Merkwerte gehören in b.eigen, eigene Einstellungen in Truhen.STUFEN[…].eigen. Zeiten immer aus t rechnen, nie aus der Uhr: Der Film läuft auch dreifach schnell.
export type Szene = {
	raum: ((Lauf) -> ())?, kammer: ((Lauf) -> ())?, planen: ((Lauf, (number, () -> ()) -> ()) -> ())?,
	lage: ((Lauf, number, CFrame, Truhenbau.Lage) -> (CFrame, Truhenbau.Lage))?, glut: ((Lauf, number, number) -> number)?,
	kamera: ((Lauf, number, Vector3, Vector3, number) -> (Vector3, Vector3, number))?, bild: ((Lauf, number, number) -> ())?,
	zerfall: ((Lauf, number) -> boolean)?, raeumen: ((Lauf) -> ())?,
}

-- ---------- Bausteine ----------
function H.teil(eltern: Instance, name: string, g: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material, form: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if form then p.Shape = form end
	p.Size, p.Color, p.Material = g, farbe, mat
	p.CFrame = CF(Truhen.ORT) * cf
	p.Parent = eltern
	return p
end
function H.anker(b: Lauf, name: string, g: Vector3, cf: CFrame): Part
	local p = H.teil(b.ordner :: Folder, name, g, cf, SCHWARZ, GLATT)
	p.Transparency = 1
	b.anker[name] = p
	return p
end
function H.punkt(p: BasePart, ort: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Position = ort
	a.Parent = p
	return a
end
function H.kurve(...: number): NumberSequence
	local a, k = { ... }, {}
	for i = 1, #a, 2 do table.insert(k, NumberSequenceKeypoint.new(a[i], a[i + 1])) end
	return NumberSequence.new(k)
end
function H.weich(k: number): number
	k = clamp(k, 0, 1)
	return k * k * k * (k * (k * 6 - 15) + 10)
end
function H.aus(k: number): number -- schnell los, weich aus
	k = 1 - clamp(k, 0, 1)
	return 1 - k * k * k
end
-- Der Deckel hängt an einer Feder: fährt weich an, schießt über und schwingt nach. k = Sekunden seit dem Loslassen
function H.feder(k: number, tempo: number, federn: number): number
	if k <= 0 then return 0 end
	local d = math.sqrt(math.max(0.0001, 1 - federn * federn))
	return 1 - exp(-federn * tempo * k) * (cos(d * tempo * k) + federn / d * sin(d * tempo * k))
end

function H.klang(b: Lauf, name: string, hoeher: number?, leiser: number?)
	local l = b.st.toene[name]
	if not l then return end
	W.gespielt["truhe_" .. name] = (W.gespielt["truhe_" .. name] or 0) + 1
	for _, k in l do
		local function los()
			if not b.weg and W.ton then W.ton(k.ton, k.tempo * (hoeher or 1), k.laut * (leiser or 1)) end
		end
		if k.nach and k.nach > 0 then task.delay(k.nach / b.tempo, los) else los() end
	end
end
function H.spruehen(b: Lauf, name: string, mal: number?)
	local e = b.spruehen[name]
	local n = b.st.teilchen[name]
	if e and n and n[b.stufe] > 0 then e:Emit(math.max(1, math.floor(n[b.stufe] * (mal or 1) + 0.5))) end
end
function H.emitter(b: Lauf, name: string, eltern: Instance, bild: string, farbe: Color3, eig: { [string]: any }): ParticleEmitter
	local e: any = Instance.new("ParticleEmitter")
	e.Name, e.Enabled, e.Texture, e.Color, e.Rate = "Truhe_" .. name, false, bild, ColorSequence.new(farbe), 0
	e.LightEmission, e.LightInfluence = 1, 0
	for k, v in eig do e[k] = v end
	e.Parent = eltern
	b.spruehen[name] = e
	return e
end

return H
