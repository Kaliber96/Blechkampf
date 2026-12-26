-- Prüfhilfe: Liegt in der Anzeige etwas übereinander? Sammelt alle sichtbaren Texte, Knöpfe und Meldungen mit ihrem Platz auf dem Bildschirm und hält sie gegeneinander.
-- Eingebunden von raketenneu.sh und modi.sh (klassikneu, teamsneu), auch für Bilder benutzbar. Braucht M aus tests/mock.luau.
-- Die Breite der Schrift ist geschätzt (0,6 der Schriftgröße je Zeichen, das ist eher zu breit als zu schmal); Texte mit TextScaled werden wie in Roblox eingepasst.
local Anzeige = (function()
	local A = {}
	local JE = 0.6
	local function roh(t: any): string
		local s = string.gsub(tostring(t or ""), "<[^>]+>", "")
		return (string.gsub(string.gsub(s, "^%s+", ""), "%s+$", ""))
	end
	local function breite(s: string): number
		if not utf8.len(s) then return #s end
		local n = 0
		for _, c in utf8.codes(s) do n += if c < 0x1100 then 1 elseif c >= 0x2E80 or c <= 0x11FF then 1.8 else 1 end
		return n
	end
	-- Zeilen eines Texts bei Schriftgröße g und Platz b: Anzahl und längste Zeile (in Bildpunkten)
	local function umbruch(t: string, g: number, b: number): (number, number)
		local zeilen, lang, z = 1, 0, 0
		for w in string.gmatch(t, "%S+") do
			local wb = breite(w) * JE * g
			if z > 0 and z + JE * g * 0.5 + wb > b + 0.5 then
				lang = math.max(lang, z)
				zeilen += 1
				z = wb
			else
				z += (if z > 0 then JE * g * 0.5 else 0) + wb
			end
		end
		return zeilen, math.max(lang, z)
	end
	A.umbruch = umbruch
	local function klasse(o: any, k: string): any
		for _, x in o:GetChildren() do if x.ClassName == k then return x end end
		return nil
	end
	-- Schriftgröße, Zeilen und Breite, mit denen ein Text wirklich dasteht
	function A.schrift(l: any, b: number, h: number, m: number): (number, number, number)
		local t = roh(l.Text)
		if l.TextScaled ~= true then
			local g = (l.TextSize or 14) * m
			if l.TextWrapped == true then
				local n, w = umbruch(t, g, b)
				return g, n, w
			end
			return g, 1, breite(t) * JE * g
		end
		local grenze = klasse(l, "UITextSizeConstraint")
		local hi, lo = 100, 1
		if grenze then hi, lo = (grenze.MaxTextSize or 100) * m, (grenze.MinTextSize or 1) * m end
		local g = math.max(lo, math.min(hi, h))
		while true do
			local n, w = umbruch(t, g, b)
			if (w <= b + 0.5 and n * g * (if n > 1 then 1.08 else 0.98) <= h + 0.5) or g <= lo then return g, n, w end
			g = math.max(lo, g - 0.5)
		end
	end
	local function anteil(a: any, mitte: string, ende: string): number
		local n = tostring(a)
		return if string.find(n, mitte, 1, true) then 0.5 elseif string.find(n, ende, 1, true) then 1 else 0
	end
	local TAFEL = { Startkarte = true, Tafel = true, Tafel1 = true, Tafel2 = true, Tafel3 = true, Zone = true, Gesucht = true, Steckbrief = true, AufgabenTafel = true, RingWeg = true, Sonderschild = true }
	-- alles Sichtbare: { { art, name, x1, y1, x2, y2, kreis, o } }
	function A.sammeln(eltern: any): { any }
		local v = M.workspace.CurrentCamera.ViewportSize
		local aus = {}
		local function rein(art: string, o: any, x1: number, y1: number, x2: number, y2: number, zu: any, kreis: boolean?, t: string?)
			x1, y1, x2, y2 = math.max(x1, zu[1]), math.max(y1, zu[2]), math.min(x2, zu[3]), math.min(y2, zu[4])
			if x2 - x1 < 1 or y2 - y1 < 1 then return end
			table.insert(aus, { art = art, name = o.Name, t = t, x1 = x1, y1 = y1, x2 = x2, y2 = y2, kreis = kreis, o = o })
		end
		local function lauf(e: any, zu: any, m: number, meldungen: any)
			for _, o in e:GetChildren() do
				if not o:IsA("GuiObject") or o.Visible == false then continue end
				local p, s = o.AbsolutePosition, o.AbsoluteSize
				local s2 = klasse(o, "UIScale")
				local m2 = m * (if s2 then s2.Scale or 1 else 1)
				if m2 < 0.05 then continue end
				local text = o.ClassName == "TextLabel" or o.ClassName == "TextButton"
				local knopf = o.ClassName == "TextButton" or o.ClassName == "ImageButton"
				local vollbild = s.X >= v.X - 2 and s.Y >= v.Y - 2
				-- MausFrei und Co. fangen nur Klicks, man sieht sie nicht; leere Lohn-Kacheln tun nichts, sind aber zu sehen
				if knopf and not vollbild and o.Name ~= "MausFrei" then rein("knopf", o, p.X, p.Y, p.X + s.X, p.Y + s.Y, zu, klasse(o, "UICorner") ~= nil and math.abs(s.X - s.Y) < 1 and klasse(o, "UICorner").CornerRadius ~= nil and klasse(o, "UICorner").CornerRadius.Scale >= 0.5) end
				if TAFEL[o.Name] or string.sub(o.Name, 1, 6) == "Eigen_" or e == meldungen and o.ClassName == "TextLabel" then rein("tafel", o, p.X, p.Y, p.X + s.X, p.Y + s.Y, zu) end
				if o.Name == "Ansage" then rein("tafel", o, p.X + s.X * 0.125, p.Y, p.X + s.X * 0.875, p.Y + s.Y, zu) end -- die Enden laufen durchsichtig aus
				if text and roh(o.Text) ~= "" and (o.TextTransparency or 0) < 0.6 then
					local g, n, w = A.schrift(o, s.X, s.Y, m2)
					if o.TextTruncate ~= nil and tostring(o.TextTruncate) ~= "Enum.TextTruncate.None" then w = math.min(w, s.X) end
					local ax, ay = anteil(o.TextXAlignment, "Center", "Right"), anteil(o.TextYAlignment, "Center", "Bottom")
					if o.TextXAlignment == nil then ax = 0.5 end
					if o.TextYAlignment == nil then ay = 0.5 end
					local hoch = g * (if n > 1 then n * 1.08 else 0.8) -- eine Zeile: Höhe der Buchstaben
					local x, y = p.X + (s.X - w) * ax, p.Y + (s.Y - hoch) * ay
					rein("text", o, x, y, x + w, y + hoch, zu, nil, roh(o.Text))
					if x < -1 or x + w > v.X + 1 or y < -1 or y + hoch > v.Y + 1 then
						if zu[1] <= 0 and zu[2] <= 0 and zu[3] >= v.X and x + w > 1 and x < v.X - 1 then table.insert(aus, { art = "raus", name = o.Name, t = roh(o.Text), x1 = x, y1 = y, x2 = x + w, y2 = y + hoch, o = o }) end
					end
				end
				local zu2 = zu
				if o.ClipsDescendants == true or o.ClassName == "ScrollingFrame" then zu2 = { math.max(zu[1], p.X), math.max(zu[2], p.Y), math.min(zu[3], p.X + s.X), math.min(zu[4], p.Y + s.Y) } end
				lauf(o, zu2, m2, meldungen)
			end
		end
		for _, g in eltern:GetChildren() do
			if g.ClassName == "ScreenGui" and g.Enabled ~= false then lauf(g, { 0, 0, v.X, v.Y }, 1, A.meldungen) end
		end
		return aus
	end
	local function in_(o: any, von: any): boolean
		while o do
			if o == von then return true end
			o = o.Parent
		end
		return false
	end
	local function ueber(a: any, b: any): (number, number)
		if b.kreis or a.kreis then
			local k, q = if b.kreis then b else a, if b.kreis then a else b
			local r, mx, my = (k.x2 - k.x1) / 2, (k.x1 + k.x2) / 2, (k.y1 + k.y2) / 2
			if q.kreis then
				local d = r + (q.x2 - q.x1) / 2 - math.sqrt((mx - (q.x1 + q.x2) / 2) ^ 2 + (my - (q.y1 + q.y2) / 2) ^ 2)
				return d, d
			end
			local dx, dy = mx - math.clamp(mx, q.x1, q.x2), my - math.clamp(my, q.y1, q.y2)
			local d = r - math.sqrt(dx * dx + dy * dy)
			return d, d
		end
		return math.min(a.x2, b.x2) - math.max(a.x1, b.x1), math.min(a.y2, b.y2) - math.max(a.y1, b.y1)
	end
	local function wort(q: any): string return if q.t then "„" .. string.sub(q.t, 1, 44) .. "“" else q.name end
	-- Liste aller Mängel als Sätze (leer = alles frei). weg(q) = true lässt etwas aus
	function A.maengel(eltern: any, weg: ((any) -> boolean)?): { string }
		M.genau = true
		local l, f, schon = A.sammeln(eltern), {}, {}
		M.genau = false
		for i, a in l do
			if weg and weg(a) then continue end
			if a.art == "raus" then
				table.insert(f, wort(a) .. " ragt hinaus")
				continue
			end
			for j = i + 1, #l do
				local b = l[j]
				if b.art == "raus" or weg and weg(b) or in_(a.o, b.o) or in_(b.o, a.o) then continue end
				local tt = a.art == "text" and b.art == "text"
				local kn = a.art == "knopf" and b.art ~= "knopf" or b.art == "knopf" and a.art ~= "knopf"
				local ta = a.art == "tafel" and b.art ~= "knopf" or b.art == "tafel" and a.art ~= "knopf"
				if not (tt or kn or ta) then continue end
				local x, y = ueber(a, b)
				if x > 1.5 and y > 1.5 then
					if tt and a.t == b.t and math.abs(a.x1 - b.x1) < 4 and math.abs(a.y1 - b.y1) < 4 then continue end -- Schatten derselben Schrift
					local s = string.format("%s auf %s (%.0f x %.0f)", wort(a), wort(b), x, y)
					if not schon[s] then
						schon[s] = true
						table.insert(f, s)
					end
				end
			end
		end
		return f
	end
	return A
end)()
