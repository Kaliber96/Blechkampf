#!/usr/bin/env python3
# Prüft das Hauptskript von Blechduell.html auf Syntaxfehler (node --check). Nach jeder Änderung am Spiel ausführen:
#   python3 tools/dev/pruefe.py
import os,re,subprocess,tempfile
P=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','Blechduell.html')
s=open(P,encoding='utf-8').read()
m=max(re.findall(r'<script>(.*?)</script>',s,re.S),key=len)
f=tempfile.NamedTemporaryFile('w',suffix='.js',delete=False,encoding='utf-8');f.write(m);f.close()
r=subprocess.run(['node','--check',f.name],capture_output=True,text=True);os.unlink(f.name)
print('syntax ok' if r.returncode==0 else r.stderr[:1500]);raise SystemExit(r.returncode)
