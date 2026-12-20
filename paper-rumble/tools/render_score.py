"""Optional offline production with ComfyUI 0.18 and ACE-Step 1.5 Turbo.

Run in an empty output folder with ComfyUI on PYTHONPATH and pass the
absolute filename of the single-file checkpoint. No files are downloaded.
"""
from pathlib import Path
import gc, sys, time, json
import torch, soundfile as sf, numpy as np
import comfy.sd,comfy.model_management as mm,comfy.sample
from comfy_extras.nodes_model_advanced import ModelSamplingAuraFlow

def render(track):
    name=track['name']
    if not track.get("sections", "[Instrumental]").startswith("[Instrumental]"):
        raise ValueError("Expected instrumental arrangement: " + name)
    seconds=track['seconds']
    seed=track['seed']
    started=time.monotonic()
    print("Cooking",name,seconds,seed,flush=True)
    tokens=clip.tokenize(track["tags"],lyrics=track.get("sections", "[Instrumental]"),bpm=track["bpm"],duration=seconds,timesignature=4,
        language=track.get("language","en"),keyscale=track['key'],seed=seed,generate_audio_codes=track.get('codes',True),
        cfg_scale=2.0,temperature=track.get("temp",.83),top_p=.91,top_k=0,min_p=0)
    c=clip.encode_from_tokens_scheduled(tokens)
    blank=[[torch.zeros_like(z),{k:(torch.zeros_like(v) if torch.is_tensor(v) and k=="pooled_output" else v) for k,v in opts.items()}] for z,opts in c]
    print("Encoded",name,time.monotonic()-started,flush=True)
    latent=torch.zeros([1,64,round(seconds*25)],device=mm.intermediate_device())
    noise=comfy.sample.prepare_noise(latent,seed)
    sampled=comfy.sample.sample(model,noise,track.get("steps",8),1.0,'euler','simple',c,blank,latent,denoise=1.0,disable_pbar=True,seed=seed)
    print("Sampled",name,time.monotonic()-started,flush=True)
    audio=vae.decode_tiled(sampled,tile_x=375,tile_y=1,overlap=45)[0].detach().cpu().float().numpy()
    peak=np.max(abs(audio))
    assert np.isfinite(peak) and peak>1e-5
    sr=getattr(vae,"audio_sample_rate",48000)
    sf.write(name+".flac",audio*(.96/peak),sr,subtype="PCM_24")
    print(name,audio.shape,peak,sr,round(time.monotonic()-started,2),flush=True)

if __name__=="__main__":
    if len(sys.argv) != 2:
        raise SystemExit("Usage: render_score.py path/to/ace_step_1.5_turbo_aio.safetensors")
    checkpoint = Path(sys.argv[1]).resolve(strict=True)
    tracks = json.loads(Path(__file__).with_name("score.json").read_text(encoding="utf-8"))
    sys.argv = sys.argv[:1]
    print("Load audio checkpoint",flush=True)
    torch.set_num_threads(6)
    torch.backends.cuda.matmul.allow_tf32=True
    with torch.inference_mode():
        m,clip,vae,_=comfy.sd.load_checkpoint_guess_config(str(checkpoint),embedding_directory=[])
        model,=ModelSamplingAuraFlow().patch_aura(m,3)
        for track in tracks:
            if not Path(track["name"]+".flac").exists():
                render(track)
                gc.collect()
                mm.soft_empty_cache()
