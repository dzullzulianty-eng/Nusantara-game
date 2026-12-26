# Audio sintetis orisinal (tanpa sampel pihak ketiga)
import numpy as np, wave
R=22050; g=np.random.default_rng(9)
t=lambda s:np.arange(int(R*s))/R
def save(n,x):
    with wave.open(f"audio/{n}.wav","wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes((x/np.abs(x).max()*26000).astype(np.int16).tobytes())
def add(b,x,at): np.add.at(b,(int(at*R)+np.arange(len(x)))%len(b),x)  # melingkar agar loop mulus
def tone(f,s,d):
    x=t(s); a=np.minimum(1,x*200)*np.minimum(1,(s-x)*50)
    return a*(np.sin(2*np.pi*f*x)+.35*np.sin(2*np.pi*f*2.76*x)*np.exp(-x*6))*np.exp(-x*d)
noise=lambda s,k:np.convolve(g.standard_normal(int(R*s)),np.ones(k)/k,"same")
sl=[262,301,345,397,456,524]; m=np.zeros(R*32); i=2
for b in range(64):
    i=int(np.clip(i+g.choice([-2,-1,1,2]),0,5)); add(m,tone(sl[i],2,2.2)*.45,b*.5)
    if g.random()<.4: add(m,tone(sl[(i+2)%6]*2,1,4)*.2,b*.5+.25)
    if b%4==0: add(m,tone(131,2,1.4)*.4,b*.5)
    if b%16==0: add(m,tone(65.5,4,.8)*.8,b*.5)
save("musik",m)
n=noise(12,40)
for k in range(16):
    x=t(.12); add(n,np.sin(2*np.pi*(g.uniform(2500,4000)*x+4000*x*x))*np.sin(np.pi*x/.12)*.2,g.uniform(0,12))
save("alam",n)
v=np.zeros(int(R*1.3))
for k in range(6):
    x=t(.15); f=g.uniform(140,240)
    add(v,sum(np.sin(2*np.pi*f*h*x)/(1+abs(f*h-700)/200) for h in range(1,9))*np.hanning(len(x)),k*.19)
save("warga",v)
x=t(.25); save("bangun",noise(.25,6)*np.exp(-x*35)+tone(180,.25,20))
x=t(.35); save("tempur",tone(900,.35,14)+tone(1430,.35,18)+noise(.35,2)*np.exp(-x*40))
x=t(1.5); save("kapal",noise(1.5,25)*np.sin(np.pi*x/1.5)**2)
save("klik",tone(700,.06,60))
