-- Prüfungen des Jump and Run in der Lobby (31.12.): Ein Läufer aus Zahlen rechnet jeden Sprung mit dem echten Tempo, der Sprunghöhe und der Schwerkraft der Lobby
-- und läuft den ganzen Weg über die echten bewegten Stationen. Der echte Server (Parcourslauf) und der echte Spieler-Teil (Parcoursbild) schauen dabei zu.
local gut, schlecht = 0, 0
local function pruefe(name: string, ok: any, zusatz: any?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "✓ " else "✗ ") .. name .. (if zusatz ~= nil then " – " .. tostring(zusatz) else ""))
end
local Vector3, CFrame, Enum = M.Vector3, M.CFrame, M.Enum
local V = Vector3.new
local P, HM, R, F = holen("shared/Parcours"), holen("shared/Hallenmass"), holen("shared/Regeln"), holen("shared/Fortschritt")
local Lob, Lauf, Spielstand, Best = holen("server/Lobby"), holen("server/Parcourslauf"), holen("server/Spielstand"), holen("server/Bestenliste")
local ST = P.STATIONEN
local C = Lob.MITTE
M.workspace.Gravity = 93.75

-- ---------- 1) Zahlen: stimmen sie mit dem Spiel überein? ----------
Lob.sofort = true
Lob.bauen()
local lobby: any = M.workspace:FindFirstChild("Lobby")
local ich = M.spieler("Tester", 1001, true)
Spielstand.laden(ich)
Lob.dazu(ich, M.Color3.new(1, 0, 0))
local hum = ich.Character:FindFirstChildOfClass("Humanoid")
do
	local quelle = 93.75
	pruefe("Tempo und Sprunghöhe der Rechnung sind die der Lobby-Figur", hum.WalkSpeed == P.TEMPO and math.abs(hum.JumpHeight - P.SPRUNG) < 1e-6 and quelle == P.SCHWERE and hum.UseJumpPower == false,
		string.format("Tempo %.1f, Sprung %.2f, flach %.1f Studs weit", hum.WalkSpeed, hum.JumpHeight, P.weite(0)))
	local je = {}
	for i = 2, #ST do je[ST[i].ab] = (je[ST[i].ab] or 0) + 1 end
	local text = {}
	for a, n in je do table.insert(text, P.ABSCHNITTE[a].n .. " " .. n) end
	pruefe("Ein langer Weg: 60 bis 90 Sprünge, 6 bis 8 Abschnitte, über 700 Studs", #ST - 1 >= 60 and #ST - 1 <= 90 and #P.ABSCHNITTE >= 6 and #P.ABSCHNITTE <= 8 and #je == #P.ABSCHNITTE and P.LANG > 700,
		string.format("%d Sprünge, %.0f Studs, von %.0f auf %.0f Studs Höhe: %s", #ST - 1, P.LANG, ST[1].y, ST[#ST].y, table.concat(text, ", ")))
end

-- ---------- 2) Jeder Sprung einzeln ----------
local function rand(s: any, t: number, dir: any): number -- vom Mittelpunkt bis zur Kante in Richtung dir
	if s.rund then return s.b / 2 end
	local d = P.lage(s, t):VectorToObjectSpace(dir)
	local ax, az = math.abs(d.X), math.abs(d.Z)
	return math.min(if ax > 1e-6 then s.b / 2 / ax else 1e9, if az > 1e-6 then s.l / 2 / az else 1e9)
end
-- Reserve eines Sprungs von a (Zeit t) nach b in Studs: Sprungweite minus Lücke von Kante zu Kante. nil: zu hoch
local function reserve(a: any, b: any, t: number): number?
	local ca = P.lage(a, t).Position
	local f = P.flugzeit(b.y - ca.Y) or 0.45
	local cb = P.lage(b, t + f).Position
	f = P.flugzeit(cb.Y - ca.Y)
	if not f then return nil end
	cb = P.lage(b, t + f).Position
	local d = V(cb.X - ca.X, 0, cb.Z - ca.Z)
	return P.TEMPO * f - (d.Magnitude - rand(a, t, d.Unit) - rand(b, t + f, d.Unit))
end
local function sprung(a: any, b: any): (number, number, number) -- beste, schlechteste Reserve, Anteil der Zeit mit mindestens 2 Studs
	local best, mies, ok = -1e9, 1e9, 0
	for k = 0, 239 do
		local t = k * 0.173
		local r = reserve(a, b, t) or -99
		best, mies = math.max(best, r), math.min(mies, r)
		if r >= 2 then ok += 1 end
	end
	return best, mies, ok / 240
end
do
	local faul, engste, wo, selten, wo2 = {}, 1e9, "", 1, ""
	local je: { [number]: number } = {}
	for i = 1, #ST - 1 do
		local best, mies, teil = sprung(ST[i], ST[i + 1])
		local fest = ST[i].bew == nil and ST[i + 1].bew == nil
		if best < 3 or teil < 0.5 or (fest and mies < 3) then table.insert(faul, i .. ":" .. string.format("%.1f", best)) end
		if best < engste then engste, wo = best, ST[i].art .. " nach " .. ST[i + 1].art .. " (" .. i .. ")" end
		if teil < selten then selten, wo2 = teil, ST[i].art .. " nach " .. ST[i + 1].art .. " (" .. i .. ")" end
		local a = ST[i + 1].ab
		je[a] = math.min(je[a] or 99, best)
	end
	pruefe("Jeder Sprung ist schaffbar: im besten Augenblick mindestens 3 Studs Reserve, und mindestens die halbe Zeit 2 Studs", #faul == 0,
		string.format("engster %.1f Studs bei %s; am seltensten offen %d %% bei %s %s", engste, wo, selten * 100, wo2, table.concat(faul, " ")))
	pruefe("Es wird schwerer: In den ersten drei Abschnitten bleibt mehr Reserve als im letzten", math.min(je[1], je[2], je[3]) > je[8] + 0.5, string.format("%.1f / %.1f / %.1f gegen %.1f Studs", je[1], je[2], je[3], je[8]))
	-- Gegenprobe: Rückt man eine Station 6 Studs weg, fällt es auf
	local weit = table.clone(ST[53])
	weit.x += 8 * math.sin(math.rad(ST[53].h))
	weit.z -= 8 * math.cos(math.rad(ST[53].h))
	pruefe("Gegenprobe: eine um 8 Studs verschobene Station wäre nicht mehr zu schaffen", (sprung(ST[52], weit)) < 3 and (sprung(ST[52], ST[53])) >= 3)
	local hoch = 0
	for i = 1, #ST - 1 do hoch = math.max(hoch, ST[i + 1].y - ST[i].y) end
	pruefe("Keine Stufe höher als 2,6 Studs (Sprunghöhe 3,85)", hoch <= 2.6, hoch)
end
-- Abkürzungen: Von keiner Station aus kommt man über einen Kontrollpunkt hinweg; einzelne Stationen zu überspringen geht nur an wenigen Stellen
do
	local ueber, einzeln = {}, 0
	for i = 1, #ST do
		for j = i + 2, #ST do
			local a, b = ST[i], ST[j]
			if V(a.x - b.x, 0, a.z - b.z).Magnitude > 40 then continue end
			local best = -99
			for k = 0, 119 do best = math.max(best, reserve(a, b, k * 0.29) or -99) end
			if best > -0.8 then
				local punkt = false
				for _, q in P.PUNKTE do if q > i and q < j then punkt = true end end
				if punkt or j - i > 2 then table.insert(ueber, i .. "-" .. j) else einzeln += 1 end
			end
		end
	end
	pruefe("Keine große Abkürzung: Niemand springt über einen Kontrollpunkt oder über zwei Stationen hinweg", #ueber == 0, einzeln .. " Stellen, an denen eine einzelne Station zu überspringen ist " .. table.concat(ueber, " "))
end

-- ---------- 3) Bewegung ohne Sprünge ----------
do
	local schlimm, wer = 0, ""
	local function punkt(c: any, s: any): any return c * V(s.b / 2, 0, -s.l / 2) end
	for _, s in ST do
		if not s.bew and not s.presse then continue end
		local T = math.abs(s.T)
		for k = 0, math.ceil(T * 2 * 120) do
			local t0, t1 = k / 120, (k + 1) / 120
			local d
			if s.presse then d = math.abs(P.stampf(s, t1) - P.stampf(s, t0)) * 0.12 -- der Schlag darf schnell sein
			elseif s.bew == "kipp" then d = (punkt(P.klappe(s, t1), s) - punkt(P.klappe(s, t0), s)).Magnitude * 0.5
			else
				d = (punkt(P.lage(s, t1), s) - punkt(P.lage(s, t0), s)).Magnitude
				if s.seil then d = math.max(d, (punkt(P.seil(s, t1), s) - punkt(P.seil(s, t0), s)).Magnitude) end
			end
			if d > schlimm then schlimm, wer = d, s.art .. " " .. s.nr end
		end
	end
	pruefe("Bewegte Teile gleiten: nie mehr als 0,12 Studs in 1/120 Sekunde, auch nicht am Ende einer Runde", schlimm <= 0.12, string.format("%.3f bei %s", schlimm, wer))
	local aus = 0
	for _, s in ST do
		if s.seil then
			for k = 0, 50 do
				local t = k * 0.21
				aus = math.max(aus, ((P.seil(s, t) * V(0, 0, 0)) - P.lage(s, t).Position).Magnitude)
			end
		end
	end
	pruefe("Seile bleiben an ihrem Container", aus < 0.02, string.format("%.4f Studs Abstand", aus))
end

-- ---------- 4) Was gebaut ist ----------
local teile, sichtbar, lichter = {}, 0, 0
local stationen = 0
for _, m in lobby:GetChildren() do
	if m.Name ~= "PcStation" then continue end
	stationen += 1
	for _, t in m:GetDescendants() do
		if t:IsA("BasePart") then table.insert(teile, t) end
		if t:IsA("Light") or t.ClassName == "PointLight" then lichter += 1 end
	end
end
local Leistung = holen("client/Leistung")
Leistung.start()
do
	local zahl = {}
	for _, st in { 3, 2, 1 } do
		Leistung.setze(4 - st)
		for _ = 1, 150 do M.game:GetService("RunService").Heartbeat:Fire(1 / 60) end
		local n = 0
		for _, t in teile do if t.Parent and t.Transparency < 1 and (t.LocalTransparencyModifier or 0) == 0 then n += 1 end end
		zahl[st] = n
	end
	pruefe("Sparsam: höchstens 900 Teile auf Hoch, 860 auf Mittel, 640 auf Niedrig, höchstens 12 Lichter", stationen == #ST and zahl[3] <= 900 and zahl[2] <= 860 and zahl[1] <= 640 and lichter <= 12, string.format("%d / %d / %d, %d Lichter", zahl[3], zahl[2], zahl[1], lichter))
	Lob.weg(ich)
	Lob.abbauen()
	Lob.bauen()
	Lob.dazu(ich, M.Color3.new(1, 0, 0))
	lobby = M.workspace:FindFirstChild("Lobby")
	Leistung.setze(2)
end
teile = {}
local tritte: { [number]: any } = {}
for _, m in lobby:GetChildren() do
	if m.Name == "PcStation" then
		for _, t in m:GetDescendants() do
			if t:IsA("BasePart") then
				table.insert(teile, t)
				if t.Name == "PcTritt" then tritte[m:GetAttribute("Nr")] = t end
			end
		end
	end
end
do
	local falsch = {}
	for i, s in ST do
		local t = tritte[i]
		if not t or not t.CanCollide or not t.Anchored then
			table.insert(falsch, i)
			continue
		end
		-- Oberseite genau in Höhe der Station (Walzen liegen auf der Seite: Ihr Maß ist je nach Lage X oder Y)
		local cf, g = t.CFrame, t.Size
		local halb = (math.abs(cf.RightVector.Y) * g.X + math.abs(cf.UpVector.Y) * g.Y + math.abs(cf.LookVector.Y) * g.Z) / 2
		local q = t.Position - C
		if math.abs(q.Y + halb - s.y) > 0.01 or V(q.X - s.x, 0, q.Z - s.z).Magnitude > 0.01 then table.insert(falsch, i) end
	end
	pruefe("Jede Station hat genau dort ihren festen Tritt, wo die Rechnung ihn erwartet", #falsch == 0, table.concat(falsch, " "))
end
-- Liegt etwas im Weg? Über jeder Station (samt ihrer Bewegung) und auf jeder Flugbahn muss Platz für eine Figur sein; geprüft gegen alles andere, was fest ist
do
	-- das Tor für private Runden baut die Halle nicht selbst: Es stand einmal mitten im Sprung von Station 5 nach 6
	holen("server/Privattor").bauen(true)
	local tor = lobby:FindFirstChild("Privattor")
	local vorTor = {}
	if tor then
		for _, t in tor:GetDescendants() do
			if not t:IsA("BasePart") or t.Name ~= "TorPult" then continue end
			for i, s in ST do if (V(s.x, 0, s.z) - V(t.Position.X - C.X, 0, t.Position.Z - C.Z)).Magnitude < math.max(s.b, s.l) / 2 + 3 and s.y < 14 then table.insert(vorTor, i) end end
		end
	end
	pruefe("Das Tor für private Runden ist da, und keine Station steht vor seinem Pult", tor ~= nil and #vorTor == 0, table.concat(vorTor, " "))
	local fest = {}
	for _, t in lobby:GetDescendants() do
		if t:IsA("BasePart") and t.CanCollide and t.Name ~= "Boden" then table.insert(fest, { t = t, inv = t.CFrame:Inverse(), h = t.Size / 2, p = t.Position, r = t.Size.Magnitude / 2 }) end
	end
	local function eng(p: any, luft: number, ohne: any): string?
		for _, f in fest do
			if (f.p - p).Magnitude > f.r + luft or ohne[f.t] then continue end
			local q = f.inv * p
			local x, y, z = math.max(0, math.abs(q.X) - f.h.X), math.max(0, math.abs(q.Y) - f.h.Y), math.max(0, math.abs(q.Z) - f.h.Z)
			if x * x + y * y + z * z < luft * luft then return f.t.Name end
		end
		return nil
	end
	local zu, n = {}, 0
	for i = 1, #ST - 1 do
		local a, b = ST[i], ST[i + 1]
		local ohne = {}
		for _, k in { i, i + 1 } do
			for _, x in fest do if x.t:IsDescendantOf(tritte[k].Parent) or (tritte[k].Parent.Name ~= "PcStation" and x.t:IsDescendantOf(tritte[k].Parent.Parent)) then ohne[x.t] = true end end
		end
		for k = 0, 20 do
			local ta = k * 0.37
			local pa, pb = P.lage(a, ta).Position, P.lage(b, ta + 0.5).Position
			local h = 0.5 * P.SCHWERE
			local v0 = math.sqrt(2 * P.SCHWERE * P.SPRUNG)
			local f = P.flugzeit(pb.Y - pa.Y)
			if not f then continue end
			for j = 0, 6 do
				local t = f * j / 6
				local ort = pa:Lerp(pb, j / 6)
				local y = pa.Y + v0 * t - h * t * t
				for _, hoch in { 1.4, 3.5 } do
					n += 1
					local wer = eng(C + V(ort.X, y + hoch, ort.Z), 1.1, ohne)
					if wer and #zu < 8 then table.insert(zu, i .. " " .. wer) end
				end
			end
		end
	end
	pruefe("Auf keiner Flugbahn stößt man sich an etwas anderem", #zu == 0, n .. " Punkte " .. table.concat(zu, ", "))
end
-- Frei bleiben: Wege vom Startplatz zu Portalen und Geräten, Rundweg, Startplatz, Kojen, Treppen
do
	local function strecke(p: any, a: any, b: any): number
		local d = b - a
		local k = math.clamp((p - a):Dot(d) / d:Dot(d), 0, 1)
		return (p - (a + d * k)).Magnitude
	end
	local ziele = {}
	for i in HM.PORTALE do
		local q = HM.PORTALE[i]
		table.insert(ziele, V(q.x, 0, q.z))
	end
	local imWeg, tiefe = {}, 1e9
	for _, t in teile do
		local p = t.Position - C
		local g = t.CFrame
		local halb = (math.abs(g.RightVector.Y) * t.Size.X + math.abs(g.UpVector.Y) * t.Size.Y + math.abs(g.LookVector.Y) * t.Size.Z) / 2
		local unten = p.Y - halb
		local breit = math.min(t.Size.Magnitude / 2, 5)
		if unten > 9 then
			tiefe = math.min(tiefe, unten)
			continue
		end
		local flach = V(p.X, 0, p.Z)
		for _, z in ziele do if strecke(flach, HM.START, z) < 4 + breit then table.insert(imWeg, t.Name .. " am Portalweg") end end
		for _, g0 in HM.KOJEN do
			if (flach - HM.ort(g0, HM.GERAET_R)).Magnitude < 9 + breit then table.insert(imWeg, t.Name .. " am Gerät") end
		end
		local r = (flach - HM.PLATZ).Magnitude
		if r < HM.BAHNEN[2] + 3 + breit then table.insert(imWeg, t.Name .. " auf dem Rundweg") end
		if (flach - HM.KOLOSS).Magnitude < HM.SOCKEL_R + breit then table.insert(imWeg, t.Name .. " am Koloss") end
		local grad, rr = HM.richtung(p.X, p.Z)
		if rr > HM.TREPPE_R - HM.TREPPE_BREIT / 2 - 2 then table.insert(imWeg, t.Name .. " an Treppe oder Gang " .. grad) end
		for _, s in HM.STATUEN do if (flach - V(s[1], 0, s[2])).Magnitude < 5 + math.min(breit, 3) then table.insert(imWeg, t.Name .. " an einem Denkmal") end end
	end
	pruefe("Portalwege, Rundweg, Geräte, Koloss, Treppen und Denkmäler bleiben frei; alles, was nicht zum Eingang gehört, hängt über 9 Studs hoch", #imWeg == 0, #imWeg .. " Dinge im Weg " .. table.concat(imWeg, ", ", 1, math.min(6, #imWeg)))
end
-- Das Schild am Eingang: vom Startplatz aus zu sehen, verdeckt kein Portal (das misst halle.sh für alle Teile)
do
	local schild: any = nil
	for _, t in teile do if t.Name == "PcSchild" and t.Position.Y < 30 then schild = t end end
	local auge = C + HM.START + V(0, 5.7, 0)
	local offen, n = 0, 0
	for _, x in { -5.5, 0, 5.5 } do
		for _, y in { -1.4, 1.4 } do
			local z = schild.CFrame * V(x, y, -0.3)
			n += 1
			local frei = true
			for _, t in lobby:GetDescendants() do
				if t:IsA("BasePart") and t.Transparency < 0.5 and t.Name ~= "Boden" and t ~= schild and (t.Position - auge).Magnitude < 90 then
					local a, b = t.CFrame:Inverse() * auge, t.CFrame:Inverse() * z
					local d, h = b - a, t.Size / 2
					local t0, t1 = 0, 1
					for _, k in { "X", "Y", "Z" } do
						local o, r, g = a[k], d[k], h[k]
						if math.abs(r) < 1e-9 then
							if math.abs(o) > g then t1 = -1 end
						else
							local u, w = (-g - o) / r, (g - o) / r
							t0, t1 = math.max(t0, math.min(u, w)), math.min(t1, math.max(u, w))
						end
					end
					if t0 <= t1 then frei = false end
				end
			end
			if frei then offen += 1 end
		end
	end
	local v = schild.CFrame.LookVector:Dot((auge - schild.Position).Unit)
	pruefe("Das Schild am Eingang sieht man vom Startplatz aus, und es zeigt zu ihm", offen == n and v > 0.8, string.format("%d von %d Punkten frei, %.0f Studs weg", offen, n, (auge - schild.Position).Magnitude))
end

-- ---------- 5) Der ganze Lauf ----------
local Bild = holen("client/Parcoursbild")
local gemeldet: { string } = {}
do
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, ...)
		if self.Name == "Meldung" then table.insert(gemeldet, sp.Name .. ": " .. tostring(a)) end
		return alt(self, sp, a, ...)
	end
end
holen("shared/Netz")
M.game:GetService("ReplicatedStorage")
Bild.start({ menuOffen = false, eingabe = function() return "tastatur" end })
Lauf.start()
M.game:GetService("ReplicatedStorage")
holen("shared/Netz").holen("Aktion").OnServerEvent:Connect(function(sp: any, was: any, a: any) if was == "pc" then Lauf.wunsch(sp, a) end end)

local function wurzel(): any return ich.Character.PrimaryPart end
local function fuss(): any return wurzel().Position - C - V(0, P.WURZEL, 0) end
local function luft(an: boolean) hum = ich.Character:FindFirstChildOfClass("Humanoid"); hum._p._luftBis = if an then 1e12 else 0 end
-- Was in Roblox der Boden tut: Ein Tritt mit Geschwindigkeit trägt den, der darauf steht, wie ein Förderband (in Studio nachgemessen)
local TRAGEN = true
local function tragen(dt: number)
	local w = ich.Character and ich.Character.PrimaryPart
	if not w or not TRAGEN or (hum and (hum._p._luftBis or 0) > 0) then return end
	local jetzt = M.workspace:GetServerTimeNow()
	local f = w.Position - C - V(0, P.WURZEL, 0)
	for _, d in Bild.dinge do
		local s, p = d.s, d.tritt
		if not s.bew or s.bew == "kipp" or not p or not Bild.steht(s, P.lage(s, jetzt - dt), f) then continue end
		local q = w.Position - p.Position
		local v = p.AssemblyLinearVelocity + p.AssemblyAngularVelocity:Cross(V(q.X, 0, q.Z))
		local neu = w.Position + v * dt
		w.CFrame = CFrame.new(neu.X, P.lage(s, jetzt).Position.Y + C.Y + P.WURZEL, neu.Z) * w.CFrame.Rotation
		return
	end
end
-- Zeit vergehen lassen, wie es Roblox tut: zuerst der Rechner des Spielers, danach der Server
local function warte(sek: number)
	for _ = 1, math.max(1, math.floor(sek / 0.03 + 0.5)) do
		local w = ich.Character and ich.Character.PrimaryPart
		if w then M.workspace.CurrentCamera.CFrame = CFrame.new(w.Position + V(0, 5, 13)) end -- die Kamera folgt der Figur
		M.lauf(0.03)
		tragen(0.03)
		M.game:GetService("RunService").Heartbeat:Fire(0.03)
	end
end
local function hin(p: any) wurzel().CFrame = CFrame.new(C + p + V(0, P.WURZEL, 0)) end
local function uhr(): number return M.workspace:GetServerTimeNow() end
local TAKT = 0.03

-- Ein geübter Läufer: Er schaut 0,25 Sekunden, geht zur Kante, wartet auf den richtigen Augenblick und springt. Zwischen den Bildern rechnet er seine Bahn selbst;
-- mitgenommen wird er vom echten Spieler-Teil. bis = Nummer der letzten Station. Gibt true zurück, wenn er ankam
local grund = ""
local function laeufer(von: number, bis: number, zoegern: number, jeBild: ((number) -> ())?): boolean
	local i = von
	luft(false)
	while i < bis do
		local a, b = ST[i], ST[i + 1]
		local seit = uhr()
		local los = false
		local stau = 0
		-- am Boden: zur Absprungstelle gehen und den Augenblick abwarten
		while not los do
			warte(TAKT)
			if jeBild then jeBild(i) end
			local t = uhr()
			stau += TAKT
			if stau > 25 then grund = "kein Absprung von " .. i; return false end
			local p = fuss()
			if a.bew == "kipp" and not select(2, P.kipp(a, t)) then grund = "mit dem Blech " .. i .. " gefallen"; return false end
			local ca, cb = P.lage(a, t), P.lage(b, t + 0.5)
			local d = V(cb.Position.X - ca.Position.X, 0, cb.Position.Z - ca.Position.Z).Unit
			local ab = ca.Position + d * (rand(a, t, d) - 0.9) -- 0,9 vor der Kante
			local weg = V(ab.X - p.X, 0, ab.Z - p.Z)
			local band = if a.band then ca.LookVector * a.band elseif a.quer then ca.RightVector * a.quer else Vector3.zero
			local schritt = math.min(weg.Magnitude, P.TEMPO * TAKT)
			local neu = p + (if weg.Magnitude > 1e-3 then weg.Unit * schritt else Vector3.zero) + band * TAKT * 0.0
			hin(V(neu.X, ca.Position.Y + (if a.bew == "kreis" then 0 else 0), neu.Z))
			if weg.Magnitude > 1 or t - seit < zoegern then continue end
			-- Reicht der Sprung jetzt, mit 1,2 Studs Reserve? Und ist drüben alles ruhig?
			local r = reserve(a, b, t)
			if not r or r < 1.2 + 0.9 then continue end
			local f = P.flugzeit(P.lage(b, t + 0.5).Position.Y - ca.Position.Y) or 0.5
			if b.bew == "kipp" then
				local gutBis = true
				for k = 0, 12 do if not select(2, P.kipp(b, t + f + k * 0.1)) then gutBis = false end end
				if not gutBis then continue end
			end
			if b.presse then
				local ruhig = true
				for k = 0, 12 do if P.quetscht(b, t + f - 0.1 + k * 0.1) then ruhig = false end end
				if not ruhig then continue end
			end
			los = true
		end
		-- in der Luft: mit vollem Tempo auf die Mitte der nächsten Station zu, höchstens so weit, wie man fliegt
		luft(true)
		local p = fuss()
		local y, vy, t0 = p.Y, math.sqrt(2 * P.SCHWERE * P.SPRUNG), uhr()
		while true do
			warte(TAKT)
			if jeBild then jeBild(i) end
			vy -= P.SCHWERE * TAKT
			y += vy * TAKT + 0.5 * P.SCHWERE * TAKT * TAKT
			local c = P.lage(b, uhr())
			local rest = V(c.Position.X - p.X, 0, c.Position.Z - p.Z)
			p += (if rest.Magnitude > 1e-3 then rest.Unit else Vector3.zero) * math.min(rest.Magnitude, P.TEMPO * TAKT)
			if vy < 0 and y <= c.Position.Y then
				if not Bild.steht(b, c, V(p.X, c.Position.Y, p.Z)) then grund = "Sprung " .. i .. " zu kurz"; return false end
				hin(V(p.X, c.Position.Y, p.Z))
				break
			end
			if uhr() - t0 > 1.2 then grund = "Sprung " .. i .. " daneben"; return false end
			hin(V(p.X, y, p.Z))
		end
		luft(false)
		i += 1
	end
	return true
end
local function attr(n: string): any return ich:GetAttribute(n) end
local function anStart()
	luft(false)
	hin(V(ST[1].x, ST[1].y, ST[1].z))
	warte(0.3)
end
Leistung.setze(1)
local p0 = Spielstand.von(ich)
p0.coins = 1000
for _, a in F.ALLE_ERFOLGE do if a.k ~= "parcours" then p0.ach[a.id] = true end end -- nur der Parcours soll zahlen
local bestZeit = 0
do
	anStart()
	local punkte, gesehen = {}, 0
	local coins = p0.coins
	local t0 = uhr()
	local da = laeufer(1, #ST, 0.25, function(i: number)
		local q = attr("PcPunkt")
		if q and q ~= gesehen then
			gesehen = q
			table.insert(punkte, q .. "@" .. i)
		end
	end)
	warte(0.5)
	local ms = attr("PcZeit")
	bestZeit = ms or 0
	pruefe("Ein Läufer aus Zahlen schafft den ganzen Weg über die bewegten Stationen, ohne einmal zu fallen", da and Bild.zurueckGestellt == 0, if da then string.format("%.1f Sekunden ohne Fehler", uhr() - t0) else grund)
	pruefe("Der Server zählt alle Kontrollpunkte der Reihe nach und misst dieselbe Zeit", #punkte == P.ENDE - 1 and ms ~= nil and math.abs(ms / 1000 - (uhr() - t0 - 0.5)) < 0.8, table.concat(punkte, " ") .. "  → " .. P.zeit(ms or 0))
	pruefe("Erster Durchlauf: 300 Coins und der Erfolg „Dachläufer“, Bestzeit und Tageszeit stehen im Spielstand", p0.coins == coins + P.ERSTES and p0.ach.parcours_1 == true and p0.pc.b == ms and p0.pc.h == ms and p0.pc.t == R.tagNr(M.os.time()), (p0.coins - coins) .. " Coins")
	local z = Bild.zustand()
	pruefe("Am Ziel zeigt die Tafel die Zeit und den Knopf zum Eingang", z == "ziel" and ich.PlayerGui.Parcours.ParcoursTafel.Visible == true and ich.PlayerGui.Parcours.ParcoursTafel.Zeit.Text == P.zeit(ms), z)
	local l = Best.liste("parcours")
	pruefe("Die Tafel am Eingang nennt den Lauf von heute", #l == 1 and l[1].id == 1001 and P.rangZeit(R.tagNr(M.os.time()), l[1].wert) == ms, #l .. " Zeilen")
	Bild.rechts()
	warte(0.2)
	pruefe("„Zum Eingang“ stellt ihn vor das Tor", (fuss() - Lauf.TOR).Magnitude < 1 and Bild.zustand() == nil, string.format("%.1f / %.1f / %.1f", fuss().X, fuss().Y, fuss().Z))
end
-- Zweiter Lauf am selben Tag: nichts; am nächsten Tag einmal die kleine Belohnung
do
	local function nochmal(ms: number): any return Spielstand.parcours(ich, ms) end
	local c0 = p0.coins
	local a = nochmal(bestZeit + 5000)
	local c1 = p0.coins
	p0.pc.l -= 1 -- als wäre die letzte Belohnung von gestern
	local b = nochmal(bestZeit + 7000)
	local c = nochmal(bestZeit - 1000)
	pruefe("Danach höchstens eine kleine Belohnung am Tag; die Bestzeit wird nur besser", c1 == c0 and a.coins == 0 and b.coins == P.TAEGLICH and c.coins == 0 and p0.coins == c0 + P.TAEGLICH and p0.pc.b == bestZeit - 1000 and a.best == false and c.best == true, p0.coins - c0)
	local nurZahlen = true
	for _, k in { "gems", "xp" } do if p0[k] ~= 0 then nurZahlen = false end end
	pruefe("Es gibt nur Coins: keine Juwelen, keine XP, keine Waffen", nurZahlen and #M.verboten == 0)
	p0.pc.b, p0.pc.h = bestZeit, bestZeit
end

-- ---------- 6) Fallen, Quetschen, Mitfahren ----------
local function lauf2(): boolean -- frisch bis zum ersten Kontrollpunkt (Punkt 2)
	anStart()
	return laeufer(1, P.PUNKTE[2], 0.1)
end
do
	local da = lauf2()
	local n = Bild.zurueckGestellt
	da = da and laeufer(P.PUNKTE[2], P.PUNKTE[2] + 2, 0.1)
	-- hinunterfallen lassen
	local y, vy, seit = fuss().Y, 0, uhr()
	luft(true)
	local ort = fuss() + V(8, 0, 0)
	while Bild.zurueckGestellt == n and uhr() - seit < 3 do
		vy -= P.SCHWERE * TAKT
		y += vy * TAKT
		hin(V(ort.X, math.max(0, y), ort.Z))
		warte(TAKT)
	end
	luft(false)
	local dauer = uhr() - seit
	local s = ST[P.PUNKTE[2]]
	pruefe("Wer fällt, steht nach weniger als einer Sekunde wieder am letzten Kontrollpunkt, ohne Tod und ohne Umweg über den Server", da and Bild.zurueckGestellt == n + 1 and dauer < 1 and (fuss() - V(s.x, s.y, s.z)).Magnitude < 1 and hum.Health > 0, string.format("%.2f Sekunden, %s", dauer, grund))
	warte(0.5)
	pruefe("Der Lauf geht dabei weiter: Zeit läuft, Kontrollpunkt bleibt, der Server hält es nicht für Schummeln", attr("PcPunkt") == 2 and Lauf.laeufe[ich] ~= nil and (fuss() - V(s.x, s.y, s.z)).Magnitude < 1)
	-- Fällt er, ohne dass sein Rechner ihn zurückstellt (kaputt oder verändert), tut es der Server
	local echt = Bild.zumPunkt
	Bild.zumPunkt = function() end
	local f = ich:GetAttribute("PcPunkt")
	hin(V(s.x + 14, 0, s.z))
	warte(2.2)
	Bild.zumPunkt = echt
	pruefe("Bleibt der Rechner des Spielers stumm, stellt der Server ihn zurück", f == 2 and (fuss() - V(s.x, s.y, s.z)).Magnitude < 1.5, string.format("%.1f / %.1f / %.1f", fuss().X, fuss().Y, fuss().Z))
end
do -- (ohne Lauf, sonst stellte ihn der Server zurück) Mitfahren: auf einem Zahnrad, einem Haken, einer Laufkatze, einem Schaufelrad stehen bleiben
	Lauf.wunsch(ich, "ab")
	local weg, wer = 0, ""
	local arten, plaetze, container = {}, {}, nil
	for i, s in ST do
		if s.bew and s.bew ~= "kipp" and not arten[s.art] then
			arten[s.art] = true
			table.insert(plaetze, i)
			if s.art == "container" then container = s end
		end
	end
	for _, i in plaetze do
		local s = ST[i]
		local c = P.lage(s, uhr())
		local ab = V(s.b * 0.25, 0, s.l * 0.2)
		wurzel().CFrame = CFrame.new(C) * c * CFrame.new(ab + V(0, P.WURZEL, 0))
		warte(0.06)
		local q0 = P.lage(s, uhr()):PointToObjectSpace(fuss())
		warte(6)
		local q = P.lage(s, uhr()):PointToObjectSpace(fuss())
		if (q - q0).Magnitude > weg then weg, wer = (q - q0).Magnitude, s.art .. " " .. i end
	end
	pruefe("Mitgenommen: Wer auf Rad, Schaufel, Container, Haken, Laufkatze und Lüfter stehen bleibt, steht nach sechs Sekunden noch an derselben Stelle darauf", weg < 0.6, string.format("%.3f Studs verrutscht (%s)", weg, wer))
	-- Der Spieler-Teil darf die Figur nicht selbst verschieben, sonst kann sie in echtem Roblox nicht mehr laufen
	TRAGEN = false
	local selbst = 0
	for _, i in plaetze do
		wurzel().CFrame = CFrame.new(C) * P.lage(ST[i], uhr()) * CFrame.new(0, P.WURZEL, 0)
		local vor = wurzel().Position
		warte(0.09)
		selbst = math.max(selbst, (wurzel().Position - vor).Magnitude)
	end
	TRAGEN = true
	pruefe("Getragen wird nur über das Tempo des Tritts: Das Spiel schreibt nie selbst an den Ort der Figur, sonst könnte sie dort nicht loslaufen", selbst < 1e-6, selbst)
	-- Gegenprobe: ohne den Spieler-Teil bliebe er in der Luft stehen
	local s: any = container
	pruefe("Gegenprobe: Ohne das Mitnehmen wäre er vom Container gerutscht", (P.lage(s, 0).Position - P.lage(s, s.T / 4).Position).Magnitude > 2)
end
do -- Stampfer: Wer darunter bleibt, steht wieder am Kontrollpunkt
	local s: any = nil
	for _, x in ST do if x.presse and not s then s = x end end
	local punkt = 3
	Lauf.laeufe[ich] = { start = uhr() - 60, ist = s.nr, punkt = punkt, punktZeit = uhr(), zeit = uhr(), letzt = V(s.x, s.y, s.z), guthaben = 44 }
	ich:SetAttribute("PcPunkt", punkt)
	ich:SetAttribute("PcStart", uhr() - 60)
	hin(V(s.x, s.y, s.z))
	local n, seit = Bild.zurueckGestellt, uhr()
	while Bild.zurueckGestellt == n and uhr() - seit < 6 do warte(TAKT) end
	local q = ST[P.PUNKTE[punkt]]
	pruefe("Unter dem Stampfer: Man wird zum Kontrollpunkt zurückgestellt, nie eingeklemmt", Bild.zurueckGestellt == n + 1 and (fuss() - V(q.x, q.y, q.z)).Magnitude < 1, string.format("nach %.1f Sekunden", uhr() - seit))
end

-- ---------- 7) Schummeln ----------
do
	Lauf.wunsch(ich, "ab")
	warte(0.2)
	local vorher = p0.st.parcours
	lauf2()
	warte(0.3)
	-- mitten im Lauf ans Ziel teleportiert
	local z = ST[#ST]
	hin(V(z.x, z.y, z.z))
	warte(0.15)
	local s = ST[P.PUNKTE[2]]
	pruefe("Teleport ins Ziel: zählt nicht, er steht wieder am Kontrollpunkt", p0.st.parcours == vorher and attr("PcPunkt") == 2 and (fuss() - V(s.x, s.y, s.z)).Magnitude < 1.5, string.format("%.1f / %.1f / %.1f", fuss().X, fuss().Y, fuss().Z))
	-- Station für Station teleportiert, zwanzig in der Sekunde
	Lauf.wunsch(ich, "ab")
	warte(0.2)
	anStart()
	for i = 2, #ST do
		hin(P.lage(ST[i], uhr()).Position)
		warte(0.06)
	end
	warte(0.3)
	pruefe("Von Station zu Station geblitzt: zählt nicht", p0.st.parcours == vorher and (attr("PcPunkt") or 1) <= 2, "Kontrollpunkt " .. tostring(attr("PcPunkt")))
	-- einen Kontrollpunkt auslassen
	Lauf.wunsch(ich, "ab")
	Lauf.wunsch(ich, "weg")
	warte(0.2)
	local da = lauf2()
	local a, b = P.PUNKTE[2], P.PUNKTE[4]
	for i = a + 1, b do -- zu Fuß möglich langsam, aber am dritten Kontrollpunkt vorbei
		if i ~= P.PUNKTE[3] then
			local von, nach = fuss(), P.lage(ST[i], uhr()).Position
			local n = math.ceil((nach - von).Magnitude / 1.2)
			for k = 1, n do
				luft(true)
				local w = von:Lerp(nach, k / n)
				if i == P.PUNKTE[3] + 1 then w += V(0, 9 * math.sin(math.pi * k / n), 0) + V(0, 0, 14 * math.sin(math.pi * k / n)) end
				hin(w)
				warte(0.06)
			end
			luft(false)
			warte(0.3)
		end
	end
	pruefe("Ein ausgelassener Kontrollpunkt: Weiter hinten zählt keiner mehr", da and (attr("PcPunkt") or 0) == 2, "Kontrollpunkt " .. tostring(attr("PcPunkt")))
	pruefe("Fliegen vom Eingang aus startet keinen Lauf ohne Startplatte", (function()
		Lauf.wunsch(ich, "ab")
		warte(7)
		hin(V(ST[2].x, ST[2].y, ST[2].z))
		warte(0.3)
		return attr("PcPunkt") == nil
	end)())
	-- Gegenprobe: derselbe Weg mit allen Kontrollpunkten zählt sehr wohl (oben im ganzen Lauf gesehen)
	pruefe("Gegenprobe: Der ehrliche Lauf hat gezählt", vorher >= 1)
end

-- ---------- 8) Matchstart, Umziehen, Abbrechen ----------
do
	local da = lauf2()
	warte(0.3)
	-- neuer Skin: dieselbe Stelle, neue Figur
	Lob.umziehen(ich, M.Color3.new(0, 1, 0))
	warte(0.5)
	pruefe("Neuer Skin mitten im Lauf: Er geht weiter", da and attr("PcPunkt") == 2 and Lauf.laeufe[ich] ~= nil)
	local vorStart = uhr() - attr("PcStart")
	-- Das Match beginnt: Die Figur verschwindet, die Halle auch
	Lob.weg(ich)
	Lob.abbauen()
	ich.Character = nil
	warte(3)
	pruefe("Matchstart: Der Lauf hängt nicht nach, Anzeige weg, Kontrollpunkt gemerkt", Lauf.laeufe[ich] == nil and attr("PcStart") == nil and attr("PcMerk") == 2 and ich.PlayerGui.Parcours.ParcoursTafel.Visible == false and next(Bild.dinge) == nil)
	warte(20)
	Lob.bauen()
	Lob.dazu(ich, M.Color3.new(1, 0, 0))
	warte(0.4)
	pruefe("Nach dem Match bietet die Tafel das Weiterlaufen an", Bild.zustand() == "pause" and ich.PlayerGui.Parcours.ParcoursTafel.Visible == true, Bild.zustand())
	Bild.links()
	warte(0.4)
	local s = ST[P.PUNKTE[2]]
	local zeit = uhr() - (attr("PcStart") or 0)
	pruefe("Weiterlaufen: am Kontrollpunkt, die Zeit läuft dort weiter, wo sie war (das Match zählt nicht mit)", attr("PcPunkt") == 2 and (fuss() - V(s.x, s.y, s.z)).Magnitude < 1.5 and zeit > vorStart and zeit < vorStart + 1.5, string.format("%.1f → %.1f Sekunden", vorStart, zeit))
	Bild.rechts()
	warte(0.3)
	pruefe("Abbrechen: vor dem Tor, keine Anzeige, nichts gemerkt", (fuss() - Lauf.TOR).Magnitude < 1 and attr("PcStart") == nil and attr("PcMerk") == nil and Bild.zustand() == nil)
	-- vom ersten Tritt wieder hinunter und weggehen: Der Lauf endet von selbst
	anStart()
	laeufer(1, 2, 0)
	warte(0.2)
	local lief = attr("PcStart") ~= nil
	hin(V(30, 0, 20))
	warte(2.5)
	pruefe("Wer am Anfang einfach weggeht, läuft nicht weiter mit der Uhr herum", lief and attr("PcStart") == nil)
	M.game:GetService("Players").PlayerRemoving:Fire(ich)
	pruefe("Beim Gehen bleibt nichts zurück", Lauf.laeufe[ich] == nil and Lauf.gemerkt[ich] == nil)
end

-- ---------- 9) Zeiten und Zahlen ----------
do
	local tag = R.tagNr(M.os.time())
	pruefe("Rangliste: kürzere Zeit steht höher, gestern zählt heute nicht", P.rangWert(tag, 90000) > P.rangWert(tag, 90001) and P.rangZeit(tag, P.rangWert(tag, 90000)) == 90000 and P.rangZeit(tag, P.rangWert(tag - 1, 50000)) == nil and P.rangWert(tag, 90000) < 2 ^ 53)
	pruefe("Zeit als Text", P.zeit(161349) == "2:41,3" and P.zeit(5040) == "0:05,0" and P.zeit(0) == "0:00,0", P.zeit(161349))
	local anderer = M.spieler("Kaputt", 1002)
	M.lager["u1002"] = { v = 1, coins = 700, st = { kills = 3 }, pc = { b = 0 / 0, t = 1e12, h = -5, l = "x" } }
	Spielstand.laden(anderer)
	local q = Spielstand.von(anderer)
	M.lager["u1003"] = { v = 1, coins = 800, st = { kills = 3 } }
	local dritter = M.spieler("Alt", 1003)
	Spielstand.laden(dritter)
	local r = Spielstand.von(dritter)
	pruefe("Unsinn im Spielstand wird ausgeräumt, ein alter Stand ohne das Feld lädt weiter", q ~= nil and q.coins == 700 and r.coins == 800 and r.pc.b == 0 and r.pc.l == -1 and r.st.parcours == 0 and q.pc.b == 0 and q.pc.h == 0 and q.pc.t == -1 and q.pc.l == -1 and type(q.st.parcours) == "number", q and q.coins)
	pruefe("Der Erfolg zahlt denselben Betrag, der in den Regeln des Parcours steht", F.ERFOLG_STUFEN.parcours[1].c == P.ERSTES and F.ERFOLG_STUFEN.parcours[1].g == 0)
end
pruefe("Nichts, was echtes Roblox ablehnen würde, und keine Fehler", #M.verboten == 0 and #M.fehler == 0, tostring(M.verboten[1] or M.fehler[1] or ""))
print(string.format("Parcours: %d gut, %d schlecht", gut, schlecht))
if schlecht > 0 then error("Parcours-Prüfungen fehlgeschlagen", 0) end
