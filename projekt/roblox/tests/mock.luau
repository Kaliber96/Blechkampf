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
C.__sub = function(a, v) return cf(a.p - v, a.r, a.u, a.b) end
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
function C.ToObjectSpace(a, b) return a:Inverse() * b end
function C.ToWorldSpace(a, b) return a * b end
function C.VectorToWorldSpace(a, v) return a.r * v.X + a.u * v.Y + a.b * v.Z end
function C.PointToWorldSpace(a, v) return a * v end
-- R = Ry * Rx * Rz: r01 = -sx (Zeile 1, Spalte 2 mit b = dritte Spalte)
function C.ToEulerAnglesYXZ(a)
	local x = math.asin(math.clamp(-a.b.Y, -1, 1))
	return x, math.atan2(a.b.X, a.b.Z), math.atan2(a.r.Y, a.u.Y)
end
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
	lookAlong = function(von, r) return M.CFrame.lookAt(von, von + r) end,
	fromMatrix = function(p, r, u, b) return cf(p, r, u, b or r:Cross(u).Unit) end,
	-- Drehung um eine beliebige Achse (Formel von Rodrigues)
	fromAxisAngle = function(achse, w)
		local a, c, s = achse.Unit, math.cos(w), math.sin(w)
		local function dreh(v) return v * c + a:Cross(v) * s + a * (a:Dot(v) * (1 - c)) end
		return cf(vec(0, 0, 0), dreh(vec(1, 0, 0)), dreh(vec(0, 1, 0)), dreh(vec(0, 0, 1)))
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
local U = {}
local function udim2(a, xs, xo, ys, yo) return setmetatable({ _t = "UDim2", a = a, X = { Scale = xs or 0, Offset = xo or 0 }, Y = { Scale = ys or 0, Offset = yo or 0 } }, U) end
U.__add = function(a, b) return M.UDim2.new(a.X.Scale + b.X.Scale, a.X.Offset + b.X.Offset, a.Y.Scale + b.Y.Scale, a.Y.Offset + b.Y.Offset) end
M.UDim2 = { new = function(a, b, c, d) return udim2({ a, b, c, d }, a, b, c, d) end, fromScale = function(x, y) return udim2({ x, y }, x, 0, y, 0) end, fromOffset = function(x, y) return udim2({ x, y }, 0, x, 0, y) end }
M.UDim = { new = function(s, o)
	local u: any = wert("UDim")(s, o)
	u.Scale, u.Offset = s or 0, o or 0
	return u
end }
local V2 = {}
V2.__index = function(v, k) return if k == "Magnitude" then math.sqrt(v.X * v.X + v.Y * v.Y) else nil end
local function vec2(x, y) return setmetatable({ X = x or 0, Y = y or 0, _t = "Vector2" }, V2) end
V2.__add = function(a, b) return vec2(a.X + b.X, a.Y + b.Y) end
V2.__sub = function(a, b) return vec2(a.X - b.X, a.Y - b.Y) end
V2.__mul = function(a, b) return if type(b) == "number" then vec2(a.X * b, a.Y * b) elseif type(a) == "number" then vec2(a * b.X, a * b.Y) else vec2(a.X * b.X, a.Y * b.Y) end
V2.__div = function(a, b) return if type(b) == "number" then vec2(a.X / b, a.Y / b) else vec2(a.X / b.X, a.Y / b.Y) end
V2.__eq = function(a, b) return a.X == b.X and a.Y == b.Y end
M.Vector2 = { new = vec2, zero = vec2(0, 0), one = vec2(1, 1) }
M.TweenInfo = { new = wert("TweenInfo") }
-- Verläufe prüft Roblox beim Anlegen: 2 bis 20 Punkte, der erste bei 0, der letzte bei 1, die Zeiten steigen – sonst bricht das Skript ab
local function folge(name)
	local neu = wert(name)
	return { new = function(a, ...)
		if type(a) == "table" and a._t == nil then
			local vor = 0
			for i, k in a do
				local z = k.a[1]
				if i == 1 and z ~= 0 or i == #a and math.abs(z - 1) > 1e-6 or z < vor then error(name .. ": Zeit " .. tostring(z) .. " an Stelle " .. i .. " von " .. #a, 2) end
				vor = z
			end
			if #a < 2 or #a > 20 then error(name .. ": " .. #a .. " Punkte", 2) end
		end
		return neu(a, ...)
	end }
end
M.ColorSequence = folge("ColorSequence")
M.NumberSequence = folge("NumberSequence")
M.Path2DControlPoint = { new = function(ort, vor, nach) return { _t = "Path2DControlPoint", Position = ort, LeftTangent = vor, RightTangent = nach } end }
M.NumberSequenceKeypoint = { new = wert("NumberSequenceKeypoint") }
M.ColorSequenceKeypoint = { new = wert("ColorSequenceKeypoint") }
M.NumberRange = { new = function(a, b) return { _t = "NumberRange", a = if b == nil then { a } else { a, b }, Min = a, Max = b or a } end }
M.PhysicalProperties = { new = wert("PhysicalProperties") }
M.Region3 = { new = function(a, b) return { _t = "Region3", a = a, b = b } end }
M.RaycastParams = { new = function() return { _t = "RaycastParams", FilterDescendantsInstances = {} } end }
M.OverlapParams = { new = function() return { _t = "OverlapParams", FilterDescendantsInstances = {}, MaxParts = 0 } end }

-- Enum: jeder Pfad ergibt immer dasselbe Zeichen
local enumCache = {}
local function enumKnoten(pfad)
	if enumCache[pfad] then return enumCache[pfad] end
	local k = setmetatable({ _t = "EnumItem", _e = string.match(pfad, "^Enum%.(%w+)%."), Name = string.match(pfad, "[^.]+$") or pfad, Value = 0 }, {
		__index = function(t, key)
			local gibtEs = not M.enumPruefen or M.enumPruefen(pfad, key) -- lehnt für das Spiel ab, was es nicht gibt
			local e = enumKnoten(pfad .. "." .. key)
			if gibtEs then rawset(t, key, e) end -- beim nächsten Mal ohne Umweg
			return e
		end,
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
		local co = if type(f) == "thread" then f else coroutine.create(f) -- wie in Roblox: Ein wartender Faden läuft weiter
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
local SIGNALE = { TeleportInitFailed = true, LocalPlayerArrivedFromTeleport = true, GameInvitePromptClosed = true, PromptGamePassPurchaseFinished = true, PromptProductPurchaseFinished = true, OnServerEvent = true, OnClientEvent = true, Died = true, PlayerAdded = true, PlayerRemoving = true, Activated = true, InputBegan = true, InputEnded = true,
	CharacterAdded = true, JumpRequest = true, DescendantAdded = true, DescendantRemoving = true, AncestryChanged = true, ChildAdded = true, ChildRemoved = true, Destroying = true, FocusLost = true, MouseButton1Click = true, MouseEnter = true, SelectionGained = true, SelectionLost = true, MouseLeave = true, InputChanged = true, RenderStepped = true, Heartbeat = true, MouseButton1Up = true, PreSimulation = true, PromptShown = true, PromptHidden = true, PromptTriggered = true, WindowFocused = true, WindowFocusReleased = true, MenuOpened = true, MenuClosed = true }
local OBER = { Part = "BasePart", MeshPart = "BasePart", WedgePart = "BasePart", TextLabel = "GuiObject", TextButton = "GuiObject", TextBox = "GuiObject", Frame = "GuiObject", CanvasGroup = "GuiObject", ScrollingFrame = "GuiObject", ImageLabel = "GuiObject", ViewportFrame = "GuiObject" }

-- ---------- Was echtes Roblox erlaubt ----------
-- Alles, was der Code des Spiels anfasst, wird gegen die echte Liste geprüft: Klasse, Eigenschaft (gibt es sie, darf ein Skript sie setzen, passt der Wert),
-- Methode, Ereignis, Enum-Eintrag. Der Test selbst darf mehr (er stellt zum Beispiel AbsoluteSize ein). Die Regeln sind in Studio nachgemessen:
-- Zahlen nehmen auch nil (0) und Zifferntext, Schalter alles, Texte auch Zahlen, Enums auch Namen und Nummern; alles andere muss genau passen.
-- <KLASSEN> erzeugt mit tools/roblox-klassen.py aus echtem Roblox Studio – nicht von Hand ändern
-- Klasse|erbt von|n = Instance.new, d = Dienst|Eigenschaften (= beschreibbar, < nur lesbar)|Methoden|Ereignisse
local KLASSEN = [[
AlignOrientation|Constraint|n|AlignType=E:AlignType CFrame=CFrame LookAtPosition=Vector3 MaxAngularVelocity=number MaxTorque=number Mode=E:OrientationAlignmentMode PrimaryAxis=Vector3 PrimaryAxisOnly=boolean ReactionTorqueEnabled=boolean Responsiveness=number RigidityEnabled=boolean SecondaryAxis=Vector3||
Atmosphere|Instance|n|Color=Color3 Decay=Color3 Density=number Glare=number Haze=number Offset=number StartDistance=number||
Attachment|Instance|n|Axis=Vector3 CFrame=CFrame Orientation=Vector3 Position=Vector3 Rotation=Vector3 SecondaryAxis=Vector3 Visible=boolean WorldAxis=Vector3 WorldCFrame=CFrame WorldOrientation=Vector3 WorldPosition=Vector3 WorldRotation<Vector3 WorldSecondaryAxis=Vector3|GetAxis GetConstraints GetSecondaryAxis SetAxis SetSecondaryAxis|
BasePart|PVInstance||Anchored=boolean AssemblyAngularVelocity=Vector3 AssemblyCenterOfMass<Vector3 AssemblyLinearVelocity=Vector3 AssemblyMass<number AssemblyRootPart<I:BasePart AudioCanCollide=boolean BackParamA=number BackParamB=number BackSurface=E:SurfaceType BackSurfaceInput=E:InputType BottomParamA=number BottomParamB=number BottomSurface=E:SurfaceType BottomSurfaceInput=E:InputType BrickColor=BrickColor CFrame=CFrame CanCollide=boolean CanQuery=boolean CanTouch=boolean CastShadow=boolean CenterOfMass<Vector3 CollisionGroup=string CollisionGroupId=number Color=Color3 CurrentPhysicalProperties<PhysicalProperties CustomPhysicalProperties=PhysicalProperties Elasticity=number EnableFluidForces=boolean ExtentsCFrame<CFrame ExtentsSize<Vector3 Friction=number FrontParamA=number FrontParamB=number FrontSurface=E:SurfaceType FrontSurfaceInput=E:InputType LeftParamA=number LeftParamB=number LeftSurface=E:SurfaceType LeftSurfaceInput=E:InputType LocalTransparencyModifier=number Locked=boolean Mass<number Massless=boolean Material=E:Material MaterialVariant=string Orientation=Vector3 PivotOffset=CFrame Position=Vector3 ReceiveAge<number Reflectance=number ResizeIncrement<number ResizeableFaces<Faces RightParamA=number RightParamB=number RightSurface=E:SurfaceType RightSurfaceInput=E:InputType RootPriority=number RotVelocity=Vector3 Rotation=Vector3 Size=Vector3 SpecificGravity<number TopParamA=number TopParamB=number TopSurface=E:SurfaceType TopSurfaceInput=E:InputType Transparency=number Velocity=Vector3 brickColor=BrickColor|AngularAccelerationToTorque ApplyAngularImpulse ApplyImpulse ApplyImpulseAtPosition BindToCollisionSummaries BreakJoints CanCollideWith CanSetNetworkOwnership GetClosestPointOnSurface GetConnectedParts GetJoints GetMass GetNetworkOwner GetNetworkOwnershipAuto GetNoCollisionConstraints GetRenderCFrame GetRootPart GetTouchingParts GetVelocityAtPosition IsGrounded MakeJoints Resize SetNetworkOwner SetNetworkOwnershipAuto TorqueToAngularAcceleration breakJoints getMass makeJoints resize IntersectAsync SubtractAsync UnionAsync|LocalSimulationTouched OutfitChanged StoppedTouching TouchEnded Touched
BasePlayerGui|Instance|||GetGuiObjectsAtPosition|
BaseRemoteEvent|Instance||||
BaseScript|LuaSourceContainer||Disabled=boolean Enabled=boolean LinkedSource=string RunContext<E:RunContext||
Beam|Instance|n|Attachment0=I:Attachment Attachment1=I:Attachment Brightness=number Color=ColorSequence CurveSize0=number CurveSize1=number Enabled=boolean FaceCamera=boolean LightEmission=number LightInfluence=number LocalTransparencyModifier=number Segments=number Texture=string TextureContent=Content TextureLength=number TextureMode=E:TextureMode TextureSpeed=number Transparency=NumberSequence Width0=number Width1=number ZOffset=number|SetTextureOffset|
BillboardGui|LayerCollector|n|Active=boolean Adornee=I:Instance AlwaysOnTop=boolean Brightness=number ClipsDescendants=boolean CurrentDistance<number DistanceLowerLimit=number DistanceStep=number DistanceUpperLimit=number ExtentsOffset=Vector3 ExtentsOffsetWorldSpace=Vector3 LightInfluence=number MaxDistance=number PlayerToHideFrom=I:Instance Size=UDim2 SizeOffset=Vector2 StudsOffset=Vector3 StudsOffsetWorldSpace=Vector3||
BloomEffect|PostEffect|n|Intensity=number Size=number Threshold=number||
BlurEffect|PostEffect|n|Size=number||
Camera|PVInstance|n|CFrame=CFrame CameraSubject=I:Instance CameraType=E:CameraType CoordinateFrame=CFrame DiagonalFieldOfView=number FieldOfView=number FieldOfViewMode=E:FieldOfViewMode Focus=CFrame HeadLocked=boolean HeadScale=number MaxAxisFieldOfView=number NearPlaneZ<number OrthographicMode=E:OrthographicMode OrthographicSize=number ProjectionType=E:ProjectionType VRTiltAndRollEnabled=boolean ViewStretch=number ViewportSize<Vector2 focus=CFrame|GetLargestCutoffDistance GetPanSpeed GetPartsObscuringTarget GetRenderCFrame GetRoll GetTiltSpeed Interpolate PanUnits ScreenPointToRay SetCameraPanMode SetRoll TiltUnits ViewportPointToRay WorldToScreenPoint WorldToViewportPoint ZoomToExtents|InterpolationFinished
CanvasGroup|GuiObject|n|GroupColor3=Color3 GroupTransparency=number ResolutionScale=number||
CharacterAppearance|Instance||||
ChatInputBarConfiguration|TextChatConfigurations||AbsolutePosition<Vector2 AbsoluteSize<Vector2 AutocompleteEnabled=boolean BackgroundColor3=Color3 BackgroundTransparency=number Enabled=boolean FontFace=Font IsFocused<boolean KeyboardKeyCode=E:KeyCode PlaceholderColor3=Color3 TargetTextChannel=I:TextChannel TextBox=I:TextBox TextColor3=Color3 TextSize=number TextStrokeColor3=Color3 TextStrokeTransparency=number||
ChatWindowConfiguration|TextChatConfigurations||AbsolutePosition<Vector2 AbsoluteSize<Vector2 BackgroundColor3=Color3 BackgroundTransparency=number Enabled=boolean FontFace=Font HeightScale=number HorizontalAlignment=E:HorizontalAlignment TextChannelDisplayMode<E:TextChannelDisplayMode TextColor3=Color3 TextSize=number TextStrokeColor3=Color3 TextStrokeTransparency=number VerticalAlignment=E:VerticalAlignment WidthScale=number|DeriveNewMessageProperties|
Clouds|Instance|n|Color=Color3 Cover=number Density=number Enabled=boolean||
ColorCorrectionEffect|PostEffect|n|Brightness=number ColorLutContent=Content ColorLutIntensity=number Contrast=number Saturation=number TintColor=Color3||
Constraint|Instance||Active<boolean Attachment0=I:Attachment Attachment1=I:Attachment Color=BrickColor Enabled=boolean Visible=boolean|GetDebugAppliedForce GetDebugAppliedTorque|
ContentProvider|Instance|d|BaseUrl<string RequestQueueSize<number|GetAssetFetchStatus GetAssetFetchStatusChangedSignal ListEncryptedAssets Preload RegisterDefaultEncryptionKey RegisterDefaultSessionKey RegisterEncryptedAsset RegisterSessionEncryptedAsset UnregisterDefaultEncryptionKey UnregisterEncryptedAsset PreloadAsync|AssetFetchFailed
ContextActionService|Instance|d||BindAction BindActionAtPriority UnbindAction|
DataModel|ServiceProvider||CreatorId<number CreatorType<E:CreatorType GameId<number GearGenreSetting<E:GearGenreSetting Genre<E:Genre JobId<string MatchmakingType<E:MatchmakingType PlaceId<number PlaceVersion<number PrivateServerId<string PrivateServerOwnerId<number ServerRegion<string VIPServerId<string VIPServerOwnerId<number lighting<I:Instance RunService<I:RunService Workspace<I:Workspace workspace<I:Workspace|BindToClose GetMessage GetRemoteBuildMode IsGearTypeAllowed IsLoaded SavePlace|AllowedGearTypeChanged ClientMemoryPressureChanged GraphicsQualityChangeRequest ItemChanged Loaded ServerLifecycleChanged ServerLowMemoryWarning ServerRestartScheduled
DataModelMesh|Instance||Offset=Vector3 Scale=Vector3 VertexColor=Vector3||
DataStore|GlobalDataStore|||GetVersionAsync GetVersionAtTimeAsync ListKeysAsync ListVersionsAsync RemoveVersionAsync|
DataStoreService|Instance|d||GetDataStore GetGlobalDataStore GetOrderedDataStore GetRequestBudgetForRequestType SetRateLimitForRequestType ListDataStoresAsync|
Debris|Instance|d|MaxItems=number|AddItem addItem|
Decal|FaceInstance|n|AutoLocalize=boolean Color3=Color3 ColorMap=string ColorMapContent=Content EmissiveMaskContent<Content EmissiveStrength=number EmissiveTint=Color3 LocalTransparencyModifier=number MetalnessMapContent<Content NormalMapContent<Content ResampleMode=E:ResamplerMode Rotation=number RoughnessMapContent<Content Shiny=number Specular=number Texture=string TextureContent=Content Transparency=number UVOffset=Vector2 UVScale=Vector2 ZIndex=number||
DistortionSoundEffect|SoundEffect|n|Level=number||
EqualizerSoundEffect|SoundEffect|n|HighGain=number LowGain=number MidGain=number||
ExperienceInviteOptions|Instance|n|InviteMessageId=string InviteUser=number LaunchData=string PromptMessage=string||
FaceInstance|Instance||Face=E:NormalId||
FileMesh|DataModelMesh|n|MeshContent=Content MeshId=string TextureContent=Content TextureId=string||
Folder|Instance|n|ExplorerIconContent=Content IconTint=Color3||
ForceField|Instance|n|Visible=boolean||
FormFactorPart|BasePart||FormFactor=E:FormFactor formFactor=E:FormFactor||
Frame|GuiObject|n|Style=E:FrameStyle||
GlobalDataStore|Instance|||OnUpdate BatchGetAsync GetAsync IncrementAsync RemoveAsync SetAsync UpdateAsync|
GuiBase|Instance||||
GuiBase2d|GuiBase||AbsolutePosition<Vector2 AbsoluteRotation<number AbsoluteSize<Vector2 AutoLocalize=boolean Localize=boolean RootLocalizationTable=I:LocalizationTable SelectionBehaviorDown=E:SelectionBehavior SelectionBehaviorLeft=E:SelectionBehavior SelectionBehaviorRight=E:SelectionBehavior SelectionBehaviorUp=E:SelectionBehavior SelectionGroup=boolean||SelectionChanged
GuiButton|GuiObject||AutoButtonColor=boolean HoverHapticEffect=I:HapticEffect Modal=boolean PressHapticEffect=I:HapticEffect Selected=boolean Style=E:ButtonStyle||Activated MouseButton1Click MouseButton1Down MouseButton1Up MouseButton2Click MouseButton2Down MouseButton2Up SecondaryActivated
GuiLabel|GuiObject||||
GuiObject|GuiBase2d||Active=boolean AnchorPoint=Vector2 AutomaticSize=E:AutomaticSize BackgroundColor=BrickColor BackgroundColor3=Color3 BackgroundTransparency=number BorderColor=BrickColor BorderColor3=Color3 BorderMode=E:BorderMode BorderSizePixel=number ClipsDescendants=boolean Draggable=boolean GuiState<E:GuiState InputSink=E:InputSink Interactable=boolean LayoutOrder=number NextSelectionDown=I:GuiObject NextSelectionLeft=I:GuiObject NextSelectionRight=I:GuiObject NextSelectionUp=I:GuiObject Position=UDim2 Rotation=number Selectable=boolean SelectionImageObject=I:GuiObject SelectionOrder=number Size=UDim2 SizeConstraint=E:SizeConstraint Transparency=number Visible=boolean ZIndex=number|TweenPosition TweenSize TweenSizeAndPosition|DragBegin DragStopped InputBegan InputChanged InputEnded MouseEnter MouseLeave MouseMoved MouseWheelBackward MouseWheelForward SelectionGained SelectionLost TouchLongPress TouchPan TouchPinch TouchRotate TouchSwipe TouchTap
GuiService|Instance|d|AutoSelectGuiEnabled=boolean GuiNavigationEnabled=boolean IsModalDialog<boolean IsWindows<boolean MenuIsOpen<boolean PreferredTextSize<E:PreferredTextSize PreferredTransparency<number ReducedMotionEnabled<boolean SelectedObject=I:GuiObject TopbarInset<Rect TouchControlsEnabled=boolean ViewportDisplaySize<E:DisplaySize|AddSelectionParent AddSelectionTuple CloseInspectMenu DismissNotification GetEmotesMenuOpen GetGameplayPausedNotificationEnabled GetGuiInset GetInsetArea GetInspectMenuEnabled InspectPlayerFromHumanoidDescription InspectPlayerFromUserId IsTenFootInterface RemoveSelectionGroup Select SendNotification SetEmotesMenuOpen SetGameplayPausedNotificationEnabled SetInspectMenuEnabled|MenuClosed MenuOpened
Highlight|Instance|n|Adornee=I:Instance DepthMode=E:HighlightDepthMode Enabled=boolean FillColor=Color3 FillTransparency=number OutlineColor=Color3 OutlineTransparency=number||
HttpService|Instance|d||GenerateGUID GetAsync GetSecret JSONDecode JSONEncode PostAsync RequestAsync UrlEncode|
Humanoid|Instance|n|AutoJumpEnabled=boolean AutoRotate=boolean AutomaticScalingEnabled=boolean BreakJointsOnDeath=boolean CameraOffset=Vector3 CollisionType<E:HumanoidCollisionType DisplayDistanceType=E:HumanoidDisplayDistanceType DisplayName=string EvaluateStateMachine=boolean FloorMaterial<E:Material Health=number HealthDisplayDistance=number HealthDisplayType=E:HumanoidHealthDisplayType HipHeight=number Jump=boolean JumpHeight=number JumpPower=number LeftLeg=I:BasePart MaxHealth=number MaxSlopeAngle=number MoveDirection<Vector3 NameDisplayDistance=number NameOcclusion=E:NameOcclusion PlatformStand=boolean RequiresNeck=boolean RigType=E:HumanoidRigType RightLeg=I:BasePart RootPart<I:BasePart SeatPart<I:BasePart Sit=boolean TargetPoint=Vector3 Torso=I:BasePart UseJumpPower=boolean UsesAvatarCollider<boolean WalkSpeed=number WalkToPart=I:BasePart WalkToPoint=Vector3 maxHealth=number|AddAccessory AddCustomStatus AddStatus BuildRigFromAttachments ChangeState EquipTool GetAccessories GetAppliedDescription GetBodyPartR15 GetCanCollideOnDeath GetLimb GetMoveVelocity GetPlayingAnimationTracks GetRelativeVelocityAtFloor GetState GetStateEnabled GetStatuses HasCustomStatus HasStatus LoadAnimation Move MoveTo RemoveAccessories RemoveCustomStatus RemoveStatus ReplaceBodyPartR15 SetStateEnabled TakeDamage UnequipTools loadAnimation takeDamage ApplyAvatarRulesAsync ApplyDescription ApplyDescriptionAsync ApplyDescriptionReset ApplyDescriptionResetAsync PlayEmote PlayEmoteAsync|AnimationPlayed ApplyDescriptionFinished Climbing CustomStatusAdded CustomStatusRemoved Died FallingDown FreeFalling GettingUp HealthChanged Jumping MoveToFinished PlatformStanding Ragdoll Running Seated StateChanged StateEnabledChanged StatusAdded StatusRemoved Strafing Swimming Touched
ImageButton|GuiButton|n|HoverImage=string HoverImageContent=Content Image=string ImageColor3=Color3 ImageContent=Content ImageRectOffset=Vector2 ImageRectSize=Vector2 ImageTransparency=number IsLoaded<boolean PressedImage=string PressedImageContent=Content ResampleMode=E:ResamplerMode ScaleType=E:ScaleType SliceCenter=Rect SliceScale=number TileSize=UDim2||
ImageLabel|GuiLabel|n|Image=string ImageColor3=Color3 ImageContent=Content ImageRectOffset=Vector2 ImageRectSize=Vector2 ImageTransparency=number IsLoaded<boolean ResampleMode=E:ResamplerMode ScaleType=E:ScaleType SliceCenter=Rect SliceScale=number TileSize=UDim2||
Instance|Object||Archivable=boolean Capabilities=SecurityCapabilities Name=string Parent=I:Instance Sandboxed=boolean archivable=boolean|AddTag ClearAllChildren Clone Destroy FindFirstAncestor FindFirstAncestorOfClass FindFirstAncestorWhichIsA FindFirstChild FindFirstChildOfClass FindFirstChildWhichIsA FindFirstDescendant GetActor GetAttribute GetAttributeChangedSignal GetAttributes GetChildren GetDescendants GetFullName GetStyled GetStyledPropertyChangedSignal GetTags HasTag IsAncestorOf IsDescendantOf IsPropertyModified QueryDescendants Remove RemoveTag ResetPropertyToDefault SetAttribute WaitForChild children clone destroy findFirstChild getChildren isDescendantOf remove|AncestryChanged AttributeChanged ChildAdded ChildRemoved DescendantAdded DescendantRemoving Destroying StyledPropertiesChanged childAdded
IntValue|ValueBase|n|Value=number||Changed changed
JointInstance|Instance||Active<boolean C0=CFrame C1=CFrame Enabled=boolean Part0=I:BasePart Part1=I:BasePart part1=I:BasePart||
LayerCollector|GuiBase2d||Enabled=boolean ResetOnSpawn=boolean ZIndexBehavior=E:ZIndexBehavior|GetGuiObjectsAtPosition GetLayoutNodeTree|
Light|Instance||Brightness=number Color=Color3 Enabled=boolean Shadows=boolean||
Lighting|Instance|d|Ambient=Color3 AmbientOcclusionIntensity=number Brightness=number ClockTime=number ColorShift_Bottom=Color3 ColorShift_Top=Color3 EnvironmentDiffuseScale=number EnvironmentSpecularScale=number ExposureCompensation=number FogColor=Color3 FogEnd=number FogStart=number GeographicLatitude=number GlobalShadows=boolean LightAttenuationMode<E:LightAttenuationMode LightingStyle<E:LightingStyle OutdoorAmbient=Color3 Outlines=boolean PrioritizeLightingQuality<boolean ShadowColor=Color3 ShadowSoftness=number TimeOfDay=string|GetMinutesAfterMidnight GetMoonDirection GetMoonPhase GetSunDirection SetMinutesAfterMidnight getMinutesAfterMidnight setMinutesAfterMidnight|LightingChanged
LocalizationService|Instance|d|RobloxLocaleId<string SystemLocaleId<string|GetCorescriptLocalizations GetTableEntries GetTranslatorForPlayer GetCountryRegionForPlayerAsync GetTranslatorForLocaleAsync GetTranslatorForPlayerAsync|
LuaSourceContainer|Instance||||
MemoryStoreHashMap|Instance|||GetAsync ListItemsAsync RemoveAsync SetAsync UpdateAsync|
MemoryStoreService|Instance|d||GetHashMap GetQueue GetSortedMap|
MeshPart|TriangleMeshPart|n|DoubleSided=boolean HasJointOffset<boolean HasSkinnedMesh<boolean JointOffset<Vector3 MeshContent<Content MeshId<string RenderFidelity<E:RenderFidelity TextureContent=Content TextureID=string|ApplyMesh GetSurfaceSlotsAsync|
Model|PVInstance|n|ExplorerIconContent=Content ModelStreamingMode=E:ModelStreamingMode PrimaryPart=I:BasePart WorldPivot=CFrame|AddPersistentPlayer BreakJoints GetBoundingBox GetExtentsSize GetModelCFrame GetModelSize GetPersistentPlayers GetPrimaryPartCFrame GetScale MakeJoints MoveTo RemovePersistentPlayer ResetOrientationToIdentity ScaleTo SetIdentityOrientation SetPrimaryPartCFrame TranslateBy breakJoints makeJoints move moveTo|
ModuleScript|LuaSourceContainer|n|LinkedSource=string||
Motor|JointInstance|n|CurrentAngle=number DesiredAngle=number MaxVelocity=number|SetDesiredAngle|
Motor6D|Motor|n|Transform=CFrame||
Object|||ClassName<string className<string|GetPropertyChangedSignal IsA isA|Changed
PVInstance|Instance|||GetPivot PivotTo|
Part|FormFactorPart|n|Shape=E:PartType||
ParticleEmitter|Instance|n|Acceleration=Vector3 AlphaErosion=NumberSequence BaseWarpStrength=NumberSequence Brightness=number Color=ColorSequence DetailContent=Content DetailEnabled=boolean DetailRotSpeed=NumberRange DetailRotation=NumberRange DetailScrollSpeedX=NumberSequence DetailScrollSpeedY=NumberSequence DetailSize=NumberSequence DetailSquash=NumberSequence DetailWarpStrength=NumberSequence Drag=number EmissionDirection=E:NormalId Enabled=boolean FlipbookBlendFrames=boolean FlipbookFramerate=NumberRange FlipbookIncompatible=string FlipbookLayout=E:ParticleFlipbookLayout FlipbookMode=E:ParticleFlipbookMode FlipbookSizeX=number FlipbookSizeY=number FlipbookStartRandom=boolean Lifetime=NumberRange LightEmission=number LightInfluence=number LocalTransparencyModifier=number LockedToPart=boolean Orientation=E:ParticleOrientation Rate=number RotSpeed=NumberRange Rotation=NumberRange Shape=E:ParticleEmitterShape ShapeInOut=E:ParticleEmitterShapeInOut ShapePartial=number ShapeStyle=E:ParticleEmitterShapeStyle Size=NumberSequence Speed=NumberRange SpreadAngle=Vector2 Squash=NumberSequence Texture=string TextureContent=Content TimeScale=number Transparency=NumberSequence VelocityInheritance=number VelocitySpread=number WarpContent=Content WarpEnabled=boolean WarpRotSpeed=NumberRange WarpRotation=NumberRange WarpScrollSpeedX=NumberSequence WarpScrollSpeedY=NumberSequence WarpSize=NumberSequence WarpSquash=NumberSequence WindAffectsDrag=boolean ZOffset=number|Clear Emit|OnClearRequested OnEmitRequested
Path2D|GuiBase|n|Closed=boolean Color3=Color3 Thickness=number Visible=boolean ZIndex=number|GetBoundingRect GetControlPoint GetControlPoints GetLength GetMaxControlPoints GetPositionOnCurve GetPositionOnCurveArcLength GetTangentOnCurve GetTangentOnCurveArcLength InsertControlPoint RemoveControlPoint SetControlPoints UpdateControlPoint|ControlPointChanged
Player|Instance||AccountAge<number AgeChecked<E:AgeCheckStatus AutoJumpEnabled=boolean CameraMaxZoomDistance=number CameraMinZoomDistance=number CameraMode=E:CameraMode CanLoadCharacterAppearance=boolean Character=I:Model CharacterAppearance=string CharacterAppearanceId=number DataComplexity<number DataReady<boolean DevCameraOcclusionMode=E:DevCameraOcclusionMode DevComputerCameraMode=E:DevComputerCameraMovementMode DevComputerMovementMode=E:DevComputerMovementMode DevEnableMouseLock=boolean DevTouchCameraMode=E:DevTouchCameraMovementMode DevTouchMovementMode=E:DevTouchMovementMode DeviceTrustLevel<E:PlayerDeviceTrustLevel DisplayName=string FollowUserId<number FrustumStreaming=E:FrustumStreamingMode GameplayPaused<boolean HasRobloxSubscription<boolean HasVerifiedBadge=boolean HealthDisplayDistance=number LocaleId<string MembershipType<E:MembershipType NameDisplayDistance=number Neutral=boolean PartyId<string Presence<E:PlayerPresence ReplicationFocus=I:Instance RespawnLocation=I:SpawnLocation Team=I:Team TeamColor=BrickColor User<User UserId=number userId=number|AddReplicationFocus ClearCachedAvatarAppearance ClearCharacterAppearance DistanceFromCharacter GetCameraState GetJoinData GetMouse GetNetworkPing HasAppearanceLoaded IsVerified Kick LoadBoolean LoadCharacterAppearance LoadInstance LoadNumber LoadString Move PromptAgeCheck RemoveReplicationFocus SaveBoolean SaveInstance SaveNumber SaveString loadBoolean loadInstance loadNumber loadString saveBoolean saveInstance saveNumber saveString GetFriendsInServerAsync GetFriendsInUniverseAsync GetFriendsOnline GetFriendsOnlineAsync GetFriendsWhoPlayedAsync GetRankInGroup GetRankInGroupAsync GetRoleInGroup GetRoleInGroupAsync IsBestFriendsWith IsFriendsWith IsFriendsWithAsync IsInGroup IsInGroupAsync LoadCharacter LoadCharacterAsync LoadCharacterWithAvatarRulesAsync LoadCharacterWithHumanoidDescription LoadCharacterWithHumanoidDescriptionAsync RequestStreamAroundAsync WaitForDataReady isFriendsWith waitForDataReady|CharacterAdded CharacterAppearanceLoaded CharacterRemoving Chatted EmotesLoaded Idled OnTeleport
PlayerGui|BasePlayerGui||CurrentScreenOrientation<E:ScreenOrientation ScreenOrientation=E:ScreenOrientation SelectionImageObject=I:GuiObject|GetTopbarTransparency SetTopbarTransparency|TopbarTransparencyChangedSignal
Players|Instance|d|BubbleChat<boolean CharacterAutoLoads=boolean ClassicChat<boolean LocalPlayer<I:Player MaxPlayers<number NumPlayers<number PreferredPlayers<number RespawnTime=number localPlayer<I:Player numPlayers<number|GetPlayerByUserId GetPlayerFromCharacter GetPlayers getPlayers playerFromCharacter players BanAsync CreateHumanoidModelFromDescription CreateHumanoidModelFromDescriptionAsync CreateHumanoidModelFromUserId CreateHumanoidModelFromUserIdAsync GetBanHistoryAsync GetCharacterAppearanceAsync GetCharacterAppearanceInfoAsync GetFriendsAsync GetHumanoidDescriptionFromOutfitId GetHumanoidDescriptionFromOutfitIdAsync GetHumanoidDescriptionFromUserId GetHumanoidDescriptionFromUserIdAsync GetNameFromUserIdAsync GetProfileConfigurationFromUserIdAsync GetUserIdFromNameAsync GetUserThumbnailAsync UnbanAsync|PlayerAdded PlayerMembershipChanged PlayerRemoving UserSubscriptionStatusChanged
PointLight|Light|n|Range=number||
PostEffect|Instance||Enabled=boolean||
ProximityPrompt|Instance|n|ActionText=string AutoLocalize=boolean ClickablePrompt=boolean CollisionGroup=string Enabled=boolean Exclusivity=E:ProximityPromptExclusivity GamepadKeyCode=E:KeyCode HoldDuration=number KeyboardKeyCode=E:KeyCode MaxActivationDistance=number MaxIndicatorDistance=number ObjectText=string RequiresLineOfSight=boolean RootLocalizationTable=I:LocalizationTable Style=E:ProximityPromptStyle UIOffset=Vector2|InputHoldBegin InputHoldEnd|IndicatorHidden IndicatorShown PromptButtonHoldBegan PromptButtonHoldEnded PromptHidden PromptShown TriggerEnded Triggered
ProximityPromptService|Instance|d|Enabled=boolean MaxIndicatorsVisible=number MaxPromptsVisible=number||IndicatorHidden IndicatorShown PromptButtonHoldBegan PromptButtonHoldEnded PromptHidden PromptShown PromptTriggerEnded PromptTriggered
RemoteEvent|BaseRemoteEvent|n||FireAllClients FireClient FireServer|OnClientEvent OnServerEvent
ReplicatedFirst|Instance|d||RemoveDefaultLoadingScreen|
ReplicatedStorage|Instance|d|||
ReverbSoundEffect|SoundEffect|n|DecayTime=number Density=number Diffusion=number DryLevel=number WetLevel=number||
RunService|Instance|d||BindToAnimation BindToAnimationParallel BindToRenderStep BindToSimulation BindToSimulationParallel GetPredictionStatus IsClient IsResimulating IsRunMode IsRunning IsServer IsStudio SetPredictionMode UnbindFromRenderStep|Heartbeat PostSimulation PreAnimation PreRender PreSimulation RenderStepped Rollback Stepped
ScreenGui|LayerCollector|n|ClipToDeviceSafeArea=boolean DisplayOrder=number IgnoreGuiInset=boolean SafeAreaCompatibility=E:SafeAreaCompatibility ScreenInsets=E:ScreenInsets||
Script|BaseScript|n|||
ScrollingFrame|GuiObject|n|AbsoluteCanvasSize<Vector2 AbsoluteWindowSize<Vector2 AutomaticCanvasSize=E:AutomaticSize BottomImage=string BottomImageContent=Content CanvasPosition=Vector2 CanvasSize=UDim2 ElasticBehavior=E:ElasticBehavior HorizontalScrollBarInset=E:ScrollBarInset MidImage=string MidImageContent=Content ScrollBarImageColor3=Color3 ScrollBarImageTransparency=number ScrollBarThickness=number ScrollingDirection=E:ScrollingDirection ScrollingEnabled=boolean TopImage=string TopImageContent=Content VerticalScrollBarInset=E:ScrollBarInset VerticalScrollBarPosition=E:VerticalScrollBarPosition|GetScrollVelocity ResetScrollVelocity|
ServerScriptService|Instance|d|||
ServiceProvider|Instance|||FindService GetService getService service|Close ServiceAdded ServiceRemoving
Skin|CharacterAppearance|n|SkinColor=BrickColor||
Sky|Instance|n|CelestialBodiesShown=boolean MoonAngularSize=number MoonTextureContent=Content MoonTextureId=string SkyboxBackContent=Content SkyboxBk=string SkyboxDn=string SkyboxDownContent=Content SkyboxFrontContent=Content SkyboxFt=string SkyboxLeftContent=Content SkyboxLf=string SkyboxOrientation=Vector3 SkyboxRightContent=Content SkyboxRt=string SkyboxUp=string SkyboxUpContent=Content StarCount=number SunAngularSize=number SunTextureContent=Content SunTextureId=string||
SocialService|Instance|d||CanSendGameInviteAsync PromptGameInvite PromptLinkSharingAsync|GameInvitePromptClosed
Sound|Instance|n|AcousticSimulationEnabled=boolean AudioContent=Content EmitterSize=number IsLoaded<boolean IsPaused<boolean IsPlaying<boolean LoopRegion=NumberRange Looped=boolean MaxDistance=number MinDistance=number Pitch=number PlayOnRemove=boolean PlaybackLoudness<number PlaybackRegion=NumberRange PlaybackRegionsEnabled=boolean PlaybackSpeed=number Playing=boolean RollOffMaxDistance=number RollOffMinDistance=number RollOffMode=E:RollOffMode SoundGroup=I:SoundGroup SoundId=string TimeLength<number TimePosition=number Volume=number isPlaying<boolean|Pause Play Resume Stop pause play stop|DidLoop Ended Loaded Paused Played Resumed Stopped
SoundEffect|Instance||Enabled=boolean Priority=number||
SoundGroup|Instance|n|Volume=number||
SoundService|Instance|d|AcousticSimulationEnabled=boolean AmbientReverb=E:ReverbType CharacterSoundsUseNewApi<E:RolloutState DiffractionEnabled=boolean DistanceFactor=number DopplerScale=number ListenerCFrame=CFrame ListenerObject=I:Instance ListenerType=E:ListenerType OcclusionEnabled=boolean RespectFilteringEnabled=boolean ReverbEnabled=boolean RolloffScale=number|GetListener GetMixerTime PlayLocalSound SetListener|
SpecialMesh|FileMesh|n|MeshType=E:MeshType||
SpotLight|Light|n|Angle=number Face=E:NormalId Range=number||
StarterGui|BasePlayerGui|d|ResetPlayerGuiOnSpawn=boolean ScreenOrientation=E:ScreenOrientation ShowDevelopmentGui=boolean|GetCoreGuiEnabled SetCore SetCoreGuiEnabled GetCore|
StarterPlayer|Instance|d|AllowCustomAnimations<boolean AutoJumpEnabled=boolean CameraMaxZoomDistance=number CameraMinZoomDistance=number CameraMode=E:CameraMode CharacterBreakJointsOnDeath=boolean CharacterJumpHeight=number CharacterJumpPower=number CharacterMaxSlopeAngle=number CharacterUseJumpPower=boolean CharacterWalkSpeed=number ClassicDeath=boolean DevCameraOcclusionMode=E:DevCameraOcclusionMode DevComputerCameraMovementMode=E:DevComputerCameraMovementMode DevComputerMovementMode=E:DevComputerMovementMode DevTouchCameraMovementMode=E:DevTouchCameraMovementMode DevTouchMovementMode=E:DevTouchMovementMode EnableMouseLockOption=boolean HealthDisplayDistance=number LoadCharacterAppearance=boolean LuaCharacterController=E:CharacterControlMode NameDisplayDistance=number PlaceAvatarRules=I:Instance UserEmotesEnabled=boolean||
Stats|Instance|d|ContactsCount<number DataReceiveKbps<number DataSendKbps<number FrameTime<number HeartbeatTime<number HeartbeatTimeMs<number InstanceCount<number MemoryTrackingEnabled<boolean MovingPrimitivesCount<number PhysicsReceiveKbps<number PhysicsSendKbps<number PhysicsStepTime<number PhysicsStepTimeMs<number PrimitivesCount<number RenderCPUFrameTime<number RenderGPUFrameTime<number SceneDrawcallCount<number SceneTriangleCount<number ShadowsDrawcallCount<number ShadowsTriangleCount<number UI2DDrawcallCount<number UI2DTriangleCount<number UI3DDrawcallCount<number UI3DTriangleCount<number|GetMemoryUsageMbForTag GetTotalMemoryUsageMb|
SunRaysEffect|PostEffect|n|Intensity=number Spread=number||
SurfaceGui|SurfaceGuiBase|n|AlwaysOnTop=boolean Brightness=number CanvasSize=Vector2 ClipsDescendants=boolean LightInfluence=number MaxDistance=number PixelsPerStud=number SizingMode=E:SurfaceGuiSizingMode ToolPunchThroughDistance=number ZOffset=number||
SurfaceGuiBase|LayerCollector||Active=boolean Adornee=I:Instance Face=E:NormalId||
Team|Instance|n|AutoAssignable=boolean AutoColorCharacters=boolean Score=number TeamColor=BrickColor|GetPlayers|PlayerAdded PlayerRemoved
TeleportAsyncResult|Instance||PrivateServerId<string ReservedServerAccessCode<string||
TeleportOptions|Instance|n|ForcePublicServer=boolean ReservedServerId=string ServerInstanceId=string VipServerId=string|GetTeleportData SetTeleportData|
TeleportService|Instance|d||GetArrivingTeleportGui GetLocalPlayerTeleportData ReserveServer SetTeleportGui Teleport TeleportAsync TeleportToPlaceInstance TeleportToPrivateServer|LocalPlayerArrivedFromTeleport TeleportInitFailed
Terrain|BasePart||Decoration<boolean GrassLength<number IsSmooth<boolean MaxExtents<Region3int16 WaterColor=Color3 WaterReflectance=number WaterTransparency=number WaterWaveSize=number WaterWaveSpeed=number|AutowedgeCell AutowedgeCells CellCenterToWorld CellCornerToWorld Clear ClearVoxelsAsync_beta CopyRegion CountCells FillBall FillBlock FillCylinder FillRegion FillWedge GetCell GetMaterialColor GetMaterialSlot GetWaterCell IterateVoxelsAsync_beta ModifyVoxelsAsync_beta PasteRegion ReadVoxelChannels ReadVoxels ReadVoxelsAsync_beta ReplaceMaterial ResetMaterialSlot SetCell SetCells SetMaterialColor SetMaterialSlot SetWaterCell WorldToCell WorldToCellPreferEmpty WorldToCellPreferSolid WriteVoxelChannels WriteVoxels WriteVoxelsAsync_beta|
TextBox|GuiObject|n|ClearTextOnFocus=boolean ContentText<string CursorPosition=number Font=E:Font FontFace=Font FontSize=E:FontSize LineHeight=number MaxVisibleGraphemes=number MultiLine=boolean OpenTypeFeatures=string OpenTypeFeaturesError<string PlaceholderColor3=Color3 PlaceholderText=string RichText=boolean SelectionStart=number ShowNativeInput=boolean Text=string TextBounds<Vector2 TextColor=BrickColor TextColor3=Color3 TextDirection=E:TextDirection TextEditable=boolean TextFits<boolean TextScaled=boolean TextSize=number TextStrokeColor3=Color3 TextStrokeTransparency=number TextTransparency=number TextTruncate=E:TextTruncate TextWrap=boolean TextWrapped=boolean TextXAlignment=E:TextXAlignment TextYAlignment=E:TextYAlignment|CaptureFocus IsFocused ReleaseFocus|FocusLost Focused ReturnPressedFromOnScreenKeyboard
TextButton|GuiButton|n|ContentText<string Font=E:Font FontFace=Font FontSize=E:FontSize LineHeight=number LocalizedText<string MaxVisibleGraphemes=number OpenTypeFeatures=string OpenTypeFeaturesError<string RichText=boolean Text=string TextBounds<Vector2 TextColor=BrickColor TextColor3=Color3 TextDirection=E:TextDirection TextFits<boolean TextScaled=boolean TextSize=number TextStrokeColor3=Color3 TextStrokeTransparency=number TextTransparency=number TextTruncate=E:TextTruncate TextWrap=boolean TextWrapped=boolean TextXAlignment=E:TextXAlignment TextYAlignment=E:TextYAlignment||
TextChatConfigurations|Instance||||
TextChatMessageProperties|Instance|n|PrefixText=string Text=string Translation=string||
TextChatService|Instance|d|ChatTranslationEnabled<boolean ChatVersion<E:ChatVersion CreateDefaultCommands<boolean CreateDefaultTextChannels<boolean|DisplayBubble CanUserChatAsync CanUsersChatAsync CanUsersDirectChatAsync GetChatGroupsAsync|BubbleDisplayed MessageReceived SendingMessage
TextLabel|GuiLabel|n|ContentText<string Font=E:Font FontFace=Font FontSize=E:FontSize LineHeight=number LocalizedText<string MaxVisibleGraphemes=number OpenTypeFeatures=string OpenTypeFeaturesError<string RichText=boolean Text=string TextBounds<Vector2 TextColor=BrickColor TextColor3=Color3 TextDirection=E:TextDirection TextFits<boolean TextScaled=boolean TextSize=number TextStrokeColor3=Color3 TextStrokeTransparency=number TextTransparency=number TextTruncate=E:TextTruncate TextWrap=boolean TextWrapped=boolean TextXAlignment=E:TextXAlignment TextYAlignment=E:TextYAlignment||
Trail|Instance|n|Attachment0=I:Attachment Attachment1=I:Attachment Brightness=number Color=ColorSequence Enabled=boolean FaceCamera=boolean Lifetime=number LightEmission=number LightInfluence=number LocalTransparencyModifier=number MaxLength=number MinLength=number Texture=string TextureContent=Content TextureLength=number TextureMode=E:TextureMode Transparency=NumberSequence WidthScale=NumberSequence|Clear|OnClearRequested
TriangleMeshPart|BasePart||CollisionFidelity<E:CollisionFidelity CollisionPrecision<number FluidFidelity<E:FluidFidelity MeshSize<Vector3||
TweenService|Instance|d||Create GetValue SmoothDamp|
UIAspectRatioConstraint|UIConstraint|n|AspectRatio=number AspectType=E:AspectType DominantAxis=E:DominantAxis||
UIBase|Instance||||
UIComponent|UIBase||||
UIConstraint|UIComponent||||
UICorner|UIComponent|n|BottomLeftRadius=UDim BottomRightRadius=UDim CornerRadius=UDim TopLeftRadius=UDim TopRightRadius=UDim||
UIGradient|UIComponent|n|Color=ColorSequence Enabled=boolean Offset=Vector2 Rotation=number Scale=number TileMode=E:GradientTileMode Transparency=NumberSequence Type=E:GradientType||
UIGridLayout|UIGridStyleLayout|n|AbsoluteCellCount<Vector2 AbsoluteCellSize<Vector2 CellPadding=UDim2 CellSize=UDim2 FillDirectionMaxCells=number StartCorner=E:StartCorner||
UIGridStyleLayout|UILayout||AbsoluteContentSize<Vector2 FillDirection=E:FillDirection HorizontalAlignment=E:HorizontalAlignment SortOrder=E:SortOrder VerticalAlignment=E:VerticalAlignment|ApplyLayout SetCustomSortFunction|
UILayout|UIComponent||||
UIListLayout|UIGridStyleLayout|n|HorizontalFlex=E:UIFlexAlignment ItemLineAlignment=E:ItemLineAlignment Padding=UDim VerticalFlex=E:UIFlexAlignment Wraps=boolean||
UIPadding|UIComponent|n|PaddingBottom=UDim PaddingLeft=UDim PaddingRight=UDim PaddingTop=UDim||
UIScale|UIComponent|n|Scale=number||
UIShadow|UIComponent|n|BlurRadius=UDim Color=Color3 Enabled=boolean Inset=boolean Mode=E:ApplyShadowMode Offset=UDim2 ShowBehindParent=boolean Spread=UDim2 Transparency=number ZIndex=number||
UISizeConstraint|UIConstraint|n|MaxSize=Vector2 MinSize=Vector2||
UIStroke|UIComponent|n|ApplyStrokeMode=E:ApplyStrokeMode BorderOffset=UDim BorderStrokePosition=E:BorderStrokePosition Color=Color3 Enabled=boolean LineJoinMode=E:LineJoinMode StrokeSizingMode=E:StrokeSizingMode Thickness=number Transparency=number ZIndex=number||
UITextSizeConstraint|UIConstraint|n|MaxTextSize=number MinTextSize=number||
UserInputService|Instance|d|AccelerometerEnabled<boolean GamepadEnabled<boolean GyroscopeEnabled<boolean KeyboardEnabled<boolean ModalEnabled=boolean MouseBehavior=E:MouseBehavior MouseDeltaSensitivity=number MouseEnabled<boolean MouseIcon=string MouseIconContent=Content MouseIconEnabled=boolean OnScreenKeyboardPosition<Vector2 OnScreenKeyboardSize<Vector2 OnScreenKeyboardVisible<boolean PreferredInput<E:PreferredInput TouchEnabled<boolean UserHeadCFrame<CFrame VREnabled<boolean|CreateVirtualInput GamepadSupports GetConnectedGamepads GetDeviceAcceleration GetDeviceGravity GetDeviceRotation GetFocusedTextBox GetGamepadConnected GetGamepadState GetImageForKeyCode GetKeysPressed GetLastInputType GetMouseButtonsPressed GetMouseDelta GetMouseLocation GetNavigationGamepads GetStringForKeyCode GetSupportedGamepadKeyCodes GetUserCFrame IsGamepadButtonDown IsKeyDown IsMouseButtonPressed IsNavigationGamepad RecenterUserHeadCFrame SetNavigationGamepad|DeviceAccelerationChanged DeviceGravityChanged DeviceRotationChanged GamepadConnected GamepadDisconnected InputBegan InputChanged InputEnded JumpRequest LastInputTypeChanged PointerAction TextBoxFocusReleased TextBoxFocused TouchDrag TouchEnded TouchLongPress TouchMoved TouchPan TouchPinch TouchRotate TouchStarted TouchSwipe TouchTap TouchTapInWorld UserCFrameChanged WindowFocusReleased WindowFocused
ValueBase|Instance||||
ViewportFrame|GuiObject|n|Ambient=Color3 CurrentCamera=I:Camera ImageColor3=Color3 ImageTransparency=number LightColor=Color3 LightDirection=Vector3||
WedgePart|FormFactorPart|n|||
Weld|JointInstance|n|||
WeldConstraint|Instance|n|Active<boolean Enabled=boolean Part0=I:BasePart Part1=I:BasePart||
Workspace|WorldRoot|d|AirDensity=number AirTurbulenceIntensity=number AllowThirdPartySales=boolean AuthorityMode<E:AuthorityMode ClientAnimatorThrottling=E:ClientAnimatorThrottlingMode CurrentCamera=I:Camera DistributedGameTime=number FallHeightEnabled<boolean FallenPartsDestroyHeight<number FilteringEnabled<boolean GlobalWind=Vector3 Gravity=number InsertPoint=Vector3 InterpolationThrottling<E:InterpolationThrottlingMode Retargeting=E:AnimatorRetargetingMode StreamingEnabled<boolean Terrain<I:Terrain|GetNumAwakeParts GetPhysicsThrottling GetRealPhysicsFPS GetServerTimeNow JoinToOutsiders PGSIsEnabled UnjoinFromOutsiders|PersistentLoaded
WorldModel|WorldRoot|n|UseWorkspaceCollisionGroups=boolean||
WorldRoot|Model|||ArePartsTouchingOthers Blockcast BulkMoveTo CollisionGroupSetCollidable CollisionGroupsAreCollidable FindPartOnRay FindPartOnRayWithIgnoreList FindPartOnRayWithWhitelist FindPartsInRegion3 FindPartsInRegion3WithIgnoreList FindPartsInRegion3WithWhiteList GetMaxCollisionGroups GetPartBoundsInBox GetPartBoundsInRadius GetPartsInPart GetRegisteredCollisionGroups IsCollisionGroupRegistered IsRegion3Empty IsRegion3EmptyWithIgnoreList Raycast RegisterCollisionGroup RenameCollisionGroup Shapecast Spherecast UnregisterCollisionGroup findPartOnRay findPartsInRegion3|
]]
local ENUMS = [[
AgeCheckStatus=Unchecked Checked
AlignType=Parallel Perpendicular PrimaryAxisParallel PrimaryAxisPerpendicular PrimaryAxisLookAt AllAxes
AnimatorRetargetingMode=Default Disabled Enabled
ApplyShadowMode=Shape Text
ApplyStrokeMode=Contextual Border
AspectType=FitWithinMaxSize ScaleWithParentSize
AssetFetchStatus=Success Failure None Loading TimedOut
AuthorityMode=Server Automatic
AutomaticSize=None X Y XY
BorderMode=Outline Middle Inset
BorderStrokePosition=Outer Center Inner
BulkMoveMode=FireAllEvents FireCFrameChanged
ButtonStyle=Custom RobloxButtonDefault RobloxButton RobloxRoundButton RobloxRoundDefaultButton RobloxRoundDropdownButton
CameraMode=Classic LockFirstPerson
CameraType=Fixed Attach Watch Track Follow Custom Scriptable Orbital
CharacterControlMode=Default Legacy NoCharacterController LuaCharacterController
ChatVersion=LegacyChatService TextChatService
ClientAnimatorThrottlingMode=Default Disabled Enabled
CollisionFidelity=Default Hull Box PreciseConvexDecomposition Tunable
ContextActionResult=Pass Sink
CoreGuiType=PlayerList Health Backpack Chat All EmotesMenu SelfView Captures AvatarSwitcher ExperienceShop
CreatorType=User Group
DataStoreRequestType=GetAsync SetIncrementAsync UpdateAsync GetSortedAsync SetIncrementSortedAsync OnUpdate ListAsync GetVersionAsync RemoveVersionAsync StandardRead StandardWrite StandardList StandardRemove OrderedRead OrderedWrite OrderedList OrderedRemove
DevCameraOcclusionMode=Zoom Invisicam
DevComputerCameraMovementMode=UserChoice Classic Follow Orbital CameraToggle
DevComputerMovementMode=UserChoice KeyboardMouse ClickToMove Scriptable
DevTouchCameraMovementMode=UserChoice Classic Follow Orbital
DevTouchMovementMode=UserChoice Thumbstick DPad Thumbpad ClickToMove Scriptable DynamicThumbstick
DisplaySize=Small Medium Large
DominantAxis=Width Height
EasingDirection=In Out InOut
EasingStyle=Linear Sine Back Quad Quart Quint Bounce Elastic Exponential Circular Cubic Bezier Spring
ElasticBehavior=WhenScrollable Always Never
FieldOfViewMode=Vertical Diagonal MaxAxis
FillDirection=Horizontal Vertical
FluidFidelity=Automatic UseCollisionGeometry UsePreciseGeometry
Font=Legacy Arial ArialBold SourceSans SourceSansBold SourceSansLight SourceSansItalic Bodoni Garamond Cartoon Code Highway SciFi Arcade Fantasy Antique SourceSansSemibold Gotham GothamMedium GothamBold GothamBlack AmaticSC Bangers Creepster DenkOne Fondamento FredokaOne GrenzeGotisch IndieFlower JosefinSans Jura Kalam LuckiestGuy Merriweather Michroma Nunito Oswald PatrickHand PermanentMarker Roboto RobotoCondensed RobotoMono Sarpanch SpecialElite TitilliumWeb Ubuntu BuilderSans BuilderSansMedium BuilderSansBold BuilderSansExtraBold Arimo ArimoBold Unknown
FontSize=Size8 Size9 Size10 Size11 Size12 Size14 Size18 Size24 Size36 Size48 Size28 Size32 Size42 Size60 Size96
FormFactor=Symmetric Brick Plate Custom
FrameStyle=Custom ChatBlue RobloxSquare RobloxRound ChatGreen ChatRed DropShadow
FrustumStreamingMode=Default Enabled Disabled Automatic
GearGenreSetting=AllGenres MatchingGenreOnly
Genre=All TownAndCity Fantasy SciFi Ninja Scary Pirate Adventure Sports Funny WildWest War SkatePark Tutorial
GradientTileMode=Clamp Repeat Mirror
GradientType=Linear Radial Conical Elliptical
GuiState=Idle Hover Press NonInteractable
HighlightDepthMode=AlwaysOnTop Occluded
HorizontalAlignment=Center Left Right
HumanoidCollisionType=OuterBox InnerBox
HumanoidDisplayDistanceType=Viewer Subject None
HumanoidHealthDisplayType=DisplayWhenDamaged AlwaysOn AlwaysOff
HumanoidRigType=R6 R15
HumanoidStateType=FallingDown Ragdoll GettingUp Jumping Swimming Freefall Flying Landed Running RunningNoPhysics StrafingNoPhysics Climbing Seated PlatformStanding Dead Physics None
InfoType=Asset Product GamePass Subscription Bundle
InputSink=None Activate All
InputType=NoInput Constant Sin
InterpolationThrottlingMode=Default Disabled Enabled
ItemLineAlignment=Automatic Start Center End Stretch
KeyCode=None Backspace Tab Clear Return Pause Escape Space QuotedDouble Hash Dollar Percent Ampersand Quote LeftParenthesis RightParenthesis Asterisk Plus Comma Minus Period Slash Zero One Two Three Four Five Six Seven Eight Nine Colon Semicolon LessThan Equals GreaterThan Question At LeftBracket BackSlash RightBracket Caret Underscore Backquote A B C D E F G H I J K L M N O P Q R S T U V W X Y Z LeftCurly Pipe RightCurly Tilde Delete World0 World1 World2 World3 World4 World5 World6 World7 World8 World9 World10 World11 World12 World13 World14 World15 World16 World17 World18 World19 World20 World21 World22 World23 World24 World25 World26 World27 World28 World29 World30 World31 World32 World33 World34 World35 World36 World37 World38 World39 World40 World41 World42 World43 World44 World45 World46 World47 World48 World49 World50 World51 World52 World53 World54 World55 World56 World57 World58 World59 World60 World61 World62 World63 World64 World65 World66 World67 World68 World69 World70 World71 World72 World73 World74 World75 World76 World77 World78 World79 World80 World81 World82 World83 World84 World85 World86 World87 World88 World89 World90 World91 World92 World93 World94 World95 KeypadZero KeypadOne KeypadTwo KeypadThree KeypadFour KeypadFive KeypadSix KeypadSeven KeypadEight KeypadNine KeypadPeriod KeypadDivide KeypadMultiply KeypadMinus KeypadPlus KeypadEnter KeypadEquals Up Down Right Left Insert Home End PageUp PageDown F1 F2 F3 F4 F5 F6 F7 F8 F9 F10 F11 F12 F13 F14 F15 NumLock CapsLock ScrollLock RightShift LeftShift RightControl LeftControl RightAlt LeftAlt RightMeta LeftMeta LeftSuper RightSuper Mode Compose Help Print SysReq Break Menu Power Euro Undo ButtonX ButtonY ButtonA ButtonB ButtonR1 ButtonL1 ButtonR2 ButtonL2 ButtonR3 ButtonL3 ButtonStart ButtonSelect DPadLeft DPadRight DPadUp DPadDown Thumbstick1 Thumbstick2 Thumbstick1Up Thumbstick1Down Thumbstick1Left Thumbstick1Right Thumbstick2Up Thumbstick2Down Thumbstick2Left Thumbstick2Right MouseLeftButton MouseRightButton MouseMiddleButton MouseBackButton MouseNoButton MouseX MouseY MousePosition TouchPosition MouseWheel TrackpadPan TrackpadPinch MouseDelta TouchDelta TouchPinch ButtonCenter ButtonBack ButtonUp ButtonDown ButtonLeft ButtonRight RotationRate PitchRate YawRate RollRate LinearAcceleration Gravity PitchTilt RollTilt SpatialOrientation
LightAttenuationMode=Legacy Realistic
LightingStyle=Realistic Soft
LineJoinMode=Round Bevel Miter
ListenerType=Camera CFrame ObjectPosition ObjectCFrame
MatchmakingType=Default XboxOnly PlayStationOnly
Material=Plastic SmoothPlastic Neon Wood WoodPlanks Marble Basalt Slate CrackedLava Concrete Limestone Granite Pavement Brick Pebble Cobblestone Rock Sandstone CorrodedMetal DiamondPlate Foil Metal Grass LeafyGrass Sand Fabric Snow Mud Ground Asphalt Salt Ice Glacier Glass ForceField Air Water Cardboard Carpet CeramicTiles ClayRoofTiles RoofShingles Leather Plaster Rubber
MembershipType=None BuildersClub TurboBuildersClub OutrageousBuildersClub Premium
MeshType=Head Torso Wedge Sphere Cylinder FileMesh Brick Prism Pyramid ParallelRamp RightAngleRamp CornerWedge
ModelStreamingMode=Default Atomic Persistent PersistentPerPlayer Nonatomic
MouseBehavior=Default LockCenter LockCurrentPosition
NameOcclusion=NoOcclusion EnemyOcclusion OccludeAll
NormalId=Right Top Back Left Bottom Front
OrientationAlignmentMode=OneAttachment TwoAttachment
OrthographicMode=Vertical Horizontal Diagonal MaxAxis
PartType=Ball Block Cylinder Wedge CornerWedge Capsule
ParticleEmitterShape=Box Sphere Cylinder Disc
ParticleEmitterShapeInOut=Outward Inward InAndOut
ParticleEmitterShapeStyle=Volume Surface
ParticleFlipbookLayout=None Grid2x2 Grid4x4 Grid8x8 Custom
ParticleFlipbookMode=Loop OneShot PingPong Random
ParticleOrientation=FacingCamera FacingCameraWorldUp VelocityParallel VelocityPerpendicular
PlaybackState=Begin Delayed Playing Paused Completed Cancelled
PlayerDeviceTrustLevel=Pending Unknown None Standard Full
PlayerPresence=Loading Connected
PreferredInput=KeyboardAndMouse Gamepad Touch MicroGamepad
PreferredTextSize=Medium Large Larger Largest
ProductPurchaseDecision=NotProcessedYet PurchaseGranted
ProjectionType=Perspective Orthographic
ProximityPromptExclusivity=OnePerButton OneGlobally AlwaysShow
ProximityPromptStyle=Default Custom
RaycastFilterType=Exclude Include
ReceiptDecision=NotProcessedYet Processed
ReceiptType=DeveloperProduct RobuxTransferSender RobuxTransferReceiver
RenderFidelity=Automatic Precise Performance
RenderPriority=First Input Camera Character Last
ResamplerMode=Default Pixelated
ReverbType=NoReverb GenericReverb PaddedCell Room Bathroom LivingRoom StoneRoom Auditorium ConcertHall Cave Arena Hangar CarpettedHallway Hallway StoneCorridor Alley Forest City Mountains Quarry Plain ParkingLot SewerPipe UnderWater
RollOffMode=Inverse Linear LinearSquare InverseTapered
RolloutState=Default Disabled Enabled
RunContext=Legacy Server Client Plugin
SafeAreaCompatibility=None FullscreenExtension
ScaleType=Stretch Slice Tile Fit Crop
ScreenInsets=None DeviceSafeInsets CoreUISafeInsets TopbarSafeInsets
ScreenOrientation=LandscapeLeft LandscapeRight LandscapeSensor Portrait Sensor
ScrollBarInset=None ScrollBar Always
ScrollingDirection=X Y XY
SelectionBehavior=Escape Stop
SizeConstraint=RelativeXY RelativeXX RelativeYY
SortOrder=Name Custom LayoutOrder
StartCorner=TopLeft TopRight BottomLeft BottomRight
StrokeSizingMode=FixedSize ScaledSize
SurfaceGuiSizingMode=FixedSize PixelsPerStud
SurfaceType=Smooth Glue Weld Studs Inlet Universal Hinge Motor SteppingMotor SmoothNoOutlines
TeleportResult=Success Failure GameNotFound GameEnded GameFull Unauthorized Flooded IsTeleporting
TextChannelDisplayMode=AllTextChannels DefaultTextChannels
TextDirection=Auto LeftToRight RightToLeft
TextTruncate=None AtEnd SplitWord
TextXAlignment=Left Right Center
TextYAlignment=Top Center Bottom
TextureMode=Stretch Wrap Static
UIFlexAlignment=None Fill SpaceAround SpaceBetween SpaceEvenly
UserInputState=Begin Change End Cancel None
UserInputType=MouseButton1 MouseButton2 MouseButton3 MouseWheel MouseMovement Touch Keyboard Focus Accelerometer Gyro Gamepad1 Gamepad2 Gamepad3 Gamepad4 Gamepad5 Gamepad6 Gamepad7 Gamepad8 TextInput InputMethod None
VerticalAlignment=Center Top Bottom
VerticalScrollBarPosition=Right Left
ZIndexBehavior=Global Sibling
]]
-- Klasse|Eigenschaft=Grundwert (Zahl #, Schalter ?, Text ", Enum E, Farbe C, Vektoren V und v, UDim2 U, UDim u, Bereich R, Verläufe N und S)
local GRUND = [[
AlignOrientation|MaxAngularVelocity=#inf;MaxTorque=#10000;Mode=EOrientationAlignmentMode.TwoAttachment;Responsiveness=#10;RigidityEnabled=?0;Active=?0;Enabled=?1;Visible=?0
Atmosphere|Color=C0.7843/0.6667/0.4235;Decay=C0.3608/0.2353/0.0549;Density=#0.395;Glare=#0;Haze=#0;Offset=#0
Attachment|Orientation=V-0/0/0;Rotation=V-0/0/-0;Visible=?0;WorldPosition=V0/0/0
Beam|Brightness=#1;Color=S1/1/1/1/1/1;Enabled=?1;FaceCamera=?0;LightEmission=#0;LightInfluence=#0;LocalTransparencyModifier=#0;Segments=#10;Texture=";TextureLength=#1;TextureMode=ETextureMode.Stretch;TextureSpeed=#1;Transparency=N0.5/0.5;ZOffset=#0
BillboardGui|Active=?0;AlwaysOnTop=?0;Brightness=#1;ClipsDescendants=?0;LightInfluence=#0;MaxDistance=#inf;Size=U0/0/0/0;StudsOffset=V0/0/0;Enabled=?1;ResetOnSpawn=?1;ZIndexBehavior=EZIndexBehavior.Global;AutoLocalize=?1
BloomEffect|Intensity=#0.4;Size=#24;Threshold=#0.95;Enabled=?1
BlurEffect|Size=#24;Enabled=?1
Camera|CameraType=ECameraType.Fixed;FieldOfView=#70;ViewportSize=v1/1
Clouds|Color=C1/1/1;Cover=#0.5;Density=#0.7;Enabled=?1
ColorCorrectionEffect|Brightness=#0;Contrast=#0;Saturation=#0;TintColor=C1/1/1;Enabled=?1
Decal|AutoLocalize=?1;LocalTransparencyModifier=#0;Rotation=#0;Texture=";Transparency=#0;ZIndex=#1;Face=ENormalId.Front
DistortionSoundEffect|Level=#0.75;Enabled=?1
EqualizerSoundEffect|HighGain=#0;LowGain=#-20;MidGain=#-10;Enabled=?1
FileMesh|MeshId=";Offset=V0/0/0;Scale=V1/1/1
Folder|
ForceField|Visible=?1
CanvasGroup|GroupTransparency=#0;Active=?0;AnchorPoint=v0/0;AutomaticSize=EAutomaticSize.None;BackgroundTransparency=#0;BorderSizePixel=#1;ClipsDescendants=?1;LayoutOrder=#0;Rotation=#0;Selectable=?0;Size=U0/0/0/0;Transparency=#0;Visible=?1;ZIndex=#1;AutoLocalize=?1
Frame|Active=?0;AnchorPoint=v0/0;AutomaticSize=EAutomaticSize.None;BackgroundTransparency=#0;BorderSizePixel=#1;ClipsDescendants=?0;LayoutOrder=#0;Rotation=#0;Selectable=?0;Size=U0/0/0/0;Transparency=#0;Visible=?1;ZIndex=#1;AutoLocalize=?1
Highlight|DepthMode=EHighlightDepthMode.AlwaysOnTop;Enabled=?1;FillColor=C1/0/0;FillTransparency=#0.5;OutlineColor=C1/1/1;OutlineTransparency=#0
Humanoid|AutoRotate=?1;BreakJointsOnDeath=?1;CameraOffset=V0/0/0;DisplayDistanceType=EHumanoidDisplayDistanceType.Viewer;DisplayName=";FloorMaterial=EMaterial.Air;Health=#100;HealthDisplayType=EHumanoidHealthDisplayType.DisplayWhenDamaged;HipHeight=#0;Jump=?0;JumpHeight=#7.2;MaxHealth=#100;MoveDirection=V0/0/0;NameDisplayDistance=#100;NameOcclusion=ENameOcclusion.OccludeAll;RequiresNeck=?1;RigType=EHumanoidRigType.R6;UseJumpPower=?1;WalkSpeed=#16
ImageButton|Image=";ImageTransparency=#0;IsLoaded=?0;AutoButtonColor=?1;Modal=?0;Active=?1;AnchorPoint=v0/0;AutomaticSize=EAutomaticSize.None;BackgroundTransparency=#0;BorderSizePixel=#1;ClipsDescendants=?0;LayoutOrder=#0;Rotation=#0;Selectable=?1;Size=U0/0/0/0;Transparency=#0;Visible=?1;ZIndex=#1;AutoLocalize=?1
ImageLabel|Image=";ImageTransparency=#0;IsLoaded=?0;Active=?0;AnchorPoint=v0/0;AutomaticSize=EAutomaticSize.None;BackgroundTransparency=#0;BorderSizePixel=#1;ClipsDescendants=?0;LayoutOrder=#0;Rotation=#0;Selectable=?0;Size=U0/0/0/0;Transparency=#0;Visible=?1;ZIndex=#1;AutoLocalize=?1
IntValue|Value=#0
MeshPart|MeshId=";Anchored=?0;AssemblyAngularVelocity=V0/0/0;AssemblyLinearVelocity=V0/0/0;BottomSurface=ESurfaceType.Smooth;CanCollide=?1;CanQuery=?1;CanTouch=?1;CastShadow=?1;Color=C0.6392/0.6353/0.6471;LocalTransparencyModifier=#0;Mass=#6.72;Massless=?0;Material=EMaterial.Plastic;Orientation=V0/0/0;Reflectance=#0;Rotation=V0/0/0;Size=V4/1.2/2;TopSurface=ESurfaceType.Smooth;Transparency=#0
Model|
ModuleScript|
Motor|Active=?0;Enabled=?1
Motor6D|Active=?0;Enabled=?1;C0=K;C1=K;Transform=K
Part|Shape=EPartType.Block;Anchored=?0;AssemblyAngularVelocity=V0/0/0;AssemblyLinearVelocity=V0/0/0;BottomSurface=ESurfaceType.Inlet;CanCollide=?1;CanQuery=?1;CanTouch=?1;CastShadow=?1;Color=C0.6392/0.6353/0.6471;LocalTransparencyModifier=#0;Mass=#6.72;Massless=?0;Material=EMaterial.Plastic;Orientation=V0/0/0;Reflectance=#0;Rotation=V0/0/0;Size=V4/1.2/2;TopSurface=ESurfaceType.Studs;Transparency=#0
ParticleEmitter|Acceleration=V0/0/0;Brightness=#1;Color=S1/1/1/1/1/1;Drag=#0;EmissionDirection=ENormalId.Top;Enabled=?1;Lifetime=R5/10;LightEmission=#0;LightInfluence=#0;LocalTransparencyModifier=#0;LockedToPart=?0;Orientation=EParticleOrientation.FacingCamera;Rate=#20;RotSpeed=R0/0;Rotation=R0/0;Shape=EParticleEmitterShape.Box;ShapeInOut=EParticleEmitterShapeInOut.Outward;ShapePartial=#1;ShapeStyle=EParticleEmitterShapeStyle.Volume;Size=N1/1;Speed=R5/5;SpreadAngle=v0/0;Squash=N0/0;Texture="rbxasset://textures/particles/sparkles_main.dds;Transparency=N0/0;ZOffset=#0
Path2D|Closed=?0;Thickness=#1;Visible=?1;ZIndex=#1
PointLight|Range=#8;Brightness=#1;Color=C1/1/1;Enabled=?1;Shadows=?0
ProximityPrompt|ActionText="Interact;AutoLocalize=?1;Enabled=?1;HoldDuration=#0;MaxActivationDistance=#10;ObjectText=";RequiresLineOfSight=?1
RemoteEvent|
ReverbSoundEffect|DecayTime=#1.5;Density=#1;DryLevel=#-6;WetLevel=#0;Enabled=?1
ScreenGui|ClipToDeviceSafeArea=?1;DisplayOrder=#0;IgnoreGuiInset=?0;ScreenInsets=EScreenInsets.CoreUISafeInsets;Enabled=?1;ResetOnSpawn=?1;ZIndexBehavior=EZIndexBehavior.Global;AutoLocalize=?1
Script|Enabled=?1
ScrollingFrame|AutomaticCanvasSize=EAutomaticSize.None;CanvasPosition=v0/0;CanvasSize=U0/0/2/0;ScrollBarThickness=#12;ScrollingDirection=EScrollingDirection.XY;Active=?0;AnchorPoint=v0/0;AutomaticSize=EAutomaticSize.None;BackgroundTransparency=#0;BorderSizePixel=#1;ClipsDescendants=?1;LayoutOrder=#0;Rotation=#0;Selectable=?1;Size=U0/0/0/0;Transparency=#0;Visible=?1;ZIndex=#1;AutoLocalize=?1
Skin|
Sky|StarCount=#3000
Sound|IsLoaded=?0;Looped=?0;MaxDistance=#10000;PlaybackSpeed=#1;RollOffMaxDistance=#10000;RollOffMinDistance=#10;RollOffMode=ERollOffMode.Inverse;SoundId=";TimePosition=#0;Volume=#0.5
SoundGroup|Volume=#0.5
SpecialMesh|MeshType=EMeshType.Head;MeshId=";Offset=V0/0/0;Scale=V1/1/1
SpotLight|Angle=#90;Face=ENormalId.Front;Range=#16;Brightness=#1;Color=C1/1/1;Enabled=?1;Shadows=?0
SunRaysEffect|Intensity=#0.25;Spread=#1;Enabled=?1
SurfaceGui|AlwaysOnTop=?0;Brightness=#1;CanvasSize=v800/600;ClipsDescendants=?0;LightInfluence=#0;MaxDistance=#0;PixelsPerStud=#50;SizingMode=ESurfaceGuiSizingMode.FixedSize;ZOffset=#0;Active=?1;Face=ENormalId.Front;Enabled=?1;ResetOnSpawn=?1;ZIndexBehavior=EZIndexBehavior.Global;AutoLocalize=?1
Team|
TextBox|TextColor3=C0.106/0.165/0.208;ClearTextOnFocus=?1;Font=EFont.Legacy;LineHeight=#1;PlaceholderText=";RichText=?0;Text="TextBox;TextBounds=v0/0;TextDirection=ETextDirection.Auto;TextScaled=?0;TextSize=#8;TextStrokeTransparency=#1;TextTransparency=#0;TextTruncate=ETextTruncate.None;TextWrapped=?0;TextXAlignment=ETextXAlignment.Center;TextYAlignment=ETextYAlignment.Center;Active=?1;AnchorPoint=v0/0;AutomaticSize=EAutomaticSize.None;BackgroundTransparency=#0;BorderSizePixel=#1;ClipsDescendants=?0;LayoutOrder=#0;Rotation=#0;Selectable=?1;Size=U0/0/0/0;Transparency=#0;Visible=?1;ZIndex=#1;AutoLocalize=?1
TextButton|TextColor3=C0.106/0.165/0.208;Font=EFont.Legacy;LineHeight=#1;RichText=?0;Text="Button;TextBounds=v0/0;TextDirection=ETextDirection.Auto;TextScaled=?0;TextSize=#8;TextStrokeTransparency=#1;TextTransparency=#0;TextTruncate=ETextTruncate.None;TextWrapped=?0;TextXAlignment=ETextXAlignment.Center;TextYAlignment=ETextYAlignment.Center;AutoButtonColor=?1;Modal=?0;Active=?1;AnchorPoint=v0/0;AutomaticSize=EAutomaticSize.None;BackgroundTransparency=#0;BorderSizePixel=#1;ClipsDescendants=?0;LayoutOrder=#0;Rotation=#0;Selectable=?1;Size=U0/0/0/0;Transparency=#0;Visible=?1;ZIndex=#1;AutoLocalize=?1
TextChatMessageProperties|Text="
TextLabel|TextColor3=C0.106/0.165/0.208;Font=EFont.Legacy;LineHeight=#1;RichText=?0;Text="Label;TextBounds=v0/0;TextDirection=ETextDirection.Auto;TextScaled=?0;TextSize=#8;TextStrokeTransparency=#1;TextTransparency=#0;TextTruncate=ETextTruncate.None;TextWrapped=?0;TextXAlignment=ETextXAlignment.Center;TextYAlignment=ETextYAlignment.Center;Active=?0;AnchorPoint=v0/0;AutomaticSize=EAutomaticSize.None;BackgroundTransparency=#0;BorderSizePixel=#1;ClipsDescendants=?0;LayoutOrder=#0;Rotation=#0;Selectable=?0;Size=U0/0/0/0;Transparency=#0;Visible=?1;ZIndex=#1;AutoLocalize=?1
Trail|Brightness=#1;Color=S1/1/1/1/1/1;Enabled=?1;FaceCamera=?0;Lifetime=#2;LightEmission=#0;LightInfluence=#0;LocalTransparencyModifier=#0;MaxLength=#0;MinLength=#0.1;Texture=";TextureLength=#1;TextureMode=ETextureMode.Stretch;Transparency=N0.5/0.5;WidthScale=N1/1
UIAspectRatioConstraint|AspectRatio=#1;AspectType=EAspectType.FitWithinMaxSize;DominantAxis=EDominantAxis.Width
UICorner|BottomLeftRadius=u0/8;BottomRightRadius=u0/8;CornerRadius=u0/8;TopLeftRadius=u0/8;TopRightRadius=u0/8
UIGradient|Color=S1/1/1/1/1/1;Enabled=?1;Offset=v0/0;Rotation=#0;Scale=#1;Transparency=N0/0;Type=EGradientType.Linear
UIGridLayout|CellPadding=U0/5/0/5;CellSize=U0/100/0/100;FillDirectionMaxCells=#0;FillDirection=EFillDirection.Horizontal;HorizontalAlignment=EHorizontalAlignment.Left;SortOrder=ESortOrder.Name;VerticalAlignment=EVerticalAlignment.Top
UIListLayout|Padding=u0/0;FillDirection=EFillDirection.Vertical;HorizontalAlignment=EHorizontalAlignment.Left;SortOrder=ESortOrder.Name;VerticalAlignment=EVerticalAlignment.Top
UIPadding|PaddingBottom=u0/0;PaddingLeft=u0/0;PaddingRight=u0/0;PaddingTop=u0/0
UIScale|Scale=#1
UIShadow|BlurRadius=u0/0;Color=C0/0/0;Enabled=?1;Inset=?0;Mode=EApplyShadowMode.Shape;Offset=U0/0/0/0;ShowBehindParent=?1;Spread=U0/0/0/0;Transparency=#0;ZIndex=#-1
UISizeConstraint|MaxSize=vinf/inf;MinSize=v0/0
UIStroke|ApplyStrokeMode=EApplyStrokeMode.Contextual;Color=C0/0/0;Enabled=?1;LineJoinMode=ELineJoinMode.Round;Thickness=#1;Transparency=#0;ZIndex=#1
UITextSizeConstraint|MaxTextSize=#100;MinTextSize=#1
ViewportFrame|Ambient=C0.7843/0.7843/0.7843;ImageTransparency=#0;LightColor=C0.549/0.549/0.549;LightDirection=V-1/-1/-1;Active=?0;AnchorPoint=v0/0;AutomaticSize=EAutomaticSize.None;BackgroundTransparency=#0;BorderSizePixel=#1;ClipsDescendants=?0;LayoutOrder=#0;Rotation=#0;Selectable=?0;Size=U0/0/0/0;Transparency=#0;Visible=?1;ZIndex=#1;AutoLocalize=?1
WedgePart|Anchored=?0;AssemblyAngularVelocity=V0/0/0;AssemblyLinearVelocity=V0/0/0;BottomSurface=ESurfaceType.Inlet;CanCollide=?1;CanQuery=?1;CanTouch=?1;CastShadow=?1;Color=C0.6392/0.6353/0.6471;LocalTransparencyModifier=#0;Mass=#3.36;Massless=?0;Material=EMaterial.Plastic;Orientation=V0/0/0;Reflectance=#0;Rotation=V0/0/0;Size=V4/1.2/2;TopSurface=ESurfaceType.Smooth;Transparency=#0
Weld|Active=?0;Enabled=?1;C0=K;C1=K
WeldConstraint|Active=?0;Enabled=?1
WorldModel|
]]
-- </KLASSEN>
-- Kauf gegen Robux: aus den Typdefinitionen von Roblox (Datei DEFS), noch nicht in Studio ausgelesen. Schreibt tools/roblox-klassen.py die Liste
-- oben neu und stehen die beiden Dienste dann dort, können diese Zeilen weg. Veraltetes (GetProductInfo, UserOwnsGamePassAsync) fehlt mit Absicht.
KLASSEN ..= [[

MarketplaceService|Instance|d||GetPassOwnershipAsync GetProductInfoAsync PromptGamePassPurchase PromptProductPurchase BindReceiptHandler|PromptGamePassPurchaseFinished PromptProductPurchaseFinished
PolicyService|Instance|d||GetPolicyInfoForPlayerAsync|]]
ENUMS ..= [[

InfoType=Asset Product GamePass Subscription Bundle
ReceiptType=DeveloperProduct
ReceiptDecision=Processed NotProcessedYet
ProductPurchaseDecision=NotProcessedYet PurchaseGranted]]
local KL: { [string]: any } = {} -- Klasse → { Name → Regel }, mit allem Geerbten
local ED: { [string]: { [string]: boolean } } = {}
M.verboten = {} :: { string } -- alles Abgelehnte, auch wenn das Spiel es mit pcall abfängt
do
	local regeln: { [string]: any } = {} -- je Typ nur eine Regel
	local METHODE, EREIGNIS = { art = "methode" }, { art = "ereignis" }
	local function regel(typ: string, setzen: boolean): any
		local s = (if setzen then "=" else "<") .. typ
		if not regeln[s] then
			local vor, rest = string.sub(typ, 1, 2), string.sub(typ, 3)
			regeln[s] = { setzen = setzen, typ = if vor == "E:" or vor == "I:" then rest else typ,
				art = if typ == "number" or typ == "boolean" or typ == "string" then typ elseif vor == "E:" then "enum" elseif vor == "I:" or typ == "Instance" then "instanz" else "wert" }
			local r = regeln[s]
			r.lua = if r.art == "number" or r.art == "boolean" or r.art == "string" then r.art else "table" -- der übliche Fall, schnell geprüft
			r.marke = if r.art == "instanz" then "Instance" elseif r.art == "wert" then r.typ else nil
		end
		return regeln[s]
	end
	local roh = {}
	for z in string.gmatch(KLASSEN, "[^\n]+") do
		local f = string.split(z, "|")
		roh[f[1]] = f
	end
	local function bauen(name: string): any
		if KL[name] then return KL[name] end
		local f = roh[name]
		local e: any = if f[2] ~= "" and roh[f[2]] then table.clone(bauen(f[2])) else {}
		e[1], e[2], e[3] = string.find(f[3], "n") ~= nil, string.find(f[3], "d") ~= nil, f[2]
		for x in string.gmatch(f[4], "%S+") do
			local n, z, typ = string.match(x, "^([%w_]+)([=<])(.+)$")
			e[n] = regel(typ :: string, z == "=")
		end
		for x in string.gmatch(f[5], "%S+") do e[x] = METHODE end
		for x in string.gmatch(f[6], "%S+") do e[x] = EREIGNIS end
		-- Rückrufe (setzbar, nicht lesbar) nennt die Liste aus Studio nicht mit
		for _, x in ({ TextChatService = { "OnIncomingMessage", "OnBubbleAdded", "OnChatWindowAdded" }, RemoteFunction = { "OnServerInvoke", "OnClientInvoke" }, BindableFunction = { "OnInvoke" }, MarketplaceService = { "ProcessReceipt" } } :: any)[name] or {} do e[x] = { setzen = true, typ = "Rückruf", art = "rueckruf" } end
		KL[name] = e
		return e
	end
	for name in roh do bauen(name) end
	for z in string.gmatch(ENUMS, "[^\n]+") do
		local a, b = string.match(z, "^(%w+)=(.*)$")
		local l = {}
		for x in string.gmatch(b :: string, "%S+") do l[x] = true end
		ED[a :: string] = l
	end
	if ED.KeyCode then ED.KeyCode.Unknown = true end -- alter Name von „None“, gilt noch
end
M.KL = KL
-- Grundwerte frisch angelegter Instanzen, wie sie in Studio stehen: Was nie gesetzt wurde, ist nicht leer. Erst beim Lesen ausgerechnet
local GR: { [string]: { [string]: any } } = {}
do
	local function lesen(s: string): any
		local art, rest = string.sub(s, 1, 1), string.sub(s, 2)
		if art == "#" then return if rest == "inf" then math.huge else tonumber(rest) end
		if art == "?" then return rest == "1" end
		if art == "K" then return M.CFrame.new() end -- Gelenke: Grundstellung
		if art == '"' then return rest end
		if art == "E" then
			local a, b = string.match(rest, "^(%w+)%.(%w+)$")
			return M.Enum[a][b]
		end
		local z = {}
		for n in string.gmatch(rest, "[^/]+") do table.insert(z, tonumber(n)) end
		if art == "C" then return M.Color3.new(z[1], z[2], z[3]) end
		if art == "V" then return M.Vector3.new(z[1], z[2], z[3]) end
		if art == "v" then return M.Vector2.new(z[1], z[2]) end
		if art == "U" then return M.UDim2.new(z[1], z[2], z[3], z[4]) end
		if art == "u" then return M.UDim.new(z[1], z[2]) end
		if art == "R" then return M.NumberRange.new(z[1], z[2]) end
		if art == "N" then return M.NumberSequence.new(z[1], z[2]) end
		return M.ColorSequence.new(M.Color3.new(z[1], z[2], z[3]), M.Color3.new(z[4], z[5], z[6]))
	end
	for z in string.gmatch(GRUND, "[^\n]+") do
		local name, liste = string.match(z, "^(%w+)|(.*)$")
		local roh = {}
		for k, v in string.gmatch(liste :: string, "([%w_]+)=([^;]+)") do roh[k] = v end
		GR[name :: string] = setmetatable({}, { __index = function(t, k)
			local s = roh[k]
			if s == nil then return nil end
			local v = lesen(s)
			rawset(t, k, v)
			return v
		end }) :: any
	end
end
-- Kommt der Zugriff aus dem Spiel, scheitert er wie in Roblox. Die Dateien des Spiels laufen in einer eigenen Umgebung mit der nachgebildeten „Instance“;
-- der Test und die Nachbildung selbst nicht. ebene = 1: wer die Funktion gerufen hat, die hier ablehnt
local function ablehnen(text: string, ebene: number)
	local ok, e = pcall(getfenv, ebene + 3)
	if not ok or type(e) ~= "table" or rawget(e, "Instance") ~= M.Instance then return end
	if #M.verboten < 200 then
		local zeile, name = debug.info(ebene + 2, "ln")
		table.insert(M.verboten, string.format("%s  – in %s, %s, Zeile %s des Bündels", text, tostring(rawget(e, "script")), if name and name ~= "" then name else "ohne Namen", tostring(zeile)))
	end
	error(text, ebene + 2)
end
local function unerlaubt(s: any, k: any, tun: string, regel: any, ebene: number)
	ablehnen(if regel and tun == "setzen" then "Unable to assign property " .. tostring(k) .. ". Property is read only" .. " (" .. s._c .. ")"
		else tostring(k) .. " is not a valid member of " .. s._c .. ' "' .. tostring(s._p.Name) .. '" (' .. tun .. ")", ebene + 1)
end
-- Passt der Wert? Gibt nil zurück oder die Meldung von Roblox
local function wertFalsch(e: any, v: any): string?
	local art, t = e.art, type(v)
	if art == "number" then
		if t == "number" or v == nil or (t == "string" and tonumber(v)) then return nil end
		return "number expected"
	elseif art == "boolean" then
		return nil
	elseif art == "rueckruf" then
		return if t == "function" or v == nil then nil else "function expected"
	elseif art == "string" then
		return if t == "string" or t == "number" then nil else "string expected"
	elseif art == "enum" then
		local l = ED[e.typ]
		if t == "number" then return nil end
		if t == "string" then return if not l or l[v] then nil else 'Invalid value "' .. v .. '" for enum ' .. e.typ end
		if t ~= "table" or rawget(v, "_t") ~= "EnumItem" then return "EnumItem, number, or string expected" end
		return if v._e == e.typ then nil else "EnumItem of type " .. e.typ .. " expected"
	elseif art == "instanz" then
		return if v == nil or (t == "table" and rawget(v, "_t") == "Instance") then nil else "Instance expected"
	end
	return if t == "table" and rawget(v, "_t") == e.typ then nil else e.typ .. " expected"
end
local function wertAblehnen(k: any, falsch: string, v: any, ebene: number)
	ablehnen("Unable to assign property " .. tostring(k) .. ". " .. falsch .. ", got " .. (if type(v) == "table" and rawget(v, "_t") then tostring(v._t) else type(v)), ebene + 1)
end
function M.enumPruefen(pfad: string, key: any): boolean
	local art = string.match(pfad, "^Enum%.(%w+)$")
	if art and ED[art] and not ED[art][key] and key ~= "GetEnumItems" and key ~= "FromName" and key ~= "FromValue" then
		if key == "_t" or key == "_e" then return false end
		ablehnen(tostring(key) .. ' is not a valid member of "Enum.' .. art .. '"', 2)
		return false
	end
	return true
end

-- ---------- Instanzen ----------
M.umordnung = 0
-- Lage und Größe eines Felds auf dem Bildschirm, wie Roblox sie ausrechnet: mit UIScale, Listen, Rastern, Innenabstand, gerollten Listen und der
-- Höhe, die sich aus Raster oder Liste ergibt. Nur die Breite, die ein Text selbst wählt, kennt die Nachbildung nicht (dort gilt Size).
local flaeche: (any) -> (number, number, number, number, number)
local function kindVon(e: any, klasse: string): any
	for _, k in e._k do
		if k._c == klasse then return k end
	end
	return nil
end
-- sichtbare Felder in der Reihenfolge von Liste oder Raster (gemerkt, solange die Uhr steht)
local function geordnet(e: any, lay: any): { any }
	local o = rawget(e, "_ord")
	if o and o.zeit == jetzt and o.zahl == #e._k and o.tausch == M.umordnung then return o.liste end
	local liste, platz = {}, {}
	for i, k in e._k do
		if OBER[k._c] == "GuiObject" and k._p.Visible ~= false then
			table.insert(liste, k)
			platz[k] = i
		end
	end
	local nachName = lay._p.SortOrder == nil or tostring(lay._p.SortOrder) == "Enum.SortOrder.Name"
	table.sort(liste, function(a, b)
		local x, y = if nachName then a._p.Name else a._p.LayoutOrder, if nachName then b._p.Name else b._p.LayoutOrder
		if x ~= y then return x < y end
		return platz[a] < platz[b]
	end)
	rawset(e, "_ord", { zeit = jetzt, zahl = #e._k, tausch = M.umordnung, liste = liste })
	return liste
end
local function innen(e: any, b: number, h: number, m: number): (number, number, number, number) -- Abstand links und oben, Platz innen
	local r = kindVon(e, "UIPadding")
	if not r then return 0, 0, b, h end
	local function wert(k: string, ganz: number): number
		local u = r._p[k]
		return if u then u.Scale * ganz + u.Offset * m else 0
	end
	local l, o = wert("PaddingLeft", b), wert("PaddingTop", h)
	return l, o, b - l - wert("PaddingRight", b), h - o - wert("PaddingBottom", h)
end
local function mass(u: any, b: number, h: number, m: number): (number, number)
	if not u then return 0, 0 end
	return b * u.X.Scale + u.X.Offset * m, h * u.Y.Scale + u.Y.Offset * m
end
local function raster(e: any, g: any, ib: number, ih: number, m: number): (number, number, number, number, number) -- Zelle, Abstand, Spalten
	local zb, zh = mass(g._p.CellSize, ib, ih, m)
	local ab, ah = 5 * m, 5 * m
	if g._p.CellPadding then ab, ah = mass(g._p.CellPadding, ib, ih, m) end
	local sp = math.max(1, math.floor((ib + ab + 1e-6) / math.max(1, zb + ab)))
	if (g._p.FillDirectionMaxCells or 0) > 0 then sp = math.min(sp, g._p.FillDirectionMaxCells) end
	return zb, zh, ab, ah, sp
end
-- Nur mit M.genau = true (tests/anzeige.luau): Breite und Höhe, die ein Text selbst wählt (geschätzt: 0,6 und 0,52 der Schriftgröße je Zeichen), und die Grenzen von UISizeConstraint
M.genau = false
local function genauer(s: any, b: number, h: number, m: number): (number, number)
	local auto = tostring(s._p.AutomaticSize)
	if auto == "Enum.AutomaticSize.X" or auto == "Enum.AutomaticSize.XY" then
		local w = 0
		if s._c == "TextLabel" or s._c == "TextButton" then
			w = (utf8.len((string.gsub(tostring(s._p.Text or ""), "<[^>]+>", ""))) or 0) * 0.6 * (s._p.TextSize or 14) * m
		else
			for _, k in s._k do
				if OBER[k._c] == "GuiObject" and k._p.Visible ~= false then w = math.max(w, (genauer(k, (if k._p.Size then k._p.Size.X.Offset else 0) * m, 0, m))) end
			end
		end
		local r = kindVon(s, "UIPadding")
		if r then w += ((if r._p.PaddingLeft then r._p.PaddingLeft.Offset else 0) + (if r._p.PaddingRight then r._p.PaddingRight.Offset else 0)) * m end
		b = math.max(b, w)
	end
	if (auto == "Enum.AutomaticSize.Y" or auto == "Enum.AutomaticSize.XY") and (s._c == "TextLabel" or s._c == "TextButton") and s._p.TextWrapped == true then -- Absatz, der mit seinem Text nach unten wächst
		local zeichen, zeilen = 0.52 * (s._p.TextSize or 14) * m, 0
		for absatz in string.gmatch(string.gsub(tostring(s._p.Text or ""), "<[^>]+>", "") .. "\n", "([^\n]*)\n") do
			local x = 0
			zeilen += 1
			for wort in string.gmatch(absatz, "%S+") do
				local w = (utf8.len(wort) or #wort) * zeichen
				if x > 0 and x + zeichen * 0.5 + w > b then
					zeilen += 1
					x = 0
				end
				x += (if x > 0 then zeichen * 0.5 else 0) + w
			end
		end
		h = math.max(h, zeilen * (s._p.TextSize or 14) * 1.08 * m)
	end
	local g = kindVon(s, "UISizeConstraint")
	if g then
		local lo, hi = g._p.MinSize, g._p.MaxSize
		if hi then b, h = math.min(b, hi.X * m), math.min(h, hi.Y * m) end
		if lo then b, h = math.max(b, lo.X * m), math.max(h, lo.Y * m) end
	end
	return b, h
end
-- Größe eines Felds, wenn sein Platz (b × h, Vergrößerung m) bekannt ist
local function groesse(s: any, b: number, h: number, m: number): (number, number)
	local fb, fh = mass(s._p.Size, b, h, m)
	local auto = s._p.AutomaticSize
	local hoch = auto ~= nil and (tostring(auto) == "Enum.AutomaticSize.Y" or tostring(auto) == "Enum.AutomaticSize.XY")
	if hoch and s._c ~= "TextLabel" and s._c ~= "TextButton" then
		local g, l = kindVon(s, "UIGridLayout"), kindVon(s, "UIListLayout")
		local lay = g or l
		if lay then
			local _, _, ib, ih = innen(s, fb, fh, m)
			local rand, summe = fh - ih, 0
			local liste = geordnet(s, lay)
			if g then
				local _, zh, _, ah, sp = raster(s, g, ib, ih, m)
				local reihen = math.ceil(#liste / sp)
				summe = reihen * zh + math.max(0, reihen - 1) * ah
			else
				local ab = if l._p.Padding then l._p.Padding.Offset * m else 0
				local quer = tostring(l._p.FillDirection) == "Enum.FillDirection.Horizontal"
				for i, k in liste do
					local _, kh = groesse(k, ib, ih, m)
					summe = if quer then math.max(summe, kh) else summe + kh + (if i > 1 then ab else 0)
				end
			end
			fh = math.max(fh, summe + rand)
		end
	end
	if M.genau then fb, fh = genauer(s, fb, fh, m) end
	return fb, fh
end
local function anteil(a: any, mitte: string, ende: string): number
	local n = tostring(a)
	return if string.find(n, mitte, 1, true) then 0.5 elseif string.find(n, ende, 1, true) then 1 else 0
end
function flaeche(s): (number, number, number, number, number)
	local e = rawget(s, "_par")
	if not e or s._c == "SurfaceGui" or s._c == "BillboardGui" then return 0, 0, 400, 400, 1 end
	if s._c == "ScreenGui" then
		local cam = M.workspace and M.workspace.CurrentCamera
		local v = cam and cam._p.ViewportSize
		return 0, 0, if v then v.X else 1280, if v then v.Y else 720, 1
	end
	local x, y, b, h, m = flaeche(e)
	if OBER[s._c] ~= "GuiObject" then return x, y, b, h, m end
	local g, p, a = s._p.Size, s._p.Position, s._p.AnchorPoint
	local u = 1
	if e._c == "ScrollingFrame" then x, y = x - e._p.CanvasPosition.X, y - e._p.CanvasPosition.Y end
	local il, io, ib, ih = innen(e, b, h, m)
	x, y, b, h = x + il, y + io, ib, ih
	local lay = kindVon(e, "UIGridLayout") or kindVon(e, "UIListLayout")
	if lay and s._p.Visible ~= false then
		local liste = geordnet(e, lay)
		local nr = table.find(liste, s) or 1
		if lay._c == "UIGridLayout" then
			local zb, zh, ab, ah, sp = raster(e, lay, b, h, m)
			local reihe, spalte = (nr - 1) // sp, (nr - 1) % sp
			local da = math.min(sp, #liste - reihe * sp) -- so viele stehen in dieser Reihe
			local links = (b - da * zb - (da - 1) * ab) * anteil(lay._p.HorizontalAlignment, "Center", "Right")
			return x + links + spalte * (zb + ab), y + reihe * (zh + ah), zb, zh, m
		end
		local quer = tostring(lay._p.FillDirection) == "Enum.FillDirection.Horizontal"
		local ab = if lay._p.Padding then lay._p.Padding.Scale * (if quer then b else h) + lay._p.Padding.Offset * m else 0
		local vorher, summe, eb, eh = 0, 0, 0, 0
		for i, k in liste do
			local kb, kh = groesse(k, b, h, m)
			if i == nr then vorher, eb, eh = summe, kb, kh end
			summe += (if quer then kb else kh) + (if i < #liste then ab else 0)
		end
		for _, k in s._k do
			if k._c == "UIScale" then u = k._p.Scale or 1 end
		end
		local ha, va = anteil(lay._p.HorizontalAlignment, "Center", "Right"), anteil(lay._p.VerticalAlignment, "Center", "Bottom")
		if quer then return x + (b - summe) * ha + vorher, y + (h - eh) * va, eb * u, eh * u, m * u end
		return x + (b - eb) * ha, y + (h - summe) * va + vorher, eb * u, eh * u, m * u
	end
	for _, k in s._k do
		if k._c == "UIScale" then u = k._p.Scale or 1 end
	end
	local fb, fh = 0, 0
	if g then
		fb, fh = groesse(s, b, h, m)
		fb, fh = fb * u, fh * u
	end
	if p then x, y = x + b * p.X.Scale + p.X.Offset * m, y + h * p.Y.Scale + p.Y.Offset * m end
	if a then x, y = x - a.X * fb, y - a.Y * fh end
	return x, y, fb, fh, m * u
end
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
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Anchored = true, true, true, true, false -- wie in Roblox
		p.LocalTransparencyModifier = 0
	elseif klasse == "Humanoid" then
		p.Health, p.MaxHealth, p.WalkSpeed, p.FloorMaterial, p._lauf = 100, 100, 16, M.Enum.Material.Plastic, vec()
		table.insert(M.alleHumanoide, s)
	elseif klasse == "Camera" then
		p.CFrame, p.FieldOfView = cf(vec(0, 10, 0)), 70
		p.Focus = p.CFrame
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
	if k == "Pause" and s._c ~= "Sound" then me = nil end -- so heißt auch ein Modul; nur bei einem Ton ist es eine Methode
	if me then
		local kl = KL[s._c]
		if kl and not kl[k] then unerlaubt(s, k, "aufrufen", nil, 1) end
		return me
	end
	if k == "Parent" then return rawget(s, "_par") end
	if k == "ClassName" then return s._c end
	if SIGNALE[k] then
		local kl = KL[s._c]
		if kl and not kl[k] then unerlaubt(s, k, "Ereignis", nil, 1) end
		s._s[k] = s._s[k] or signal()
		return s._s[k]
	end
	if k == "Position" and s._p.CFrame then return s._p.CFrame.p end
	if (k == "Orientation" or k == "Rotation") and s._p.CFrame and s._p.CFrame._t == "CFrame" then
		local x, y, z = s._p.CFrame:ToEulerAnglesYXZ()
		return vec(math.deg(x), math.deg(y), math.deg(z))
	end
	if k == "WorldPosition" then
		local e = rawget(s, "_par")
		return if e and e._p.CFrame then e._p.CFrame * s._p.Position else s._p.Position
	end
	if k == "IsLoaded" and s._c == "Sound" then return (s._p.SoundId or "") ~= "" and not M.tonKaputt[s._p.SoundId] end
	local v = s._p[k]
	if v ~= nil then return v end
	if k == "AbsoluteSize" or k == "AbsolutePosition" then
		if OBER[s._c] ~= "GuiObject" and s._c ~= "ScreenGui" then return nil end
		local x, y, b, h = flaeche(s)
		return if k == "AbsoluteSize" then vec2(b, h) else vec2(x, y)
	end
	local g = GR[s._c]
	if g then
		local v = g[k]
		if v ~= nil then return v end
	end
	for _, kind in s._k do
		if kind._p.Name == k then return kind end
	end
	local kl = KL[s._c]
	if kl and not kl[k] then unerlaubt(s, k, "lesen", nil, 1) end
	return nil
end
I.__newindex = function(s, k, v)
	local kl = KL[s._c]
	if kl then
		local e = kl[k]
		if not e or not e.setzen then
			unerlaubt(s, k, "setzen", e, 1)
		elseif type(v) ~= e.lua or (e.lua == "table" and v._t ~= e.marke) then
			local falsch = wertFalsch(e, v)
			if falsch then wertAblehnen(k, falsch, v, 1) end
		end
	end
	if k == "LayoutOrder" or k == "Visible" or k == "Parent" then M.umordnung += 1 end -- Listen und Raster ordnen neu
	if k == "Parent" then
		local alt = rawget(s, "_par")
		local ahn = if alt ~= v then alt else nil -- DescendantRemoving bei allen bisherigen Vorfahren, die jemand beobachtet
		while ahn do
			local sig = ahn._s.DescendantRemoving
			if sig then
				sig:Fire(s)
				for _, t in METH.GetDescendants(s) do sig:Fire(t) end
			end
			ahn = rawget(ahn, "_par")
		end
		if alt then
			local i = table.find(alt._k, s)
			if i then table.remove(alt._k, i) end
			if i and alt._s.ChildRemoved then alt._s.ChildRemoved:Fire(s) end
		end
		assert(not rawget(s, "_weg") or v == nil, "Parent einer zerstörten Instanz gesetzt: " .. s._p.Name)
		if alt and alt ~= v and alt._s.ChildRemoved then alt._s.ChildRemoved:Fire(s) end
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
		if alt ~= v then -- AncestryChanged beim Teil selbst und bei allem darunter
			if s._s.AncestryChanged then s._s.AncestryChanged:Fire(s, v) end
			if s._k[1] then for _, t in METH.GetDescendants(s) do if t._s.AncestryChanged then t._s.AncestryChanged:Fire(s, v) end end end
		end
		if s._c == "Part" or s._c == "WedgePart" then M.waendeAlt(alt, v) end
	elseif k == "Position" and s._p.CFrame then
		local c = s._p.CFrame
		s._p.CFrame = cf(v, c.r, c.u, c.b)
	elseif (k == "Orientation" or k == "Rotation") and type(v) == "table" and v._t == "Vector3" then
		-- Dreht das Teil wie in Roblox: Winkel in Grad, erst Y, dann X, dann Z. (Bis zum 24.12. geschah hier nichts, und der Startschacht lag in den Prüfungen quer)
		local ort = if s._p.CFrame then s._p.CFrame.p else s.Position
		s._p.CFrame = cf(ort) * M.CFrame.Angles(0, math.rad(v.Y), 0) * M.CFrame.Angles(math.rad(v.X), 0, 0) * M.CFrame.Angles(0, 0, math.rad(v.Z))
		if (s._c == "Part" or s._c == "WedgePart") and rawget(s, "_par") then M.waendeAlt(rawget(s, "_par"), nil) end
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
function METH.FindFirstChildWhichIsA(s, c, tief)
	for _, k in if tief then METH.GetDescendants(s) else s._k do
		if METH.IsA(k, c) then return k end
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
	if s._a then n._a = table.clone(s._a) end -- wie in Roblox: Merkmale (Attribute) kommen mit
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
function METH.GetServerTimeNow(_) return 1797206400 + jetzt end -- läuft mit derselben Uhr wie os.clock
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
		-- eine bloße Nummer meldet echtes Roblox immer als Failure (in Studio gemessen, 25.12.): nur Ton- und Bild-Objekte laden
		local a = if type(s) == "string" then s else s._p.SoundId or s._p.Image or s._p.Texture
		if rueckruf then rueckruf(a, if type(s) == "string" or M.tonKaputt[a] then M.Enum.AssetFetchStatus.Failure else M.Enum.AssetFetchStatus.Success) end
	end
end
-- Gespielte Töne merken (Name, Ton-Nummer, Tempo, Lautstärke)
M.gespielt = {} :: { any }
function METH.Play(s)
	if s._c == "Sound" then table.insert(M.gespielt, { name = s._p.Name, id = s._p.SoundId, tempo = s._p.PlaybackSpeed, laut = s._p.Volume }) s._p.IsPlaying = true end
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
function METH.Stop(s) if s._c == "Sound" then s._p.IsPlaying, s._p.IsPaused = false, false end end
function METH.Pause(s) if s._p.IsPlaying then s._p.IsPlaying, s._p.IsPaused = false, true end end
function METH.Resume(s) if s._p.IsPaused then s._p.IsPlaying, s._p.IsPaused = true, false end end
function METH.SetControlPoints(s, l)
	if #l > 100 then error("SetControlPoints: " .. #l .. " Punkte (höchstens 100)", 2) end
	s._p.punkte = l
end
function METH.GetControlPoints(s) return s._p.punkte or {} end
-- Gelände: Gebaut wird nichts, aber mitgeschrieben – wie viele Kacheln und Füllungen, welche Farben, und wie hoch der Boden je Zelle (4 × 4 Studs) reicht
local function gelaendeLeer() return { kacheln = 0, zellen = 0, fuellungen = 0, hoch = {}, wasser = {}, geraeumt = 0, tabu = {} } end
-- M.gelaendeTabu = { x, z, y0, y1 }: In diesem Kasten um die Mitte darf nichts liegen (die Arena); was doch darin landet, steht in M.gelaende.tabu
M.gelaende = gelaendeLeer() :: any
M.gelaendeFarben = {} :: { [string]: any }
local function saeule(liste: { [number]: number }, x: number, z: number, y: number, y0: number)
	local t = M.gelaendeTabu
	if t and y > t[3] and y0 < t[4] and math.abs(x) < t[1] and math.abs(z) < t[2] then table.insert(M.gelaende.tabu, string.format("%.0f/%.0f Höhe %.1f", x, z, y)) end
	local k = math.floor(x / 4) * 10000 + math.floor(z / 4)
	if y > (liste[k] or -math.huge) then liste[k] = y end
end
-- Oberkante des Geländes (oder des Wassers) an einer Stelle; nil = nichts da
function M.boden(x: number, z: number, wasser: boolean?): number?
	return (if wasser then M.gelaende.wasser else M.gelaende.hoch)[math.floor(x / 4) * 10000 + math.floor(z / 4)]
end
function METH.Clear(s)
	if s._c == "Terrain" then
		local n = M.gelaende.geraeumt + 1
		M.gelaende = gelaendeLeer()
		M.gelaende.geraeumt = n
		return
	end
	M.geleert = (M.geleert or 0) + 1
end
function METH.SetMaterialColor(_, m, f)
	assert(type(f) == "table" and f._t == "Color3", "SetMaterialColor: keine Farbe")
	M.gelaendeFarben[m.Name] = f
end
function METH.GetMaterialColor(_, m) return M.gelaendeFarben[m.Name] end
function METH.WriteVoxels(_, r, zelle, stoffe, voll)
	local a, g = r.a, (r.b - r.a) / zelle
	assert(zelle == 4 and #stoffe == g.X and #stoffe[1] == g.Y and #stoffe[1][1] == g.Z, "WriteVoxels: Die Tabelle passt nicht zum Bereich")
	assert(a.X % 4 == 0 and a.Y % 4 == 0 and a.Z % 4 == 0, "WriteVoxels: Der Bereich liegt nicht auf dem Raster")
	local w = M.gelaende
	w.kacheln += 1
	w.zellen += g.X * g.Y * g.Z
	local LUFT, WASSER = M.Enum.Material.Air, M.Enum.Material.Water
	for i = 1, g.X do
		local si, vi = stoffe[i], voll[i]
		for j = 1, g.Y do
			local sj, vj = si[j], vi[j]
			for k = 1, g.Z do
				local v = vj[k]
				if v > 0 then
					local st = sj[k]
					if st ~= LUFT then saeule(if st == WASSER then w.wasser else w.hoch, a.X + i * 4 - 2, a.Z + k * 4 - 2, a.Y + (j - 1) * 4 + v * 4, a.Y + (j - 1) * 4) end
				end
			end
		end
	end
end
function METH.ReadVoxels(_, r, zelle)
	local g = (r.b - r.a) / zelle
	local s, v = {}, {}
	for i = 1, g.X do
		s[i], v[i] = {}, {}
		for j = 1, g.Y do s[i][j], v[i][j] = table.create(g.Z, M.Enum.Material.Air), table.create(g.Z, 0) end
	end
	return s, v
end
function METH.FillBlock(_, c, g, m)
	M.gelaende.fuellungen += 1
	assert(g.X > 0 and g.Y > 0 and g.Z > 0, "FillBlock: leerer Block")
	if m == M.Enum.Material.Air then -- Luft räumt weg, was dort liegt (genau genug: Säulen, die im Kasten enden)
		for x = c.p.X - g.X / 2 + 2, c.p.X + g.X / 2 - 2, 4 do
			for z = c.p.Z - g.Z / 2 + 2, c.p.Z + g.Z / 2 - 2, 4 do
				local nr = math.floor(x / 4) * 10000 + math.floor(z / 4)
				for _, l in { M.gelaende.hoch, M.gelaende.wasser } do if l[nr] and l[nr] <= c.p.Y + g.Y / 2 + 0.01 then l[nr] = nil end end
			end
		end
		return
	end
	for x = c.p.X - g.X / 2 + 2, c.p.X + g.X / 2 - 2, 4 do
		for z = c.p.Z - g.Z / 2 + 2, c.p.Z + g.Z / 2 - 2, 4 do saeule(M.gelaende.hoch, x, z, c.p.Y + g.Y / 2, c.p.Y - g.Y / 2) end
	end
end
function METH.FillBall(_, p, r, m)
	M.gelaende.fuellungen += 1
	for x = p.X - r + 2, p.X + r - 2, 4 do
		for z = p.Z - r + 2, p.Z + r - 2, 4 do
			local d2 = r * r - (x - p.X) ^ 2 - (z - p.Z) ^ 2
			if d2 > 0 then saeule(M.gelaende.hoch, x, z, p.Y + math.sqrt(d2), p.Y - math.sqrt(d2)) end
		end
	end
end
function METH.GetSunDirection() return vec(0.5, 0.75, 0.43) end
function METH.GetMoonDirection() return vec(-0.4, 0.8, 0.45) end
-- Tasten, die ein Menü für sich nimmt: M.aktionen[Name] = { Funktion, Tasten }
M.aktionen = {} :: { [string]: any }
function METH.BindActionAtPriority(_, name, tun, _, _, ...) M.aktionen[name] = { tun = tun, tasten = { ... } } end
function METH.UnbindAction(_, name) M.aktionen[name] = nil end
function METH.WorldToViewportPoint(s, p) -- grob: vor der Kamera = sichtbar
	local o = s._p.CFrame:PointToObjectSpace(p)
	return vec(640 + o.X * 10, 360 - o.Y * 10, -o.Z), o.Z < 0
end
function METH.SetTextureOffset() end
function METH.ClearAllChildren(s) for _, k in table.clone(s._k) do k:Destroy() end end
function METH.GetExtentsSize(s) local _, g = METH.GetBoundingBox(s) return g end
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
local TWEENBAR = { number = true, boolean = true, Vector3 = true, Vector2 = true, UDim2 = true, UDim = true, CFrame = true, Color3 = true, Rect = true }
function METH.Create(_, ziel, _info, props)
	local kl = KL[ziel._c]
	if kl then
		for k, v in props do
			local e = kl[k]
			if not e or not e.setzen then
				ablehnen("TweenService:Create no property named '" .. tostring(k) .. "' for object '" .. tostring(ziel) .. "' (" .. ziel._c .. ")", 1)
			elseif not TWEENBAR[e.typ] then
				ablehnen("TweenService:Create property named '" .. tostring(k) .. "' is not a data type that can be tweened (" .. ziel._c .. ")", 1)
			elseif M.typeof(v) ~= e.typ then
				ablehnen("TweenService:Create property named '" .. tostring(k) .. "' cannot be tweened due to type mismatch (" .. e.typ .. ", got " .. M.typeof(v) .. ")", 1)
			end
		end
	end
	local fertig = signal()
	return { Completed = fertig, Play = function()
		for k, v in props do ziel[k] = v end
		M.task.delay(0, function() fertig:Fire(M.Enum.PlaybackState.Completed) end)
	end, Cancel = function() end }
end
M.renderSchritte = {}
function METH.BindToRenderStep(_, name, _prio, f) M.renderSchritte[name] = f end
-- Roblox ruft alle angemeldeten Funktionen gleichzeitig und wartet, bis die letzte fertig ist
local schliesser: { () -> () } = {}
function METH.BindToClose(_, f)
	table.insert(schliesser, f)
	M.schliessen = function()
		local laeuft = #schliesser
		for i = 2, #schliesser do
			M.task.spawn(function()
				schliesser[i]()
				laeuft -= 1
			end)
		end
		schliesser[1]()
		laeuft -= 1
		while laeuft > 0 do M.task.wait(0.1) end
	end
end
function METH.GetPlayerByUserId(s, id)
	for _, k in s._k do
		if k._c == "Player" and k.UserId == id then return k end
	end
	return nil
end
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
-- Der Spielstand liegt in M.lager, jeder andere Speicher für sich in M.lagerNach[Name]. M.nachFehler = Name: Nur dieser ist gestört
M.lagerNach = {} :: { [string]: { [string]: any } }
M.anfragen = {} :: { [string]: number } -- „Name/Art“ → wie oft, nur für die übrigen Speicher
function METH.GetDataStore(_, name)
	local d = inst("DataStore")
	if name ~= "Blechduell_v1" then
		M.lagerNach[name] = M.lagerNach[name] or {}
		rawset(d, "_lager", name)
	end
	return d
end
local function lagerVon(d: any, art: string): { [string]: any }
	local name = rawget(d, "_lager")
	if name then M.anfragen[name .. "/" .. art] = (M.anfragen[name .. "/" .. art] or 0) + 1 end
	if M.ladenFehler or (name and M.nachFehler == name) then error(M.ladenText or "503 Dienst nicht erreichbar") end
	return if name then M.lagerNach[name] else M.lager
end
-- M.leseWarten = { [Schlüssel] = Sekunden }: So lange ist die Antwort unterwegs; gelesen ist am Anfang
function METH.GetAsync(d, key)
	local wert = lagerVon(d, "lesen")[key]
	if M.leseWarten and M.leseWarten[key] then M.task.wait(M.leseWarten[key]) end
	return wert
end
function METH.SetAsync(_, key, v)
	M.lagerSchreiben = (M.lagerSchreiben or 0) + 1
	M.lager[key] = v
end
function METH.RemoveAsync(d, key)
	local l = lagerVon(d, "loeschen")
	local alt = l[key]
	l[key] = nil
	return alt
end
-- UpdateAsync wie in Roblox: bekommt den gespeicherten Wert, schreibt die Rückgabe (nil = nichts schreiben).
-- Gespeichert und zurückgegeben werden Kopien – der echte Dienst teilt keine Tabellen mit dem Spiel.
local function kopie(v: any): any
	if type(v) ~= "table" then return v end
	local n = {}
	for k, w in v do n[k] = kopie(w) end
	return n
end
function METH.UpdateAsync(d, key, f)
	local lager = lagerVon(d, "schreiben")
	-- M.lagerWarten = { [Schlüssel] = Sekunden }: so lange braucht der Dienst für diesen Schlüssel (langsames Speichern nachstellen)
	if M.lagerWarten and M.lagerWarten[key] then M.task.wait(M.lagerWarten[key]) end
	local neu = f(kopie(lager[key]))
	if neu == nil then return nil end
	if lager == M.lager then M.lagerSchreiben = (M.lagerSchreiben or 0) + 1 end
	lager[key] = kopie(neu)
	-- M.antwortWeg = Schlüssel: geschrieben ist es, aber die Antwort kommt nicht mehr an (einmal)
	if M.antwortWeg == key then
		M.antwortWeg = nil
		error("502 Antwort verloren")
	end
	return kopie(neu)
end
-- ---------- Kurzspeicher, Serverwechsel, Einladungen (private Runden) ----------
-- Nachgebaut nach create.roblox.com/docs (MemoryStoreService, MemoryStoreHashMap, TeleportService, TeleportOptions, SocialService): Grenzen, Fehler, Ablauf.
-- M.kurz[Name][Schlüssel] = { wert, bis }. M.kurzFehler = true: Dienst gestört; M.kurzAnfragen zählt; M.kurzWarten = Sekunden je Anfrage (Vorgabe 0,05)
M.kurz = {} :: { [string]: { [string]: any } }
M.kurzAnfragen, M.kurzMinute = 0, { ab = 0, n = 0 }
local function reinJson(v: any, tief: number?): number -- ungefähre Größe in Byte; Fehler bei Werten, die der Dienst nicht nimmt
	local t = type(v)
	if t == "string" then return #v + 2 elseif t == "number" then
		if v ~= v or math.abs(v) == math.huge then error("InvalidRequest: number cannot be serialized", 0) end
		return #tostring(v)
	elseif t == "boolean" then return 5
	elseif t == "table" and rawget(v, "_t") == nil then
		if (tief or 0) > 20 then error("InvalidRequest: value too deep", 0) end
		local n, liste = 2, #v > 0
		for k, w in v do
			if type(k) ~= "string" and not (liste and type(k) == "number") then error("InvalidRequest: dictionary keys must be strings", 0) end
			if liste and type(k) == "string" then error("InvalidRequest: mixed tables are not allowed", 0) end
			n += reinJson(w, (tief or 0) + 1) + (if liste then 1 else #(k :: string) + 4)
		end
		return n
	end
	error("InvalidRequest: cannot store " .. t, 0)
end
local function kurzAnfrage(d: any, key: any, einheiten: number)
	if type(key) ~= "string" or key == "" or #key > 128 then error("InvalidRequest: key must be 1 to 128 characters", 0) end
	M.kurzAnfragen += einheiten
	if jetzt - M.kurzMinute.ab >= 60 then M.kurzMinute = { ab = jetzt, n = 0 } end
	M.kurzMinute.n += einheiten
	M.task.wait(M.kurzWarten or 0.05) -- jede Anfrage gibt den Faden ab
	if M.kurzFehler then error("InternalError: MemoryStoreService request failed", 0) end
	if M.kurzMinute.n > 1000 + 120 * #METH.GetPlayers(M.dienste.Players) then error("DataUpdateConflict or RequestThrottled: total request limit exceeded", 0) end
	return M.kurz[rawget(d, "_karte")]
end
local function kurzLesen(l: any, key: string): any
	local e = l[key]
	if e and jetzt >= e.bis then l[key], e = nil, nil end
	return if e then kopie(e.wert) else nil
end
local function kurzSchreiben(l: any, key: string, wert: any, sek: any)
	if type(sek) ~= "number" or sek ~= sek or sek <= 0 or sek > 3888000 then error("InvalidRequest: expiration must be between 1 and 3888000 seconds", 0) end
	if reinJson(wert) > 32768 then error("DataItemTooLarge: value exceeds 32 KB", 0) end
	l[key] = { wert = kopie(wert), bis = jetzt + sek }
end
local KURZ = {
	GetAsync = function(d: any, key: any) return kurzLesen(kurzAnfrage(d, key, 1), key) end,
	SetAsync = function(d: any, key: any, wert: any, sek: any)
		if wert == nil then error("InvalidRequest: value must not be nil", 0) end
		kurzSchreiben(kurzAnfrage(d, key, 1), key, wert, sek)
		return true
	end,
	UpdateAsync = function(d: any, key: any, f: any, sek: any)
		local l = kurzAnfrage(d, key, 2)
		local neu = f(kurzLesen(l, key))
		if neu == nil then return nil end
		kurzSchreiben(l, key, neu, sek)
		return kopie(neu)
	end,
	RemoveAsync = function(d: any, key: any) kurzAnfrage(d, key, 1)[key] = nil end,
}
for name, f in KURZ do
	local alt = METH[name]
	METH[name] = function(d: any, ...: any): any
		if d._c == "MemoryStoreHashMap" then return f(d, ...) end
		return alt(d, ...)
	end
end
function METH.GetHashMap(_, name: any)
	if type(name) ~= "string" or name == "" or #name > 50 then error("InvalidRequest: name must be 1 to 50 characters", 0) end
	local d = inst("MemoryStoreHashMap", name)
	M.kurz[name] = M.kurz[name] or {}
	rawset(d, "_karte", name)
	return d
end
M.guid = 0
function METH.GenerateGUID(_, klammern: any): string
	M.guid += 1
	local s = string.format("%08X-%04X-4%03X-A%03X-%012X", math.random(0, 2 ^ 31 - 1), math.random(0, 65535), math.random(0, 4095), math.random(0, 4095), M.guid)
	return if klammern == false then s else "{" .. s .. "}"
end
function METH.JSONEncode(_, x: any): string
	local function aus(v: any): string
		if type(v) == "string" then return string.format("%q", v) end
		if type(v) == "number" or type(v) == "boolean" then return tostring(v) end
		if type(v) ~= "table" then return "null" end -- (Roblox schreibt für alles andere null)
		local t = {}
		if #v > 0 then
			for i, y in ipairs(v) do t[i] = aus(y) end
			return "[" .. table.concat(t, ",") .. "]"
		end
		for k, y in v do table.insert(t, string.format("%q", tostring(k)) .. ":" .. aus(y)) end
		table.sort(t)
		return "{" .. table.concat(t, ",") .. "}"
	end
	return aus(x)
end
-- Ein Spieler verlässt den Server (Wechsel, Rauswurf, selbst gegangen)
function M.gehen(sp: any)
	if sp.Parent == nil then return end
	M.dienste.Players.PlayerRemoving:Fire(sp)
	sp.Parent = nil
end
M.gekickt = {} :: { [any]: string }
function METH.Kick(sp: any, text: any)
	M.gekickt[sp] = tostring(text or "")
	M.gehen(sp)
end
M.startdaten = {} :: { [any]: any } -- Spieler → Einladungsdaten; M.startdatenAb[Spieler] = so lange sind sie noch leer (wie in Roblox)
M.startdatenAb = {} :: { [any]: number }
function METH.GetJoinData(sp: any): any
	local da = jetzt >= (M.startdatenAb[sp] or 0)
	return { LaunchData = if da then M.startdaten[sp] or "" else "" }
end
-- M.wechsel: jeder angenommene Wechsel { platz, spieler, optionen }. M.wechselFehler = Text: TeleportAsync wirft ihn.
-- M.wechselScheitert = { "Flooded", "Failure" … }: Der Reihe nach scheitern die nächsten Wechsel erst hinterher (TeleportInitFailed); danach klappt es
M.wechsel, M.wechselScheitert, M.wechselVersuche = {} :: { any }, {} :: { string }, 0
M.wechselSek = 2
function METH.TeleportAsync(d: any, platz: any, leute: any, opt: any): any
	M.wechselVersuche += 1
	if M.dienste.Players.LocalPlayer and M.clientLaeuft then error("TeleportAsync can only be called from the server", 0) end
	if type(platz) ~= "number" or platz < 0 then error("Place ID must be a positive number", 0) end
	if type(leute) ~= "table" or #leute == 0 then error("Player list must not be empty", 0) end
	if #leute > 50 then error("Cannot teleport more than 50 players", 0) end
	for _, sp in leute do
		if type(sp) ~= "table" or sp._c ~= "Player" then error("Player list must only contain Players", 0) end
	end
	local o: any = {}
	if opt ~= nil then
		if type(opt) ~= "table" or opt._c ~= "TeleportOptions" then error("TeleportOptions expected", 0) end
		local n = 0
		for _, k in { "ReservedServerId", "ServerInstanceId", "VipServerId" } do
			o[k] = opt._p[k] or ""
			if o[k] ~= "" then n += 1 end
		end
		o.ForcePublicServer = opt._p.ForcePublicServer == true
		if n + (if o.ForcePublicServer then 1 else 0) > 1 then error("TeleportOptions: incompatible parameters", 0) end
	end
	if M.studio then error("Teleporting is not supported in Studio", 0) end
	M.task.wait(0.1)
	if M.wechselFehler then error(M.wechselFehler, 0) end
	table.insert(M.wechsel, { platz = platz, spieler = table.clone(leute), optionen = o })
	local scheitert = table.remove(M.wechselScheitert, 1)
	for _, sp in table.clone(leute) do
		M.task.delay(if scheitert then 0.5 else M.wechselSek, function()
			if sp.Parent == nil then return end
			if scheitert then
				d.TeleportInitFailed:Fire(sp, M.Enum.TeleportResult[scheitert], "Fehler " .. scheitert, platz, opt)
			else
				M.gehen(sp)
			end
		end)
	end
	local r = inst("TeleportAsyncResult")
	r._p.PrivateServerId = o.ReservedServerId or ""
	r._p.ReservedServerAccessCode = ""
	return r
end
-- Einladung (nur beim Spieler): M.einladungen sammelt { spieler, text, daten }; M.einladenGeht = false: Konto darf nicht einladen
M.einladungen, M.einladenGeht = {} :: { any }, true
function METH.CanSendGameInviteAsync(_, sp: any)
	assert(sp == M.dienste.Players.LocalPlayer, "CanSendGameInviteAsync: only for the local player")
	M.task.wait(0.05)
	if M.einladenGeht == nil then error("HTTP 500", 0) end
	return M.einladenGeht
end
function METH.PromptGameInvite(_, sp: any, opt: any)
	assert(sp == M.dienste.Players.LocalPlayer, "PromptGameInvite: only for the local player")
	assert(opt == nil or opt._c == "ExperienceInviteOptions", "ExperienceInviteOptions expected")
	local l = opt and opt._p.LaunchData or ""
	assert(#l <= 200, "LaunchData is limited to 200 characters")
	table.insert(M.einladungen, { spieler = sp, text = opt and opt._p.PromptMessage or "", daten = l })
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
function METH.GetRequestBudgetForRequestType() return M.budget or 60 end -- M.budget: Grenze der Anfragen nachstellen
function METH.GetNetworkPing() return M.ping or 0 end -- Sekunden, wie in Roblox
-- Freunde: M.freunde = { ["kleinere/größere UserId"] = true }; M.freundeFehler: Der Dienst antwortet nicht
M.freunde, M.freundeFragen, M.freundeFehler = {} :: { [string]: boolean }, 0, false
function METH.IsFriendsWithAsync(sp, id)
	assert(sp.ClassName == "Player" and type(id) == "number", "IsFriendsWithAsync: Spieler und UserId nötig")
	M.freundeFragen += 1
	M.task.wait(0.1)
	if M.freundeFehler then error("HTTP 429 (Too many requests)") end
	return M.freunde[math.min(sp.UserId, id) .. "/" .. math.max(sp.UserId, id)] == true
end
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
				if t._p.CFrame and t._p.Size and (t._c == "Part" or t._c == "WedgePart") then
					-- Ausdehnung in Weltachsen (berücksichtigt gedrehte Teile, z. B. stehende Walzen)
					local cf = t._p.CFrame
					local c, g = cf.p, t._p.Size
					local hx = (math.abs(cf.r.X) * g.X + math.abs(cf.u.X) * g.Y + math.abs(cf.b.X) * g.Z) / 2
					local hy = (math.abs(cf.r.Y) * g.X + math.abs(cf.u.Y) * g.Y + math.abs(cf.b.Y) * g.Z) / 2
					local hz = (math.abs(cf.r.Z) * g.X + math.abs(cf.u.Z) * g.Y + math.abs(cf.b.Z) * g.Z) / 2
					table.insert(wandListe, { i = t, fest = t._p.CanCollide ~= false,
						sicht = t._p.CanQuery ~= false or t._p.CanCollide ~= false, -- was anstößt, trifft auch jeder Strahl: CanQuery = false wirkt nur bei Teilen, die nicht anstoßen (in Studio nachgemessen)
						x0 = c.X - hx, x1 = c.X + hx, y0 = c.Y - hy, y1 = c.Y + hy, z0 = c.Z - hz, z1 = c.Z + hz,
						-- stehende Walze und schräg stehender Klotz (Hüllen): Der Kasten in Weltachsen ragt an den Ecken über sie hinaus
						-- Keil (WedgePart, nur um die Hochachse gedreht): unten eben, steigt zu seiner Rückseite (+Z) an. { Mitte x, Mitte z, Richtung nach oben, halbe Länge }
						keil = if t._c == "WedgePart" then { c.X, c.Z, cf.b.X, cf.b.Z, g.Z / 2 } else nil,
						rund = if t._p.Shape == M.Enum.PartType.Cylinder and math.abs(cf.r.Y) > 0.999 then { c.X, c.Z, math.min(g.Y, g.Z) / 2 } else nil,
						dreh = if math.abs(cf.u.Y) > 0.999 and math.abs(cf.r.X) > 0.02 and math.abs(cf.r.X) < 0.9998 then { c.X, c.Z, cf.r.X, cf.r.Z, cf.b.X, cf.b.Z, g.X / 2, g.Z / 2 } else nil })
				end
			end
		end
	end
	return wandListe
end
-- ---------- Karten mit mehreren Ebenen (Attribut „Ebenen“ am Modell der Karte): Figuren stehen auf dem Boden unter ihnen, steigen Schrägen hinauf und fallen über Kanten ----------
-- Die Wände liegen dann in Kacheln von 8 Studs, sonst dauerte jeder Schritt und jeder Strahl auf so einer großen Karte zu lange.
local KACHEL = 8
local kachelVon, kacheln = nil, {}
function M.mitEbenen(): boolean
	local o = M.karte()
	local ja = o ~= nil and METH.GetAttribute(o, "Ebenen") == true
	if not ja and kachelVon then kachelVon, kacheln = nil, {} end -- sonst hielte die Nachbildung die Teile der alten Karte fest
	return ja
end
local function gekachelt(): { [number]: { any } }
	local l = M.waende()
	if kachelVon ~= l then
		kachelVon, kacheln = l, {}
		for _, w in l do
			for iz = math.floor(w.z0 / KACHEL), math.floor(w.z1 / KACHEL) do
				for ix = math.floor(w.x0 / KACHEL), math.floor(w.x1 / KACHEL) do
					local k = iz * 1000 + ix
					local t = kacheln[k]
					if not t then
						t = {}
						kacheln[k] = t
					end
					table.insert(t, w)
				end
			end
		end
	end
	return kacheln
end
-- Höhe der Oberseite dieses Teils an der Stelle x/z
local function oberseite(w: any, x: number, z: number): number
	local k = w.keil
	if not k then return w.y1 end
	local a = math.clamp(((x - k[1]) * k[3] + (z - k[2]) * k[4]) / k[5], -1, 1)
	return w.y0 + (w.y1 - w.y0) * (a + 1) / 2
end
-- Boden unter dieser Stelle: das Höchste, das nicht höher als eine Stufe (1,2) über den Füßen liegt
function M.bodenUnter(x: number, z: number, fuss: number): number
	local best = -1000
	for _, w in gekachelt()[math.floor(z / KACHEL) * 1000 + math.floor(x / KACHEL)] or {} do
		if w.fest and x >= w.x0 and x <= w.x1 and z >= w.z0 and z <= w.z1 then
			if w.rund and (x - w.rund[1]) ^ 2 + (z - w.rund[2]) ^ 2 > w.rund[3] ^ 2 then continue end
			local y = oberseite(w, x, z)
			if y > best and y <= fuss + 1.2 then best = y end
		end
	end
	return best
end
function M.blockiertEbene(x: number, z: number, imSprung: boolean?, fuss: number, sc: number?): boolean
	local y0, y1 = fuss + (if imSprung then 3.6 else 1), fuss + (if imSprung then 8 else 4.5) * (sc or 1)
	local kl = gekachelt()
	for iz = math.floor((z - 1.3) / KACHEL), math.floor((z + 1.3) / KACHEL) do
		for ix = math.floor((x - 1.3) / KACHEL), math.floor((x + 1.3) / KACHEL) do
			for _, w in kl[iz * 1000 + ix] or {} do
				if w.fest and not w.keil and x > w.x0 - 1.3 and x < w.x1 + 1.3 and z > w.z0 - 1.3 and z < w.z1 + 1.3 and w.y1 > y0 and w.y0 < y1 then
					local d, r = w.dreh, w.rund
					if r then
						if (x - r[1]) ^ 2 + (z - r[2]) ^ 2 < (r[3] + 1.3) ^ 2 then return true end
						continue
					end
					if not d then return true end
					local vx, vz = x - d[1], z - d[2]
					local lx, lz = math.max(0, math.abs(vx * d[3] + vz * d[4]) - d[7]), math.max(0, math.abs(vx * d[5] + vz * d[6]) - d[8])
					if lx * lx + lz * lz < 1.69 then return true end
				end
			end
		end
	end
	return false
end
-- nur wer auf der Karte ist, fällt: Lobby und Bühne liegen woanders
function M.imRevier(p: any): boolean
	local o = M.karte()
	return o ~= nil and math.abs(p.X) < ((METH.GetAttribute(o, "Breite") or 0) :: number) / 2 + 30 and math.abs(p.Z) < ((METH.GetAttribute(o, "Tiefe") or 0) :: number) / 2 + 30 and p.Y < 90
end
M.HUEFTE = 2.3 -- so hoch über dem Boden ist die Wurzel einer Figur der Größe 1
function M.schrittEbene(pos: any, dx: number, dz: number, imSprung: boolean?, sc: number?): any
	local fuss = pos.Y - M.HUEFTE * (sc or 1)
	-- Nie mitten in eine Wand: Dort gibt es keinen Boden, und die Figur fiele durch die Karte. Im Sprung und im Fallen wird nur auf Kopfhöhe nach Wänden gesehen, darum gilt das für jeden Schritt
	local steht = M.bodenUnter(pos.X, pos.Z, fuss) > -900
	local function zu(x: number, z: number): boolean return M.blockiertEbene(x, z, imSprung, fuss, sc) end
	local streift = zu(pos.X, pos.Z) -- berührt schon eine Wand: frei herauslaufen
	local function geht(x: number, z: number): boolean return (streift or not zu(x, z)) and (not steht or M.bodenUnter(x, z, fuss) > -900) end
	if geht(pos.X + dx, pos.Z + dz) then return vec(pos.X + dx, pos.Y, pos.Z + dz) end
	if dx ~= 0 and geht(pos.X + dx, pos.Z) then return vec(pos.X + dx, pos.Y, pos.Z) end
	if dz ~= 0 and geht(pos.X, pos.Z + dz) then return vec(pos.X, pos.Y, pos.Z + dz) end
	return pos
end
-- auf den Boden stellen: hinauf sofort (Schräge, Stufe), hinab fallend
function M.stehen(pos: any, sc: number?): any
	local h = M.HUEFTE * (sc or 1)
	local soll = M.bodenUnter(pos.X, pos.Z, pos.Y - h) + h
	if pos.Y <= soll then return vec(pos.X, soll, pos.Z) end
	return vec(pos.X, math.max(soll, pos.Y - 1.6), pos.Z)
end
-- Steht eine Figur (Radius 1,3, Körper von 0,3 bis 4,5 über dem Boden; im Sprung 3,6 bis 8) an dieser Stelle in einem Block?
function M.blockiert(x: number, z: number, imSprung: boolean?): boolean
	local y0, y1 = if imSprung then 3.6 else 0.3, if imSprung then 8 else 4.5
	for _, w in M.waende() do
		if w.fest and x > w.x0 - 1.3 and x < w.x1 + 1.3 and z > w.z0 - 1.3 and z < w.z1 + 1.3 and w.y1 > y0 and w.y0 < y1 then
			local d, r = w.dreh, w.rund
			if r then
				if (x - r[1]) ^ 2 + (z - r[2]) ^ 2 < (r[3] + 1.3) ^ 2 then return true end
				continue
			end
			if not d then return true end
			local vx, vz = x - d[1], z - d[2]
			local lx, lz = math.max(0, math.abs(vx * d[3] + vz * d[4]) - d[7]), math.max(0, math.abs(vx * d[5] + vz * d[6]) - d[8])
			if lx * lx + lz * lz < 1.69 then return true end
		end
	end
	return false
end
-- Ein Schritt mit Wänden: erst ganz, sonst nur in x, sonst nur in z (an der Wand entlangrutschen)
function M.schritt(pos: any, dx: number, dz: number, imSprung: boolean?): any
	if M.mitEbenen() then return M.stehen(M.schrittEbene(pos, dx, dz, imSprung)) end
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
	if M.mitEbenen() then
		-- Kachel für Kachel am Strahl entlang; sobald ein Treffer vor dem Ende der Kachel liegt, ist es der nächste
		local kl = gekachelt()
		local ix, iz = math.floor(ox / KACHEL), math.floor(oz / KACHEL)
		local sx, sz = if rx > 0 then 1 else -1, if rz > 0 then 1 else -1
		local dx, dz = if math.abs(rx) < 1e-9 then math.huge else KACHEL / math.abs(rx), if math.abs(rz) < 1e-9 then math.huge else KACHEL / math.abs(rz)
		local tx = if dx == math.huge then math.huge else ((ix + (if rx > 0 then 1 else 0)) * KACHEL - ox) / rx
		local tz = if dz == math.huge then math.huge else ((iz + (if rz > 0 then 1 else 0)) * KACHEL - oz) / rz
		local weit = 0
		while weit <= l do
			for _, w in kl[iz * 1000 + ix] or {} do
				if not w.sicht then continue end
				local t0, t1 = 0, best or l
				for a = 1, 3 do
					local o, d, k0, k1 = if a == 1 then ox elseif a == 2 then oy else oz, if a == 1 then rx elseif a == 2 then ry else rz, if a == 1 then w.x0 elseif a == 2 then w.y0 else w.z0, if a == 1 then w.x1 elseif a == 2 then w.y1 else w.z1
					if d > -1e-9 and d < 1e-9 then
						if o < k0 or o > k1 then t1 = -1; break end
					else
						local ta, tb = (k0 - o) / d, (k1 - o) / d
						if ta > tb then ta, tb = tb, ta end
						if ta > t0 then t0 = ta end
						if tb < t1 then t1 = tb end
						if t0 > t1 then break end
					end
				end
				if t0 > t1 then continue end
				local drin = t0 <= AUF and ox >= w.x0 - AUF and ox <= w.x1 + AUF and oy >= w.y0 - AUF and oy <= w.y1 + AUF and oz >= w.z0 - AUF and oz <= w.z1 + AUF
				if w.keil then
					-- nur der Teil unter der Schräge zählt: über = Höhe über der Schräge am Anfang und am Ende des Stücks im Kasten
					local function ueber(t: number): number return oy + ry * t - oberseite(w, ox + rx * t, oz + rz * t) end
					local a, b = ueber(t0), ueber(t1)
					if a <= AUF then
						if drin then continue end
					elseif b >= 0 then
						continue
					else
						t0 += (t1 - t0) * a / (a - b)
					end
				elseif drin then
					continue
				end
				if best == nil or t0 < best then best, wer = t0, w.i end
			end
			local ende = math.min(tx, tz)
			if best and best <= ende then break end
			weit = ende
			if tx < tz then
				ix += sx
				tx += dx
			else
				iz += sz
				tz += dz
			end
		end
		return best, wer
	end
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

-- Teile der Karte, die in die Kugel ragen (wie in Roblox nur solche, die ein Strahl auch träfe). Gerechnet mit dem gedrehten Kasten, Walzen und Kugeln auch
function METH.GetPartBoundsInRadius(s, pos, radius, params)
	local l = {}
	for _, w in M.waende() do
		if not w.sicht or pos.X < w.x0 - radius or pos.X > w.x1 + radius or pos.Y < w.y0 - radius or pos.Y > w.y1 + radius or pos.Z < w.z0 - radius or pos.Z > w.z1 + radius then continue end
		local t = w.i
		local q, g = t.CFrame:PointToObjectSpace(pos), t.Size
		local a, b, c = math.max(0, math.abs(q.X) - g.X / 2), math.max(0, math.abs(q.Y) - g.Y / 2), math.max(0, math.abs(q.Z) - g.Z / 2)
		if a * a + b * b + c * c <= radius * radius then table.insert(l, t) end
	end
	return l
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

M.Instance = { new = function(k, e)
	local kl = KL[k]
	if not kl or not kl[1] then ablehnen("Unable to create an Instance of type " .. tostring(k) .. (if kl then "" else " (oder sie fehlt in der Liste: tools/roblox-klassen.py)"), 1) end
	local i = inst(k)
	if e then i.Parent = e end
	return i
end }
M.meta = { I = I, C = C, V = V, METH = METH }
M.dienste = {}
M.game = inst("DataModel", "game")
M.game._p.PrivateServerId = "" -- öffentlicher Server
-- Öffentlich: Kennung leer, Besitzer 0. Reservierter Server: Kennung gesetzt, Besitzer 0. Gemieteter Server: Besitzer = UserId. Test in Studio: Kennung und JobId leer
M.game._p.PrivateServerOwnerId, M.game._p.PlaceId, M.game._p.JobId = 0, 4711, "job-1"
M.workspace = inst("Workspace", "Workspace")
inst("Terrain", "Terrain").Parent = M.workspace
M.workspace.Parent = M.game
M.workspace.CurrentCamera = inst("Camera", "Camera")
M.workspace.CurrentCamera.Parent = M.workspace
-- ---------- Kauf gegen Robux (MarketplaceService, PolicyService) ----------
-- So streng wie echtes Roblox: Jede Frage braucht Zeit, kann scheitern, und das Signal „gekauft“ kommt auch bei einer Gratis-Probe.
-- M.kauf.konto[UserId] = "ja" (gekauft), "probe" oder nichts; sichtbar = ab wann (Spieluhr) Roblox einen neuen Kauf zeigt
-- Beides gilt für den Pass 777. Alle anderen Pässe: M.kauf.paesse[UserId][Nummer] und M.kauf.paesseAb[UserId][Nummer]; welche es gibt, steht in M.kauf.pass
M.kauf = { dauer = 0.2, konto = {}, sichtbar = {}, ausfall = false, kaputt = nil :: any, haengt = false, sperre = {}, richtAusfall = false, richtFragen = 0, fragen = 0, fenster = {}, fensterFehler = false,
	pass = { [777] = { PriceInRobux = 123, IsForSale = true, Name = "Pruef-Pass" } }, preisAusfall = false, preisFragen = 0,
	paesse = {}, paesseAb = {}, fragenJe = {}, fragenVon = {}, ausfallNr = {}, zugleich = {}, zugleichMax = 0, ware = {}, warenFenster = {}, ohneBinder = false, handler = nil :: any, handlerZahl = 0, belege = {}, antworten = {} } :: any
local function kaufSpieler(sp: any, name: string)
	if type(sp) ~= "table" or rawget(sp, "_c") ~= "Player" then error(name .. ": Argument 1 missing or nil (Player)") end
	if not sp.Parent then error(name .. ": Player is not in the game") end
end
local function kaufNummer(id: any, name: string)
	if type(id) ~= "number" or id <= 0 or id ~= math.floor(id) then error(name .. ": Unable to cast value to int64 / invalid id") end
end
function METH.GetPassOwnershipAsync(_, sp, id)
	local K = M.kauf
	kaufSpieler(sp, "GetPassOwnershipAsync")
	kaufNummer(id, "GetPassOwnershipAsync")
	K.fragen += 1
	K.fragenJe[id] = (K.fragenJe[id] or 0) + 1
	K.fragenVon[sp.UserId] = (K.fragenVon[sp.UserId] or 0) + 1
	local da
	if id == 777 then
		da = if (K.sichtbar[sp.UserId] or 0) <= jetzt then K.konto[sp.UserId] else nil -- der Stand beim Fragen, nicht der bei der Antwort
	else
		da = if ((K.paesseAb[sp.UserId] or {})[id] or 0) <= jetzt then (K.paesse[sp.UserId] or {})[id] else nil
	end
	local aus, kaputt = K.ausfall or K.ausfallNr[id] == true, K.kaputt
	K.zugleich[sp] = (K.zugleich[sp] or 0) + 1
	K.zugleichMax = math.max(K.zugleichMax, K.zugleich[sp])
	M.task.wait(K.dauer)
	while K.haengt do M.task.wait(0.5) end
	K.zugleich[sp] -= 1
	if aus or K.ausfall then error("HTTP 503 (Service Unavailable)") end
	if kaputt then return kaputt.wert end
	if not K.pass[id] then error("HTTP 400: pass not found") end
	return { Owned = da == "ja", Active = da ~= nil }
end
function METH.GetProductInfoAsync(_, id, art)
	local K = M.kauf
	kaufNummer(id, "GetProductInfoAsync")
	local liste = if art == M.Enum.InfoType.GamePass then K.pass elseif art == M.Enum.InfoType.Product then K.ware else nil
	if not liste then error("GetProductInfoAsync: Eine Pass-Nummer braucht Enum.InfoType.GamePass, eine Produkt-Nummer Enum.InfoType.Product") end
	K.preisFragen += 1
	M.task.wait(K.dauer)
	if K.preisAusfall or not liste[id] then error("HTTP 429 (Too many requests)") end
	return table.clone(liste[id])
end
function METH.PromptGamePassPurchase(_, sp, id)
	kaufSpieler(sp, "PromptGamePassPurchase")
	kaufNummer(id, "PromptGamePassPurchase")
	if M.kauf.fensterFehler then error("PromptGamePassPurchase failed") end
	table.insert(M.kauf.fenster, { sp = sp, id = id, um = jetzt })
end
function METH.PromptProductPurchase(_, sp, id)
	kaufSpieler(sp, "PromptProductPurchase")
	kaufNummer(id, "PromptProductPurchase")
	if M.kauf.fensterFehler then error("PromptProductPurchase failed") end
	if not M.kauf.ware[id] then error("PromptProductPurchase: keine Produkt-Nummer") end
	table.insert(M.kauf.warenFenster, { sp = sp, id = id, um = jetzt })
end
-- Kaufbestätigung: Eine Funktion ohne Filter fängt alle Produkte; eine zweite Anmeldung lehnt Roblox ab
function METH.BindReceiptHandler(_, art, f, filter)
	local K = M.kauf
	if K.ohneBinder then error("BindReceiptHandler is not a valid member of MarketplaceService") end
	if art ~= M.Enum.ReceiptType.DeveloperProduct or type(f) ~= "function" or filter ~= nil then error("BindReceiptHandler: falsche Angaben") end
	if K.handler then error("BindReceiptHandler: A handler is already bound") end
	K.handler, K.handlerZahl = f, K.handlerZahl + 1
	return { Disconnect = function() K.handler = nil end }
end
-- Roblox meldet einen bezahlten Kauf (auch wiederholt mit derselben Kaufnummer). Die Antwort steht danach in M.kauf.antworten[Kaufnummer]:
-- "ja" (abgehakt), "nein" (Roblox meldet später noch einmal), "fehler", "von selbst" (niemand angemeldet: Roblox hakt den Kauf trotzdem ab, die
-- Ware ist für immer weg) oder "" (noch keine Antwort). f: statt der angemeldeten Funktion (zweiter Server)
function M.kauf.melden(beleg: any, f: any?)
	local K = M.kauf
	local nr = beleg.PurchaseId
	K.antworten[nr] = ""
	local alt = METH.GetService(nil, "MarketplaceService")._p.ProcessReceipt
	if not (f or K.handler or alt) then
		K.antworten[nr], K.belege[nr] = "von selbst", nil
		return
	end
	M.task.spawn(function()
		local ok, wie = pcall(function(): any
			local h = f or K.handler
			if h then return h(table.clone(beleg)) == M.Enum.ReceiptDecision.Processed end
			if alt then return alt(table.clone(beleg)) == M.Enum.ProductPurchaseDecision.PurchaseGranted end
			return false
		end)
		K.antworten[nr] = if not ok then "fehler" elseif wie then "ja" else "nein"
		if ok and wie then K.belege[nr] = nil end
	end)
end
local belegNr = 0
-- Der Spieler hat ein Produkt bezahlt: Fenster-Signal und erste Meldung. Gibt den Beleg zurück; offen bleibt er in M.kauf.belege, bis er abgehakt ist
function M.kauf.bezahlt(sp: any, id: number, robux: number?, still: boolean?): any
	belegNr += 1
	local b = { PurchaseId = "kauf-" .. belegNr, PlayerId = sp.UserId, PlaceIdWherePurchased = 1, ReceiptType = M.Enum.ReceiptType.DeveloperProduct, ProductId = id, CurrencyType = "Robux", CurrencySpent = robux or 5 }
	M.kauf.belege[b.PurchaseId] = b
	METH.GetService(nil, "MarketplaceService").PromptProductPurchaseFinished:Fire(sp.UserId, id, true)
	if not still then M.kauf.melden(b) end
	return b
end
function METH.GetPolicyInfoForPlayerAsync(_, sp)
	local K = M.kauf
	kaufSpieler(sp, "GetPolicyInfoForPlayerAsync")
	K.richtFragen += 1
	M.task.wait(K.dauer)
	if K.richtAusfall then error("HTTP 500 (Internal Server Error)") end
	return { ArePaidRandomItemsRestricted = K.sperre[sp.UserId] == true, AllowedExternalLinkReferences = {}, IsPaidItemTradingAllowed = true, IsSubjectToChinaPolicies = false }
end
-- Der Spieler ist mit dem Fenster fertig: wie = "ja" (gekauft), "probe" (Gratis-Probe begonnen), "nein" (abgebrochen).
-- spaet = so viele Sekunden zeigt Roblox den Kauf noch nicht. Wie im Original gehen nur Spieler, Nummer und ein Ja/Nein hinaus
function M.kauf.fertig(sp: any, wie: string, spaet: number?, id: number?)
	local nr, K = id or 777, M.kauf
	if wie ~= "nein" and nr == 777 then
		K.konto[sp.UserId], K.sichtbar[sp.UserId] = wie, jetzt + (spaet or 0)
	elseif wie ~= "nein" then
		K.paesse[sp.UserId] = K.paesse[sp.UserId] or {}
		K.paesseAb[sp.UserId] = K.paesseAb[sp.UserId] or {}
		K.paesse[sp.UserId][nr], K.paesseAb[sp.UserId][nr] = wie, jetzt + (spaet or 0)
	end
	METH.GetService(nil, "MarketplaceService").PromptGamePassPurchaseFinished:Fire(sp, nr, wie ~= "nein")
end
function METH.IsStudio() return M.studio == true end -- M.studio = true: so tun, als liefe das Spiel in Studio
function METH.GetService(_, n)
	if not M.dienste[n] then
		if not KL[n] or not KL[n][2] then ablehnen("'" .. tostring(n) .. "' is not a valid Service name", 1) end
		local d = inst(n, n)
		d.Parent = M.game
		M.dienste[n] = d
		if n == "UserInputService" then d._p.TouchEnabled, d._p.MouseEnabled = false, true end
		if n == "LocalizationService" then d._p.RobloxLocaleId = "de-de" end
	end
	return M.dienste[n]
end
-- Random.new(): eigener Zufall; hier aus math.random, damit ein Lauf mit gleicher Saat gleich bleibt
M.Random = { new = function(_saat: number?)
	return { _t = "Random", NextInteger = function(_, a: number, b: number) return math.random(a, b) end, NextNumber = function(_, a: number?, b: number?)
		return (a or 0) + math.random() * ((b or 1) - (a or 0))
	end }
end }
M.typeof = function(x)
	if type(x) == "table" and rawget(x, "_t") then return x._t end
	return type(x)
end

function M.spieler(name: string, id: number, lokal: boolean?)
	local P = M.game:GetService("Players")
	local sp = inst("Player", name)
	sp.UserId, sp.DisplayName = id, name
	sp._p.AccountAge = 400 -- Tage (nur lesbar)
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
		local ebenen = M.mitEbenen()
		if M.ichSicht then M.ichSicht() end -- Roblox dreht die Figur in der Ich-Sicht mit der Kamera
		for _, h in M.alleHumanoide do
			local m = rawget(h, "_par")
			local w = m and not rawget(h, "_weg") and m._p.PrimaryPart
			local l = h._p._lauf
			if w then
				-- Bots dreht eine AlignOrientation (Kampf.luau, „Ausrichtung“): Hier folgt die Figur ihr sofort. Ohne das schaute ein Bot sein ganzes Leben in dieselbe Richtung
				local al = rawget(w, "_ausr")
				if al == nil then
					al = METH.FindFirstChild(w, "Ausrichtung") or false
					rawset(w, "_ausr", al)
				end
				if al and al._p.CFrame then
					local soll = al._p.CFrame
					local schnell = al._p.MaxAngularVelocity or math.huge
					if schnell < 40 then
						-- Bots mit Spielstil drehen sich höchstens so schnell (nur um die Hochachse)
						local ist, hin = w._p.CFrame.LookVector, soll.LookVector
						local dreh = math.atan2(ist.X * hin.Z - ist.Z * hin.X, ist.X * hin.X + ist.Z * hin.Z)
						local mehr = schnell * 0.03
						if math.abs(dreh) > mehr then
							local a = math.atan2(ist.Z, ist.X) + (if dreh > 0 then mehr else -mehr)
							soll = M.CFrame.lookAt(vec(), vec(math.cos(a), 0, math.sin(a)))
						end
					end
					w._p.CFrame = cf(w._p.CFrame.p, soll.r, soll.u, soll.b)
				end
			end
			if h._p.Jump then
				h._p.Jump = false
				h._p._luftBis = jetzt + 0.9
			end
			local luft = (h._p._luftBis or 0) > jetzt
			h._p.FloorMaterial = if luft then LUFT else BODEN
			if w and l and (l.X ~= 0 or l.Z ~= 0) and h._p.Health > 0 then
				local d = vec(l.X, 0, l.Z).Unit * (h._p.WalkSpeed * 0.03)
				local alt = w._p.CFrame.p
				local neu = if ebenen then M.schrittEbene(alt, d.X, d.Z, luft, m._p._mass) else M.schritt(alt, d.X, d.Z, luft)
				if ebenen and not w._p.Anchored and M.imRevier(neu) then neu = M.stehen(neu, m._p._mass) end
				w._p.CFrame = w._p.CFrame + (neu - alt)
				w._p.AssemblyLinearVelocity = (neu - alt) / 0.03
			elseif w then
				w._p.AssemblyLinearVelocity = vec()
				if ebenen and not w._p.Anchored and M.imRevier(w._p.CFrame.p) then w._p.CFrame = w._p.CFrame + (M.stehen(w._p.CFrame.p, m._p._mass) - w._p.CFrame.p) end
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
