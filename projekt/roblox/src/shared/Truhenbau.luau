--!strict
-- Setzt die Truhen zusammen: für den Öffnungsfilm, für die Kleinbilder im Menü und für die Schaustücke der Lobby – überall dieselbe Truhe, nur
-- verschieden fein. Farben, Zeiten und Teilchen stehen in Truhen.luau, die Form jeder Stufe in ihrer eigenen Datei (Truhenform1 bis Truhenform5),
-- die Grundbauteile in Truhenkasten.luau.
local Truhen = require(script.Parent.Truhen)
local Truhenkasten = require(script.Parent.Truhenkasten)
local TB = {}

local CF, W = CFrame.new, CFrame.Angles
local WEISS, SCHWARZ = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
export type Stueck = Truhenkasten.Stueck
export type Lage = Truhenkasten.Lage
export type Wahl = Truhenkasten.Wahl
export type Truhe = Truhenkasten.Truhe
export type Form = Truhenkasten.Form

-- Welche Form gehört zu welcher Stufe? (Schlüssel = „modell“ in Truhen.luau)
TB.FORM = {
	gewoehnlich = require(script.Parent.Truhenform1),
	selten = require(script.Parent.Truhenform2),
	episch = require(script.Parent.Truhenform3),
	legendaer = require(script.Parent.Truhenform4),
	mythisch = require(script.Parent.Truhenform5),
} :: { [string]: Form }
-- Form zu einer Stufe (Name in Truhen.STUFEN)
function TB.form(name: string): Form return TB.FORM[Truhen.STUFEN[name].modell] end

-- ---------- Zusammensetzen ----------
function TB.bauen(name: string, wahl: Wahl): Truhe
	local st = Truhen.STUFEN[name]
	local modell = Instance.new("Model")
	modell.Name = "Truhe"
	local form = TB.form(name)
	local b = Truhenkasten.neu(modell, wahl)
	form.bauen(b, st, wahl)
	local stuecke = b.stuecke
	local teile: { BasePart }, orte: { CFrame } = {}, {}
	for i, s in stuecke do teile[i] = s.teil end
	local gelenk = CF(form.scharnier * (wahl.mass or 1))
	local zurueck = gelenk:Inverse()
	local weit = math.rad(st.deckel.winkel)
	local amDeckel: { [string]: boolean } = form.amDeckel or {}
	local hell: { [string]: number } = {}
	local t: Truhe
	t = {
		modell = modell, stuecke = stuecke, anzahl = #stuecke,
		-- Stellt die ganze Truhe hin: wurzel = Mitte des Bodens
		stell = function(wurzel: CFrame, lage: Lage?)
			local l: Lage = lage or {}
			local d = wurzel * gelenk * W(-(l.auf or 0) * weit, 0, 0) * zurueck
			local s = wurzel * (l.schloss or CF())
			local r = (l.riegel or 0) * 0.34
			local links, rechts = wurzel * CF(-r, 0, 0), wurzel * CF(r, 0, 0)
			local eigen: { [string]: CFrame } = l.eigen or {}
			for i, x in stuecke do
				local g = x.gruppe
				if g == "k" then
					orte[i] = wurzel * x.ort
				elseif g == "d" then
					orte[i] = d * x.ort
				elseif g == "s" then
					orte[i] = s * x.ort
				elseif g == "l" then
					orte[i] = links * x.ort
				elseif g == "r" then
					orte[i] = rechts * x.ort
				else
					orte[i] = (if amDeckel[g] then d else wurzel) * (eigen[g] or CF()) * x.ort
				end
			end
			if modell:IsDescendantOf(workspace) then
				workspace:BulkMoveTo(teile, orte, Enum.BulkMoveMode.FireCFrameChanged)
			else
				for i, p in teile do p.CFrame = orte[i] end
			end
		end,
		-- Alles Leuchtende heller oder dunkler: k = 0 fast aus, 1 = normal, 2 = weißglühend; farbe mischt sich mit dem Anteil misch hinein
		leuchten = function(k: number, farbe: Color3?, misch: number?)
			for _, x in stuecke do
				if x.glut <= 0 then continue end
				local f = if farbe then x.farbe:Lerp(farbe, (misch or 0) * (if x.glut > 1.1 then 1 else 0.16)) else x.farbe
				local h = (k * x.glut + (1 - x.glut) * 0.6) * (hell[x.gruppe] or 1)
				x.teil.Color = if h < 1 then SCHWARZ:Lerp(f, 0.22 + 0.78 * math.max(0, h)) else f:Lerp(WEISS, math.min(0.85, (h - 1) * 0.8))
			end
		end,
		hell = function(gruppe: string, k: number) hell[gruppe] = k end,
		-- Der Deckel steht offen: Seine Außenseite (Holz, Bänder, Krone) und die Griffe sieht niemand mehr. Weg damit, dafür ist Platz für den Fund
		entlasten = function()
			local n = 0
			for i, x in stuecke do
				if x.aussen then
					x.teil:Destroy()
				else
					n += 1
					stuecke[n], teile[n], orte[n] = x, teile[i], orte[i]
				end
			end
			for i = #stuecke, n + 1, -1 do stuecke[i], teile[i], orte[i] = nil :: any, nil :: any, nil :: any end
			t.anzahl = n
		end,
	}
	return t
end

-- Einzelne Kristalle in den Farben der Stufe (Schmuck der Truhenkammer)
function TB.kristalle(name: string, eltern: Instance, orte: { { ort: CFrame, hoch: number, dick: number } }, fein: number)
	local modell = Instance.new("Model")
	modell.Name = "Kristalle"
	local st = Truhen.STUFEN[name]
	local b = Truhenkasten.neu(modell, { fein = fein })
	for _, o in orte do b.kristall(o.hoch, o.dick, o.ort, { st.farben.licht, st.farben.tief, st.farben.tief:Lerp(SCHWARZ, 0.4), st.farben.tief }) end
	modell.Parent = eltern
end

return TB
