-- ===== Gemeinsame Pause, Zombies mit drei Menschen (siehe tests/pause.sh) =====
local Pa, Uhr = geladen["server/Pause"], geladen["shared/Uhr"]
skript("client/Main", cl)
M.lauf(1.5) ruhe()
local UIS = game:GetService("UserInputService")
local pg = A:FindFirstChild("PlayerGui")
local K, T = M.Enum.KeyCode, M.Enum.UserInputType
local function taste(k: any) UIS.InputBegan:Fire({ UserInputType = T.Keyboard, KeyCode = k, Position = { X = 0, Y = 0 } }, false) end
local function bild(n: string): any local g = pg:FindFirstChild("Pausenbild") return g and g:FindFirstChild(n, true) end
for _, sp in { A, B, C } do kampf(sp).punkte = 5000 end
steh(A, V3.new(0, 0, 0)) steh(B, V3.new(4, 0, 0)) steh(C, V3.new(8, 0, 0))
M.lauf(0.5)

-- ---------- 1) Anfragen ----------
taste(K.P) M.lauf(0.4)
pruefe("P fragt an: allen steht „1 von 3“ im Stand, noch läuft alles", not Pa.an() and stand[B].pause ~= nil and stand[B].pause.ja == 1 and stand[B].pause.alle == 3 and not stand[B].pause.ich and stand[A].pause.ich and not Uhr.steht)
pruefe("Die Karte sagt dem, der fragt, dass die Anfrage läuft; Zustimmen gibt es für ihn nicht mehr", bild("Anfrage").Visible and not bild("Ja").Visible and not bild("Pause").Visible)
tun(B, "pause", true) M.lauf(0.4)
pruefe("Zwei von drei: noch keine Pause", not Pa.an() and stand[C].pause.ja == 2)
tun(B, "pause", true) M.lauf(0.4)
pruefe("Zweimal zustimmen zählt einmal", not Pa.an() and stand[C].pause.ja == 2)
tun(C, "pause", false) M.lauf(0.4)
pruefe("Einer lehnt ab: Anfrage weg, alle erfahren es", not Pa.an() and stand[A].pause == nil and string.find(letzte(A), "Keine Pause") ~= nil and not bild("Anfrage").Visible, letzte(A))
tun(A, "pause", true) M.lauf(0.4)
pruefe("Gleich noch einmal fragen geht nicht", stand[A].pause == nil and string.find(letzte(A), "Warte kurz") ~= nil, letzte(A))
tun(B, "pause", true) M.lauf(0.4)
pruefe("Ein anderer darf fragen; dem Gefragten zeigt die Karte beide Knöpfe", stand[A].pause ~= nil and bild("Anfrage").Visible and bild("Ja").Visible and bild("Nein").Visible)
M.lauf(Pa.FRAGE + 1)
pruefe("Ohne Antwort verfällt die Anfrage", stand[A].pause == nil and not Pa.an())

-- ---------- 2) Alles steht ----------
ruhe()
local z = zombie(V3.new(0, 0, 16))
z.hum.WalkSpeed = 8
M.lauf(0.3)
local ab = false
local uhr0 = Uhr.clock()
Uhr.spaeter(3, function() ab = Uhr.clock() end)
tun(A, "pause", true) tun(B, "pause", true) tun(C, "pause", true) M.lauf(0.4)
pruefe("Alle drei: Pause", Pa.an() and Uhr.steht and stand[A].pause.an and bild("Pause").Visible and not bild("Anfrage").Visible)
local steht0, orte, hp, bis = Uhr.clock(), {}, {}, ZZ.zmPause
local alleFest = true
for _, k in Kampf.liste do orte[k], hp[k] = k.wurzel.Position, k.hp if not k.wurzel.Anchored then alleFest = false end end
pruefe("Alle Figuren sind festgehalten, auch die Zombies", alleFest and z.wurzel.Anchored, #Kampf.liste)
local punkte, vorrat = kampf(A).punkte, kampf(A).zm.n
local gr = platz("granaten", "splitter")
steh(A, gr.kauf + W.vorn(gr.blick) * 0.5)
orte[kampf(A)] = kampf(A).wurzel.Position
M.lauf(0.6) tun(A, "zmOrt", "platz:" .. gr.nr)
Netz.holen("Schuss").OnServerEvent:Fire(A, { { z.figur, "k" } }, kampf(A).wi)
M.lauf(20)
local gleich = true
for k, p in orte do if (k.wurzel.Position - p).Magnitude > 0.05 or k.hp ~= hp[k] then gleich = false end end
pruefe("20 Sekunden später: niemand hat sich bewegt oder Leben verloren", gleich)
pruefe("Die Spieluhr steht, eine Frist läuft nicht ab", Uhr.clock() == steht0 and ab == false)
pruefe("Kaufen und Schießen bewirken nichts", kampf(A).punkte == punkte and kampf(A).zm.n == vorrat, kampf(A).punkte)
pruefe("Der Stand kommt weiter jede Sekunde, die Restzeit läuft", stand[A].pause.rest <= Pa.HOECHSTENS - 20 and stand[A].pause.rest >= Pa.HOECHSTENS - 23, stand[A].pause.rest)
pruefe("Das Bild heißt PAUSE und nennt, wer gefragt hat", bild("Gross").Text == "PAUSE" and string.find(bild("Wer").Text, "Ada") ~= nil, bild("Wer").Text)
local Dd = dazu("Dora", 104)
M.lauf(3)
pruefe("Wer jetzt erst dazukommt, hebt die Pause nicht auf und wird auch festgehalten", Pa.an() and (not kampf(Dd) or not kampf(Dd).wurzel or kampf(Dd).wurzel.Anchored))

-- ---------- 3) Weiter ----------
tun(C, "pause", true) M.lauf(0.6)
pruefe("Einer drückt weiter: Alle zählen herunter, noch steht alles", Pa.an() and stand[A].pause.los ~= nil and bild("Gross").Text == "3" and not bild("Weiter").Visible, bild("Gross").Text)
M.lauf(1.2)
pruefe("Es zählt wirklich", bild("Gross").Text == "2", bild("Gross").Text)
M.lauf(1.8)
local lose = true
for _, k in Kampf.liste do if k.wurzel and k.wurzel.Anchored then lose = false end end
pruefe("Danach läuft alles wieder, niemand hängt fest, das Bild ist weg", not Pa.an() and not Uhr.steht and lose and not bild("Pause").Visible and stand[A].pause == nil)
pruefe("Die Pause zählt in der Spieluhr nicht mit", Uhr.clock() - steht0 < 1, Uhr.clock() - steht0)
M.lauf(3.2)
pruefe("Die Frist läuft jetzt ab, nach 3 Sekunden Spielzeit", ab and math.abs(ab - uhr0 - 3) < 0.3, ab and ab - uhr0)

-- ---------- 4) Aussteigen, Höchstdauer, allein ----------
weg() ruhe()
local function gehen(sp: any) Sp.PlayerRemoving:Fire(sp) sp:Destroy() M.lauf(0.6) end
gehen(Dd)
M.lauf(Pa.WIEDER + 1)
tun(A, "pause", true) tun(B, "pause", true) M.lauf(0.3)
gehen(C)
pruefe("Geht der Letzte, der noch fehlte, beginnt die Pause", Pa.an())
gehen(B)
pruefe("Geht in der Pause jemand, bleibt sie für den anderen", Pa.an() and kampf(A).wurzel.Anchored)
M.lauf(Pa.HOECHSTENS - 8)
pruefe("Kurz vor der Höchstdauer steht noch alles", Pa.an())
M.lauf(9)
pruefe("Nach der Höchstdauer geht es von selbst weiter", not Pa.an() and not kampf(A).wurzel.Anchored)
taste(K.P) M.lauf(0.4)
pruefe("Allein: Pause sofort", Pa.an() and bild("Pause").Visible)
taste(K.P) M.lauf(3.6)
pruefe("P setzt sie nach dem Herunterzählen fort", not Pa.an())
tun(A, "pause", true) M.lauf(0.4)
gehen(A)
M.lauf(1)
pruefe("Gehen alle, bleibt nichts stehen", not Pa.an() and not Uhr.steht)
print((if schlecht == 0 then "✓" else "✗") .. " pause (Zombies): " .. gut .. " gut, " .. schlecht .. " schlecht")
if schlecht > 0 then error("pause") end
