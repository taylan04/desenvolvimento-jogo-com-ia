import wave,math,random,struct
from pathlib import Path
R=Path(__file__).resolve().parents[1]/'audio';R.mkdir(exist_ok=True);rate=22050;random.seed(22)
for name,duration in [('Ambiente',12),('Correntes',2),('Sentenca',4)]:
 samples=[];filtered=0
 for i in range(int(rate*duration)):
  t=i/rate;filtered=.98*filtered+.02*random.uniform(-1,1)
  if name=='Ambiente':value=(.08*math.sin(2*math.pi*55*t)+.06*math.sin(2*math.pi*82.5*t)+filtered*.2)*min(1,t, duration-t)
  elif name=='Sentenca':value=sum(.16/(j+1)*math.sin(2*math.pi*f*t)*math.exp(-t*(.8+j*.25)) for j,f in enumerate([110,228.8,357.5,509.3]))*min(1,t*100)
  else:
   value=0
   for start in [.05,.19,.39,.57,.72,1.03,1.29,1.55]:
    d=t-start
    if d>=0:value+=.13*math.exp(-d*20)*(math.sin(2*math.pi*1450*d)+.5*math.sin(2*math.pi*2731*d))
  samples.append(struct.pack('<h',round(max(-.9,min(.9,value))*32767)))
 with wave.open(str(R/(name+'.wav')),'wb') as f:f.setnchannels(1);f.setsampwidth(2);f.setframerate(rate);f.writeframes(b''.join(samples))
print('AUDIO_READY')
