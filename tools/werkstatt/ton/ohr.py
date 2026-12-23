"""Hört grob mit: YAMNet (521 Geräuscharten) und librosa (Tempo). python3 ohr.py datei...
Braucht: pip install librosa ai-edge-litert, dazu yamnet.tflite (Google, Apache-2.0) und die darin enthaltene Liste m/yamnet_label_list.txt neben dieser Datei. Beides liegt nicht im Repo."""
import sys,subprocess,os,numpy as np
from ai_edge_litert.interpreter import Interpreter
D=os.path.dirname(os.path.abspath(__file__)); L=open(D+'/m/yamnet_label_list.txt').read().splitlines()
I=Interpreter(D+'/yamnet.tflite'); I.allocate_tensors(); i=I.get_input_details()[0]; o=I.get_output_details()[0]
def lade(p,r): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',p,'-ac','1','-ar',str(r),'-f','f32le','-'],capture_output=True).stdout,np.float32).copy()
def klassen(p,n=7):
    x=lade(p,16000); N=int(np.prod(i['shape'])); x=x/max(1e-6,abs(x).max())*.8; x=np.pad(x,(0,max(0,N-len(x)))); R=[]
    for k in range(0,len(x)-N+1,N//2):
        I.set_tensor(i['index'],x[k:k+N].reshape(i['shape'])); I.invoke(); R.append(I.get_tensor(o['index']).reshape(-1))
    R=np.array(R); m=R.max(0) if len(x)<16000*12 else R.mean(0)
    return ', '.join(f'{L[j]} {m[j]:.2f}' for j in np.argsort(-m)[:n])
def tempo(p):
    import librosa
    x=lade(p,22050)[:22050*70]; oe=librosa.onset.onset_strength(y=x,sr=22050); ac=librosa.autocorrelate(oe-oe.mean(),max_size=400); ac/=ac[0]
    f=60*22050/512; st={b:round(float(np.interp(f/b,np.arange(400),ac)),2) for b in (60,66,104,120,132,160,208,240)}
    return f"Tempo {float(librosa.feature.tempo(onset_envelope=oe,sr=22050)[0]):.0f}, Pulsstärke {st}"
if __name__=='__main__':
    for p in sys.argv[1:]: print(os.path.basename(p),'|',klassen(p), '|', tempo(p) if 'g-' not in p and 'misc' not in p else '')
