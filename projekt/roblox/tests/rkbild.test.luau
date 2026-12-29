-- ===== Raketenfeld: das Aussehen (shared/BildFeld, BildFeldstoff; client/Feldland, RkZier, Kartenstoff) =====
if not game:GetService("Players").LocalPlayer then M.spieler("Probe", 1, true) end
local V = M.Vector3.new
local D, Ka, KB, SD = holen("shared/Daten"), holen("server/Karten"), holen("shared/Kartenbild"), holen("shared/StoffDaten")
local Lei, KL, KS, RZ, Fe, Ge, FL = holen("client/Leistung"), holen("client/Kartenlicht"), holen("client/Kartenstoff"), holen("client/RkZier"), holen("client/Ferne"), holen("client/Gelaende"), holen("client/Feldland")
local Lighting = game:GetService("Lighting")
local WM = D.RAKETENKARTE
local BILD = KB.BILD[WM.n]
local gut, schlecht = 0, 0
local function pruefe(was: string, ok: boolean, mehr: string?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. was .. (if mehr and mehr ~= "" then "  (" .. mehr .. ")" else ""))
end
local function kurz(l: { string }): string return #l .. (if #l > 0 then ": " .. table.concat(l, "; ", 1, math.min(6, #l)) else "") end
local function bauen() Ka.bauen(1, WM) M.lauf(0.1) end
local function zierde()
	for i = 1, 3000 do RZ.pruefen() M.lauf(0.03) if RZ.fertig and i > 5 then return end end
end
local function stoffe() for _ = 1, 900 do KS.pruefen() M.lauf(0.03) if KS.ruht() then return end end end
pruefe("Das Raketenfeld hat ein Bild", BILD ~= nil)

-- ---------- 1. Körper: mit und ohne Bild dasselbe ----------
local function lesen(): { string }
	local l = {}
	for i, t in workspace.Karte:GetDescendants() do
		local s = t.ClassName .. " " .. t.Name
		if t:IsA("BasePart") then
			local p, r, u, g = t.CFrame.Position, t.CFrame.RightVector, t.CFrame.UpVector, t.Size
			s ..= string.format(" %.3f/%.3f/%.3f %.3f/%.3f/%.3f %.3f/%.3f/%.3f %.3f/%.3f/%.3f ", g.X, g.Y, g.Z, p.X, p.Y, p.Z, r.X, r.Y, r.Z, u.X, u.Y, u.Z) .. tostring(t.CanCollide) .. tostring(t.CanQuery) .. tostring(t.CanTouch) .. tostring(t.CastShadow)
		end
		l[i] = s
	end
	return l
end
do
	KB.BILD[WM.n] = nil
	bauen()
	local a = lesen()
	local ohneAttribut = workspace.Karte:GetAttribute("Bild") == nil
	KB.BILD[WM.n] = BILD
	bauen()
	local b = lesen()
	local anders = {}
	for i = 1, math.max(#a, #b) do if a[i] ~= b[i] then table.insert(anders, tostring(a[i]) .. " → " .. tostring(b[i])) end end
	pruefe("Mit und ohne Bild steht jedes Teil am selben Ort, gleich groß und gleich fest", #a == #b and #anders == 0, #b .. " Dinge, anders: " .. kurz(anders))
	pruefe("Die Karte nennt ihr Bild (und ohne Eintrag keins)", ohneAttribut and workspace.Karte:GetAttribute("Bild") == WM.n)
end

-- ---------- 2. Felsen statt Pyramiden ----------
do
	local function zahl(n: string): number local z = 0 for _, t in workspace.Karte:GetDescendants() do if t.Name == n then z += 1 end end return z end
	local pyr, berg = zahl("Pyramide"), zahl("Tafelberg")
	local fort = 0
	for i, m in D.KARTEN do if m.n == "Wüstenfort" then fort = i end end
	Ka.bauen(fort)
	M.lauf(0.1)
	local pf, bf = zahl("Pyramide"), zahl("Tafelberg")
	pruefe("Am Horizont stehen Felsen statt Pyramiden; das Wüstenfort behält seine", pyr == 0 and berg >= bf + 6 and pf > 0, string.format("Raketenfeld %d Pyramiden, %d Felsblöcke; Wüstenfort %d und %d", pyr, berg, pf, bf))
	-- das Gelände: vorn flach, hinten hoch, mehrere Gesteine, und niemals über der Mauer ins Feld
	local L = Ge.land("desert", WM.w, WM.h)
	FL.machen(L)
	local vorn, hoch, stoff, bunt = 0, 0, {} :: any, 0
	for a = 0, 359, 3 do
		for d = 2, 420, 6 do
			local x, z = Ge.ort(WM.w, WM.h, math.rad(a), d)
			local h = Ge.hoehe(L, WM.w, WM.h, x, z)
			if d < 40 then vorn = math.max(vorn, h) end
			hoch = math.max(hoch, h)
			if d < 370 then
				local gx, gz = Ge.hoehe(L, WM.w, WM.h, x + 4, z) - h, Ge.hoehe(L, WM.w, WM.h, x, z + 4) - h
				local st = L.stoff(h, math.sqrt(gx * gx + gz * gz) / 4, x, z, d)
				for y = 2, 60, 6 do stoff[L.schicht(y, st, x, z)] = true end
				if not L.farben[st] then stoff.fehlt = true end
			end
		end
	end
	for _ in stoff do bunt += 1 end
	pruefe("Gelände: gleich hinter der Mauer flach, dahinter hohe Felsen aus mindestens vier Gesteinen, jedes mit eigener Farbe", vorn < 13 and hoch > 90 and hoch < 190 and bunt >= 4 and not stoff.fehlt, string.format("vorn %.0f, höchster Fels %.0f Studs, %d Gesteine", vorn, hoch, bunt))
	local L2 = Ge.land("desert", WM.w, WM.h)
	pruefe("Das Gelände der anderen Wüstenkarten bleibt, wie es ist", #L2.frei == 3 and L2.farben ~= FL.FARBEN)
end

-- ---------- 3. Stoffe je Stufe ----------
local function sammeln(): ({ [string]: number }, { string }, number, number)
	local l, falsch, teile, ohneBild = {} :: any, {}, 0, 0
	local orte = { workspace.Karte }
	for _, f in KS.orte do for _, o in f() do table.insert(orte, o) end end
	for _, o in orte do
		for _, t in o:GetDescendants() do
			if not t:IsA("BasePart") then continue end
			teile += 1
			local v, soll = t.MaterialVariant or "", t:GetAttribute(KB.STOFF)
			if v ~= "" then
				l[v] = (l[v] or 0) + 1
				if v ~= soll then table.insert(falsch, t.Name .. " zeigt " .. v) end
				if t.Material ~= SD.VARIANTEN[v][1] then table.insert(falsch, v .. " auf " .. tostring(t.Material)) end
			elseif soll and KB.erlaubt(soll) then
				ohneBild += 1
				if #falsch < 6 then table.insert(falsch, t.Name .. " ohne " .. soll) end
			end
		end
	end
	return l, falsch, teile, ohneBild
end
local function anzahl(l: { [string]: number }): number local z = 0 for _ in l do z += 1 end return z end
local MAX = { 12142, 7967, 3767 } -- sichtbare Teile von Karte und Zierde, solange das Gelände noch nicht steht: vor dem neuen Aussehen 11564, 7967 und 3767; auf „Hoch“ dürfen es 5 Prozent mehr sein
do
	local weit = table.clone(RZ.WEIT)
	local grenze = { 9, 6, 0 }
	for i, name in { "Hoch", "Mittel", "Niedrig" } do
		RZ.WEIT = { 1e5, 1e5, 1e5 }
		Lei.setze(i)
		bauen()
		zierde()
		stoffe()
		local l, falsch = sammeln()
		local da = 0
		for _, o in { workspace.Karte, workspace.Feldzierde } do for _, t in o:GetDescendants() do if t:IsA("BasePart") and math.max(t.Transparency or 0, t.LocalTransparencyModifier or 0) < 1 then da += 1 end end end
		local fremd = {}
		for v in l do if not table.find(KB.stoffe(BILD, 4 - i), v) then table.insert(fremd, v) end end
		local soll = KB.stoffe(BILD, 4 - i)
		pruefe("„" .. name .. "“: höchstens " .. grenze[i] .. " Stoffe, alle angekündigt, alle zu sehen und auf dem richtigen Material", anzahl(l) <= grenze[i] and anzahl(l) == #soll and #falsch == 0 and #fremd == 0, anzahl(l) .. " von " .. #soll .. ", falsch: " .. kurz(falsch) .. " fremd: " .. kurz(fremd))
		pruefe("„" .. name .. "“: nicht mehr Teile als erlaubt", da <= MAX[i], da .. " von " .. MAX[i])
	end
	-- Die Bilder kommen erst, wenn die Zierde schon steht und die fernen Zellen abgehängt sind: Auch die müssen sie bekommen
	RZ.WEIT = { 60, 60, 60 }
	Lei.setze(1)
	KS.vergessen()
	bauen()
	workspace.CurrentCamera.CFrame = M.CFrame.new(V(-300, 6, 0))
	zierde()
	RZ.nah(true)
	local ab = #KS.orte.Feldzierde() - 1
	stoffe()
	local _, _, _, ohne = sammeln()
	pruefe("Kommen die Bilder später, bekommen sie auch die abgehängten Zellen", ab > 20 and ohne == 0, ab .. " Zellen abgehängt, " .. ohne .. " Teile ohne Bild")
	local merk = KS.orte.Feldzierde
	KS.orte.Feldzierde = nil :: any
	KS.vergessen()
	bauen()
	zierde()
	stoffe()
	KS.orte.Feldzierde = merk
	local _, _, _, ohne2 = sammeln()
	pruefe("Gegenprobe: ohne die Meldung von RkZier fehlten sie", ohne2 > 1000, ohne2 .. " Teile ohne Bild")
	RZ.WEIT = weit
end

-- ---------- 4. Nichts flimmert am Boden ----------
do
	RZ.WEIT = { 1e5, 1e5, 1e5 }
	Lei.setze(2)
	Lei.setze(1)
	bauen()
	zierde()
	-- flache Lagen, die waagrecht liegen: Mitte, Drehung, halbe Maße, Oberkante. Ragt eine Lage in die andere, müssen die Oberkanten 0,005 Studs auseinanderliegen
	type Lage = { x: number, z: number, a: any, b: any, hx: number, hz: number, o: number, rund: boolean, f: any }
	local lagen: { Lage } = {}
	for _, t in workspace.Feldzierde:GetDescendants() do
		if not t:IsA("BasePart") or t.Material == M.Enum.Material.Neon or t.ClassName == "WedgePart" then continue end
		local rund = t.Shape == M.Enum.PartType.Cylinder
		local hoch = if rund then t.CFrame.RightVector else t.CFrame.UpVector
		local dick = if rund then t.Size.X else t.Size.Y
		if math.abs(hoch.Y) < 0.9999 or dick > 0.13 then continue end
		local o = t.Position.Y + dick / 2
		if o < 0.02 or o > 0.2 then continue end
		table.insert(lagen, if rund then { x = t.Position.X, z = t.Position.Z, a = V(1, 0, 0), b = V(0, 0, 1), hx = t.Size.Y / 2, hz = t.Size.Y / 2, o = o, rund = true, f = t.Color }
			else { x = t.Position.X, z = t.Position.Z, a = t.CFrame.RightVector, b = t.CFrame.LookVector, hx = t.Size.X / 2, hz = t.Size.Z / 2, o = o, rund = false, f = t.Color })
	end
	local function drin(l: Lage, x: number, z: number): boolean
		local dx, dz = x - l.x, z - l.z
		local u, v = (dx * l.a.X + dz * l.a.Z) / l.hx, (dx * l.b.X + dz * l.b.Z) / l.hz
		return if l.rund then u * u + v * v < 1 else math.abs(u) < 1 and math.abs(v) < 1
	end
	local function beruehren(p: Lage, q: Lage): boolean
		local r = math.sqrt(p.hx ^ 2 + p.hz ^ 2) + math.sqrt(q.hx ^ 2 + q.hz ^ 2)
		if (p.x - q.x) ^ 2 + (p.z - q.z) ^ 2 > r * r then return false end
		local k, g = p, q
		if k.hx * k.hz > g.hx * g.hz then k, g = g, k end
		for i = -6, 6 do for j = -6, 6 do
			local u, v = i / 6.2 * k.hx, j / 6.2 * k.hz
			local x, z = k.x + k.a.X * u + k.b.X * v, k.z + k.a.Z * u + k.b.Z * v
			if drin(k, x, z) and drin(g, x, z) then return true end
		end end
		return false
	end
	local function flimmert(): { string }
		local l = {}
		for i, p in lagen do
			for j = i + 1, #lagen do
				local q = lagen[j]
				local nah = math.abs(p.o - q.o) < 0.005 and math.abs(p.f.R - q.f.R) + math.abs(p.f.G - q.f.G) + math.abs(p.f.B - q.f.B) > 0.02
				if nah and beruehren(p, q) then table.insert(l, string.format("%.0f/%.0f Höhe %.3f und %.3f", p.x, p.z, p.o, q.o)) end
			end
		end
		return l
	end
	local l = flimmert()
	pruefe("Keine zwei Lagen am Boden liegen gleich hoch übereinander", #lagen > 300 and #l == 0, #lagen .. " Lagen, " .. kurz(l))
	for _, p in lagen do p.o = 0.08 end
	pruefe("Gegenprobe: alle auf einer Höhe fielen auf", #flimmert() > 20, #flimmert() .. " Paare")
	RZ.WEIT = { 230, 150, 90 }
end

-- ---------- 5. Licht ----------
do
	local grund = KB.werte(Lighting:GetAttribute("Grundlicht"))
	KL.start()
	local text = {}
	local ok = true
	for i, name in { "Hoch", "Mittel", "Niedrig" } do
		Lei.setze(i)
		KL.pruefen()
		M.lauf(0.2)
		KL.pruefen()
		local o, a = Lighting.OutdoorAmbient, Lighting.Ambient
		local summe = (o.R + o.G + o.B) / 3 * 2 ^ Lighting.ExposureCompensation
		if summe > 1.3 or a.G * 255 < 60 or a.G < grund["Lighting.Ambient"].G * 0.9 or o.G < grund["Lighting.OutdoorAmbient"].G * 0.95 or Lighting:FindFirstChildOfClass("Atmosphere").StartDistance < 50 or Lighting:FindFirstChildOfClass("ColorCorrectionEffect").Contrast > 0.3 then ok = false end
		table.insert(text, string.format("%s Grundlicht %.2f, Schatten %.0f/%.0f", name, summe, a.G * 255, o.G * 255))
	end
	pruefe("Licht: Himmel mal Belichtung höchstens 1,3, Schatten nicht dunkler als vorher, Dunst erst ab 50 Studs", ok, table.concat(text, "; "))
	local stark = 0
	for _, s in BILD.strahler or {} do stark = math.max(stark, s.hell) end
	local n, hell, weit = 0, 0, 0
	for _, w in { workspace.Karte, workspace.Feldzierde } do for _, p in w:GetDescendants() do if p.ClassName == "PointLight" then n += 1 hell = math.max(hell, p.Brightness) weit = math.max(weit, p.Range) end end end
	pruefe("Lampen: keine neuen Strahler über 5, jede Raumlampe höchstens 0,6 hell und 16 weit", stark <= 5 and hell <= 0.6 and weit <= 16, string.format("%d Lampen, %.1f hell, %.0f weit", n, hell, weit))
	Ka.bauen(1)
	KL.pruefen()
	M.lauf(0.2)
end

pruefe("Keine Fehler im Hintergrund", #M.fehler == 0, tostring(M.fehler[1]))
print(string.format("Aussehen des Raketenfelds: %d gut, %d schlecht", gut, schlecht))
if schlecht > 0 then error("rkbild: nicht alle Prüfungen bestanden", 0) end
