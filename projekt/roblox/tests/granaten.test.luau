-- ===== Zombies: Granaten – am echten Server (siehe tests/granaten.sh) =====
ZZ.runde = 3
Zm.zustand.werte = Wel.werte(3, 3)
ruhe()
M.lauf(0.6)
local k, b = kampf(A), kampf(B)
local function warte(sek: number) M.lauf(sek) ruhe() end
local function gib(art: string, n: number?) k.zm.art, k.zm.n = art, n or 4 end
-- Freie Stelle: mitten in der Pforte (Startraum) räumt die Prüfung selbst auf, damit keine Kiste von Teil A dazwischensteht
local R0 = ZK.RAEUME.halle
local mitte = V3.new(0, 0, 0)
do -- Testplatz: eigene, leere Karte aus Boden, Decke, einer Wand und einem Stockwerk darüber
	local ord = Karten.ordner
	ord:ClearAllChildren()
	local function kasten(name: string, x: number, y: number, z: number, px: number, py: number, pz: number)
		local p = M.Instance.new("Part")
		p.Name, p.Anchored = name, true
		p.Size, p.CFrame = V3.new(x, y, z), M.CFrame.new(px, py, pz)
		p.Parent = ord
	end
	kasten("Boden", 200, 2, 200, 0, -1, 0)
	kasten("Decke", 200, 2, 200, 0, 17, 0) -- Unterkante 16, darüber steht man auf 18
	kasten("Wand", 60, 16, 2, 0, 8, 40) -- bei z = 39 bis 41
end
warte(0.3)
local Karte = Karten.strahlKarte()
local function wirkung(): any return effekt("zmWirkung") end
local function steh0() steh(A, mitte) steh(B, V3.new(0, 0, -6)) end

-- ---------- 1) Bahn ----------
do
	local function strahl(p: any, w: any): (any, any)
		local t = workspace:Raycast(p, w, Karte)
		if t then return t.Position, (function() -- die Nachbildung kennt nur den Strahl zurück als Normale: hier die echte
			local q = t.Position
			if math.abs(q.Y) < 0.01 then return V3.new(0, 1, 0) elseif math.abs(q.Y - 16) < 0.01 then return V3.new(0, -1, 0) else return V3.new(0, 0, if w.Z > 0 then -1 else 1) end
		end)() end
		return nil, nil
	end
	local auge = V3.new(0, 3.8, 0)
	for _, g in W.GRANATEN do
		local l = W.flug(auge, V3.new(0, 0.2, 1), g, strahl)
		local e = l[#l]
		local durch, tief, hoch = false, false, false
		for _, p in l do if p.Z > 39 then durch = true end if p.Y < 0 then tief = true end if p.Y > 16 then hoch = true end end
		pruefe(g.n .. ": fliegt, landet, geht nie durch Wand, Decke oder Boden", not durch and not tief and not hoch and e.Y < 6 and e.Z > 15, string.format("%.1f weit, %.2f s", e.Z, (#l - 1) * W.BAHN_TAKT))
	end
	local steil = W.flug(auge, V3.new(0, 1, 0.05), W.GRANATE.splitter, strahl)
	local ueber = false
	for _, p in steil do if p.Y > 16 then ueber = true end end
	pruefe("Steil nach oben: prallt an der Decke ab, landet nicht im Stockwerk darüber", not ueber and steil[#steil].Y < 12)
	local wand = W.flug(V3.new(0, 3.8, 30), V3.new(0, 0, 1), W.GRANATE.splitter, strahl)
	pruefe("Gegen die Wand: prallt zurück", wand[#wand].Z < 38.9, wand[#wand].Z)
	local kalt = W.flug(V3.new(0, 3.8, 30), V3.new(0, 0, 1), W.GRANATE.kaelte, strahl)
	pruefe("Kälte und Feuer gehen beim ersten Aufprall hoch", #kalt < 8 and kalt[#kalt].Z > 38, #kalt)
	local offen = W.flug(V3.new(0, 3.8, 0), V3.new(0, 0, 1), W.GRANATE.kaelte, function() return nil, nil end)
	pruefe("Ohne Boden (Abgrund) hört die Bahn nach der Zeit auf", #offen <= 62)
end

-- ---------- 2) Wurf: was der Server ablehnt ----------
do
	steh0()
	gib("splitter")
	local v = V3.new(0, 0, 1)
	for _, x in { 0, "a", {}, V3.new(0 / 0, 0, 1), V3.new(math.huge, 0, 0), V3.new(0, 0, 0), V3.new(0, 0, 50), true } do tun(A, "zmWurf", x) end
	tun(A, "zmWurf") warte(0.2)
	pruefe("Unsinnige Richtungen: kein Wurf, kein Fehler", k.zm.n == 4)
	tun(A, "zmWurf", v) tun(A, "zmWurf", v) tun(A, "zmWurf", v)
	pruefe("Dreimal im selben Augenblick: eine fliegt", k.zm.n == 3 and effekt("zmGranate").art == "splitter", k.zm.n)
	warte(0.85) tun(A, "zmWurf", v)
	pruefe("Nach 0,8 Sekunden die nächste", k.zm.n == 2)
	warte(0.85) gib("splitter", 0) tun(A, "zmWurf", v)
	pruefe("Vorrat leer: kein Wurf", k.zm.n == 0)
	gib("splitter", 4) k.lebt = false tun(A, "zmWurf", v) k.lebt = true
	pruefe("Wer am Boden liegt, wirft nicht", k.zm.n == 4)
	warte(1)
	local p = effekt("zmGranate").punkte
	pruefe("Sie fliegt vom Kopf des Werfers los, nicht von einer gemeldeten Stelle", (p[1] - k.wurzel.Position).Magnitude < 2)
	ZZ.modus = "dm" tun(A, "zmWurf", v) Gr.werfen(A, v) ZZ.modus = "zm"
	pruefe("In anderen Spielarten gibt es keine Granaten", k.zm.n == 4)
	ZZ.phase = "ende" tun(A, "zmWurf", v) Gr.werfen(A, v) ZZ.phase = "spiel"
	pruefe("Nach dem Match auch nicht", k.zm.n == 4)
end

-- ---------- 3) Wirkung ----------
local function reihe(zs: { any }): { number } local l = {} for i, z in zs do l[i] = if z.lebt then z.hp / z.maxHp else 0 end return l end
do -- Splitter
	weg() steh0() k.kills0 = k.k
	local ort = V3.new(0, 0.3, 20)
	local nah, rand, fern = zombie(V3.new(3, 0, 20)), zombie(V3.new(13, 0, 20)), zombie(V3.new(20, 0, 20))
	local oben, wand = zombie(V3.new(0, 18, 20)), zombie(V3.new(0, 0, 44))
	k.hp, b.hp = 100, 100 steh(B, V3.new(1, 0, 20)) k.schutzBis, b.schutzBis = 0, 0
	local pk = k.punkte
	Gr.wirken(W.GRANATE.splitter, ort, k)
	local l = reihe({ nah, rand, fern, oben })
	pruefe("Splitter: nah zerlegt, am Rand verletzt, weiter weg nichts", l[1] == 0 and l[2] > 0.3 and l[2] < 0.75 and l[3] == 1, string.format("%.2f %.2f %.2f", l[1], l[2], l[3]))
	pruefe("Splitter: nichts ein Stockwerk höher", l[4] == 1)
	pruefe("Splitter: Mitspieler und Werfer bleiben heil", k.hp == 100 and b.hp == 100)
	pruefe("Splitter: Treffer und Abschuss gehören dem Werfer", k.k == k.kills0 + 1 and k.punkte > pk, k.punkte - pk)
	Gr.wirken(W.GRANATE.splitter, V3.new(0, 1, 37), k)
	pruefe("Splitter: Die Wand schützt", wand.hp == wand.maxHp)
	Gr.wirken(W.GRANATE.splitter, V3.new(0, 1, 47), k)
	pruefe("Gegenprobe: auf seiner Seite der Wand trifft es ihn", wand.hp < wand.maxHp)
	k.zmStufen = { kraft = 20 }
	local z = zombie(V3.new(-30, 0, 0))
	Gr.wirken(W.GRANATE.splitter, V3.new(-30 + 12, 0.5, 0), k)
	local stark = z.hp / z.maxHp
	k.zmStufen = {}
	local z2 = zombie(V3.new(30, 0, 0))
	Gr.wirken(W.GRANATE.splitter, V3.new(30 - 12, 0.5, 0), k)
	pruefe("Granaten wachsen mit dem Leben der Zombies, nicht noch einmal mit der Verstärkung", math.abs(stark - z2.hp / z2.maxHp) < 1e-6)
	local boss = zombie(V3.new(60, 0, 0)) boss.istBoss = true
	Gr.wirken(W.GRANATE.splitter, V3.new(61, 0.5, 0), k)
	pruefe("Boss: genau 2 % seines Lebens", math.abs(boss.hp / boss.maxHp - 0.98) < 1e-6, boss.hp / boss.maxHp)
	weg()
end
do -- Kälte
	steh0()
	local z, boss = zombie(V3.new(3, 0, 20)), zombie(V3.new(-3, 0, 20)) boss.istBoss = true
	z.hum.WalkSpeed, boss.hum.WalkSpeed = 12, 12
	Gr.wirken(W.GRANATE.kaelte, V3.new(0, 0.3, 20), k)
	local steht = Kampf.zmDenken(z, k, 20)
	pruefe("Kälte: Er steht still und sieht so aus (Merkmal „Eis“)", steht == true and z.figur:GetAttribute("Eis") == true)
	pruefe("Kälte: Ein Boss friert nicht ein", boss.eisBis == nil)
	local zu = zombie(V3.new(4, 0, 22), 4) zu.zuendAb = M.jetzt() + 0.5
	Gr.frieren(zu, 3)
	pruefe("Kälte: Ein Zünder hört auf zu zählen", zu.zuendAb == nil)
	warte(5.3)
	Kampf.zmDenken(z, k, 20)
	pruefe("Nach 5 Sekunden taut er auf", z.eisBis == nil and z.figur:GetAttribute("Eis") == nil)
	weg()
end
do -- Brand
	steh0()
	local drin, draussen, oben = zombie(V3.new(0, 0, 20)), zombie(V3.new(16, 0, 20)), zombie(V3.new(0, 18, 20))
	drin.maxHp, drin.hp = 1000, 1000
	steh(B, V3.new(-7, 0, 20)) b.hp = 100 -- im Feuer, aber außer Reichweite der Hiebe
	local pk = k.punkte
	Gr.wirken(W.GRANATE.brand, V3.new(0, 0.2, 20), k)
	warte(2.1)
	pruefe("Brand: Leben sinkt Takt für Takt, dabei keine Punkte je Flamme", drin.hp < 700 and drin.lebt and k.punkte == pk, math.floor(drin.hp) .. " von 1000, Punkte +" .. (k.punkte - pk))
	local obenHp, oben0 = oben.hp, oben.maxHp -- (später springt er vom Stockwerk herunter: Zombies setzen nach)
	warte(3)
	pruefe("Brand: Der Abschuss zählt für den Werfer", not drin.lebt and k.punkte > pk, k.punkte - pk)
	pruefe("Brand: draußen, ein Stockwerk höher und beim Mitspieler nichts", draussen.hp == draussen.maxHp and obenHp == oben0 and b.hp >= 100, string.format("%d/%d %d/%d %d", draussen.hp, draussen.maxHp, obenHp, oben0, b.hp))
	warte(3.5)
	local spaet = zombie(V3.new(0, 0, 20)) warte(1)
	pruefe("Brand: nach 8 Sekunden aus", spaet.hp == spaet.maxHp and #Gr.zustand.felder == 0)
	weg()
end
do -- Magnet
	steh0()
	local z, fern = zombie(V3.new(20, 0, 20)), zombie(V3.new(-60, 0, 20))
	z.hum.WalkSpeed, fern.hum.WalkSpeed = 12, 12
	Gr.wirken(W.GRANATE.magnet, V3.new(0, 0.3, 20), k)
	local a, c = Kampf.zmDenken(z, k, 20), Kampf.zmDenken(fern, k, 60)
	local nah = zombie(V3.new(1, 0, 20))
	pruefe("Magnet: lockt in der Nähe, wer weit weg ist, jagt weiter den Spieler", a == "selbst" and c ~= "selbst", tostring(a) .. " / " .. tostring(c))
	pruefe("Magnet: Am Ziel bleiben sie stehen", Kampf.zmDenken(nah, k, 20) == true)
	local boss = zombie(V3.new(5, 0, 20)) boss.istBoss = true
	pruefe("Magnet: Bosse lassen sich nicht locken", Kampf.zmDenken(boss, k, 20) ~= "selbst")
	warte(6.3)
	pruefe("Magnet: nach 6 Sekunden knallt es", not nah.lebt and #Gr.zustand.magnete == 0)
	pruefe("… und danach lockt er nicht mehr", Kampf.zmDenken(fern, k, 60) ~= "selbst")
	weg()
end

-- ---------- 4) Ganzer Wurf bis zum Knall ----------
do
	steh0() gib("splitter")
	tun(A, "zmWurf", V3.new(0, 0.2, 1))
	local g = effekt("zmGranate")
	local ende = g.punkte[#g.punkte]
	local z = zombie(V3.new(ende.X + 1, 0, ende.Z))
	local dauer = (#g.punkte - 1) * W.BAHN_TAKT
	warte(math.max(0.05, dauer - 0.3))
	local heil = z.lebt
	warte(0.6)
	pruefe("Vom Wurf bis zum Knall: erst wenn sie angekommen ist, dann am Ende ihrer Bahn", heil and not z.lebt and (wirkung().pos - ende).Magnitude < 0.01, string.format("%.2f s", dauer))
	-- Werfer geht, während sie fliegt
	local c2 = kampf(C)
	c2.zm.art, c2.zm.n = "splitter", 4
	steh(C, V3.new(-20, 0, 0)) tun(C, "zmWurf", V3.new(0, 0.2, 1))
	Sp.PlayerRemoving:Fire(C) C.Parent = nil
	local z2 = zombie(V3.new(-20, 0, effekt("zmGranate").punkte[#effekt("zmGranate").punkte].Z))
	warte(2.2)
	pruefe("Der Werfer verlässt das Spiel: Sie wirkt trotzdem, ohne Fehler", not z2.lebt)
	-- Match endet, während sie fliegt
	warte(1) gib("splitter") steh0() tun(A, "zmWurf", V3.new(0, 0.2, 1))
	local z3 = zombie(V3.new(0, 0, ende.Z))
	Zk.aus() warte(2.2)
	pruefe("Das Match endet im Flug: kein Knall mehr", z3.lebt and z3.hp == z3.maxHp)
	Zk.beginn()
	weg()
end
do -- Nachschub
	steh0() gib("splitter", 1) ZZ.runde = 5 M.lauf(0.4) ruhe()
	pruefe("Jede Welle bringt zwei neue", k.zm.n == 3, k.zm.n)
	ZZ.runde = 6 M.lauf(0.4) ruhe()
	pruefe("… aber nie mehr als vier", k.zm.n == 4, k.zm.n)
	k.zm.perks.werk, k.zm.werkAb, k.zm.n = true, M.jetzt() + 30, 1
	warte(29) local vorher = k.zm.n warte(2)
	pruefe("Granatenwerk: alle 30 Sekunden eine", vorher == 1 and k.zm.n == 2, vorher .. " → " .. k.zm.n)
end
print(string.format("granaten: %d gut, %d schlecht", gut, schlecht))
if schlecht > 0 then error("granaten: " .. schlecht .. " Prüfungen schlugen fehl", 0) end
