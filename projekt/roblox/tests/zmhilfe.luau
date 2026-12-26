-- ===== Gemeinsamer Anfang von tests/zmkauf und tests/granaten: ein Zombie-Match auf der Karte „Sperrwerk“, in dem keine Welle dazwischenkommt =====
M.studio = true
workspace:SetAttribute("PauseStart", 3)
workspace:SetAttribute("TestModus", "zm")
local Sp = game:GetService("Players")
local V3 = M.Vector3
local D, R, L = holen("shared/Daten"), holen("shared/Regeln"), holen("shared/ZmLaden")
local W, ZK, Mo = holen("shared/ZmWaren"), holen("shared/ZmKarte"), holen("shared/ZmMoebel")
workspace.CurrentCamera.ViewportSize = M.Vector2.new(1280, 720)
local ZZ: any = nil
local Zm = holen("server/Zombies")
do
	local alt = Zm.einrichten
	Zm.einrichten = function(o: any)
		ZZ = o.Z
		return alt(o)
	end
end
local Karten, ZB, ZW = holen("server/Karten"), holen("server/ZmBau"), holen("server/ZmWege")
skript("server/Main", sv)
local Kampf, Netz, Wel = geladen["server/Kampf"], geladen["shared/Netz"], holen("server/Wellen")
local Zk, Gr = geladen["server/ZmKauf"], geladen["server/Granaten"]
Kampf.SCHUTZ.an = false -- die Prüfung setzt Figuren um; der Schummel-Schutz hat eigene Reihen
M.karte = function() return Karten.ordner end
local Aktion = Netz.holen("Aktion")
local function tun(sp: any, ...: any) Aktion.OnServerEvent:Fire(sp, ...) end
local effekte: { any } = {}
local meldungen: { [any]: { string } } = {}
local stand: { [any]: any } = {}
do
	local alle, einer = M.meta.METH.FireAllClients, M.meta.METH.FireClient
	M.meta.METH.FireAllClients = function(self: any, a: any, b: any, ...)
		if self.Name == "Effekt" then table.insert(effekte, { a = a, b = b }) end
		return alle(self, a, b, ...)
	end
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, b: any, ...)
		if self.Name == "Meldung" then
			meldungen[sp] = meldungen[sp] or {}
			table.insert(meldungen[sp], tostring(a))
		elseif self.Name == "Effekt" then
			table.insert(effekte, { a = a, b = b, sp = sp })
		elseif self.Name == "Stand" then
			stand[sp] = a
		end
		return einer(self, sp, a, b, ...)
	end
end
local function effekt(art: string): any -- der letzte dieser Art
	for i = #effekte, 1, -1 do if effekte[i].a == art then return effekte[i].b or true end end
	return nil
end
local function letzte(sp: any): string return (meldungen[sp] or {})[#(meldungen[sp] or {})] or "" end
local function dazu(name: string, id: number): any
	local sp = M.spieler(name, id, M.mitBild == true and id == 101)
	Sp.PlayerAdded:Fire(sp)
	return sp
end
local A, B, C = dazu("Ada", 101), dazu("Bodo", 102), dazu("Cleo", 103)
M.lauf(12)
local gut, schlecht = 0, 0
local function pruefe(was: string, ok: any, mehr: any?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. was .. (if mehr ~= nil and mehr ~= "" then "  (" .. tostring(mehr) .. ")" else ""))
end
local function ruhe() -- zwischen zwei Wellen, und die nächste kommt nicht
	Zm.zustand.laeuft = false
	ZZ.zmPause, ZZ.zmOffen = M.jetzt() + 1e6, 0
end
local function kampf(sp: any): any return Kampf.von(sp) end
local function steh(sp: any, pos: any) -- pos = Boden
	local k = kampf(sp)
	k.wurzel.CFrame = M.CFrame.new(pos + V3.new(0, 2.35, 0))
	k.wurzel.AssemblyLinearVelocity = V3.new(0, 0, 0)
end
local function platz(art: string, ware: string?): any
	for _, p in Zk.zustand.plaetze do
		if p.art == art and (not ware or p.ware == ware) then return p end
	end
	return nil
end
local function zombie(pos: any, art: any?): any -- pos = Boden
	local z = Zm.dazu(art or 1, pos + V3.new(0, 2.4, 0))
	z.hum.WalkSpeed = 0
	return z
end
local function weg() for _, z in table.clone(Kampf.liste) do if z.zombie then Kampf.entfernen(z) end end end
