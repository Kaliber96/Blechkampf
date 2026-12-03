# Kleiner Helfer für Änderungen an Blechduell.html: jede Ersetzung muss genau die erwartete Zahl an Treffern haben.
# In einem eigenen Skript (aus dem Projektordner gestartet):
#   import sys;sys.path.insert(0,'tools/dev');from patch import Doc
#   d=Doc();d.rep('alt','neu');d.after('anker','einschub');d.save()      danach: python3 tools/dev/pruefe.py
import os
P=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','Blechduell.html')
class Doc:
    def __init__(self,p=P): self.p=p; self.s=open(p,encoding='utf-8').read(); self.n=0
    def rep(self,a,b,n=1):
        c=self.s.count(a)
        if c!=n: raise SystemExit(f'FEHLER: {c}× statt {n}×: {a[:110]!r}')
        self.s=self.s.replace(a,b); self.n+=1; return self
    def after(self,a,b,n=1): return self.rep(a,a+b,n)
    def before(self,a,b,n=1): return self.rep(a,b+a,n)
    def save(self): open(self.p,'w',encoding='utf-8').write(self.s); print(f'{self.n} Ersetzungen gespeichert')
    def between(self,a,b,new):
        """Ersetzt alles vom Anfang von a bis zum Ende von b (beide müssen genau einmal vorkommen, b hinter a)."""
        if self.s.count(a)!=1: raise SystemExit(f'FEHLER Anfang {self.s.count(a)}×: {a[:90]!r}')
        i=self.s.index(a); j=self.s.find(b,i)
        if j<0 or self.s.count(b)!=1: raise SystemExit(f'FEHLER Ende {self.s.count(b)}×: {b[:90]!r}')
        self.s=self.s[:i]+new+self.s[j+len(b):]; self.n+=1; return self
