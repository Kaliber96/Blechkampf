-- Eigene Prüfungen: EPISCHE Truhe (Mega-Kiste). Läuft in tests/truhen.sh nach den allgemeinen Prüfungen dieser Stufe.
-- h.st = ihr Eintrag in Truhen.STUFEN, h.form = ihre Form, h.was = ihr Name, h.art = Kistenart, h.raum = { [Name] = Zahl } aller Teile und Modelle der Kammer im
-- ganzen Film; h.film(teil, jedes) spielt den Film ab und ruft jedes Bild jedes(b, t); h.zaehle(raum, name)
return function(h: any)
	-- Ihre ausführlichen Prüfungen stehen in tests/truhe.test.luau
	pruefe(h.was .. ": große Kristalle stehen in der Kammer", h.zaehle(h.raum, "Kristalle") >= 1, h.zaehle(h.raum, "Kristalle") .. "")
end
