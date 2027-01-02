-- ===== Hauszier-Prüfungen =====
-- Die begehbaren Häuser waren bis R-4.13 von außen glatte Kästen, während an den Wänden daneben Tafeln, Rohre und Fugen hingen.
if not game:GetService("Players").LocalPlayer then M.spieler("Probe", 1, true) end
local Karten, D, ID = holen("server/Karten"), holen("shared/Daten"), holen("shared/InnenDaten")
local Lei, Zier, MW, HZ = holen("client/Leistung"), holen("client/Zierwerk"), holen("client/Mauerwerk"), holen("client/Hauszier")
local V3, CF = M.Vector3.new, M.CFrame
local gut, schlecht = 0, 0
local function pruefe(was: string, ok: boolean, mehr: string?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. was .. (if mehr and mehr ~= "" then "  (" .. mehr .. ")" else ""))
end
local function kurz(l: { string }): string -- von jeder Art nur ein Beispiel
	local da, zahl, k = {}, #l, {}
	for _, s in l do
		local art = string.gsub(s, "[%d%.%-/]+", "")
		if not da[art] then da[art] = true table.insert(k, s) end
	end
	return zahl .. (if zahl > 0 then ": " .. table.concat(k, "; ", 1, math.min(14, #k)) else "")
end
local function halb(o: any, g: any): (number, number, number)
	local r, u, l = o.RightVector, o.UpVector, o.LookVector
	return (math.abs(r.X) * g.X + math.abs(u.X) * g.Y + math.abs(l.X) * g.Z) / 2, (math.abs(r.Y) * g.X + math.abs(u.Y) * g.Y + math.abs(l.Y) * g.Z) / 2, (math.abs(r.Z) * g.X + math.abs(u.Z) * g.Y + math.abs(l.Z) * g.Z) / 2
end
-- gerade = alle Kanten liegen an den Achsen des Hauses (nur solche Flächen können aufeinander flackern)
local function gerade(o: any): boolean
	for _, v in { o.RightVector, o.UpVector } do
		if math.max(math.abs(v.X), math.abs(v.Y), math.abs(v.Z)) < 0.9999 then return false end
	end
	return true
end
local L, B = ID.LANG / 2, ID.BREIT / 2
local OFFEN = {} -- hier muss Luft sein: beide Türen, vier Fenster, das Stirnfenster (an der Seite, an der es ist); schon ein Stück vor der Wand
for _, s in { -1, 1 } do
	table.insert(OFFEN, { -ID.TUER / 2, ID.TUER / 2, 0.35, ID.STURZ, s * (B - 0.5), 1.6, "Tür" })
	for _, u in { -1, 1 } do
		table.insert(OFFEN, { math.min(u * ID.FENSTER.innen, u * ID.FENSTER.aussen), math.max(u * ID.FENSTER.innen, u * ID.FENSTER.aussen), ID.FENSTER.unten, ID.STURZ, s * (B - 0.5), 1.6, "Fenster" })
	end
end
local fertig, leer, zuViel, vor, versperrt, fest, flacker, mittel, niedrig, ohne = {}, {}, {}, {}, {}, {}, {}, {}, {}, {}
local fremd = {}
local haeuser, proHaus, proMauer, arten = 0, {}, {}, {}
local EPS = 0.004
for nr, m in D.KARTEN do
	if nr == D.RAKETENKARTE or (NUR_KARTEN ~= "" and not string.find("," .. NUR_KARTEN .. ",", "," .. m.n .. ",", 1, true)) then continue end
	Karten.bauen(nr)
	for _, stufe in { 3, 2, 1 } do
		Lei.stufe = stufe
		local da = false
		for versuch = 1, 2500 do
			Zier.pruefen() MW.pruefen()
			M.lauf(0.03)
			if Zier.fertig and MW.fertig or stufe == 1 and versuch > 30 then da = true break end
		end
		if not da then table.insert(fertig, m.n .. " Stufe " .. stufe) end
		local ordner = workspace:FindFirstChild("Mauerwerk")
		local meine = {}
		for _, t in if ordner then ordner:GetChildren() else {} do
			if t.Name == "Hauszier" then table.insert(meine, t) end
		end
		local bauten = {}
		for _, mo in workspace.Karte:GetChildren() do
			if mo.Name == "Innenbau" then table.insert(bauten, mo) end
		end
		if stufe == 1 then
			if #meine > 0 or ordner and #ordner:GetChildren() > 0 then table.insert(niedrig, m.n .. " " .. #meine) end
			continue
		end
		if stufe == 2 then
			if #meine > #bauten * HZ.HOECHSTENS[2] or #meine < #bauten * 25 then table.insert(mittel, m.n .. string.format(" %.0f je Haus", #meine / #bauten)) end
			continue
		end
		for a, n in HZ.art do arten[a] = (arten[a] or 0) + n end
		local alles = {}
		for _, w in { workspace.Karte, workspace:FindFirstChild("Zierwerk"), ordner } do
			for _, t in w:GetDescendants() do
				if t:IsA("BasePart") and t.Transparency < 0.9 then table.insert(alles, t) end
			end
		end
		for _, t in meine do
			if t.CanCollide or t.CanQuery or t.CanTouch or t.CastShadow or not t.Anchored then table.insert(fest, m.n) end
		end
		for h, mo in bauten do
			haeuser += 1
			local ux, uz, ox, oz = 1e9, 1e9, -1e9, -1e9
			for _, t in mo:GetChildren() do
				if t.Name ~= "Innenwand" then continue end
				local hx, _, hz = halb(t.CFrame, t.Size)
				ux, uz, ox, oz = math.min(ux, t.Position.X - hx), math.min(uz, t.Position.Z - hz), math.max(ox, t.Position.X + hx), math.max(oz, t.Position.Z + hz)
			end
			local quer = ox - ux < oz - uz
			local haus = CF.new((ux + ox) / 2, 0, (uz + oz) / 2) * (if quer then CF.Angles(0, math.pi / 2, 0) else CF.new())
			local wo = m.n .. " Haus " .. h
			local nah, zier, mauer = {}, {}, 0
			for _, t in alles do
				local o = haus:ToObjectSpace(t.CFrame)
				local p = o.Position
				local hx, hy, hz = halb(o, t.Size)
				if math.abs(p.X) - hx > L + 2 or math.abs(p.Z) - hz > B + 2 then continue end
				local e = { t = t, p = p, hx = hx, hy = hy, hz = hz, gerade = gerade(o) and tostring(t.Shape or "Block"):match("Block") ~= nil and not t:FindFirstChildOfClass("SpecialMesh") }
				table.insert(nah, e)
				if t.Name == "Hauszier" then table.insert(zier, e)
				elseif t.Name == "Mauerwerk" and (math.abs(math.abs(p.X) - L) < 0.7 and math.abs(p.Z) < B + 0.7 or math.abs(math.abs(p.Z) - B) < 0.7 and math.abs(p.X) < L + 0.7) then mauer += 1 end
			end
			table.insert(proHaus, #zier)
			table.insert(proMauer, mauer)
			if #zier > HZ.HOECHSTENS[3] then table.insert(zuViel, wo .. " " .. #zier) end
			-- jede der vier Seiten: Teile von hier und vom Mauerwerk
			local seiten = { 0, 0, 0, 0 }
			for _, e in nah do
				if e.t.Name ~= "Hauszier" and e.t.Name ~= "Mauerwerk" or e.p.Y > ID.HOCH + 0.5 then continue end
				if math.abs(e.p.Z - B) < 0.8 then seiten[1] += 1 elseif math.abs(e.p.Z + B) < 0.8 then seiten[2] += 1 end
				if math.abs(e.p.X - L) < 0.8 then seiten[3] += 1 elseif math.abs(e.p.X + L) < 0.8 then seiten[4] += 1 end
			end
			if math.min(seiten[1], seiten[2]) < 40 or math.min(seiten[3], seiten[4]) < 14 or mauer < 12 then table.insert(leer, wo .. string.format(" %d/%d/%d/%d, Mauerwerk %d", seiten[1], seiten[2], seiten[3], seiten[4], mauer)) end
			-- Pfosten links und rechts an beiden Türen und an allen vier Fenstern
			for _, o in OFFEN do
				for _, x in { o[1], o[2] } do
					local steht = false
					for _, e in zier do
						if math.abs(e.p.Z - math.sign(o[5]) * B) < 0.5 and e.hy > 0.3 and math.abs(math.abs(e.p.X - x) - e.hx) < 0.08 and e.p.Y > o[3] and e.p.Y < o[4] then steht = true break end
					end
					if not steht then table.insert(ohne, wo .. " " .. o[7] .. string.format(" %.1f", x)) end
				end
			end
			for _, e in zier do
				if e.p.Y - e.hy < 9 and (math.abs(e.p.X) + e.hx > L + HZ.VOR + 0.06 or math.abs(e.p.Z) + e.hz > B + HZ.VOR + 0.06) then
					table.insert(vor, wo .. string.format(" %.2f bei %.1f/%.1f/%.1f", math.max(math.abs(e.p.X) + e.hx - L, math.abs(e.p.Z) + e.hz - B), e.p.X, e.p.Y, e.p.Z))
				end
				for _, o in OFFEN do
					if e.p.X - e.hx < o[2] - 0.02 and e.p.X + e.hx > o[1] + 0.02 and e.p.Y - e.hy < o[4] - 0.02 and e.p.Y + e.hy > o[3] + 0.02 and math.abs(e.p.Z - o[5]) < e.hz + o[6] then
						table.insert(versperrt, wo .. " " .. o[7] .. string.format(" bei %.1f/%.1f/%.1f (%.1f×%.1f×%.1f)", e.p.X, e.p.Y, e.p.Z, e.hx * 2, e.hy * 2, e.hz * 2))
					end
				end
				-- steckt es in etwas, das schon da hing (Spielereien, Schilder)?
				for _, a in nah do
					local n = a.t.Name
					if n == "Hauszier" or n == "Mauerwerk" or n == "Innenwand" or a.t.Parent.Name == "Innenraum" or a.p.Y + a.hy < 0.4 or not a.gerade then continue end
					local tief = math.min(e.hx + a.hx - math.abs(e.p.X - a.p.X), e.hy + a.hy - math.abs(e.p.Y - a.p.Y), e.hz + a.hz - math.abs(e.p.Z - a.p.Z))
					if tief > 0.06 then table.insert(fremd, wo .. string.format(" %s %.2f tief in %.1f×%.1f×%.1f bei %.1f/%.1f/%.1f", n, tief, e.hx * 2, e.hy * 2, e.hz * 2, e.p.X, e.p.Y, e.p.Z)) end
				end
				-- zwei Flächen auf derselben Ebene, die in dieselbe Richtung schauen und sich überdecken, flackern – außer sie haben dieselbe Farbe und denselben Stoff
				if not e.gerade then continue end
				for _, a in nah do
					if a == e or not a.gerade or a.t.Color == e.t.Color and a.t.Material == e.t.Material then continue end
					local P, Q = { e.p.X, e.p.Y, e.p.Z }, { a.p.X, a.p.Y, a.p.Z }
					local G, H = { e.hx, e.hy, e.hz }, { a.hx, a.hy, a.hz }
					local d = { G[1] + H[1] - math.abs(P[1] - Q[1]), G[2] + H[2] - math.abs(P[2] - Q[2]), G[3] + H[3] - math.abs(P[3] - Q[3]) }
					if d[1] < EPS or d[2] < EPS or d[3] < EPS then continue end
					for i = 1, 3 do
						local b, c = d[i % 3 + 1], d[(i + 1) % 3 + 1]
						if b < 0.03 or c < 0.03 or b * c < 0.02 then continue end
						for _, s in { -1, 1 } do
							if math.abs(P[i] + s * G[i] - Q[i] - s * H[i]) < EPS then
								-- steckt die Stelle ganz in etwas Drittem, sieht sie niemand
								local ort = {}
								for j = 1, 3 do ort[j] = if j == i then P[i] + s * (G[i] + 0.01) else (math.max(P[j] - G[j], Q[j] - H[j]) + math.min(P[j] + G[j], Q[j] + H[j])) / 2 end
								local zu = false
								for _, x in nah do
									if x.gerade and math.abs(ort[1] - x.p.X) < x.hx and math.abs(ort[2] - x.p.Y) < x.hy and math.abs(ort[3] - x.p.Z) < x.hz then zu = true break end
								end
								if not zu then table.insert(flacker, wo .. string.format(" %s %s %.1f/%.1f/%.1f (%.2f×%.2f×%.2f) mit %s (%.2f×%.2f×%.2f) Richtung %d, %.2f×%.2f", a.t.Name, e.t.Name, e.p.X, e.p.Y, e.p.Z, G[1] * 2, G[2] * 2, G[3] * 2, a.t.Name, H[1] * 2, H[2] * 2, H[3] * 2, i * s, b, c)) end
							end
						end
					end
				end
			end
		end
	end
end
table.sort(proHaus)
table.sort(proMauer)
local a = {}
for n, z in arten do table.insert(a, n .. " " .. z) end
table.sort(a)
pruefe("Alle Karten wurden fertig, auf jeder Karte stehen Häuser", #fertig == 0 and haeuser >= (if NUR_KARTEN == "" then 69 else 1), kurz(fertig) .. " unfertig, " .. haeuser .. " Häuser: " .. table.concat(a, ", "))
pruefe("Alle vier Seiten jedes Hauses haben Schmuck, dazu Tafeln, Rohre oder Kästen wie an den Wänden der Karte", #leer == 0, kurz(leer) .. string.format(" leer; je Haus %d bis %d Teile Schmuck, %d bis %d Mauerwerk", proHaus[1] or 0, proHaus[#proHaus] or 0, proMauer[1] or 0, proMauer[#proMauer] or 0))
pruefe("Jede Tür und jedes Fenster hat links und rechts einen Rahmen", #ohne == 0, kurz(ohne))
pruefe("Türen und Fenster bleiben frei zum Durchlaufen, Durchschauen und Durchschießen", #versperrt == 0, kurz(versperrt))
pruefe("Nichts steckt in Spielereien, Schildern oder anderer Zierde, die schon am Haus hängt", #fremd == 0, kurz(fremd))
pruefe("Unter 9 Studs Höhe steht nichts weiter als 0,64 Studs vor (sonst bräuchte es einen festen Körper)", #vor == 0, kurz(vor))
pruefe("Niemand stößt daran, kein Schuss trifft es, es wirft keinen Schatten", #fest == 0, kurz(fest))
pruefe("Nirgends liegen zwei verschiedene Flächen genau aufeinander (sonst flackert es)", #flacker == 0, kurz(flacker))
pruefe("„Hoch“: je Haus höchstens " .. HZ.HOECHSTENS[3] .. " Teile", #zuViel == 0, kurz(zuViel))
pruefe("„Mittel“: je Haus höchstens " .. HZ.HOECHSTENS[2] .. " Teile, aber Rahmen und Gesims sind da", #mittel == 0, kurz(mittel))
pruefe("„Niedrig“: nichts davon", #niedrig == 0, kurz(niedrig))
print(if schlecht == 0 then "hauszier: alle " .. gut .. " Prüfungen bestanden" else "hauszier: FEHLER")
if schlecht > 0 then error("hauszier: nicht alle Prüfungen bestanden", 0) end
