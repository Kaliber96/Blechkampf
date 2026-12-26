--!strict
-- Kleine Helfer für die Bewegungen der Bosse (Bossregung1 bis 3)
local FX = require(script.Parent.Bosseffekt)

local H = {}
function H.A(x: number, y: number, z: number): CFrame return CFrame.Angles(x, y, z) end
function H.L(x: number, y: number, z: number): CFrame return CFrame.new(x, y, z) end
function H.klemm(x: number, a: number, b: number): number return math.clamp(x, a, b) end
-- steigt weich von 0 auf 1 zwischen a und b
function H.rampe(x: number, a: number, b: number): number return FX.weich(math.clamp((x - a) / (b - a), 0, 1)) end
function H.raus(u: number): number return 1 - (1 - u) ^ 3 end
function H.zufall(a: number, b: number): number return a + (b - a) * math.random() end
-- Kopie der Tat, damit die Abfragen kurz bleiben
function H.tat(b: any): (string, string?, number, number)
	local art, u, s = b:lage()
	return if art then b.akt.tat else "", art, u, s
end
-- wie oft etwas nebenher sprüht (unabhängig von der Bildrate)
function H.takt(b: any, name: string, jeSek: number): boolean return math.random() < jeSek * b.dt end
-- Zerfall: Diese Gelenke fliegen auseinander
function H.zerfall(b: any, namen: { string }, weit: number, hoch: number)
	for _, n in namen do b:los(n, Vector3.new(H.zufall(-weit, weit), H.zufall(hoch * 0.4, hoch), H.zufall(-weit, weit)), Vector3.new(H.zufall(-4, 4), H.zufall(-3, 3), H.zufall(-4, 4)), 0.7) end
end

return H
