-- ===== Gemeinsame Pause in den anderen Spielarten (siehe tests/pause.sh): Während sie läuft, ändert sich nichts =====
M.studio = true
workspace:SetAttribute("PauseStart", 3)
workspace:SetAttribute("TestModus", TEIL)
local Sp = game:GetService("Players")
workspace.CurrentCamera.ViewportSize = M.Vector2.new(1280, 720)
skript("server/Main", sv)
local Kampf, Netz, Pa, Uhr = geladen["server/Kampf"], geladen["shared/Netz"], geladen["server/Pause"], geladen["shared/Uhr"]
M.karte = function() return holen("server/Karten").ordner end
local stand: { [any]: any } = {}
local laut = 0
do
	local einer, alle = M.meta.METH.FireClient, M.meta.METH.FireAllClients
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, ...)
		if self.Name == "Stand" then stand[sp] = a end
		return einer(self, sp, a, ...)
	end
	M.meta.METH.FireAllClients = function(self: any, ...)
		if self.Name == "Effekt" then laut += 1 end
		return alle(self, ...)
	end
end
local gut, schlecht = 0, 0
local function pruefe(was: string, ok: any, mehr: any?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. was .. (if mehr ~= nil then "  (" .. tostring(mehr) .. ")" else ""))
end
local function dazu(n: string, id: number): any local sp = M.spieler(n, id, false) Sp.PlayerAdded:Fire(sp) return sp end
local A, B = dazu("Ada", 101), dazu("Bodo", 102)
local function tun(sp: any, ...: any) Netz.holen("Aktion").OnServerEvent:Fire(sp, ...) end
local n = 0
while not (stand[A] and stand[A].phase == "spiel") and n < 60 do M.lauf(1) n += 1 end
M.lauf(14) -- mitten im Gefecht
pruefe("Match läuft: " .. TEIL, stand[A] and stand[A].phase == "spiel" and stand[A].modus == TEIL and #Kampf.liste >= 4, #Kampf.liste)
tun(A, "pause", true) M.lauf(0.3) tun(B, "pause", true) M.lauf(0.6)
pruefe("Beide drücken: Pause", Pa.an() and stand[A].pause.an)
local function bildVon(): string
	local t = { stand[A].rest, stand[A].teams[1], stand[A].teams[2], stand[A].runde }
	for _, k in Kampf.liste do
		local p = if k.wurzel then k.wurzel.Position else M.Vector3.zero
		table.insert(t, string.format("%s %.2f %.2f %.2f %.1f %d %d %s", tostring(k.id), p.X, p.Y, p.Z, k.hp, k.k, k.t, tostring(k.lebt)))
	end
	return table.concat(t, "|")
end
M.lauf(1.2)
local vor, laut0 = bildVon(), laut
M.lauf(25)
pruefe("25 s Pause: Uhr, Punkte, Leben und Orte aller Kämpfer sind unverändert", bildVon() == vor)
pruefe("Kein Schuss, keine Rakete, kein Knall in dieser Zeit", laut == laut0, laut - laut0)
local rest = stand[A].rest
tun(B, "pause", true) M.lauf(4)
pruefe("Weiter: Die Uhr läuft genau dort weiter", not Pa.an() and (rest == 0 or math.abs(stand[A].rest - rest) <= 2), stand[A].rest .. " nach " .. rest)
M.lauf(8)
pruefe("Und die Bots bewegen sich wieder", bildVon() ~= vor and laut > laut0, laut - laut0)
print((if schlecht == 0 then "✓" else "✗") .. " pause (" .. TEIL .. "): " .. gut .. " gut, " .. schlecht .. " schlecht")
if schlecht > 0 then error("pause") end
