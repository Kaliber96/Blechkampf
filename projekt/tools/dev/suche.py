#!/usr/bin/env python3
# Sucht im Hauptskript von Blechduell.html, ohne die riesigen Zeilen (three.js, PeerJS, Schriften) auszugeben.
#   python3 tools/dev/suche.py '<Regex>' [Zeichen davor=60] [Zeichen danach=160] [höchstens=12] [all]
# Mit „all“ wird die ganze Datei durchsucht (Ausgabe dann am besten durch  | cut -c1-400  begrenzen).
import os,re,sys
P=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','Blechduell.html')
s=open(P,encoding='utf-8').read()
pat=sys.argv[1];a=int(sys.argv[2]) if len(sys.argv)>2 else 60;b=int(sys.argv[3]) if len(sys.argv)>3 else 160;mx=int(sys.argv[4]) if len(sys.argv)>4 else 12
st=0
if not(len(sys.argv)>5 and sys.argv[5]=='all'):
    st=s.find("const RAR=")
    if st<0: st=s.find('const I18N_EN')
    if st<0: st=0
n=0
for m in re.finditer(pat,s[st:]):
    i=st+m.start();n+=1
    if n>mx: continue
    print(f'@{i}: '+s[max(st,i-a):i+b].replace('\n','⏎'))
    print('--')
print('Treffer:',n)
