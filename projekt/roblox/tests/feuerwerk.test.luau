-- ===== Lobby-Feuerwerk in der echten Halle (tests/feuerwerk.sh) =====
-- Gemessen wird nur von außen: Das Feuerwerk läuft wirklich ab, jede Abgabe von Funken wird mitgeschrieben. Darum geht die Prüfung auch an einem alten Stand (PROJEKT=…).
local gut, schlecht = 0, 0
local function pruefe(was: string, ok: boolean, mehr: any?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. was .. (if mehr ~= nil and mehr ~= "" then "  (" .. tostring(mehr) .. ")" else ""))
end
if not game:GetService("Players").LocalPlayer then M.spieler("Probe", 1, true) end
local V, CF = M.Vector3.new, M.CFrame
local Lob, HM, Portalbild, FW, Lei, Bau = holen("server/Lobby"), holen("shared/Hallenmass"), holen("client/Portalbild"), holen("client/Feuerwerk"), holen("client/Leistung"), holen("shared/Bau")
local RunS, Sp = game:GetService("RunService"), game:GetService("Players")
Lob.sofort = true
Lob.bauen()
pcall(Portalbild.pruefen)
local MI = Lob.MITTE

-- ---------- Strahlen gegen alles, was man sieht: Teile in ein Gitter von 10 Studs sortiert ----------
local ZELLE = 10
local gitter: { [number]: { any } } = {}
local function nummer(x: number, y: number, z: number): number return (x + 200) * 160000 + (y + 200) * 400 + z + 200 end
local teile = 0
local function dazu(p: any)
	if 1 - (1 - (p.Transparency or 0)) * (1 - (p.LocalTransparencyModifier or 0)) >= 0.5 then return end
	teile += 1
	local g, c = p.Size / 2, p.CFrame
	local r, u, l, o = c.RightVector, c.UpVector, c.LookVector, c.Position - MI
	local ex = math.abs(r.X) * g.X + math.abs(u.X) * g.Y + math.abs(l.X) * g.Z
	local ey = math.abs(r.Y) * g.X + math.abs(u.Y) * g.Y + math.abs(l.Y) * g.Z
	local ez = math.abs(r.Z) * g.X + math.abs(u.Z) * g.Y + math.abs(l.Z) * g.Z
	local q = { o.X, o.Y, o.Z, r.X, r.Y, r.Z, u.X, u.Y, u.Z, l.X, l.Y, l.Z, g.X, g.Y, g.Z, n = p.Name, nr = 0 }
	for ix = math.floor((o.X - ex) / ZELLE), math.floor((o.X + ex) / ZELLE) do
		for iy = math.floor((o.Y - ey) / ZELLE), math.floor((o.Y + ey) / ZELLE) do
			for iz = math.floor((o.Z - ez) / ZELLE), math.floor((o.Z + ez) / ZELLE) do
				local k = nummer(ix, iy, iz)
				local z = gitter[k]
				if not z then
					z = {}
					gitter[k] = z
				end
				table.insert(z, q)
			end
		end
	end
end
for _, o in { workspace:FindFirstChild("Lobby"), workspace:FindFirstChild("Portalbild") } do
	for _, p in o:GetDescendants() do if p:IsA("BasePart") then dazu(p) end end
end
local strahl = 0
-- Name des ersten gefundenen Teils auf der Strecke von a nach b (Orte von der Hallenmitte aus), sonst nil
local function trifft(a: any, b: any): string?
	strahl += 1
	local ax, ay, az = a.X, a.Y, a.Z
	local dx, dy, dz = b.X - ax, b.Y - ay, b.Z - az
	local ix, iy, iz = math.floor(ax / ZELLE), math.floor(ay / ZELLE), math.floor(az / ZELLE)
	local function erst(o: number, d: number, i: number): number return if math.abs(d) < 1e-9 then 1e9 else ((i + (if d > 0 then 1 else 0)) * ZELLE - o) / d end
	local function weiter(d: number): number return if math.abs(d) < 1e-9 then 1e9 else ZELLE / math.abs(d) end
	local tx, ty, tz, ux, uy, uz = erst(ax, dx, ix), erst(ay, dy, iy), erst(az, dz, iz), weiter(dx), weiter(dy), weiter(dz)
	while true do
		for _, q in gitter[nummer(ix, iy, iz)] or {} do
			if q.nr == strahl then continue end
			q.nr = strahl
			local px, py, pz = ax - q[1], ay - q[2], az - q[3]
			local t0, t1 = 0, 1
			for k = 0, 2 do
				local o, d, h = px * q[4 + k * 3] + py * q[5 + k * 3] + pz * q[6 + k * 3], dx * q[4 + k * 3] + dy * q[5 + k * 3] + dz * q[6 + k * 3], q[13 + k]
				if math.abs(d) < 1e-9 then
					if math.abs(o) > h then t1 = -1 end
				else
					local x, y = (-h - o) / d, (h - o) / d
					t0, t1 = math.max(t0, math.min(x, y)), math.min(t1, math.max(x, y))
				end
				if t0 > t1 then break end
			end
			if t0 <= t1 then return q.n end
		end
		if tx >= 1 and ty >= 1 and tz >= 1 then return nil end
		if tx < ty and tx < tz then
			ix += if dx > 0 then 1 else -1
			tx += ux
		elseif ty < tz then
			iy += if dy > 0 then 1 else -1
			ty += uy
		else
			iz += if dz > 0 then 1 else -1
			tz += uz
		end
	end
end

-- ---------- Ein Feuerwerk ablaufen lassen und mitschreiben ----------
local ich = Sp.LocalPlayer
local figur = Bau.roboter({ name = "Ich", farbe = M.Color3.new(1, 0, 0), akzent = M.Color3.new(0, 1, 0), arm = M.Color3.new(0, 0, 1), waffe = 1, skin = 1 })
figur.Parent = workspace
ich.Character = figur
local cam = workspace.CurrentCamera
cam.FieldOfView = 68 -- so weit schaut die Kamera in der Lobby (SICHT_HALLE in Main.client.luau)
cam.ViewportSize = M.Vector2.new(1280, 720)
FW.start(function() end)
local HOCH = math.tan(math.rad(34))
local KUGEL = {} -- 32 Richtungen, gleichmäßig auf einer Kugel
for i = 0, 31 do
	local y = 1 - (i + 0.5) / 16
	local r, w = math.sqrt(1 - y * y), i * 2.39996
	KUGEL[i + 1] = V(math.cos(w) * r, y, math.sin(w) * r)
end
type Stern = { t: number, ort: any, weit: number, zahl: number, bild: any }
local sterne: { Stern } = {}
local ringe, flach = 0, 1
do
	local echt = M.meta.METH.Emit
	M.meta.METH.Emit = function(s: any, n: any)
		if s.Name == "Schale" then
			-- Bei Roblox halbiert „Drag“ das Tempo so oft je Sekunde: So weit kommt ein Funke in seinem Leben
			local d, v, l = s.Drag * math.log(2), s.Speed.Max or s.Speed.a[2], s.Lifetime.Max or s.Lifetime.a[2]
			table.insert(sterne, { t = M.os.clock(), ort = s.Parent.CFrame.Position - MI, weit = v / d * (1 - math.exp(-d * l)), zahl = n, bild = cam.CFrame - MI })
			if string.find(tostring(s.Shape), "Cylinder") then
				local c, d = s.Parent.CFrame, (cam.CFrame.Position - s.Parent.CFrame.Position).Unit
				for _, a in { c.RightVector, c.UpVector, c.LookVector } do flach = math.min(flach, math.abs(a:Dot(d))) end
				ringe += 1
			end
		elseif s.Name == "Kern" then
			sterne[#sterne].zahl += n
		end
		return echt(s, n)
	end
end
-- Anteil der Funken eines Sterns, die im Bild liegen und vor denen nichts steht
local function sichtbar(s: Stern): (number, number)
	local n, frei = 0, 0
	local auge = s.bild.Position
	for _, k in KUGEL do
		local p = s.ort + k * (s.weit * 0.8)
		if trifft(auge, p) then continue end
		frei += 1
		local o = s.bild:PointToObjectSpace(p)
		if o.Z < -1 and math.abs(o.Y / o.Z) < HOCH and math.abs(o.X / o.Z) < HOCH * 16 / 9 then n += 1 end
	end
	return n / #KUGEL, frei / #KUGEL
end
-- Figur an (x, z), Höhe y; schaut nach Winkel w (Grad, 0 = Norden). Kamera wie im Spiel: hinter dem Kopf, knapp darüber, an Wänden rückt sie heran
local function stellen(ort: any, w: number)
	figur.PrimaryPart.CFrame = CF.new(MI + ort)
	local d = HM.ort(w, 1)
	local kopf = ort + V(0, 2, 0)
	local auge = kopf
	for k = 1, HM.BLICK_WEIT * 2 do
		local neu = kopf - d * (k / 2) + V(0, HM.BLICK, 0)
		if math.sqrt(neu.X ^ 2 + neu.Z ^ 2) > HM.RADIUS - 5 or trifft(kopf, neu) then break end
		auge = neu
	end
	cam.CFrame = CF.lookAt(auge, kopf) + MI
end
local raketenZu: { [string]: number } = {}
local wege = 0
local SAAT0 = math.random(0, 9000)
-- jede steigende Rakete: Fliegt sie durch etwas hindurch? vor = wo sie im letzten Bild war
local function aufstieg(vor: { [any]: any }, zu: { [string]: number })
	for _, p in (workspace:FindFirstChild("Effekte") or workspace):GetChildren() do
		if p.Name ~= "FwRakete" then continue end
		if p.Transparency >= 1 then vor[p] = nil continue end
		local o = p.CFrame.Position - MI
		local a = vor[p]
		if a and a.Y < o.Y then
			wege += 1
			local t = trifft(a, o)
			if t then zu[t] = (zu[t] or 0) + 1 end
		end
		vor[p] = o
	end
end
-- Im Spiel rückt die Kamera von Roblox an den Kopf heran, wenn etwas zwischen Kopf und Kamera steht
local function ranholen()
	local kopf, auge = figur.PrimaryPart.CFrame.Position - MI + V(0, 2, 0), cam.CFrame.Position - MI
	local d = auge - kopf
	for k = math.floor(d.Magnitude * 2), 1, -1 do
		local neu = kopf + d.Unit * (k / 2)
		if math.sqrt(neu.X ^ 2 + neu.Z ^ 2) < HM.RADIUS - 5 and not trifft(kopf, neu) then
			cam.CFrame = CF.lookAt(neu, neu + cam.CFrame.LookVector) + MI
			return
		end
	end
	cam.CFrame = CF.lookAt(kopf, kopf + cam.CFrame.LookVector) + MI
end
-- wer = UserId dessen, der zündet (ohne: jemand, der nicht da ist)
local function zeigen(saat: number, dreh: (() -> ())?, wer: number?): { Stern }
	table.clear(sterne)
	local blick = cam.CFrame.LookVector
	FW.los(wer or saat + SAAT0)
	if blick:Dot(cam.CFrame.LookVector) < 0.999 then ranholen() end
	local ab = M.os.clock()
	local vor: { [any]: any } = {}
	while FW.laeuft() and M.os.clock() - ab < 20 do
		M.lauf(0.06, function() RunS.RenderStepped:Fire(0.03) end)
		aufstieg(vor, raketenZu)
		if dreh and M.os.clock() - ab > 4 then
			dreh()
			dreh = nil
		end
	end
	return table.clone(sterne)
end

-- ---------- 1) Von überall ----------
type Standort = { n: string, ort: any, w: number }
local orte: { Standort }, hinein: { Standort } = {}, {}
local function ort(n: string, x: number, z: number, y: number?, nach: any?)
	local ziel = nach or HM.PLATZ
	table.insert(orte, { n = n, ort = V(x, y or 3.7, z), w = (HM.richtung(ziel.X - x, ziel.Z - z)) })
end
ort("Startplatz", HM.START.X, HM.START.Z, nil, V(0, 0, -100))
for _, q in HM.PORTALE do
	local d = (V(q.x, 0, q.z) - HM.START).Unit
	ort("vor Portal " .. q.art, q.x - d.X * 24, q.z - d.Z * 24) -- mit dem Rücken zum Portal …
	table.insert(hinein, { n = q.art, ort = V(q.x - d.X * 16, 3.7, q.z - d.Z * 16), w = (HM.richtung(d.X, d.Z)) }) -- … und auf dem Weg hinein: Das Portal füllt das Bild
end
for i, g in HM.KOJEN do
	local o = HM.ort(g, HM.GERAET_R - 6)
	ort("Gerät " .. i, o.X, o.Z)
end
for _, g in { 116, 146, 176, 214, 244 } do
	local o = HM.ort(g, HM.GANG_INNEN + 4)
	ort("Laufgang " .. g, o.X, o.Z, HM.GANG_HOCH + 3.7)
end
for n, g in { Werkstatt = HM.WERKSTATT, Theke = -HM.WERKSTATT, Fenster = 0 } do
	local o = HM.ort(g, 104)
	ort(n, o.X, o.Z)
end
Lei.stufe = 3
local wenig, wo, liste, gesamt = 1e9, "", {}, 0
local drinnen, meist, imTeil = 0, 0, {}
local weiter = 0
local function drin(l: { Stern })
	-- platzt er in etwas? Strahlen von der Mitte des Sterns zu den Funken: Mindestens neun von zehn müssen frei fliegen
	for _, s in l do
		local zu = 0
		for _, k in KUGEL do
			local t = trifft(s.ort, s.ort + k * s.weit)
			if t then
				zu += 1
				imTeil[t] = (imTeil[t] or 0) + 1
			end
		end
		weiter += 1
		meist = math.max(meist, zu / #KUGEL)
		if zu / #KUGEL > 0.1 then drinnen += 1 end
	end
end
local function zaehlen(l: { Stern }): number
	local n = 0
	for _, s in l do if sichtbar(s) >= 0.5 then n += 1 end end
	return n
end
local ZAHL = 0
for i, o in orte do
	stellen(o.ort, o.w)
	local l = zeigen(100 + i * 37)
	ZAHL = #l
	local n = zaehlen(l)
	gesamt += n
	table.insert(liste, o.n .. " " .. n)
	if n < wenig then wenig, wo = n, o.n end
	drin(l)
end
pruefe("Von " .. #orte .. " Standorten (Start, vor allen Portalen, an allen Geräten, Laufgang, Werkstatt, Theke, Fenster) sieht man mindestens zehn der 18 Sterne ungehindert im Bild, ohne den Kopf zu heben", ZAHL == 18 and wenig >= 10,
	string.format("%d Sterne, am wenigsten %d (%s), im Mittel %.1f; %s", ZAHL, wenig, wo, gesamt / #orte, table.concat(liste, ", ")))

-- ---------- 2) In jede Richtung und wer sich umdreht ----------
do
	local arm, wer, l2 = 1e9, "", {}
	for i, o in orte do
		-- (nach außen schaut man dort auf eine Wand gleich vor sich: links, rechts und halb zurück zählen)
		for _, dw in { -70, 70 } do
			stellen(o.ort, o.w + dw)
			local n = zaehlen(zeigen(300 + i))
			table.insert(l2, n)
			if n < arm then arm, wer = n, o.n .. " " .. dw end
		end
	end
	table.sort(l2)
	local kopf, wem = 1e9, {}
	for i, o in hinein do
		stellen(o.ort, o.w)
		local n = 0
		for _, s in zeigen(700 + i) do
			local _, frei = sichtbar(s)
			if frei >= 0.5 then n += 1 end
		end
		kopf = math.min(kopf, n)
		table.insert(wem, o.n .. " " .. n)
	end
	pruefe("Wer gerade in ein Portal hineinläuft, hat mindestens zwölf der 18 Sterne frei über oder neben sich", kopf >= 12, table.concat(wem, ", "))
	pruefe("Auch wer 70 Grad zur Seite schaut, sieht mindestens vier Sterne, an drei von vier Stellen acht (eine Stelle unter dem Parcours ausgenommen)", l2[2] >= 4 and l2[math.floor(#l2 / 4)] >= 8, "am wenigsten " .. arm .. " (" .. wer .. "); " .. table.concat(l2, " "))
	stellen(orte[1].ort, orte[1].w)
	local l = zeigen(9, function() stellen(orte[1].ort, 70) end)
	local n, da = 0, 0
	for _, s in l do
		if s.t - l[1].t > 4.2 then
			da += 1
			if sichtbar(s) >= 0.5 then n += 1 end
		end
	end
	pruefe("Wer sich mitten im Feuerwerk umdreht, bekommt die nächsten Sterne dort", da >= 8 and n / da >= 0.5, n .. " von " .. da)
end

-- ---------- 2b) Das eigene Feuerwerk, die Kamera nach unten geneigt ----------
do
	-- Gezündet wird im Menü, und das öffnet man am Gerät: Der Blick geht zur Wand
	local arm, hinten, l = 1e9, 1e9, {}
	for i, g in HM.KOJEN do
		for _, r in { 88, 94, 106 } do -- davor (weit und nah) und dahinter, zwischen Gerät und Wand
			stellen(HM.ort(g, r) + V(0, 3.7, 0), g)
			local n = zaehlen(zeigen(0, nil, ich.UserId))
			table.insert(l, n)
			if r < HM.GERAET_R then arm = math.min(arm, n) else hinten = math.min(hinten, n) end
		end
	end
	pruefe("Wer am Gerät mit Blick zur Wand zündet, dessen Kamera dreht sich einmal: davor mindestens zehn der 18 Sterne im Bild, dahinter sechs", arm >= 10 and hinten >= 6, table.concat(l, " "))
	stellen(orte[1].ort, orte[1].w)
	local vor = cam.CFrame
	local n = zaehlen(zeigen(0, nil, ich.UserId))
	local gleich = (cam.CFrame.Position - vor.Position).Magnitude < 1e-6 and cam.CFrame.LookVector:Dot(vor.LookVector) > 1 - 1e-9
	stellen(orte[9].ort, orte[9].w + 180)
	local fremd = cam.CFrame
	zeigen(3)
	pruefe("Wer sein Feuerwerk schon gut sieht, dem bleibt die Kamera stehen, und bei fremden dreht sie sich nie", gleich and n >= 10 and cam.CFrame.LookVector:Dot(fremd.LookVector) > 1 - 1e-9, n .. " Sterne, eigenes " .. tostring(gleich))
	-- Kamera nach unten geneigt (Startplatz, Blick nach Norden): je zwei Feuerwerke
	local text, gut15, gut20 = {}, 0, 0
	local klein = 0 -- Sterne aus der tiefen Reihe zwischen den Portalen
	stellen(orte[1].ort, orte[1].w)
	for i = 1, 3 do for _, s in zeigen(60 + i * 17) do if s.ort.Y < 30 then klein += 1 end end end
	pruefe("Wer am Startplatz geradeaus schaut, bekommt die großen Sterne oben, höchstens zwei von 18 platzen klein zwischen den Portalen", klein <= 6, klein .. " in drei Feuerwerken")
	for _, neig in { 5, 15, 20 } do
		local kopf, c, s = orte[1].ort + V(0, 2, 0), math.cos(math.rad(neig)), math.sin(math.rad(neig))
		local blick = V(0, -s, -c)
		cam.CFrame = CF.lookAt(kopf - blick * HM.BLICK_WEIT, kopf) + MI
		local halb = 0
		for i = 1, 2 do halb += zaehlen(zeigen(40 + i * 13)) / 2 end
		if neig == 15 then gut15 = halb elseif neig == 20 then gut20 = halb end
		table.insert(text, neig .. " Grad: " .. halb)
	end
	pruefe("Wer am Startplatz die Kamera 15 oder 20 Grad nach unten neigt, sieht zwischen den Portalen noch mindestens sechs Sterne", gut15 >= 6 and gut20 >= 6, table.concat(text, ", "))
end

-- ---------- 2c) Die erste Rakete kommt vom Spieler, wenn über ihm frei ist ----------
do
	local n, beiMir, zu, wo2 = 0, 0, {}, {}
	local function eins(o: any)
		figur.PrimaryPart.CFrame = CF.new(MI + o)
		local kopf = o + V(0, 2, 0)
		cam.CFrame = CF.lookAt(kopf + V(0, 1, 13), kopf) + MI
		FW.los(ich.UserId)
		local vor, hier, erst: any = {}, {}, nil
		local ab = M.os.clock()
		while M.os.clock() - ab < 1.02 do
			M.lauf(0.06, function() RunS.RenderStepped:Fire(0.03) end)
			aufstieg(vor, hier)
			if not erst then for _, p in vor do erst = p end end
		end
		FW.aus()
		n += 1
		if erst and V(erst.X - o.X, 0, erst.Z - o.Z).Magnitude < 6 then beiMir += 1 end
		for t, z in hier do zu[t] = (zu[t] or 0) + 1 table.insert(wo2, string.format("%.0f/%.0f %s", o.X, o.Z, t)) end
	end
	for x = -120, 120, 12 do
		for z = -120, 120, 12 do
			local o = V(x, 3.7, z)
			if math.sqrt(x * x + z * z) < 122 and Lob.erreichbar(MI.X + x, 3.7, MI.Z + z) and not trifft(o, o + V(0, 0.5, 0)) then eins(o) end
		end
	end
	for _, g in { 88, 96, 104, 146, 176, 214, 256, 268 } do eins(HM.ort(g, HM.GANG_INNEN + 6) + V(0, if g > 100 and g < 260 then HM.GANG_HOCH + 3.7 else 10, 0)) end
	for _, q in HM.PORTALE do eins(V(q.x, 3.7, q.z)) end
	eins(HM.START + V(0, 3.7, 0))
	pruefe("Die erste Rakete steigt überall frei auf: auf dem Platz beim Spieler, unter Lampen, Laufgang, Koloss und Portalen anderswo", n > 200 and #wo2 == 0 and beiMir > 25, n .. " Orte, " .. beiMir .. " beim Spieler, " .. #wo2 .. " durch etwas: " .. table.concat(wo2, ", ", 1, math.min(12, #wo2)))
end

-- ---------- 2d) Figur kurz weg ----------
do
	local function lauf(s: number) M.lauf(s, function() RunS.RenderStepped:Fire(0.03) end) end
	local function mit(sek: number, was: () -> (), zurueck: () -> ()): boolean
		stellen(orte[1].ort, orte[1].w)
		FW.los(3)
		lauf(3)
		was()
		lauf(sek)
		zurueck()
		lauf(0.4)
		local da = FW.laeuft()
		FW.aus()
		return da
	end
	local function ohne() ich.Character = nil end
	local function wieder() ich.Character = figur end
	local kurz, lang = mit(0.25, ohne, wieder), mit(1.6, ohne, wieder)
	ohne()
	local beginnt = FW.los(4)
	FW.aus()
	wieder()
	local halle = workspace:FindFirstChild("Lobby")
	local weg = mit(0.25, function() ohne() halle.Parent = nil end, function() halle.Parent = workspace wieder() end)
	pruefe("Fehlt die eigene Figur einen Augenblick (Umziehen), läuft das Feuerwerk weiter; fehlt sie länger oder ist die Halle weg, hört es auf", kurz and beginnt and not lang and not weg, tostring(kurz) .. " " .. tostring(beginnt) .. " " .. tostring(lang) .. " " .. tostring(weg))
end

-- ---------- 3) Nichts platzt in etwas ----------
do
	local t = {}
	for n, z in imTeil do table.insert(t, n .. " " .. z) end
	pruefe("Kein Stern platzt in Dach, Koloss, Portalen, Wänden oder Lampen: Von jedem fliegen mindestens neun von zehn Funken frei", weiter > 300 and drinnen == 0, string.format("%d von %d Sternen, schlimmster %.0f %% %s", drinnen, weiter, meist * 100, table.concat(t, ", ")))
	local r = {}
	for n, z in raketenZu do table.insert(r, n .. " " .. z) end
	pruefe("Jede Rakete steigt frei auf, keine fliegt durch etwas hindurch", wege > 1000 and #r == 0, wege .. " Wegstücke " .. table.concat(r, ", "))
end

pruefe("Ringe zeigen sich dem Zuschauer schräg offen, keiner nur als Strich", ringe > 50 and flach > 0.5, string.format("%d Ringe, flachster Blick %.0f Grad auf die Fläche", ringe, math.deg(math.asin(flach))))

-- ---------- 4) Dieselbe Menge Funken wie bestellt, und nur, wo man es sieht ----------
do
	local l = {}
	stellen(orte[1].ort, orte[1].w)
	local ok = true
	for stufe = 1, 3 do
		Lei.stufe = stufe
		local m = 0
		for _, s in zeigen(5) do m = math.max(m, s.zahl) end
		l[stufe] = m
		if m > FW.FUNKEN[stufe] or m < FW.FUNKEN[stufe] * 0.9 then ok = false end
	end
	pruefe("Funken je Stern: 22 auf Niedrig, 46 auf Mittel, 90 auf Hoch", ok and FW.FUNKEN[1] == 22 and FW.FUNKEN[2] == 46 and FW.FUNKEN[3] == 90, table.concat(l, " / "))
end
pruefe("Kein Laufzeitfehler", #M.fehler == 0, if #M.fehler > 0 then string.sub(M.fehler[1], 1, 300) else "")
pruefe("Nichts benutzt, was echtes Roblox ablehnt", #M.verboten == 0, if #M.verboten > 0 then table.concat(M.verboten, " | ", 1, math.min(3, #M.verboten)) else "")
print(gut .. " Feuerwerk-Prüfungen bestanden, " .. schlecht .. " rot")
if schlecht > 0 then error("rot") end
