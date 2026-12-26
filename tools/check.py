# Pemeriksaan statis (bukan pengganti kompilasi Godot)
import re,glob,os,sys
bad=[]
for f in glob.glob("**/*.gd",recursive=True)+glob.glob("*.tscn")+["project.godot"]:
    src=open(f).read()
    for r in re.findall(r'res://[\w/.%-]+',src):
        if "%" not in r and not os.path.exists(r[6:]): bad.append((f,"aset hilang",r))
    if not f.endswith(".gd"): continue
    code=re.sub(r'"(\\.|[^"\\])*"','""',src); code=re.sub(r'#.*','',code)
    for a,b in ("()","[]","{}"):
        if code.count(a)!=code.count(b): bad.append((f,"kurung",a+b))
    if not next(l for l in code.splitlines() if l.strip()).startswith("extends"): bad.append((f,"extends bukan baris pertama"))
    for n in "FSG":
        if re.search(rf'(?<![\w.]){n}\.\w',code) and not re.search(rf'const {n}\b',code): bad.append((f,"const belum dideklarasikan",n))
    if re.search(r'^ +\S',code,re.M) and f.startswith("scripts"): bad.append((f,"indentasi spasi (cek baris lanjutan)"))
print(len(glob.glob("**/*.gd",recursive=True)),"skrip;",len(bad),"temuan",*bad,sep="\n"); sys.exit(bool(bad))
