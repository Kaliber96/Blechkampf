-- ===== Zombies: Funde aus dem echten Studio (siehe tests/zmstudio.sh) =====
ruhe()
Karten.takt()
-- ---------- 1) Springen ----------
do
	local function probe(pos: any, wunsch: any, zombie: boolean): number
		local sprung = 0
		local hum = setmetatable({}, { __newindex = function(_, n, w) if n == "Jump" and w then sprung += 1 end end, __index = { Move = function() end } })
		local k = { hum = hum, wurzel = { Position = pos }, zombie = zombie, ki = { seite = 1 } }
		for _ = 1, 50 do
			Kampf.steuern(k, wunsch)
			M.lauf(0.1)
		end
		return sprung
	end
	local Welt = workspace
	local function wand(p: any, r: any): boolean return Welt:Raycast(p + V3.new(0, -1.2, 0), r, Karten.strahlKarte()) ~= nil end
	-- eine Stelle, an der 6 Studs rundum nichts steht
	local frei = V3.new(0, 2.35, 0)
	for i = 0, 440 do
		local q = V3.new((i % 21) * 2 - 20, 2.35, math.floor(i / 21) * 2 - 20)
		local ok = true
		for w = 0, 15 do if wand(q, V3.new(math.cos(w * math.pi / 8), 0, math.sin(w * math.pi / 8)) * 6) then ok = false break end end
		if ok then frei = q break end
	end
	-- rundum eingemauert, aber niedrig: Da muss er springen dürfen
	local eng = {}
	for i = 0, 7 do
		local t = M.Instance.new("Part")
		t.Anchored, t.Size, t.Name = true, V3.new(3, 2, 3), "Huerde"
		t.CFrame = M.CFrame.new(frei.X + math.cos(i * math.pi / 4) * 3.4, 1, frei.Z + math.sin(i * math.pi / 4) * 3.4)
		table.insert(eng, t)
	end
	pruefe("Die Probestelle ist frei", not wand(frei, V3.new(5, 0, 0)))
	Kampf.versetzen(Kampf.von(A), frei + V3.new(3, 0, 0)) -- der Spieler steht 3 Studs weiter
	M.lauf(0.2)
	local a = probe(frei, V3.new(1, 0, 0), true)
	Kampf.versetzen(Kampf.von(A), frei + V3.new(30, 0, 0))
	M.lauf(0.2)
	pruefe("Ein Zombie, der beim Spieler steht und zuschlägt, springt nicht", a == 0, a .. " Sprünge in 5 s")
	local b = probe(frei, V3.new(1, 0, 0), false)
	pruefe("Gegenprobe: Ein festhängender Bot springt weiter", b > 0, b .. " Sprünge in 5 s")
	local weg = 0
	for _, f in Kampf.liste do
		if f.lebt and not f.zombie and f.wurzel then f.lebt, f.merk = false, true end
	end
	weg = probe(frei, V3.new(1, 0, 0), true)
	for _, f in Kampf.liste do if f.merk then f.lebt, f.merk = true, nil end end
	pruefe("Gegenprobe: Ein Zombie, der fern vom Spieler festhängt, springt sich frei", weg > 0, weg .. " Sprünge in 5 s")
	for _, t in eng do t.Parent = workspace:FindFirstChild("Karte") end
	M.lauf(0.1)
	local c = probe(frei, V3.new(1, 0, 0), true)
	pruefe("Gegenprobe: Über ein niedriges Hindernis springt ein Zombie weiter", c > 0, c .. " Sprünge in 5 s")
	for _, t in eng do t:Destroy() end
end
-- ---------- 2) Licht ----------
do
	local lampen = {}
	for _, l in workspace.Karte:GetDescendants() do
		if l:IsA("PointLight") and l.Parent.Name == "Zmlampe" then table.insert(lampen, l) end
	end
	-- So hell wird es in Kopfhöhe: alle Lampen in Reichweite, auch durch Decken (so rechnet Roblox ohne Lampenschatten)
	local hellste, dunkel, wo = 0, 0, ""
	local n = 0
	for id, r in ZK.RAEUME do
		n += 1
		local m = V3.new((r.x0 + r.x1) / 2, r.y + 4, (r.z0 + r.z1) / 2)
		local summe = 0
		for _, l in lampen do
			local d = (l.Parent.Position - m).Magnitude
			if d < l.Range then summe += l.Brightness * (1 - d / l.Range) end
		end
		if summe > hellste then hellste, wo = summe, id end
		if summe < 0.05 then dunkel += 1 end
	end
	pruefe("Kein Raum ist überstrahlt: höchstens 2 Teile Lampenlicht in Kopfhöhe", #lampen > 60 and hellste <= 2, string.format("%d Lampen, hellster Raum %s mit %.2f", #lampen, wo, hellste))
	pruefe("Kein Raum ist ganz ohne Lampenlicht", dunkel == 0, dunkel .. " von " .. n)
end
print(string.format("zmstudio: %d gut, %d schlecht", gut, schlecht))
if schlecht > 0 then error("zmstudio: " .. schlecht .. " Prüfungen schlugen fehl", 0) end
