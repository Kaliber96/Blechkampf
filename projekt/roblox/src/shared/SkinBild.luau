--!strict
-- Aussehen der Skins: Material, Leuchtfarbe, Muster, Anbauten, Funken und Bewegung – von Hand gepflegt (Namen, Farben, Preise: Daten.luau und FortschrittDaten.luau).
-- grund(nr): was Bau.luau gleich in den Roboter baut (Material des Lacks, Leuchtfarbe). anziehen(figur, nr, stufe): alles Übrige, gebaut nur auf dem
-- Rechner, der es zeigt (SkinLeben.luau im Match und in der Lobby, Buehne.luau im Menü). Alles ist Zierde: Kugeln gehen hindurch, Trefferzonen bleiben gleich.
-- Hier wird nur zusammengesetzt: Die Skins stehen in SkinTeil1 bis SkinTeil3 (erspielt), SkinTeil4 (mythisch, aus dem Pass+) und SkinKauf (aus dem Laden), das Werkzeug in SkinWerk.luau.
-- Neuer Skin: in einem der Teile eine Zeile Werk.grund und eine Funktion in BAU, beide mit dem Namen aus D.SKINS.
local D: any = require(script.Parent.Daten)
local HutBau = require(script.Parent.HutBau)
local Werk = require(script.Parent.SkinWerk)
local Teil1, Teil2, Teil3, Teil4, Kauf = require(script.Parent.SkinTeil1), require(script.Parent.SkinTeil2), require(script.Parent.SkinTeil3), require(script.Parent.SkinTeil4), require(script.Parent.SkinKauf)

local S = {}
local V, CF = Vector3.new, CFrame.new
S.LACK, S.BILD, S.HOECHSTENS, S.GRENZEN = Werk.LACK, Werk.BILD, Werk.HOECHSTENS, Werk.GRENZEN

export type Grund = Werk.Grund
export type Zug = Werk.Zug
type Bauer = Werk.Bauer
local STANDARD: Grund = { mat = Enum.Material.SmoothPlastic, glanz = 0.06, durch = 0, ak = Color3.fromRGB(60, 236, 255) }
local GRUND: { [string]: Grund } = {}
local BAU: { [string]: (Bauer) -> () } = {}
local KOPFSCHMUCK: { [string]: number } = {}
local NEU: { [string]: boolean } = {}
for _, t: Werk.Teil in { Teil1, Teil2, Teil3, Teil4, Kauf } do
	for n, g in t.GRUND do GRUND[n] = g end
	for n, f in t.BAU do BAU[n] = f end
	for n, h in t.KOPFSCHMUCK do KOPFSCHMUCK[n] = h end
	for n in t.NEU do NEU[n] = true end
end
S.BAU, S.GRUND, S.NEU = BAU, GRUND, NEU

local function name(nr: number?): string?
	local s = nr and D.SKINS[nr + 1]
	return if s and nr ~= 0 then s.n else nil
end
function S.grund(nr: number?): Grund
	local n = name(nr)
	return if n then GRUND[n] or STANDARD else STANDARD
end
-- Siegerkrone: Was ein Skin ohne Hut auf dem Kopf trägt. 0 = eine eigene Krone (eine zweite sähe albern aus), sonst die höchste Stelle über der Mitte des Roboters
-- (Ohren, Blätter, Flammen, Strahlenkranz): Darüber schwebt die Krone dann, statt darin zu stecken. Die Zahlen stehen in den Teilen (T.KOPFSCHMUCK).
-- So hoch über der Mitte schwebt sie bei diesem Hut und Skin; nil = keine zweite Krone
function S.kroneHoch(hut: number, nr: number?): number?
	local n = name(nr)
	local hoch = if hut <= 0 and n then KOPFSCHMUCK[n] else nil
	if not hoch then return HutBau.kroneHoch(hut) end
	return if hoch > 0 then hoch + 0.34 else nil
end
-- Farben eines Skins: Lack und Arme (nil = Standard-Skin, dann gilt die Spielerfarbe)
function S.farben(nr: number?): (Color3?, Color3?)
	local s = nr and nr > 0 and D.SKINS[nr + 1]
	if not s or not s.c1 then return nil, nil end
	local ok1, a = pcall(Color3.fromHex, s.c1)
	local ok2, b = pcall(Color3.fromHex, s.arm or s.c2)
	return if ok1 then a else nil, if ok2 then b else nil
end

-- ---------- Anziehen ----------
export type Kleid = { ordner: Folder, bild: (number, number) -> (), funken: { any }, licht: { any }, anzahl: number, zuviel: number, sichtbar: (boolean) -> (), aus: () -> () }
-- Wer Grundteile des Roboters umformt, stellt sie beim Ausziehen zurück: kleid.aus(). Zieht die Figur etwas anderes an, geschieht das von selbst.
local getragen: { [Instance]: () -> () } = {}
S.getragen = getragen
-- stufe 1–3 wie die Grafikstufe; still = steht im Menü (Viewport): keine Funken, kein Licht, Teile werden gesetzt statt über Gelenke bewegt
-- (gelenke = auch dort Gelenke: für Roboter in einem WorldModel, die sich bewegen)
function S.anziehen(figur: Model, nr: number, stufe: number, still: boolean?, gelenke: boolean?): Kleid?
	local starr = still and not gelenke
	local alt = figur:FindFirstChild("SkinBild")
	if alt then
		local aus = getragen[alt]
		if aus then aus() end
		alt:Destroy()
	end
	local n = name(nr)
	local bau = n and BAU[n]
	if not bau then return nil end
	local ordner = Instance.new("Folder")
	ordner.Name = "SkinBild"
	local w = Werk.bauer(figur, ordner, stufe, still, starr, n ~= nil and NEU[n], n)
	local s = w.s
	bau(w)
	-- Funken, Lichter und Schweife hängen an einem unsichtbaren Punkt im eigenen Ordner-Teil: so verschwinden sie mit dem Skin
	if #w.funken + #w.licht > 0 then
		local traeger = Instance.new("Part")
		traeger.Name = "SkinTraeger"
		traeger.Size = V(1.3, 1.6, 1) * s
		traeger.Transparency = 1
		traeger.CanCollide, traeger.CanQuery, traeger.CanTouch, traeger.CastShadow, traeger.Massless = false, false, false, false, true
		local an = figur:FindFirstChild("Bauch") :: BasePart
		local we = Instance.new("Weld")
		we.Part0, we.Part1, we.C0 = an, traeger, CF(0, -0.1 * s, 0)
		we.Parent = traeger
		traeger.CFrame = an.CFrame * we.C0
		for _, e in w.funken do
			if e[3] then
				local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
				a0.Position, a1.Position = V(0, 0.55 * s, 0.4 * s), V(0, -0.75 * s, 0.4 * s)
				a0.Parent, a1.Parent = traeger, traeger
				e[1].Attachment0, e[1].Attachment1 = a0, a1
			end
			e[1].Parent = traeger
		end
		for _, e in w.licht do e[1].Parent = traeger end
		traeger.Parent = ordner
	end
	local function bild(t: number, tempo: number)
		for _, f in w.bewegt do f(t, tempo) end
	end
	bild(nr * 1.37, 0)
	ordner.Parent = figur
	local funken, licht = {}, {}
	for _, e in w.funken do table.insert(funken, e[1]) end
	for _, e in w.licht do table.insert(licht, e[1]) end
	local function aus()
		if not getragen[ordner] then return end
		getragen[ordner] = nil
		if w.aus then w.aus() end
	end
	getragen[ordner] = aus
	ordner.Destroying:Connect(function() getragen[ordner] = nil end) -- die ganze Figur ist weg: nichts zurückzustellen
	return { ordner = ordner, bild = bild, funken = funken, licht = licht, anzahl = w.anzahl, zuviel = w.zuviel, aus = aus, sichtbar = function(an: boolean) for _, e in funken do e.Enabled = an end end }
end

return S
