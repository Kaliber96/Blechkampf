-- ===== Effekte überall: jede Stelle klingt und zeigt sich, und zusammen bleiben sie leise und billig =====
local gut, schlecht = 0, 0
local function pruefe(was: string, ok: boolean, mehr: string?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. was .. (if mehr and mehr ~= "" then "  (" .. mehr .. ")" else ""))
end
local function ende()
	for i = 1, math.min(5, #M.fehler) do print("     Fehler: " .. string.sub(M.fehler[i], 1, 400)) end
	print(string.format("%s: %d richtig, %d falsch", if schlecht == 0 then "Effekte: alles in Ordnung" else "Effekte: FEHLER", gut, schlecht))
	if schlecht > 0 then error("Effekte-Prüfung nicht bestanden", 0) end
end
local V, CF = M.Vector3, M.CFrame
local RunService, PPS, Players = game:GetService("RunService"), game:GetService("ProximityPromptService"), game:GetService("Players")
local ich = Players.LocalPlayer or M.spieler("Ich", 1, true)
if not ich:FindFirstChild("PlayerGui") then M.inst("PlayerGui", "PlayerGui").Parent = ich end
local Lei, Ton, Eff, Waffe, Lob, Netz = holen("client/Leistung"), holen("client/Ton"), holen("client/Effekte"), holen("client/Waffe"), holen("server/Lobby"), holen("shared/Netz")
local K, H, G = holen("client/Effektkasten"), holen("client/Effekthalle"), holen("client/Effektkampf")
if not K or not H or not G then
	pruefe("Es gibt Effektkasten, Effekthalle und Effektkampf", false, "fehlt – alle übrigen Prüfungen hängen daran")
	ende()
end
if STUMM then
	for _, n in { "ton", "schleife", "funken", "glut", "dampf", "splitter", "saum", "saeule" } do K[n] = function() return nil end end
end
Lei.stufe = 3
Lob.bauen()
Ton.start()
M.lauf(3)
local function figur(pos: any, skin: any?): any
	local c = M.inst("Model", "Ich")
	local h = M.inst("Humanoid", "Humanoid")
	h.MaxHealth, h.Health = 100, 100
	h.Parent = c
	for _, n in { "HumanoidRootPart", "Rumpf" } do
		local t = M.inst("Part", n)
		t.Size, t.CFrame, t.Color = V.new(2, 2, 1), CF.new(pos), M.Color3.fromRGB(60, 160, 220)
		t.Parent = c
		if n == "HumanoidRootPart" then c.PrimaryPart = t end
	end
	c:SetAttribute("Skin", skin or 1)
	c.Parent = workspace
	return c
end
local lobby = workspace:FindFirstChild("Lobby")
local boden = lobby:FindFirstChild("Boden")
local mitte = boden.Position
local cam = workspace.CurrentCamera
local alt = ich.Character
local ichF = figur(mitte + V.new(0, 5, 40))
ich.Character = ichF
if alt then alt:Destroy() end
local function hin(pos: any)
	ichF.PrimaryPart.CFrame = CF.new(pos)
	cam.CFrame = CF.new(pos + V.new(0, 3, 8), pos)
end
H.start()
G.start()
local menueOffen = false
H.still = function() return menueOffen end
local function lauf(sek: number) M.lauf(sek, function() RunService.Heartbeat:Fire(0.03) end) end
local function kopie(t: any): any local n = {} for k, v in t do n[k] = v end return n end
-- führt f aus, lässt sek Sekunden laufen und sagt, was neu geklungen hat und welche Teilchen dazukamen
local function beob(f: () -> (), sek: number): (any, any, string)
	local n0, t0 = #M.gespielt, kopie(M.teilchen)
	f()
	lauf(sek)
	local toene, teile, text = {}, {}, {}
	for i = n0 + 1, #M.gespielt do
		local g = M.gespielt[i]
		if not toene[g.name] then table.insert(text, g.name) end
		toene[g.name] = (toene[g.name] or 0) + 1
	end
	for k, v in M.teilchen do
		local d = v - (t0[k] or 0)
		if d > 0 then
			teile[k] = d
			if string.sub(k, 1, 2) == "Fx" then table.insert(text, k .. " " .. d) end
		end
	end
	return toene, teile, table.concat(text, ", ")
end
local fern = mitte + V.new(0, 5, 0)
local function stelle(art: string): any
	for _, s in H.stellen do if s.art == art then return s end end
	return nil
end
hin(fern)
lauf(2.2)

-- ---------- Töne ----------
do
	local n, ohne, laut = 0, {}, {}
	local quellen = {}
	for name, e in Ton.NEU do
		if string.sub(name, 1, 3) ~= "fx_" then continue end
		n += 1
		if #e.id < 1 or not e.ersatz then table.insert(ohne, name) end
		if not Ton.NEBEN[name] then table.insert(laut, name) end
		for _, id in e.id do quellen[id] = true end
	end
	local z = 0
	for _ in quellen do z += 1 end
	pruefe("Alle neuen Töne haben Nummern und einen Ersatz und verdrängen im Gefecht keinen Schuss", n >= 30 and #ohne == 0 and #laut == 0, n .. " Namen aus " .. z .. " Aufnahmen; ohne Ersatz " .. #ohne)
end
pruefe("Grundstimmung: Die Halle hat ihr eigenes Bett, die bisherige Aufnahme bleibt als Rückfall", #Ton.UMGEBUNG.lobby.id >= 2 and table.find(Ton.UMGEBUNG.lobby.id, 9112797280) ~= nil and Ton.UMGEBUNG.lobby.laut <= 0.16)

-- ---------- Halle ----------
do
	local z = {}
	for _, s in H.stellen do z[s.art] = (z[s.art] or 0) + 1 end
	local text = {}
	for _, a in { "automat", "drohne", "holo", "maschine", "schweissen", "statue", "theke", "truhe" } do table.insert(text, a .. " " .. (z[a] or 0)) end
	local da = true
	for _, a in { "automat", "drohne", "holo", "maschine", "schweissen", "statue", "theke", "truhe" } do da = da and (z[a] or 0) > 0 end
	pruefe("Halle: Jede Art Stelle wird an Namen und Merkmalen gefunden", da and #H.stoesse > 0 and #H.lampen > 0 and #H.waende > 0, table.concat(text, ", ") .. "; Fässer, Kisten, Pflanzen " .. #H.stoesse .. ", Lampen " .. #H.lampen .. ", Wände " .. #H.waende)
end
for _, w in { { "automat", "fx_geraetNah", "FxGlut" }, { "theke", "fx_servo", "FxFunken" }, { "statue", "fx_sog", "FxGlut" }, { "truhe", "kisteWackeln", "FxGlut" }, { "holo", "fx_rausch", "FxGlut" }, { "maschine", "fx_servo", "FxDampf" } } do
	hin(fern + V.new(0, 60, 0))
	lauf(3)
	local s = stelle(w[1])
	if not s then pruefe("Halle: " .. w[1], false, "nicht gefunden") continue end
	s.ab = 0
	local p = s.teil.Position
	local t, e, text = beob(function() hin(V.new(p.X, mitte.Y + 5, p.Z) + (mitte - p) * V.new(1, 0, 1) * 0.0001 + V.new(3, 0, 3)) end, 1.6)
	local t2 = beob(function() hin(fern + V.new(0, 60, 0)) lauf(0.5) hin(V.new(p.X + 3, mitte.Y + 5, p.Z + 3)) end, 1)
	pruefe("Halle: Beim Herangehen antwortet „" .. w[1] .. "“ mit Ton und Echo, gleich danach nicht noch einmal", (t[w[2]] or 0) > 0 and (e[w[3]] or 0) > 0 and s.ab > M.jetzt(), text .. "; zweites Mal " .. (t2[w[2]] or 0))
end
do -- Geräte
	local prompts = {}
	for _, d in lobby:GetDescendants() do if d.ClassName == "ProximityPrompt" and d:GetAttribute("Reiter") then table.insert(prompts, d) end end
	local nah, auf, arten = 0, 0, {}
	for _, pr in prompts do
		hin(pr.Parent.Position + V.new(4, 0, 4))
		lauf(2.2)
		local t = beob(function() PPS.PromptShown:Fire(pr) end, 0.4)
		if t.fx_geraetNah and t.fx_relais then nah += 1 end
		lauf(2)
		local t2, e2, text = beob(function() PPS.PromptTriggered:Fire(pr) end, 0.5)
		if t2.fx_dampf and (e2.FxDampf or 0) > 0 and (e2.FxGlut or 0) > 0 then auf += 1 end
		arten[text] = true
	end
	local n = 0
	for _ in arten do n += 1 end
	pruefe("Geräte: Jedes piept beim Herantreten und zischt, dampft und leuchtet beim Öffnen", #prompts > 0 and nah == #prompts and auf == #prompts, nah .. "/" .. auf .. " von " .. #prompts .. " Geräten, " .. n .. " verschiedene Klänge")
	lauf(1)
	local t = beob(function() menueOffen = true end, 0.3)
	local t2 = beob(function() menueOffen = false end, 0.3)
	pruefe("Menü: Auf und Zu klingen verschieden", t.fx_menuAuf == 1 and t2.fx_menuZu == 1)
end
do -- Schweißen
	local s = stelle("schweissen")
	hin(s.teil.Position + V.new(18, 0, 18))
	local quelle = s.teil:FindFirstChild("Treiben")
	local an, wechsel, vor, n = 0, 0, quelle.Enabled, 0
	local t, e = beob(function()
		M.lauf(120, function() -- lang genug, dass der Zufall der Pausen (4 bis 11 s) sich ausgleicht
			RunService.Heartbeat:Fire(0.03)
			n += 1
			if quelle.Enabled then an += 1 end
			if quelle.Enabled ~= vor then wechsel += 1 vor = quelle.Enabled end
		end)
	end, 0.1)
	pruefe("Werkstatt: Geschweißt wird in Stößen mit Pausen statt ohne Ende, jeder Stoß knistert", (t.fx_knistern or 0) >= 10 and an / n > 0.08 and an / n < 0.45 and wechsel >= 20, string.format("%d Stöße in 120 s, %.0f %% der Zeit", t.fx_knistern or 0, an / n * 100))
	Lei.stufe = 2
	Lei.stufe = 3
end
do -- Drohne
	local s = stelle("drohne")
	local licht = s.teil.Parent:FindFirstChild("Licht")
	hin(s.teil.Position + V.new(0, -8, 0))
	lauf(1.5)
	pruefe("Drohnen: ziehen eine Lichtspur und surren, wenn man darunter steht", licht:FindFirstChild("FxSpur") ~= nil and s.schleife ~= nil and s.schleife.Looped == true, "Spur " .. tostring(licht:FindFirstChild("FxSpur") ~= nil) .. ", Schleife " .. tostring(s.schleife ~= nil) .. ", " .. K.schleifen .. " laufen, " .. K.klingt .. " klingen")
	hin(s.teil.Position + V.new(0, 90, 0))
	lauf(1.2)
	local n = 0
	for _, x in H.stellen do if x.schleife then n += 1 end end
	pruefe("Schleifen: Wer weggeht, hört sie nicht mehr – sie werden abgebaut", n == 0 and K.schleifen == 0, n .. " / " .. K.schleifen)
end
do -- seltene Geräusche
	hin(fern)
	local folge, zeit = {}, {}
	local echt = {}
	for k, f in H.SELTEN do
		echt[k] = f
		H.SELTEN[k] = function(o) table.insert(folge, k) table.insert(zeit, M.jetzt()) f(o) end
	end
	lauf(300)
	local doppelt, eng = 0, 0
	for i = 2, #folge do
		if folge[i] == folge[i - 1] then doppelt += 1 end
		if zeit[i] - zeit[i - 1] < 9 then eng += 1 end
	end
	for k, f in echt do H.SELTEN[k] = f end
	pruefe("Seltene Geräusche: in fünf Minuten 14 bis 34, nie zweimal dasselbe hintereinander, nie dichter als neun Sekunden", #folge >= 14 and #folge <= 34 and doppelt == 0 and eng == 0, #folge .. " Stück")
	for _, w in { { "schlag", "fx_metallFern" }, { "grollen", "fx_grollen" }, { "servo", "fx_servo" }, { "dampf", "fx_dampf", "FxDampf" }, { "lampe", "fx_funke", "FxFunken" } } do
		if w[1] == "lampe" then hin(H.lampen[1].Position - V.new(0, 12, 0)) end
		lauf(5)
		local t, e, text = beob(function() H.SELTEN[w[1]](cam.CFrame.Position) end, 1)
		pruefe("Seltene Geräusche: „" .. w[1] .. "“", (t[w[2]] or 0) > 0 and (not w[3] or (e[w[3]] or 0) > 0), text)
	end
	local l = H.lampen[1]
	menueOffen = true -- (nichts Zufälliges dazwischen)
	lauf(3)
	local f0 = l.Color
	local spruenge, vor = 0, l.Color
	H.lampeFlackert(l)
	M.lauf(2, function() if l.Color ~= vor then spruenge += 1 vor = l.Color end end)
	menueOffen = false
	pruefe("Lampe: setzt höchstens viermal um (kein Blitzen) und leuchtet danach genau wie vorher", spruenge <= 4 and l.Color == f0, spruenge .. " Wechsel")
end
do -- anrempeln
	local gutT = {}
	for _, name in { "Fass", "Kiste", "Topf" } do
		local ziel
		for _, t in H.stoesse do if t.Name == name and math.abs(t.Position.Y - mitte.Y - 4) < 4 then ziel = t break end end
		if not ziel then gutT[name] = "fehlt" continue end
		lauf(4)
		local von = V.new(ziel.Position.X, mitte.Y + 5, ziel.Position.Z) + V.new(9, 0, 0)
		local t, e, text = beob(function()
			for i = 0, 8 do hin(von - V.new(i * 1.6, 0, 0)) lauf(0.12) end
		end, 0.3)
		gutT[name] = if (t.fx_blech or t.fx_aufHolz or t.fx_blatt) and ((e.FxDampf or 0) + (e.FxSplitter or 0) + (e.FxFunken or 0)) > 0 then nil else text
		if gutT[name] == "" then gutT[name] = "still" end
	end
	local text = {}
	for k, v in gutT do table.insert(text, k .. " " .. v) end
	pruefe("Anrempeln: Fass scheppert, Kiste klopft, Pflanze raschelt – mit Staub, Funken oder Blättern", #text == 0, table.concat(text, "; "))
end
do -- anziehen, Aura, Level, Aufgabe
	hin(fern)
	lauf(2)
	local t, e, text = beob(function()
		local neu = figur(ichF.PrimaryPart.Position, 5)
		ich.Character = neu
		ichF:Destroy()
		ichF = neu
	end, 0.6)
	pruefe("Anziehen: Ein neuer Skin sitzt mit Zischen, Klack, Dampf und Funken", t.fx_kleid == 1 and (e.FxDampf or 0) > 0 and (e.FxFunken or 0) > 0, text)
	lauf(1)
	local t2, e2, text2 = beob(function() ichF:SetAttribute("Aura", 3) end, 0.6)
	pruefe("Aura: Beim Anlegen steigt Glut im Ring auf", t2.fx_sog == 1 and (e2.FxGlut or 0) > 0, text2)
	local Prof = Netz.holen("Profil").OnClientEvent
	Prof:Fire({ gesamt = 5, aufgaben = { { fertig = false }, { fertig = false } } })
	lauf(2)
	local t3, e3, text3 = beob(function() Prof:Fire({ gesamt = 6, aufgaben = { { fertig = false }, { fertig = false } } }) end, 1.2)
	pruefe("Level: Glut steigt dreimal um den Roboter hoch", (e3.FxGlut or 0) >= 30 and t3.fx_tief == 1, text3)
	lauf(2)
	local t4, e4, text4 = beob(function() Prof:Fire({ gesamt = 6, aufgaben = { { fertig = true }, { fertig = false } } }) end, 0.6)
	local t5 = beob(function() Prof:Fire({ gesamt = 6, aufgaben = { { fertig = true }, { fertig = false } } }) end, 0.6)
	pruefe("Aufgabe geschafft: Ton und Glut, einmal", t4.aufgabe == 1 and (e4.FxGlut or 0) > 0 and not t5.aufgabe, text4)
end

-- ---------- Match ----------
local feld = V.new(0, 5, 0)
hin(feld)
lauf(2)
do
	local Mat = M.Enum.Material
	local text, ok = {}, true
	local klang = {}
	for _, w in { { "Metall", Mat.Metal }, { "Holz", Mat.WoodPlanks }, { "Stein", Mat.Concrete }, { "Schnee", Mat.Snow }, { "Erde", Mat.Grass }, { "Glas", Mat.Glass } } do
		lauf(0.5)
		local t, _, x = beob(function() Waffe.nachEinschlag(feld + V.new(0, 0, -20), V.new(0, 0, 1), w[2], V.new(0, 0, -1), true) end, 0.1)
		klang[x] = true
		table.insert(text, w[1] .. " " .. x)
		if x == "" then ok = false end
	end
	local n = 0
	for _ in klang do n += 1 end
	pruefe("Eigene Kugel: Jeder Stoff klingt anders", ok and n == 6, table.concat(text, ", "))
	lauf(1)
	local t, e, x = beob(function() Waffe.nachEinschlag(feld + V.new(0, 0, -20), V.new(0, 0, 1), Mat.Metal, V.new(1, 0, -0.2).Unit, true) end, 0.1)
	pruefe("Eigene Kugel: flach auf Metall prallt sie hörbar ab, mit Funken", t.fx_abpraller == 1 and (e.FxFunken or 0) > 0, x)
	lauf(1)
	local n0 = #M.gespielt
	M.lauf(2, function() Waffe.nachEinschlag(feld + V.new(0, 0, -20), V.new(0, 0, 1), Mat.Metal, V.new(0, 0, -1), true) end)
	pruefe("Eigene Kugel: Auch Dauerfeuer gibt höchstens 14 Einschläge je Sekunde", (#M.gespielt - n0) / 2 <= 14, string.format("%.0f je Sekunde", (#M.gespielt - n0) / 2))
end
do
	local We = Netz.holen("Waffe").OnClientEvent
	We:Fire({ wi = 1 })
	lauf(1)
	local t = beob(function() We:Fire({ wi = 4 }) end, 0.2)
	local t2 = beob(function() We:Fire({ wi = 4 }) end, 0.5)
	pruefe("Waffe: Eine andere Waffe rastet beim Ziehen ein, dieselbe nicht", t.fx_ziehen == 1 and not t2.fx_ziehen, K.klingt .. " klingen, " .. Ton.zahl() .. " Stimmen")
	Waffe.w, Waffe.ammo, Waffe.zielt = { mag = 30 }, 30, false
	lauf(1)
	local a = beob(function() Waffe.zielt = true end, 0.3)
	local b = beob(function() Waffe.zielt = false end, 0.3)
	pruefe("Waffe: Anlegen und Absetzen klicken leise", a.fx_anlegen == 1 and b.fx_anlegen == 1)
	local tick, ab = 0, nil
	for n = 29, 0, -1 do
		local t3 = beob(function() Waffe.ammo = n end, 0.12)
		if t3.fx_knapp then
			tick += 1
			ab = ab or n
		end
	end
	pruefe("Waffe: Das letzte Viertel des Magazins tickt mit (nicht der leere Schuss)", ab == 7 and tick == 7, "ab " .. tostring(ab) .. " Patronen, " .. tick .. "-mal")
end
do
	local h = ichF:FindFirstChildOfClass("Humanoid")
	lauf(1)
	local function neuesLeben()
		local neu = figur(feld)
		ich.Character = neu
		ichF:Destroy()
		ichF = neu
	end
	local lobbyT = beob(neuesLeben, 1.2) -- in der Lobby (kein Match): nichts davon
	Netz.holen("Stand").OnClientEvent:Fire({ phase = "spiel", modus = "dm" })
	local t, e, x = beob(neuesLeben, 0.5)
	local saum = ich.PlayerGui:FindFirstChild("Effektsaum")
	pruefe("Wieder da: Rauschen, Ring, Glut und Lichtsaum am Rand", t.fx_kehrt == 1 and not lobbyT.fx_kehrt and (e.FxGlut or 0) > 0 and saum ~= nil, x)
	if not saum then ende() end
	local breit = 0
	for _, f in saum:GetChildren() do breit += f.Size.X.Scale end
	pruefe("Lichtsaum: Drei Viertel des Bildes bleiben frei, und nichts wird übersetzt", breit <= 0.27 and saum.AutoLocalize == false, string.format("%.0f %% des Bildes", breit * 100))
	lauf(1)
	local w = ichF.PrimaryPart
	h = ichF:FindFirstChildOfClass("Humanoid")
	local function landen(v: number)
		return beob(function()
			h.FloorMaterial = M.Enum.Material.Air
			w.AssemblyLinearVelocity = V.new(0, -v, 0)
			G.bild()
			h.FloorMaterial = M.Enum.Material.Concrete
			w.AssemblyLinearVelocity = V.zero
			G.bild()
		end, 0.7)
	end
	local s1 = landen(39)
	local s2, e2, x2 = landen(80)
	pruefe("Landung: Aus großer Höhe scheppert es und Splitter fliegen, ein gewöhnlicher Sprung nicht", not s1.fx_schwer and s2.fx_schwer == 1 and (e2.FxSplitter or 0) > 0, x2)
	h.Health = 100
	local v = beob(function() end, 6)
	h.Health = 20
	local n, e3 = beob(function() end, 6)
	h.Health = 100
	pruefe("Wenig Leben: Es knistert und Funken fallen, aber nur dann", not v.fx_funke and (n.fx_funke or 0) >= 2 and n.fx_funke <= 5 and (e3.FxFunken or 0) > 0, (n.fx_funke or 0) .. "-mal in 6 s")
end
do
	local St, Ef = Netz.holen("Stand").OnClientEvent, Netz.holen("Effekt").OnClientEvent
	local function stand(ups: any, lebende: number)
		local tafel = { { uid = ich.UserId, lebt = true } }
		for i = 1, 5 do table.insert(tafel, { id = i, lebt = i <= lebende }) end
		St:Fire({ phase = "spiel", modus = "kl", klPhase = "kampf", ups = ups, tafel = tafel })
	end
	stand({}, 3)
	lauf(1)
	local t, e, x = beob(function() stand({ feuer = 1 }, 3) end, 0.5)
	pruefe("Neue Fähigkeit: Klang, goldener Ring und Saum", t.fx_kraft == 1 and (e.FxGlut or 0) > 0, x)
	local t2 = beob(function() stand({ feuer = 1 }, 2) end, 0.5)
	local t3 = beob(function() stand({ feuer = 1 }, 1) stand({ feuer = 1 }, 1) end, 0.5)
	pruefe("Letzter Gegner: ein tiefer Schlag, genau einmal", not t2.fx_tief and t3.fx_tief == 1)
	St:Fire({ phase = "pause" })
	lauf(1)
	local a, ea, xa = beob(function() Ef:Fire("wort", { ton = "schild", fern = true, pos = feld + V.new(0, 1, -9) }) end, 0.4)
	pruefe("Schild gebrochen: Scherben und Funken fliegen", (ea.FxSplitter or 0) > 0 and (ea.FxFunken or 0) > 0 and a.fx_funke == 1, xa)
	lauf(1)
	local b, eb, xb = beob(function() Ef:Fire("kill", { pos = feld + V.new(0, 0, -20) }) end, 1.8)
	local c = beob(function() Ef:Fire("kill", { pos = feld + V.new(0, 0, -120) }) end, 1.8)
	pruefe("Roboter zerlegt: scheppert zusammen und funkt nach – weit weg bleibt es still", b.fx_zerfall == 1 and (eb.FxFunken or 0) > 0 and not c.fx_zerfall, xb)
	lauf(1)
	local d, ed, xd = beob(function() Ef:Fire("explosion", { pos = feld + V.new(0, 0, -30), r = 12 }) end, 1)
	pruefe("Nach der Explosion: Trümmer prasseln, Glut steigt auf", d.fx_prasseln == 1 and (ed.FxGlut or 0) > 0, xd)
	lauf(1)
	local n0 = #M.gespielt
	local f = beob(function() Ef:Fire("explosion", { pos = feld + V.new(0, 0, -200), r = 12 }) M.lauf(0.2) n0 = #M.gespielt - n0 end, 0.6)
	pruefe("Ferne Explosion: Der Nachhall kommt mit Verspätung", f.fx_grollen == 1)
	lauf(1)
	local z, ez, xz = beob(function() local m = figur(feld + V.new(0, 0, -12)) m:SetAttribute("Zombie", true) end, 1)
	pruefe("Zombie gräbt sich aus: Erde fliegt und es grollt", z.fx_graben == 1 and (ez.FxSplitter or 0) > 0, xz)
end

-- ---------- Obergrenzen: alles auf einmal ----------
do
	local Ef = Netz.holen("Effekt").OnClientEvent
	hin(feld)
	lauf(4)
	for _, stufe in { 1, 2, 3 } do
		Lei.stufe = stufe
		lauf(3)
		K.meistTon, K.meistTeilchen = 0, 0
		local summe0, n = 0, 0
		local vor = kopie(M.teilchen)
		M.lauf(10, function()
			RunService.Heartbeat:Fire(0.03)
			n += 1
			local p = feld + V.new(math.random(-20, 20), 0, math.random(-30, -5))
			if n % 3 == 0 then Ef:Fire("kill", { pos = p }) end
			if n % 4 == 0 then Ef:Fire("explosion", { pos = p, r = 12 }) end
			if n % 5 == 0 then Ef:Fire("wort", { ton = "schild", fern = true, pos = p }) end
			Waffe.nachEinschlag(p, V.new(0, 0, 1), M.Enum.Material.Metal, V.new(1, 0, -0.2).Unit, true)
		end)
		local nur = 0
		for k, v in M.teilchen do if string.sub(k, 1, 2) == "Fx" then nur += v - (vor[k] or 0) end end
		pruefe("Obergrenze, Grafik " .. ({ "Niedrig", "Mittel", "Hoch" })[stufe] .. ": höchstens " .. K.TOENE .. " Töne und " .. K.GRENZE[stufe] .. " Teilchen zugleich, auch im dichtesten Gefecht", K.TOENE <= 8 and K.meistTon <= 8 and K.meistTeilchen <= K.GRENZE[stufe],
			K.meistTon .. " Töne, " .. K.meistTeilchen .. " Teilchen, " .. string.format("%.0f je Sekunde", nur / 10))
	end
	Lei.stufe = 3
	lauf(6)
	pruefe("Obergrenze: Die Zähler gehen auf null zurück", K.klingt == 0 and K.fliegt == 0, K.klingt .. " / " .. K.fliegt)
	-- eine Minute durch die Halle gehen: wie viel klingt?
	K.meistTon, K.meistTeilchen = 0, 0
	local n0 = #M.gespielt
	local i = 0
	M.lauf(60, function()
		i += 1
		local a = i * 0.0045
		hin(mitte + V.new(math.cos(a) * 34, 5, math.sin(a) * 34))
		RunService.Heartbeat:Fire(0.03)
	end)
	pruefe("Rundgang: In einer Minute durch die Halle klingen 8 bis 90 Töne, höchstens acht zugleich", #M.gespielt - n0 >= 8 and #M.gespielt - n0 <= 90 and K.meistTon <= 8, (#M.gespielt - n0) .. " Töne, höchstens " .. K.meistTon .. " zugleich, " .. K.meistTeilchen .. " Teilchen zugleich")
	hin(fern + V.new(0, 0, 40))
	lauf(4)
	n0 = #M.gespielt
	lauf(120)
	local je = (#M.gespielt - n0) / 2
	pruefe("Stehen bleiben: Wer nur dasteht, hört höchstens zwölf Einzeltöne je Minute", je >= 2 and je <= 12, string.format("%.0f je Minute", je))
	local fest = 0
	for _, d in workspace:GetDescendants() do if string.sub(d.Name, 1, 6) == "Effekt" and d.ClassName == "Part" and (d.CanCollide or d.CanQuery or d.CanTouch) then fest += 1 end end
	pruefe("Niemand stößt an den Effekten an, kein Schuss trifft sie", fest == 0)
	local boese = 0
	for _, f in M.fehler do boese += 1 if boese <= 3 then print("     " .. f) end end
	pruefe("Keine Fehler unterwegs", boese == 0, tostring(boese))
end
ende()
