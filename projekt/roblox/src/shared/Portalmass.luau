--!strict
-- Portalmass: Maße der Portale, die Server (Portalbau) und Spieler (Portalriss, Portalbild) gemeinsam brauchen.
-- Achsen eines Portals: X quer, Y hoch, −Z zur Mitte der Halle. Ursprung = Mitte am Boden.
local PM = {}

-- Rand der Öffnung von unten nach oben: Höhe, links, rechts. Links und rechts springen nie auf derselben Höhe vor (sonst sähe es wie ein Tannenbaum aus)
PM.UMRISS = {
	{ 0.4, -4.6, 4.4 }, { 2.7, -6.3, 5.1 }, { 5.1, -5.5, 6.7 }, { 7.7, -7.1, 5.9 }, { 10.2, -6.2, 7.1 }, { 12.6, -6.9, 5.6 }, { 14.8, -5, 5.7 }, { 16.9, -4.3, 3.3 }, { 18.8, -1.7, 2.4 }, { 20.2, 0.5, 0.9 },
}
PM.HORIZONT = 6.8 -- hier liegt in der Welt dahinter der Horizont
PM.ZONE = 8.2 -- dieselbe Fläche wie die Abstimmung (server/Lobby.luau)

-- Feste Nummern: ein Portal je Spielart, in jeder Pause dieselben
PM.REIHE = require(script.Parent.Regeln).PORTALE :: { string }

-- Was den Riss offen hält. Links greift der große Arm, rechts der kleine: Gelenkpunkte (x, y) und Dicke (in der Ebene, in der Tiefe) …
PM.GREIFER = { { -12.6, 0.3, 5.4, 6 }, { -15.2, 8.4, 4.8, 5 }, { -13, 15.6, 4, 4.4 }, { -7.8, 20, 2.6, 3.2 } }
PM.KLAUE = { { 12.6, 0.3, 5, 5.6 }, { 15, 7, 4.2, 4.6 }, { 11.9, 12.8, 2.8, 3.4 } }
-- … und drei Bauarten. Von links nach rechts gelesen stehen nie zwei gleiche nebeneinander
PM.ART = { kl = "traeger", gg = "hydraulik", dm = "kette", rk = "traeger", tdm = "hydraulik", bz = "traeger", zm = "kette" } :: { [string]: string }
-- Lage auf einem Arm: Glied i, Anteil t (0 = unten), quer (nach außen +). Y zeigt am Glied entlang
function PM.amArm(rechts: boolean, i: number, t: number, quer: number): CFrame
	local l = if rechts then PM.KLAUE else PM.GREIFER
	local a, b = l[i], l[i + 1]
	local d = Vector3.new(b[1] - a[1], b[2] - a[2], 0).Unit
	local aus = if rechts then Vector3.new(d.Y, -d.X, 0) else Vector3.new(-d.Y, d.X, 0)
	return CFrame.fromMatrix(Vector3.new(a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, 0) + aus * quer, Vector3.new(d.Y, -d.X, 0), d)
end

-- Ein Stück Rand von Ecke i bis Ecke k. seite −1 = links, 1 = rechts. Gibt die Mitte (x, y), die Richtung nach außen (nx, ny) und die Länge zurück
function PM.stueck(seite: number, i: number, k: number): (number, number, number, number, number)
	local a, b = PM.UMRISS[i], PM.UMRISS[k]
	local c = if seite < 0 then 2 else 3
	local dx, dy = b[c] - a[c], b[1] - a[1]
	local lang = math.sqrt(dx * dx + dy * dy)
	return (a[c] + b[c]) / 2, (a[1] + b[1]) / 2, seite * dy / lang, -seite * dx / lang, lang
end

return PM
