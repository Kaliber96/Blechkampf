--!strict
-- Auren, Bauanleitungen Teil 5: die aus dem Laden (Kaufteile.luau). Bisher eine: Warnlichter.
-- BODEN[Name](w) zeichnet den Kreis am Boden und gibt puls(k) zurück (kurz aufleuchten); BAU[Name](w) baut alles um den Körper.
local Werk = require(script.Parent.AuraWerk)
type Stift = Werk.Stift
type Bauer = Werk.Bauer
local C, V, CF, W = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local NEON, GLATT, METALL = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Metal
local sin, PI, ZWEI = math.sin, math.pi, math.pi * 2
local misch, schein, fleck, ort, grund, lichtreif, lagen, kreis = Werk.misch, Werk.schein, Werk.fleck, Werk.ort, Werk.grund, Werk.lichtreif, Werk.lagen, Werk.kreis

local BAU: { [string]: (Bauer) -> () } = {}
local BODEN: { [string]: (Bauer) -> (number) -> () } = {}
local A5 = {}
A5.RUNDE = 4 -- Sekunden, in denen die beiden Lampen einmal um den Roboter ziehen
A5.KEGEL = 2.6 -- Sekunden, in denen sich ihr Lichtkegel einmal dreht: ruhig wie an einem Baufahrzeug, kein Flackern

-- ---------- Warnlichter: zwei Rundumleuchten kreisen um den Roboter, ihr Schein wandert über den Boden ----------
BODEN["Warnlichter"] = function(w: Bauer): (number) -> ()
	local gelb, hell, dunkel = w.f[1], w.f[2], w.f[3]
	-- Absperrung: Kranz aus schrägen Streifen, dunkel und bernsteinfarben
	local kranz = w.siegel({ breit = 6, f = gelb, h = 1.3, fein = 60, rang = 1, malen = function(st: Stift)
		grund(st, C(30, 24, 16), gelb, 0.55)
		local n = if st.grob then 14 else 24
		for i = 0, n - 1 do
			local a, l = i / n * ZWEI, ZWEI / n * 0.52
			local x1, y1 = ort(a, 0.76)
			local x2, y2 = ort(a + l, 0.76)
			local x3, y3 = ort(a + l * 1.9, 0.9)
			local x4, y4 = ort(a + l * 0.9, 0.9)
			st.dreieck(x1, y1, x2, y2, x3, y3, gelb, 0.1)
			st.dreieck(x1, y1, x3, y3, x4, y4, gelb, 0.1)
		end
		lichtreif(st, 0.945, 0.01, gelb, hell)
		lichtreif(st, 0.72, 0.008, dunkel, gelb)
	end })
	-- zwei Lichtkegel, die gegenüber liegen und nach hinten weich auslaufen
	local kegel = w.siegel({ breit = 5.6, f = gelb, h = 1.5, fein = 40, rang = 2, malen = function(st: Stift)
		local n = if st.grob then 5 else 10
		for seite = 0, 1 do
			for i = 0, n - 1 do
				local a, b = seite * PI - i * 0.09, seite * PI - (i + 1) * 0.09
				local x1, y1 = ort(a, 0.7)
				local x2, y2 = ort(b, 0.7)
				st.dreieck(0, 0, x1, y1, x2, y2, misch(hell, gelb, i / n), 0.45 + 0.5 * i / n)
			end
		end
	end })
	return lagen(w, { { k = kranz, tempo = -0.12 }, { k = kegel, tempo = ZWEI / A5.KEGEL, ruhe = 0.8, atem = 0 } }, 6, gelb)
end

BAU["Warnlichter"] = function(w: Bauer)
	local gelb, hell, dunkel = w.f[1], w.f[2], w.f[3]
	schein(w, { gelb, dunkel }, 5.2, 0.16)
	if w.stufe < 2 then fleck(w, { gelb }, 5.2, 0.34) end -- sonst macht das der Lichthof des Bodens
	BODEN["Warnlichter"](w)
	for i = 0, 1 do
		-- Leuchte: schwarzer Sockel, bernsteinfarbene Haube, darin der hellere Brennkörper
		local g = w.hub()
		w.dran(g, "e", V(0.62, 0.26, 0.62), CF(0, -0.24, 0), C(40, 42, 52), METALL, 0)
		w.dran(g, "e", V(0.5, 0.66, 0.5), CF(0, 0.06, 0), gelb, NEON, 0.12)
		w.dran(g, "e", V(0.24, 0.36, 0.24), CF(0, 0.1, -0.16), hell, NEON, 0)
		w.dran(g, "e", V(0.2, 0.1, 0.2), CF(0, 0.38, 0), C(40, 42, 52), GLATT, 0)
		-- zwei kurze Lichtbalken je Leuchte, die sich drehen
		local l = {}
		for k = 1, 2 do l[k] = w.strahl({ b = "schein", f = { hell, gelb }, breit = { 0.3, 1.1 }, d = { 0.25, 0.7, 1 }, h = 1.8, rang = if k == 1 then 1 else 2 }) end
		local mitte = w.punkt(V(0, 2.4, 0))
		w.quelle({ b = "schein", f = { gelb }, r = 3, l = { 0.8, 1 }, g = { 1.3, 1.7, 1.4 }, d = { 1, 0.45, 1 }, h = 1.4, fest = true, an = mitte, rang = 2 })
		w.immer(function(t)
			local a = t * ZWEI / A5.RUNDE + i * PI
			local p = kreis(a, 2.35, 2.6 + 0.28 * sin(t * 1.4 + i * PI))
			local dreh = t * ZWEI / A5.KEGEL + i * PI / 2
			w.stell(g, CF(p) * W(0, -dreh, 0) * W(0.1 * sin(t * 1.1 + i), 0, 0.1 * sin(t * 1.3 + i)))
			for k = 1, 2 do
				if l[k] then
					local r = kreis(dreh + k * PI, 1.25, 0)
					w.zieh(l[k], p + r * 0.12, p + r)
				end
			end
			w.setz(mitte, p)
		end)
	end
	-- Spur: ein dünnes Lichtband hinter jeder Leuchte
	for i = 0, 1 do
		w.band({ f = { hell, gelb, dunkel }, breit = 0.12, leben = 0.55, h = 1.5, d = { 0.15, 0.5, 1 }, rang = if i == 0 then 2 else 3 }, function(t)
			return kreis(t * ZWEI / A5.RUNDE + i * PI, 2.35, 2.42 + 0.28 * sin(t * 1.4 + i * PI))
		end)
	end
end

return { BAU = BAU, BODEN = BODEN }
