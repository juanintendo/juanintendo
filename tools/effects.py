"""Render original mechanical, impact and air effects. Run with NumPy and SciPy."""
from pathlib import Path
import numpy as np
from scipy import signal
from scipy.io.wavfile import write

out = Path(__file__).resolve().parents[1] / "effects"
out.mkdir(exist_ok=True)
sr = 44100
rng = np.random.default_rng(328)
tau = 2*np.pi

def time(sec):
    return np.arange(round(sec*sr))/sr

def envelope(t, rise, decay):
    return (1-np.exp(-t/rise))*np.exp(-t/decay)

def noise(t, low, high):
    filt = signal.butter(3, [low, high], btype="bandpass", fs=sr, output="sos")
    n = signal.sosfilt(filt, rng.normal(size=t.size))
    return n/np.std(n)

def sweep(t, start, end, rate):
    return np.sin(tau*(end*t+(start-end)*rate*(1-np.exp(-t/rate))))

def save(name, t, x, level, loop=False):
    if loop:
        # Keep a continuous waveform at the wrap point.
        n = int(.18*sr)
        u = np.linspace(0,np.pi/2,n)
        if x.ndim==2: u = u[:,None]
        x[:n] = np.sin(u)*x[:n]+np.cos(u)*x[-n:]
        x = x[:-n]
    else:
        ramp = np.minimum(1,t/.001)*np.minimum(1,(t[-1]-t)/.014)
        x *= ramp if x.ndim==1 else ramp[:,None]
    x = np.tanh(x*1.12)
    write(out/(name+".wav"),sr,np.int16(x*level*32767/max(.001,np.max(np.abs(x)))))

# Seamless stereo layers. Only the running noises are continuous.
t = time(2.18)
rubber = (.28*noise(t,65,215)+.06*noise(t,400,1300))*(.7+.3*np.sin(tau*43*t)**8)
save('road',t,rubber+.09*np.sin(tau*78*t+.64*np.sin(tau*4*t)),.56,True)
def gust():
    return (.23*noise(t,120,840)+.08*noise(t,700,3900))*(.73+.22*np.sin(t*7)+.05*np.sin(t*36))
save('wind',t,np.column_stack((gust(),gust())),.63,True)
metal = .25*noise(t,245,600)+.08*noise(t,2400,3900)+.16*np.sin(tau*310*t+4*np.sin(t*16))
save("rail",t,metal*(.6+.4*np.sin(104*t)**4),.62,True)

for name,d,lo,hi,level in [('jump',.25,226,930,.24),('spring',.43,136,1270,.29),('trick',.16,470,1400,.18),
                           ('return',.38,1540,400,.23),('counter',.51,185,1180,.30),('slow',.46,460,80,.34)]:
    t=time(d)
    f = sweep(t,lo,hi,d*.64)
    x = (.49*f+.18*(2*f*f-1)+.14*noise(t,840,5600))*envelope(t,.006,.31*d)
    puff=np.sin(np.pi*t/d)**2
    x+=.19*puff*noise(t,330,1580)
    if name in ['trick','counter','spring']:
        x*=.78+.22*np.sin(t*49)
    pan=.63*np.sin(t*tau/d) if name=='counter' else .17*np.sin(t*tau/d)
    save(name,t,np.column_stack((x*(1+pan),x*(1-pan))),level)
for name,d,weight in [('land',.165,.23),('crash',.51,.44),('go',.42,.34),('boost',.39,.31),('jet',.64,.35),('sonic',.84,.43)]:
    t=time(d)
    x=1.2*sweep(t,246,52,.024)*envelope(t,.001,d*.23)
    x+=.38*noise(t,1100,6900)*envelope(t,.0007,.009)
    if name=='crash':
        x+=noise(t,175,640)*envelope(t,.004,.087)
        for offset in [.035,.096,.142,.19]:
            v=np.maximum(t-offset,0)
            x+=noise(t,930,5900)*.44*envelope(v,.002,.023)
    elif name!='land':
        x+=.42*sweep(t,165,580,.17)*envelope(t,.02,d*.34)
        x+=noise(t,110,650)*.67*envelope(t,.012,.22*d)
        x+=noise(t,880,5300)*.26*np.sin(np.pi*t/d)**2
    if name=='sonic':
        q=np.maximum(t-.068,0)
        x+=1.3*sweep(q,178,42,.038)*envelope(q,.002,.26)
    save(name,t,np.column_stack((x,x*.78+np.roll(x,396)*.22)),weight)

for name,base,d,level in [('click',965,.10,.15),('tick',745,.18,.21),('fruit',1360,.37,.22),('finish',638,.97,.30)]:
    t=time(d)
    # Inharmonic overtones of a struck hand bell.
    x=sum(np.sin(tau*base*r*t)*envelope(t,.001,d*dec) *amp
          for r,dec,amp in [(1,.31,.52),(1.016,.26,.23),(2.72,.18,.17),(4.31,.11,.14)])
    x+=.28*noise(t,1350,6700)*envelope(t,.0009,.006)
    if name=='finish':
        x+=noise(t,330,2200)*envelope(t,.028,.29)*.32
    save(name,t,x,level)
