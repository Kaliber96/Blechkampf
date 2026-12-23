-- Nachbildung von Roblox für Tests außerhalb von Roblox Studio (läuft mit dem Programm „luau“).
-- Sie kennt Instanzen, Ereignisse, eine Uhr, einfache Bewegung, Strahlen gegen Roboter und die Blöcke der Karte als feste Wände
-- (Laufen und Strahlen werden von ihnen aufgehalten) – keine Grafik, keine echte Physik (kein Fallen, Springen nur als „kommt über niedrige Kisten“).
-- Sie ersetzt keinen Test in Roblox Studio: Sie findet Laufzeitfehler im Ablauf, nicht Fehler im Aussehen oder im Spielgefühl.
local M = {}
M.fehler = {} :: { string }
M.warnungen = {} :: { string }
local jetzt = 0

-- ---------- Vector3 ----------
local V = {}
V.__index = function(v, k)
	if k == "Magnitude" then return math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z) end
	if k == "Unit" then
		local m = math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
		return if m > 0 then setmetatable({ X = v.X / m, Y = v.Y / m, Z = v.Z / m, _t = "Vector3" }, V) else v
	end
	return V[k]
end
local function vec(x, y, z)
	return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0, _t = "Vector3" }, V)
end
V.__add = function(a, b) return vec(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V.__sub = function(a, b) return vec(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V.__unm = function(a) return vec(-a.X, -a.Y, -a.Z) end
V.__mul = function(a, b)
	if type(a) == "number" then return vec(a * b.X, a * b.Y, a * b.Z) end
	if type(b) == "number" then return vec(a.X * b, a.Y * b, a.Z * b) end
	return vec(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V.__div = function(a, b) return vec(a.X / b, a.Y / b, a.Z / b) end
V.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
function V.Lerp(a, b, t) return vec(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t, a.Z + (b.Z - a.Z) * t) end
function V.Dot(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
function V.Cross(a, b) return vec(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end
M.Vector3 = { new = vec, zero = vec(0, 0, 0), one = vec(1, 1, 1), xAxis = vec(1, 0, 0), yAxis = vec(0, 1, 0), zAxis = vec(0, 0, 1) }

-- ---------- CFrame (Lage + Drehung als drei Achsen) ----------
local C = {}
local function cf(p, r, u, b)
	return setmetatable({ p = p, r = r or vec(1, 0, 0), u = u or vec(0, 1, 0), b = b or vec(0, 0, 1), _t = "CFrame" }, C)
end
C.__index = function(c, k)
	if k == "Position" then return c.p end
	if k == "LookVector" then return -c.b end
	if k == "Rotation" then return cf(M.Vector3.new(0, 0, 0), c.r, c.u, c.b) end
	if k == "RightVector" then return c.r end
	if k == "UpVector" then return c.u end
	if k == "X" then return c.p.X elseif k == "Y" then return c.p.Y elseif k == "Z" then return c.p.Z end
	return C[k]
end
-- Ausgeschrieben statt mit Vektor-Zwischenschritten: Hier verbringen die Prüfungen die meiste Zeit
C.__mul = function(a, b)
	local r, u, z, p = a.r, a.u, a.b, a.p
	local rx, ry, rz, ux, uy, uz, zx, zy, zz = r.X, r.Y, r.Z, u.X, u.Y, u.Z, z.X, z.Y, z.Z
	local v = if b._t == "Vector3" then b else b.p
	local x, y, w = v.X, v.Y, v.Z
	local ort = vec(p.X + (rx * x + ux * y + zx * w), p.Y + (ry * x + uy * y + zy * w), p.Z + (rz * x + uz * y + zz * w))
	if rawequal(v, b) then return ort end
	v = b.r
	x, y, w = v.X, v.Y, v.Z
	local nr = vec(rx * x + ux * y + zx * w, ry * x + uy * y + zy * w, rz * x + uz * y + zz * w)
	v = b.u
	x, y, w = v.X, v.Y, v.Z
	local nu = vec(rx * x + ux * y + zx * w, ry * x + uy * y + zy * w, rz * x + uz * y + zz * w)
	v = b.b
	x, y, w = v.X, v.Y, v.Z
	return cf(ort, nr, nu, vec(rx * x + ux * y + zx * w, ry * x + uy * y + zy * w, rz * x + uz * y + zz * w))
end
C.__add = function(a, v) return cf(a.p + v, a.r, a.u, a.b) end
function C.Lerp(a, b, t) return cf(a.p:Lerp(b.p, t), b.r, b.u, b.b) end
function C.Inverse(a)
	local r, u, b = vec(a.r.X, a.u.X, a.b.X), vec(a.r.Y, a.u.Y, a.b.Y), vec(a.r.Z, a.u.Z, a.b.Z)
	local x, y, z = a.p.X, a.p.Y, a.p.Z
	return cf(vec(-(r.X * x + u.X * y + b.X * z), -(r.Y * x + u.Y * y + b.Y * z), -(r.Z * x + u.Z * y + b.Z * z)), r, u, b)
end
function C.PointToObjectSpace(a, v)
	local d = v - a.p
	return vec(d:Dot(a.r), d:Dot(a.u), d:Dot(a.b))
end
function C.VectorToObjectSpace(a, d) return vec(d:Dot(a.r), d:Dot(a.u), d:Dot(a.b)) end
M.CFrame = {
	new = function(x, y, z, ...)
		if select("#", ...) == 9 then
			local a, b, c, d, e, f, g, h, i = ...
			return cf(vec(x, y, z), vec(a, d, g), vec(b, e, h), vec(c, f, i))
		end
		if type(x) == "table" then
			if y then return M.CFrame.lookAt(x, y) end
			return cf(x)
		end
		return cf(vec(x, y, z))
	end,
	lookAt = function(von, nach)
		local f = nach - von
		if f.Magnitude < 1e-6 then return cf(von) end
		f = f.Unit
		local r = f:Cross(vec(0, 1, 0))
		if r.Magnitude < 1e-6 then r = vec(1, 0, 0) end
		r = r.Unit
		return cf(von, r, r:Cross(f), -f)
	end,
	Angles = function(rx, ry, rz)
		-- Rx * Ry * Rz, ausmultipliziert
		local cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
		return cf(
			vec(0, 0, 0),
			vec(cy * cz, cx * sz + sx * sy * cz, sx * sz - cx * sy * cz),
			vec(-cy * sz, cx * cz - sx * sy * sz, sx * cz + cx * sy * sz),
			vec(sy, -sx * cy, cx * cy)
		)
	end,
}

-- ---------- Kleine Wertetypen ----------
local F = {}
F.__index = F
local function farbe(r, g, b) return setmetatable({ R = r, G = g, B = b, _t = "Color3" }, F) end
function F.Lerp(a, b, t) return farbe(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t) end
function F.ToHex(a) return string.format("%02x%02x%02x", math.floor(a.R * 255 + 0.5), math.floor(a.G * 255 + 0.5), math.floor(a.B * 255 + 0.5)) end
function F.ToHSV(a)
	local v, k = math.max(a.R, a.G, a.B), math.min(a.R, a.G, a.B)
	local d = v - k
	local h = if d == 0 then 0 elseif v == a.R then ((a.G - a.B) / d) % 6 elseif v == a.G then (a.B - a.R) / d + 2 else (a.R - a.G) / d + 4
	return h / 6, if v == 0 then 0 else d / v, v
end
M.Color3 = {
	fromHSV = function(h, s, v)
		local function f(n)
			local k = (n + h * 6) % 6
			return v - v * s * math.max(0, math.min(k, 4 - k, 1))
		end
		return farbe(f(5), f(3), f(1))
	end,
	new = function(r, g, b) return farbe(r or 0, g or 0, b or 0) end,
	fromRGB = function(r, g, b) return farbe(r / 255, g / 255, b / 255) end,
	fromHex = function(h)
		h = string.gsub(h, "#", "")
		assert(#h == 6 and not string.find(h, "[^0-9a-fA-F]"), "Farbe ungültig: " .. h)
		return farbe(tonumber(string.sub(h, 1, 2), 16) / 255, tonumber(string.sub(h, 3, 4), 16) / 255, tonumber(string.sub(h, 5, 6), 16) / 255)
	end,
}
local function wert(t) return function(...) return { _t = t, a = { ... } } end end
-- UDim2 mit X und Y (Scale, Offset) wie in Roblox; „a“ sind die Zahlen, wie sie im Code stehen
local function udim2(a, xs, xo, ys, yo) return { _t = "UDim2", a = a, X = { Scale = xs or 0, Offset = xo or 0 }, Y = { Scale = ys or 0, Offset = yo or 0 } } end
M.UDim2 = { new = function(a, b, c, d) return udim2({ a, b, c, d }, a, b, c, d) end, fromScale = function(x, y) return udim2({ x, y }, x, 0, y, 0) end, fromOffset = function(x, y) return udim2({ x, y }, 0, x, 0, y) end }
M.UDim = { new = wert("UDim") }
M.Vector2 = { new = function(x, y) return { X = x or 0, Y = y or 0, _t = "Vector2" } end, zero = { X = 0, Y = 0, _t = "Vector2" } }
M.TweenInfo = { new = wert("TweenInfo") }
M.ColorSequence = { new = wert("ColorSequence") }
M.NumberSequence = { new = wert("NumberSequence") }
M.NumberSequenceKeypoint = { new = wert("NumberSequenceKeypoint") }
M.NumberRange = { new = wert("NumberRange") }
M.PhysicalProperties = { new = wert("PhysicalProperties") }
M.RaycastParams = { new = function() return { _t = "RaycastParams", FilterDescendantsInstances = {} } end }

-- Enum: jeder Pfad ergibt immer dasselbe Zeichen
local enumCache = {}
local function enumKnoten(pfad)
	if enumCache[pfad] then return enumCache[pfad] end
	local k = setmetatable({ _t = "EnumItem", Name = string.match(pfad, "[^.]+$") or pfad, Value = 0 }, {
		__index = function(_, key) return enumKnoten(pfad .. "." .. key) end,
		__tostring = function() return pfad end,
	})
	enumCache[pfad] = k
	return k
end
M.Enum = enumKnoten("Enum")

-- ---------- Uhr und Aufgaben ----------
local warteschlange = {}
M.haupt = coroutine.running()
local function weiter(co, ...)
	local ok, f = coroutine.resume(co, ...)
	if not ok then table.insert(M.fehler, tostring(f) .. "\n" .. debug.traceback(co)) end
end
M.task = {
	spawn = function(f, ...)
		local co = coroutine.create(f)
		weiter(co, ...)
		return co
	end,
	delay = function(t, f, ...) table.insert(warteschlange, { zeit = jetzt + (t or 0), co = coroutine.create(f), args = { ... } }) end,
	defer = function(f, ...) table.insert(warteschlange, { zeit = jetzt, co = coroutine.create(f), args = { ... } }) end,
	wait = function(t)
		-- Wer im Haupt-Ablauf des Tests wartet, beendet den Test sonst ohne jede Meldung
		if coroutine.running() == M.haupt then error("task.wait im Haupt-Ablauf des Tests (Aufruf muss in task.spawn laufen)\n" .. debug.traceback(), 2) end
		table.insert(warteschlange, { zeit = jetzt + math.max(t or 0, 0.01), co = coroutine.running(), args = {} })
		return coroutine.yield()
	end,
}
M.os = { clock = function() return jetzt end, time = function() return 1797206400 + math.floor(jetzt) + (M.zeitPlus or 0) end } -- 14.12.2026
M.warn = function(...)
	local t = {}
	for _, x in { ... } do table.insert(t, tostring(x)) end
	table.insert(M.warnungen, table.concat(t, " "))
end

-- ---------- Ereignisse ----------
local function signal()
	local s = { h = {} }
	function s:Connect(f)
		table.insert(self.h, f)
		return { Disconnect = function() local i = table.find(self.h, f) if i then table.remove(self.h, i) end end }
	end
	function s:Fire(...)
		for _, f in table.clone(self.h) do
			local co = coroutine.create(f)
			weiter(co, ...)
		end
	end
	return s
end
local SIGNALE = { OnServerEvent = true, OnClientEvent = true, Died = true, PlayerAdded = true, PlayerRemoving = true, Activated = true, InputBegan = true, InputEnded = true,
	CharacterAdded = true, JumpRequest = true, DescendantAdded = true, ChildAdded = true, Destroying = true, FocusLost = true, MouseButton1Click = true, MouseEnter = true, InputChanged = true, RenderStepped = true, Heartbeat = true, MouseButton1Up = true, PreSimulation = true, PromptShown = true, PromptTriggered = true }
local OBER = { Part = "BasePart", MeshPart = "BasePart", WedgePart = "BasePart", TextLabel = "GuiObject", TextButton = "GuiObject", TextBox = "GuiObject", Frame = "GuiObject", ScrollingFrame = "GuiObject", ImageLabel = "GuiObject", ViewportFrame = "GuiObject" }

-- ---------- Instanzen ----------
local I = {}
local METH = {}
M.zaehler = {} :: { [string]: number }
M.alleHumanoide = {}
local function inst(klasse: string, name: string?)
	local s = setmetatable({ _c = klasse, _k = {}, _p = { Name = name or klasse }, _s = {}, _t = "Instance" }, I)
	M.zaehler[klasse] = (M.zaehler[klasse] or 0) + 1
	local p = s._p
	if OBER[klasse] == "BasePart" then
		p.CFrame = cf(vec())
		p.Size = vec(4, 1, 2)
		p.AssemblyLinearVelocity = vec()
		p.Transparency = 0
	elseif klasse == "Humanoid" then
		p.Health, p.MaxHealth, p.WalkSpeed, p.FloorMaterial, p._lauf = 100, 100, 16, M.Enum.Material.Plastic, vec()
		table.insert(M.alleHumanoide, s)
	elseif klasse == "Camera" then
		p.CFrame, p.FieldOfView = cf(vec(0, 10, 0)), 70
	elseif klasse == "Attachment" then
		p.Position = vec()
	elseif klasse == "ScrollingFrame" then
		p.CanvasPosition = M.Vector2.zero
	end
	if OBER[klasse] == "GuiObject" then p.LayoutOrder, p.ZIndex, p.Visible = 0, 1, true end
	return s
end
M.inst = inst
I.__index = function(s, k)
	if k == "IsLoaded" and s._c ~= "Sound" then return function() return true end end -- game:IsLoaded(); bei einem Ton ist es eine Eigenschaft (unten)
	local me = METH[k]
	if me then return me end
	if k == "Parent" then return rawget(s, "_par") end
	if k == "ClassName" then return s._c end
	if SIGNALE[k] then
		s._s[k] = s._s[k] or signal()
		return s._s[k]
	end
	if k == "Position" and s._p.CFrame then return s._p.CFrame.p end
	if k == "WorldPosition" then
		local e = rawget(s, "_par")
		return if e and e._p.CFrame then e._p.CFrame * s._p.Position else s._p.Position
	end
	if k == "IsLoaded" and s._c == "Sound" then return (s._p.SoundId or "") ~= "" and not M.tonKaputt[s._p.SoundId] end
	local v = s._p[k]
	if v ~= nil then return v end
	for _, kind in s._k do
		if kind._p.Name == k then return kind end
	end
	return nil
end
I.__newindex = function(s, k, v)
	if k == "Parent" then
		local alt = rawget(s, "_par")
		if alt then
			local i = table.find(alt._k, s)
			if i then table.remove(alt._k, i) end
		end
		assert(not rawget(s, "_weg") or v == nil, "Parent einer zerstörten Instanz gesetzt: " .. s._p.Name)
		rawset(s, "_par", v)
		if v then table.insert(v._k, s) end
		if v and v._s.ChildAdded then v._s.ChildAdded:Fire(s) end
		-- DescendantAdded bei allen Vorfahren, die jemand beobachtet (für das Teil und alles darunter)
		local e = v
		while e do
			local sig = e._s.DescendantAdded
			if sig then
				sig:Fire(s)
				for _, t in METH.GetDescendants(s) do sig:Fire(t) end
			end
			e = rawget(e, "_par")
		end
		if s._c == "Part" then M.waendeAlt(alt, v) end
	elseif k == "Position" and s._p.CFrame then
		local c = s._p.CFrame
		s._p.CFrame = cf(v, c.r, c.u, c.b)
	elseif k == "Health" and s._c == "Humanoid" then
		local vorher = s._p.Health
		s._p.Health = math.clamp(v, 0, s._p.MaxHealth)
		if vorher > 0 and s._p.Health <= 0 then s.Died:Fire() end
	else
		local alt = s._p[k]
		s._p[k] = v
		local ps = rawget(s, "_ps")
		if ps and ps[k] and alt ~= v then ps[k]:Fire() end
	end
end
I.__tostring = function(s) return s._p.Name end
function METH.IsA(s, k) return s._c == k or OBER[s._c] == k or k == "Instance" or (k == "GuiObject" and OBER[s._c] == "GuiObject") or (k == "GuiButton" and s._c == "TextButton") end
function METH.FindFirstChild(s, n, tief)
	for _, k in s._k do
		if k._p.Name == n then return k end
	end
	if tief == true then -- wie Roblox: mit „true“ auch in den Kindern der Kinder
		for _, k in s._k do
			local r = METH.FindFirstChild(k, n, true)
			if r then return r end
		end
	end
	return nil
end
METH.WaitForChild = function(s, n)
	local k = METH.FindFirstChild(s, n)
	if not k and s._c == "Player" and n == "PlayerGui" then
		k = inst("PlayerGui", "PlayerGui")
		k.Parent = s
	end
	assert(k, "WaitForChild würde ewig warten: " .. tostring(n) .. " in " .. s._p.Name)
	return k
end
function METH.FindFirstChildOfClass(s, c)
	for _, k in s._k do
		if k._c == c then return k end
	end
	return nil
end
function METH.GetChildren(s) return table.clone(s._k) end
function METH.GetDescendants(s)
	local l = {}
	local function rein(x)
		for _, k in x._k do
			table.insert(l, k)
			rein(k)
		end
	end
	rein(s)
	return l
end
function METH.IsDescendantOf(s, o)
	local n = rawget(s, "_par")
	while n do
		if n == o then return true end
		n = rawget(n, "_par")
	end
	return false
end
function METH.Destroy(s)
	if s._s.Destroying then s._s.Destroying:Fire() end
	for _, k in table.clone(s._k) do k:Destroy() end
	s.Parent = nil
	rawset(s, "_weg", true)
end
function METH.Clone(s)
	local n = inst(s._c, s._p.Name)
	for k, v in s._p do n._p[k] = v end
	for _, k in s._k do k:Clone().Parent = n end
	return n
end
-- Kasten um alle Teile (Drehung der Teile bleibt außer Acht – für die Nachbildung genügt das)
function METH.GetBoundingBox(s)
	local lo, hi
	for _, t in METH.GetDescendants(s) do
		if t._p.CFrame and t._p.Size then
			local m, h = t._p.CFrame.p, t._p.Size / 2
			local a, b = m - h, m + h
			lo = if lo then vec(math.min(lo.X, a.X), math.min(lo.Y, a.Y), math.min(lo.Z, a.Z)) else a
			hi = if hi then vec(math.max(hi.X, b.X), math.max(hi.Y, b.Y), math.max(hi.Z, b.Z)) else b
		end
	end
	if not lo then return cf(vec()), vec() end
	return cf((lo + hi) / 2), hi - lo
end
function METH.GetScale(s) return s._p._mass or 1 end
function METH.GetPivot(s)
	local w = s._p.PrimaryPart
	if w then return w._p.CFrame end
	return (METH.GetBoundingBox(s))
end
function METH.ScaleTo(s, k)
	local f = k / (s._p._mass or 1)
	s._p._mass = k
	local mitte = METH.GetPivot(s).p
	for _, t in METH.GetDescendants(s) do
		if t._p.CFrame and t._p.Size then
			local c = t._p.CFrame
			t._p.Size = t._p.Size * f
			t._p.CFrame = cf(mitte + (c.p - mitte) * f, c.r, c.u, c.b)
		end
	end
end
function METH.BulkMoveTo(_, teile, orte)
	for i, t in teile do t.CFrame = orte[i] end
end
function METH.PivotTo(s, c)
	local w = s._p.PrimaryPart
	if not w then
		-- ohne Hauptteil: alles gemeinsam verschieben, Mitte des Kastens landet auf c
		local alt = METH.GetPivot(s).p
		for _, t in METH.GetDescendants(s) do
			if t._p.CFrame then
				local x = t._p.CFrame
				t._p.CFrame = cf(c.p + (x.p - alt), x.r, x.u, x.b)
			end
		end
		return
	end
	-- wie in Roblox: alle Teile behalten Lage und Drehung zum Hauptteil
	local weg = c * w._p.CFrame:Inverse()
	for _, t in METH.GetDescendants(s) do
		if t._p.CFrame and t ~= w then t._p.CFrame = weg * t._p.CFrame end
	end
	w._p.CFrame = c
end
function METH.SetAttribute(s: any, n: string, v: any)
	s._a = s._a or {}
	local alt = s._a[n]
	s._a[n] = v
	local as = rawget(s, "_as")
	if as and as[n] and alt ~= v then as[n]:Fire() end
end
function METH.GetAttribute(s: any, n: string): any
	return s._a and s._a[n]
end
-- Wer bewegt dieses Teil? Ohne Festlegung verteilt Roblox selbst (auto).
function METH.SetNetworkOwner(s: any, wer: any) rawset(s, "_besitz", { wer }) end
function METH.GetNetworkOwnershipAuto(s: any): boolean return rawget(s, "_besitz") == nil end
-- zählt mit, wie oft ein Zustand eingestellt wurde (Server und Spieler stellen ihn jeder für sich ein)
function METH.SetStateEnabled(s: any, z: any, an: boolean)
	local t = rawget(s, "_zust") or {}
	rawset(s, "_zust", t)
	t[z] = { an = an, n = (t[z] and t[z].n or 0) + 1 }
end
function METH.FindFirstAncestor(s, n)
	local e = rawget(s, "_par")
	while e do
		if e._p.Name == n then return e end
		e = rawget(e, "_par")
	end
	return nil
end
function METH.FindFirstAncestorOfClass(s, c)
	local e = rawget(s, "_par")
	while e do
		if e._c == c then return e end
		e = rawget(e, "_par")
	end
	return nil
end
function METH.Move(s, v) s._p._lauf = v end
function METH.MoveTo() end
-- Töne laden: M.tonKaputt["rbxassetid://…"] = true stellt einen gesperrten oder gelöschten Ton nach
M.tonKaputt = {} :: { [string]: boolean }
function METH.PreloadAsync(_, liste, rueckruf)
	M.task.wait(0.05)
	for _, s in liste do
		local a = s._p.SoundId
		if rueckruf then rueckruf(a, if M.tonKaputt[a] then M.Enum.AssetFetchStatus.Failure else M.Enum.AssetFetchStatus.Success) end
	end
end
-- Gespielte Töne merken (Name, Ton-Nummer, Tempo, Lautstärke)
M.gespielt = {} :: { any }
function METH.Play(s)
	if s._c == "Sound" then table.insert(M.gespielt, { name = s._p.Name, id = s._p.SoundId, tempo = s._p.PlaybackSpeed, laut = s._p.Volume }) end
end
function METH.GetAttributeChangedSignal(s, k)
	local as = rawget(s, "_as")
	if not as then
		as = {}
		rawset(s, "_as", as)
	end
	as[k] = as[k] or signal()
	return as[k]
end
function METH.GetPropertyChangedSignal(s, k)
	local ps = rawget(s, "_ps")
	if not ps then
		ps = {}
		rawset(s, "_ps", ps)
	end
	ps[k] = ps[k] or signal()
	return ps[k]
end
function METH.Stop() end
-- Welche Roblox-Anzeigen sind gerade an (z. B. „Chat“)?
M.coreGui = {} :: { [string]: boolean }
function METH.SetCoreGuiEnabled(_, art, an) M.coreGui[art.Name] = an end
function METH.RemoveDefaultLoadingScreen() M.ladebildWeg = true end
-- Teilchen: nur mitzählen, je Name des Strahlers
M.teilchen = {} :: { [string]: number }
function METH.Emit(s, n) M.teilchen[s._p.Name] = (M.teilchen[s._p.Name] or 0) + (n or 16) end
function METH.GetFocusedTextBox() return nil end
function METH.IsServer() return true end
function METH.PlayLocalSound() end
function METH.AddItem(_, i, t) M.task.delay(t or 1, function() if not rawget(i, "_weg") then i:Destroy() end end) end
function METH.Create(_, ziel, _info, props)
	return { Play = function()
		for k, v in props do ziel[k] = v end
	end, Cancel = function() end }
end
M.renderSchritte = {}
function METH.BindToRenderStep(_, name, _prio, f) M.renderSchritte[name] = f end
function METH.BindToClose(_, f) M.schliessen = f end
function METH.GetPlayers(s)
	local l = {}
	for _, k in s._k do
		if k._c == "Player" then table.insert(l, k) end
	end
	return l
end
-- RemoteEvent: Der „eigene“ Spieler ist Players.LocalPlayer – nur er hat einen Spieler-Teil
function METH.FireServer(s, ...) s.OnServerEvent:Fire(M.dienste.Players.LocalPlayer, ...) end
function METH.FireClient(s, sp, ...)
	M.gesendet[s._p.Name] = (M.gesendet[s._p.Name] or 0) + 1
	if sp == M.dienste.Players.LocalPlayer then s.OnClientEvent:Fire(...) end
end
function METH.FireAllClients(s, ...)
	M.gesendet[s._p.Name] = (M.gesendet[s._p.Name] or 0) + 1
	s.OnClientEvent:Fire(...)
end
M.gesendet = {}
-- Speicher
M.lager = {}
function METH.GetDataStore() return inst("DataStore") end
function METH.GetAsync(_, key)
	if M.ladenFehler then error(M.ladenText or "503 Dienst nicht erreichbar") end
	return M.lager[key]
end
function METH.SetAsync(_, key, v)
	M.lagerSchreiben = (M.lagerSchreiben or 0) + 1
	M.lager[key] = v
end
-- UpdateAsync wie in Roblox: bekommt den gespeicherten Wert, schreibt die Rückgabe (nil = nichts schreiben).
-- Gespeichert und zurückgegeben werden Kopien – der echte Dienst teilt keine Tabellen mit dem Spiel.
local function kopie(v: any): any
	if type(v) ~= "table" then return v end
	local n = {}
	for k, w in v do n[k] = kopie(w) end
	return n
end
function METH.UpdateAsync(_, key, f)
	if M.ladenFehler then error(M.ladenText or "503 Dienst nicht erreichbar") end
	-- M.lagerWarten = { [Schlüssel] = Sekunden }: so lange braucht der Dienst für diesen Schlüssel (langsames Speichern nachstellen)
	if M.lagerWarten and M.lagerWarten[key] then M.task.wait(M.lagerWarten[key]) end
	local neu = f(kopie(M.lager[key]))
	if neu == nil then return nil end
	M.lagerSchreiben = (M.lagerSchreiben or 0) + 1
	M.lager[key] = kopie(neu)
	return kopie(neu)
end
-- Sortierter Speicher (OrderedDataStore): je Name eine Liste Schlüssel → ganze Zahl; Fehler über M.ladenFehler, Anfragen werden gezählt
M.sortiert = {} :: { [string]: { [string]: number } }
M.sortiertAnfragen = 0
function METH.GetOrderedDataStore(_, name)
	M.sortiert[name] = M.sortiert[name] or {}
	local l = M.sortiert[name]
	return {
		SetAsync = function(_, key, v)
			M.sortiertAnfragen += 1
			if M.ladenFehler then error(M.ladenText or "503 Dienst nicht erreichbar") end
			assert(type(v) == "number" and v == math.floor(v), "OrderedDataStore nimmt nur ganze Zahlen")
			l[key] = v
		end,
		GetSortedAsync = function(_, auf, anzahl)
			M.sortiertAnfragen += 1
			if M.ladenFehler then error(M.ladenText or "503 Dienst nicht erreichbar") end
			local s = {}
			for k, v in l do table.insert(s, { key = k, value = v }) end
			table.sort(s, function(a, b) return if auf then a.value < b.value else a.value > b.value end)
			for i = #s, anzahl + 1, -1 do s[i] = nil end
			return { GetCurrentPage = function() return s end }
		end,
	}
end
function METH.GetRequestBudgetForRequestType() return 60 end
M.namenAnfragen = 0
function METH.GetNameFromUserIdAsync(_, id)
	M.namenAnfragen += 1
	return "Fremd" .. id
end
-- Kommt ein Block in die Karte oder verschwindet einer daraus (Bauwerke im Raketenkrieg), wird die Liste der Wände neu eingelesen
local wandNeu = false
function M.waendeAlt(alt: any, neu: any)
	local o = M.karte()
	if not o then return end
	for _, e in { alt, neu } do
		local n = e
		for _ = 1, 4 do
			if n == o then
				wandNeu = true
				return
			end
			n = n and rawget(n, "_par")
			if not n then break end
		end
	end
end
-- ---------- Wände: die Blöcke der Karte (M.karte liefert den Ordner der Karte) ----------
M.karte = function(): any return nil end
local wandOrdner, wandListe = nil, {}
function M.waende()
	local o = M.karte()
	if o ~= wandOrdner or wandNeu then
		wandNeu = false
		wandOrdner, wandListe = o, {}
		if o then
			for _, t in METH.GetDescendants(o) do
				if t._p.CFrame and t._p.Size and t._c == "Part" then
					-- Ausdehnung in Weltachsen (berücksichtigt gedrehte Teile, z. B. stehende Walzen)
					local cf = t._p.CFrame
					local c, g = cf.p, t._p.Size
					local hx = (math.abs(cf.r.X) * g.X + math.abs(cf.u.X) * g.Y + math.abs(cf.b.X) * g.Z) / 2
					local hy = (math.abs(cf.r.Y) * g.X + math.abs(cf.u.Y) * g.Y + math.abs(cf.b.Y) * g.Z) / 2
					local hz = (math.abs(cf.r.Z) * g.X + math.abs(cf.u.Z) * g.Y + math.abs(cf.b.Z) * g.Z) / 2
					table.insert(wandListe, { i = t, fest = t._p.CanCollide ~= false, sicht = t._p.CanQuery ~= false,
						x0 = c.X - hx, x1 = c.X + hx, y0 = c.Y - hy, y1 = c.Y + hy, z0 = c.Z - hz, z1 = c.Z + hz })
				end
			end
		end
	end
	return wandListe
end
-- Steht eine Figur (Radius 1,3, Körper von 0,3 bis 4,5 über dem Boden; im Sprung 3,6 bis 8) an dieser Stelle in einem Block?
function M.blockiert(x: number, z: number, imSprung: boolean?): boolean
	local y0, y1 = if imSprung then 3.6 else 0.3, if imSprung then 8 else 4.5
	for _, w in M.waende() do
		if w.fest and x > w.x0 - 1.3 and x < w.x1 + 1.3 and z > w.z0 - 1.3 and z < w.z1 + 1.3 and w.y1 > y0 and w.y0 < y1 then return true end
	end
	return false
end
-- Ein Schritt mit Wänden: erst ganz, sonst nur in x, sonst nur in z (an der Wand entlangrutschen)
function M.schritt(pos: any, dx: number, dz: number, imSprung: boolean?): any
	if M.blockiert(pos.X, pos.Z, imSprung) then return vec(pos.X + dx, pos.Y, pos.Z + dz) end -- steckt schon drin: frei herauslaufen
	if not M.blockiert(pos.X + dx, pos.Z + dz, imSprung) then return vec(pos.X + dx, pos.Y, pos.Z + dz) end
	if dx ~= 0 and not M.blockiert(pos.X + dx, pos.Z, imSprung) then return vec(pos.X + dx, pos.Y, pos.Z) end
	if dz ~= 0 and not M.blockiert(pos.X, pos.Z + dz, imSprung) then return vec(pos.X, pos.Y, pos.Z + dz) end
	return pos
end
-- Erste Wand auf einem Strahl. Wie in Roblox (in Studio nachgemessen): Ein Teil, in dem oder auf dessen Fläche der Strahl beginnt, trifft er nicht.
-- (Bis R-3.1 traf er es hier doch: Darum fiel nie auf, dass man in echt mit dem Auge in einer Wand durch sie hindurch schoss.)
local AUF = 1e-6
local function wandTreffer(von: any, r: any, l: number): (number?, any)
	local best, wer = nil, nil
	local ox, oy, oz, rx, ry, rz = von.X, von.Y, von.Z, r.X, r.Y, r.Z
	for _, w in M.waende() do
		if not w.sicht then continue end
		local t0, t1 = 0, best or l
		if rx > -1e-9 and rx < 1e-9 then
			if ox < w.x0 or ox > w.x1 then continue end
		else
			local ta, tb = (w.x0 - ox) / rx, (w.x1 - ox) / rx
			if ta > tb then ta, tb = tb, ta end
			if ta > t0 then t0 = ta end
			if tb < t1 then t1 = tb end
			if t0 > t1 then continue end
		end
		if rz > -1e-9 and rz < 1e-9 then
			if oz < w.z0 or oz > w.z1 then continue end
		else
			local ta, tb = (w.z0 - oz) / rz, (w.z1 - oz) / rz
			if ta > tb then ta, tb = tb, ta end
			if ta > t0 then t0 = ta end
			if tb < t1 then t1 = tb end
			if t0 > t1 then continue end
		end
		if ry > -1e-9 and ry < 1e-9 then
			if oy < w.y0 or oy > w.y1 then continue end
		else
			local ta, tb = (w.y0 - oy) / ry, (w.y1 - oy) / ry
			if ta > tb then ta, tb = tb, ta end
			if ta > t0 then t0 = ta end
			if tb < t1 then t1 = tb end
			if t0 > t1 then continue end
		end
		if t0 <= AUF and ox >= w.x0 - AUF and ox <= w.x1 + AUF and oy >= w.y0 - AUF and oy <= w.y1 + AUF and oz >= w.z0 - AUF and oz <= w.z1 + AUF then continue end
		if best == nil or t0 < best then best, wer = t0, w.i end
	end
	return best, wer
end

-- Strahl: „Include“ (nur Karte) trifft die Blöcke der Karte. „Exclude“ trifft Blöcke und Roboter (Kugel um die Wurzel), das Nächste gewinnt.
function METH.Raycast(s, von, weg, params)
	if not params then return nil end
	local l = weg.Magnitude
	if l < 1e-6 then return nil end
	local r = weg / l
	local wt, wi = wandTreffer(von, r, l)
	if params.FilterType == M.Enum.RaycastFilterType.Include then
		if not wt then return nil end
		return { Instance = wi, Position = von + r * wt, Normal = -r, Material = wi._p.Material or M.Enum.Material.Plastic, Distance = wt }
	end
	local best, bt = nil, wt or l
	for _, m in s._k do
		local w = m._c == "Model" and METH.FindFirstChild(m, "HumanoidRootPart")
		if w and not table.find(params.FilterDescendantsInstances, m) then
			local oc = w.Position - von
			local t = oc:Dot(r)
			local d2 = oc:Dot(oc) - t * t
			if t > 0 and d2 < 1.7 * 1.7 then
				-- Steht der Schütze schon in der Kugel (Gegner klebt an ihm), liegt der Treffpunkt am Startpunkt – nie dahinter.
				-- (Sonst meldete die Nachbildung einen Treffer hinter dem Schützen, und der Schummel-Schutz hielt das für einen Schuss nach hinten.)
				local tt = math.max(0, t - math.sqrt(1.7 * 1.7 - d2))
				if tt < bt then best, bt = m, tt end
			end
		end
	end
	if not best then
		if wt then return { Instance = wi, Position = von + r * wt, Normal = -r, Material = wi._p.Material or M.Enum.Material.Plastic, Distance = wt } end
		return nil
	end
	return { Instance = METH.FindFirstChild(best, M.zielTeil or "Rumpf"), Position = von + r * bt, Normal = -r, Distance = bt }
end

-- Einen Kasten (nur um die Hochachse gedreht) senkrecht nach unten schieben, mehr braucht das Spiel nicht: das Nächste, was darunter liegt.
-- Wie in Roblox trifft er nichts, worin er schon beginnt. Wände genau (Trennachsen), Roboter als Kugel um die Wurzel wie beim Strahl.
function METH.Blockcast(s, cf, gr, weg, params)
	assert(math.abs(weg.X) < 1e-6 and math.abs(weg.Z) < 1e-6 and weg.Y < 0 and math.abs(cf.u.Y) > 0.9999, "Blockcast: nachgebildet ist nur ein aufrechter Kasten, der nach unten geht")
	local c, a, b, hx, hy, hz, l = cf.p, cf.r, cf.b, gr.X / 2, gr.Y / 2, gr.Z / 2, -weg.Y
	local best, wer = nil, nil
	for _, w in M.waende() do
		if not w.sicht then continue end
		local mx, mz, wx, wz = (w.x0 + w.x1) / 2 - c.X, (w.z0 + w.z1) / 2 - c.Z, (w.x1 - w.x0) / 2, (w.z1 - w.z0) / 2
		if math.abs(mx) > wx + math.abs(a.X) * hx + math.abs(b.X) * hz or math.abs(mz) > wz + math.abs(a.Z) * hx + math.abs(b.Z) * hz then continue end
		if math.abs(mx * a.X + mz * a.Z) > hx + wx * math.abs(a.X) + wz * math.abs(a.Z) then continue end
		if math.abs(mx * b.X + mz * b.Z) > hz + wx * math.abs(b.X) + wz * math.abs(b.Z) then continue end
		local t = c.Y - hy - w.y1
		if t >= 0 and t <= l and (not best or t < best) then best, wer = t, w.i end
	end
	if params.FilterType ~= M.Enum.RaycastFilterType.Include then
		for _, m in s._k do
			local w = m._c == "Model" and METH.FindFirstChild(m, "HumanoidRootPart")
			if w and not table.find(params.FilterDescendantsInstances, m) then
				local o = w.Position - c
				local u, v = math.max(math.abs(o.X * a.X + o.Z * a.Z) - hx, 0), math.max(math.abs(o.X * b.X + o.Z * b.Z) - hz, 0)
				local d2 = u * u + v * v
				local t = if d2 < 1.7 * 1.7 then -o.Y - hy - math.sqrt(1.7 * 1.7 - d2) else -1
				if t >= 0 and t <= l and (not best or t < best) then best, wer = t, METH.FindFirstChild(m, "Rumpf") end
			end
		end
	end
	return if best then { Instance = wer, Position = vec(c.X, c.Y - hy - best, c.Z), Normal = vec(0, 1, 0), Distance = best } else nil
end

M.Instance = { new = function(k) return inst(k) end }
M.dienste = {}
M.game = inst("DataModel", "game")
M.workspace = inst("Workspace", "Workspace")
inst("Terrain", "Terrain").Parent = M.workspace
M.workspace.Parent = M.game
M.workspace.CurrentCamera = inst("Camera", "Camera")
M.workspace.CurrentCamera.Parent = M.workspace
function METH.IsStudio() return M.studio == true end -- M.studio = true: so tun, als liefe das Spiel in Studio
function METH.GetService(_, n)
	if not M.dienste[n] then
		local d = inst(n, n)
		d.Parent = M.game
		M.dienste[n] = d
		if n == "UserInputService" then d._p.TouchEnabled, d._p.MouseEnabled = false, true end
		if n == "LocalizationService" then d._p.RobloxLocaleId = "de-de" end
	end
	return M.dienste[n]
end
M.typeof = function(x)
	if type(x) == "table" and rawget(x, "_t") then return x._t end
	return type(x)
end

function M.spieler(name: string, id: number, lokal: boolean?)
	local P = M.game:GetService("Players")
	local sp = inst("Player", name)
	sp.UserId, sp.DisplayName = id, name
	sp.Parent = P
	if lokal then P.LocalPlayer = sp end
	return sp
end

-- Zeit vergehen lassen: Aufgaben wecken, Figuren bewegen, Bild-Schritte des Spielers aufrufen
function M.lauf(sek: number, jeBild: (() -> ())?)
	local ende = jetzt + sek
	-- Zerstörte Figuren nicht länger mitschleppen (über einen ganzen Lauf sind es Hunderte)
	local n = 0
	for i, h in M.alleHumanoide do
		if not rawget(h, "_weg") then
			n += 1
			if n ~= i then M.alleHumanoide[n] = h end
		end
	end
	for i = #M.alleHumanoide, n + 1, -1 do M.alleHumanoide[i] = nil end
	local LUFT, BODEN = M.Enum.Material.Air, M.Enum.Material.Plastic
	while jetzt < ende do
		jetzt += 0.03
		if M.ichSicht then M.ichSicht() end -- Roblox dreht die Figur in der Ich-Sicht mit der Kamera
		for _, h in M.alleHumanoide do
			local m = rawget(h, "_par")
			local w = m and not rawget(h, "_weg") and m._p.PrimaryPart
			local l = h._p._lauf
			if h._p.Jump then
				h._p.Jump = false
				h._p._luftBis = jetzt + 0.9
			end
			local luft = (h._p._luftBis or 0) > jetzt
			h._p.FloorMaterial = if luft then LUFT else BODEN
			if w and l and (l.X ~= 0 or l.Z ~= 0) and h._p.Health > 0 then
				local d = vec(l.X, 0, l.Z).Unit * (h._p.WalkSpeed * 0.03)
				local alt = w._p.CFrame.p
				local neu = M.schritt(alt, d.X, d.Z, luft)
				w._p.CFrame = w._p.CFrame + (neu - alt)
				w._p.AssemblyLinearVelocity = (neu - alt) / 0.03
			elseif w then
				w._p.AssemblyLinearVelocity = vec()
			end
		end
		local faellig = {}
		for i = #warteschlange, 1, -1 do
			if warteschlange[i].zeit <= jetzt then table.insert(faellig, table.remove(warteschlange, i)) end
		end
		table.sort(faellig, function(a, b) return a.zeit < b.zeit end)
		for _, a in faellig do weiter(a.co, table.unpack(a.args)) end
		if jeBild then jeBild() end
		if M.ichSicht then M.ichSicht() end
		local rs = M.dienste.RunService
		if rs and rs._s.PreSimulation then rs.PreSimulation:Fire(0.03) end -- Gelenke der Figuren (Motor6D.Transform) stellt das Spiel vor jedem Physik-Schritt
		for _, f in M.renderSchritte do
			local ok, e = pcall(f, 0.03)
			if not ok then table.insert(M.fehler, "Bild-Schritt: " .. tostring(e)) end
		end
	end
end
M.jetzt = function() return jetzt end

return M
