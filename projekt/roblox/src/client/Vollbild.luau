--!strict
-- Handys mit Aussparung oder Wischleiste: Anzeigen lassen dort am Rand Platz (sicherer Bereich), die Spielwelt füllt aber den ganzen Bildschirm.
-- Darum gibt es hier drei Helfer:
--   V.flaeche(f)  streckt eine bildfüllende Fläche (rote Bildränder) bis an den Rand des Geräts
--   V.saum(f)     setzt eine einfarbige Fläche, in der noch etwas steht (Abblenden, dunkler Grund), über den Rand hinaus fort
--   V.mitte(f)    rückt auf die Bildmitte, wohin die Kugel fliegt (Fadenkreuz): Sie liegt in der Mitte des Geräts, nicht des sicheren Bereichs
-- Auf Bildschirmen ohne Aussparung ändert sich nichts.
local Players = game:GetService("Players")
local V = {}

V.links, V.oben, V.rechts, V.unten = 0, 0, 0, 0 -- so viel fehlt dem sicheren Bereich an jeder Seite
local nachziehen: { [GuiObject]: () -> () } = {} -- nach einer Änderung (Handy gedreht) neu anlegen
setmetatable(nachziehen :: any, { __mode = "k" })

local sicher: Frame, ganz: Frame
do
	local function probe(name: string, alles: boolean): Frame
		local g = Instance.new("ScreenGui")
		g.AutoLocalize = false
		g.Name, g.ResetOnSpawn, g.IgnoreGuiInset, g.DisplayOrder = name, false, true, -10
		if alles then g.ScreenInsets = Enum.ScreenInsets.None end
		local f = Instance.new("Frame")
		f.Name, f.BackgroundTransparency, f.Size, f.Active = "Mass", 1, UDim2.fromScale(1, 1), false
		f.Parent = g
		g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		return f
	end
	sicher, ganz = probe("VollbildSicher", false), probe("VollbildGanz", true)
end

local function messen()
	local a, ga, b, gb = sicher.AbsolutePosition, sicher.AbsoluteSize, ganz.AbsolutePosition, ganz.AbsoluteSize
	if not a or not ga or not b or not gb or ga.X < 2 or gb.X < 2 then return end
	local l, o = math.max(0, a.X - b.X), math.max(0, a.Y - b.Y)
	local r, u = math.max(0, b.X + gb.X - a.X - ga.X), math.max(0, b.Y + gb.Y - a.Y - ga.Y)
	if l == V.links and o == V.oben and r == V.rechts and u == V.unten then return end
	V.links, V.oben, V.rechts, V.unten = l, o, r, u
	for f, fn in nachziehen do
		if f.Parent then fn() end
	end
end
V.messen = messen
for _, f in { sicher, ganz } do
	f:GetPropertyChangedSignal("AbsoluteSize"):Connect(messen)
	f:GetPropertyChangedSignal("AbsolutePosition"):Connect(messen)
end
messen()

-- Der Rand außerhalb des sicheren Bereichs wird sonst abgeschnitten
local function frei(f: Instance)
	local g = f:FindFirstAncestorOfClass("ScreenGui")
	if g then g.ClipToDeviceSafeArea = false end
end
local function merken(f: GuiObject, fn: () -> ())
	frei(f)
	nachziehen[f] = fn
	fn()
end

function V.flaeche(f: GuiObject)
	merken(f, function()
		f.Position = UDim2.fromOffset(-V.links, -V.oben)
		f.Size = UDim2.new(1, V.links + V.rechts, 1, V.oben + V.unten)
	end)
end

function V.mitte(f: GuiObject)
	local ort = f.Position
	merken(f, function() f.Position = ort + UDim2.fromOffset((V.rechts - V.links) / 2, (V.unten - V.oben) / 2) end)
end

-- Ein breiter Rahmen um die Fläche in derselben Farbe und Durchsicht (auch während sie auf- und zublendet)
V.SAUM = 160
function V.saum(f: GuiObject)
	frei(f)
	local s = Instance.new("UIStroke")
	s.Name, s.Thickness, s.LineJoinMode, s.ApplyStrokeMode = "Saum", V.SAUM, Enum.LineJoinMode.Miter, Enum.ApplyStrokeMode.Border
	local function nach() s.Color, s.Transparency = f.BackgroundColor3, f.BackgroundTransparency end
	nach()
	f:GetPropertyChangedSignal("BackgroundTransparency"):Connect(nach)
	s.Parent = f
end

return V
