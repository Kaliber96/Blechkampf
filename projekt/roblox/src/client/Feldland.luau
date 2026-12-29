--!strict
-- Feldland (29.12.): die Landschaft rund um das Raketenfeld. Nimmt das Wüstengelände (Gelaende.luau) und macht echte Felsen daraus: Tafelberge mit
-- Gesteinsbändern und Rinnen, am Fuß Schutthänge, dahinter ein zackiger Höhenzug. Wo auf den Wüstenkarten die Pyramiden stehen, steht hier Fels.
-- Kein eigener Zufall, nur festes Rauschen: alle sehen dieselben Berge. Vor der Mauer bleibt es flach, dort schaut nichts herein.
local Gelaende = require(script.Parent.Gelaende)

local L = {}
local noise, abs, max, clamp = math.noise, math.abs, math.max, math.clamp
local weich, rausch, grat = Gelaende.weich, Gelaende.rausch, Gelaende.grat
local M = Enum.Material
local c = Color3.fromRGB

L.FARBEN = { [M.Sand] = c(196, 164, 118), [M.Sandstone] = c(160, 112, 82), [M.Limestone] = c(196, 158, 120), [M.Rock] = c(112, 88, 72), [M.Ground] = c(158, 126, 92) } :: { [Enum.Material]: Color3 }

function L.machen(land: Gelaende.Land)
	land.frei = {} -- keine Pyramiden, also keine Plätze davor
	land.farben = L.FARBEN
	land.hoehe = function(x: number, z: number, d: number): number
		-- vorn: flache Kiesebene mit Bodenwellen
		local eben = 1.6 * rausch(x, z, 1 / 26, 2, 1) + weich(14, 70, d) * (4 + 13 * max(0, 1 - abs(noise(x / 88, z / 140, 4)) * 2.1) ^ 1.5)
		-- Tafelberge: drei Stufen; Rinnen fressen sich in die Wände
		local rinne = 0.055 * grat(x, z, 1 / 34, 2, 5) + 0.03 * noise(x / 13, z / 13, 3)
		local k = noise(x / 128 + 0.32 * noise(x / 34, z / 34, 7), z / 128, 11.5) + 0.06 - rinne
		local fern = weich(80, 135, d)
		local stufe = weich(0.09, 0.13, k) * 0.44 + weich(0.17, 0.205, k) * 0.34 + weich(0.26, 0.29, k) * 0.22
		-- Schutt am Fuß: ein flacher, unruhiger Hang vor jeder Wand
		local schutt = weich(-0.08, 0.1, k) * (17 + 7 * noise(x / 9, z / 9, 8) + 5 * noise(x / 21, z / 21, 2))
		local krone = stufe * (74 + 46 * weich(170, 360, d) + 9 * noise(x / 19, z / 19, 6))
		-- ganz hinten ein zackiger Höhenzug
		local zug = weich(225, 330, d) * (grat(x + 18 * noise(x / 60, z / 60, 3), z, 1 / 190, 4, 4) * 118 + 6) * clamp(0.7 + noise(x / 260, z / 260, 5), 0.25, 1.15)
		return max(eben * (1 - 0.7 * stufe) + fern * (schutt + krone), eben + zug) - 1.6 - weich(370, 430, d) * 240
	end
	land.stoff = function(h: number, steil: number, x: number, z: number, d: number): Enum.Material
		local w = noise(x / 15, z / 15, 1) * 0.35
		if steil > 0.95 + w then return M.Sandstone end
		if steil > 0.42 + w and h > 5 and d > 60 then return M.Ground end -- Geröll
		if h > 30 then return if noise(x / 23, z / 23, 9) > 0 then M.Ground else M.Rock end -- oben kahl
		return if noise(x / 37, z / 37, 12) > 0.22 then M.Ground else M.Sand
	end
	land.schicht = function(y: number, st: Enum.Material, x: number, z: number): Enum.Material
		if st ~= M.Sandstone then return st end
		local b = (y + 0.06 * x + 4 * noise(x / 46, z / 46, 5)) % 34
		return if b < 6 then M.Limestone elseif b > 16 and b < 21 then M.Rock elseif b > 27 and b < 31 then M.Limestone else M.Sandstone
	end
end

return L
