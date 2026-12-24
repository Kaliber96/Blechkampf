-- Liest aus echtem Roblox Studio aus, welche Klassen, Eigenschaften, Methoden, Ereignisse und Enum-Einträge ein normales Spiel-Skript benutzen darf.
-- Die Nachbildung (tests/mock.luau) lehnt damit dasselbe ab wie echtes Roblox – sonst fällt ein Fehler wie „Path2D.Transparency ist gesperrt“ erst dort auf.
-- So geht es:
--   1. In Roblox Studio einen leeren Ort öffnen, diesen Text in die Befehlszeile (Ansicht → Befehlszeile) einfügen und ausführen.
--   2. Den Ort als Datei speichern (.rbxlx).
--   3. python3 tools/roblox-klassen.py <Datei.rbxlx>   – schreibt die benutzten Klassen in tests/mock.luau
local R = game:GetService("ReflectionService")
local alle = SecurityCapabilities.new(table.unpack(Enum.SecurityCapability:GetEnumItems()))
local SPERRE = { "Plugin", "RobloxScript", "LocalUser", "RobloxEngine", "NotAccessible", "InternalTest", "RemoteCommand", "WritePlayer", "Assistant", "OpenCloud" }
local alt = game.ServerStorage:FindFirstChild("Klassenliste")
if alt then alt:Destroy() end
local ordner = Instance.new("Folder")
ordner.Name = "Klassenliste"
local function typ(t: any): string
	if not t then return "?" end
	if t.EnumType then return "E:" .. t.EnumType end
	if t.InstanceType then return "I:" .. t.InstanceType end
	return tostring(t.ScriptType or t.EngineType)
end
-- "+" = erlaubt, "x" = gesperrt, "-" = gibt es nicht (z. B. nur lesen)
local function frei(p: any): string
	if p == nil then return "-" end
	local s = tostring(p)
	for _, w in SPERRE do
		if string.find(s, w, 1, true) then return "x" end
	end
	return "+"
end
local zeilen: { string } = {}
for _, c in (R :: any):GetClasses({ ExcludeDisplay = true, Security = alle }) do
	local wahl = { ExcludeDisplay = true, ExcludeInherited = true, Security = alle }
	local p, m, e = {}, {}, {}
	for _, x in (R :: any):GetPropertiesOfClass(c.Name, wahl) or {} do table.insert(p, x.Name .. ":" .. typ(x.Type) .. ":" .. frei(x.Permits and x.Permits.Read) .. frei(x.Permits and x.Permits.Write)) end
	for _, x in (R :: any):GetMethodsOfClass(c.Name, wahl) or {} do table.insert(m, x.Name .. ":" .. frei(x.Permits and x.Permits.Call)) end
	for _, x in (R :: any):GetEventsOfClass(c.Name, wahl) or {} do table.insert(e, x.Name .. ":" .. frei(x.Permits and x.Permits.Listen)) end
	table.insert(zeilen, table.concat({ c.Name, c.Superclass or "", frei(c.Permits and c.Permits.New), frei(c.Permits and c.Permits.GetService), table.concat(p, ","), table.concat(m, ","), table.concat(e, ",") }, "|"))
	if #zeilen % 40 == 0 then task.wait() end
end
local enums: { string } = {}
for _, en in Enum:GetEnums() do
	local l = {}
	for _, i in en:GetEnumItems() do table.insert(l, i.Name) end
	table.insert(enums, tostring(en) .. "=" .. table.concat(l, ","))
end
-- Grundwerte: Was steht in einer frisch angelegten Instanz? (Zahl #, Schalter ?, Text ", Enum E, Farbe C, Vektoren V und v, UDim2 U, UDim u, Bereich R, Verläufe N und S)
local function z(n: number): string return (string.gsub(string.format("%.4f", n), "%.?0+$", "")) end
local function wert(v: any): string?
	local t = typeof(v)
	if t == "number" then return if v == math.huge then "#inf" elseif v ~= v then nil else "#" .. z(v) end
	if t == "boolean" then return "?" .. (if v then "1" else "0") end
	if t == "string" then return if #v <= 60 and not string.find(v, "[%s|,;]") then '"' .. v else nil end
	if t == "EnumItem" then return "E" .. tostring(v.EnumType) .. "." .. v.Name end
	if t == "Color3" then return "C" .. z(v.R) .. "/" .. z(v.G) .. "/" .. z(v.B) end
	if t == "Vector3" then return "V" .. z(v.X) .. "/" .. z(v.Y) .. "/" .. z(v.Z) end
	if t == "Vector2" then return "v" .. z(v.X) .. "/" .. z(v.Y) end
	if t == "UDim2" then return "U" .. z(v.X.Scale) .. "/" .. z(v.X.Offset) .. "/" .. z(v.Y.Scale) .. "/" .. z(v.Y.Offset) end
	if t == "UDim" then return "u" .. z(v.Scale) .. "/" .. z(v.Offset) end
	if t == "NumberRange" then return "R" .. z(v.Min) .. "/" .. z(v.Max) end
	if t == "NumberSequence" and #v.Keypoints == 2 then return "N" .. z(v.Keypoints[1].Value) .. "/" .. z(v.Keypoints[2].Value) end
	if t == "ColorSequence" and #v.Keypoints == 2 then
		local a, b = v.Keypoints[1].Value, v.Keypoints[2].Value
		return "S" .. table.concat({ z(a.R), z(a.G), z(a.B), z(b.R), z(b.G), z(b.B) }, "/")
	end
	return nil
end
local grund: { string } = {}
for _, c in (R :: any):GetClasses({ ExcludeDisplay = true }) do
	local ok, i = pcall(Instance.new, c.Name)
	if ok and c.Permits and c.Permits.New then
		local l = {}
		for _, x in (R :: any):GetPropertiesOfClass(c.Name, { ExcludeDisplay = true }) or {} do
			if x.Permits and x.Permits.Read then
				local da, v = pcall(function() return (i :: any)[x.Name] end)
				local s = if da and v ~= nil then wert(v) else nil
				if s then table.insert(l, x.Name .. "=" .. s) end
			end
		end
		table.insert(grund, c.Name .. "|" .. table.concat(l, ";"))
		i:Destroy()
	end
	if #grund % 30 == 0 then task.wait() end
end
local function ablegen(name: string, liste: { string })
	local stueck: { string }, n, laenge = {}, 1, 0
	local function raus()
		local v = Instance.new("StringValue")
		v.Name, v.Value = name .. n, table.concat(stueck, "\n")
		v.Parent = ordner
		n += 1
		stueck, laenge = {}, 0
	end
	for _, z in liste do
		if laenge + #z > 90000 then raus() end
		table.insert(stueck, z)
		laenge += #z + 1
	end
	raus()
end
ablegen("K", zeilen)
ablegen("E", enums)
ablegen("D", grund)
ordner.Parent = game.ServerStorage
print(#zeilen .. " Klassen und " .. #enums .. " Enums liegen in ServerStorage.Klassenliste – jetzt den Ort als .rbxlx speichern")
