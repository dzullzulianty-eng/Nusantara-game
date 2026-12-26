import json,re,pathlib
src=(pathlib.Path(__file__).parent.parent/"scripts/factions.gd").read_text()
D=json.loads(re.search(r"const DATA := (.*?)\n# AKHIR",src,re.S).group(1))
T={}
for k,d in D.items():
    score=lambda us:sum((d["m"].get(u,[1,1])[0]*d["m"].get(u,[1,1])[1])**.5 for u in us)/len(us)
    e=sum(d["g"].values())/4
    l=score("tombak pedang panah kuda penjaga khusus".split()); s=score(["angkut","perang"])
    T[k]=.5*e+.35*l+.15*s
    print(f"{k:10} ekonomi {e:.3f} darat {l:.3f} laut {s:.3f} total {T[k]:.3f}")
gap=max(T.values())/min(T.values())-1
print(f"selisih {gap:.2%}"); assert gap<.03
