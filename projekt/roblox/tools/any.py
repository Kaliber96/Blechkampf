#!/usr/bin/env python3
# Hilfsskript: gibt jedem Funktions-Parameter ohne Typangabe den Typ „any“ (das Prüfwerkzeug rät sonst falsche Typen).
import re,sys
for f in sys.argv[1:]:
    s=open(f,encoding='utf-8').read()
    def fix(m):
        ps=[p.strip() for p in m.group(2).split(',')] if m.group(2).strip() else []
        ps=[p if (':' in p or p=='...' or p=='') else p+': any' for p in ps]
        return m.group(1)+'('+', '.join(ps)+')'
    s2=re.sub(r'(function\s*[\w.:]*\s*)\(([^()]*)\)',fix,s)
    if s2!=s: open(f,'w',encoding='utf-8').write(s2)
