"""Bunyi reaksi dialog dan bunyi ketik ala game tani.
Jalankan: python3 tools/react.py <folder ogg Google Sound Library> <folder suara piper>  ->  tools/lost/a/amb/*.wav"""
import sys, wave
from pathlib import Path
import numpy as np
import soundfile as sf
from scipy import signal
from piper import PiperVoice, SynthesisConfig

OUT = Path(__file__).parent / "lost" / "a" / "amb"
FREE, VOICE = Path(sys.argv[1]), Path(sys.argv[2])
RATE = 22050
rng = np.random.default_rng(3)
t = lambda s: np.arange(int(RATE * s)) / RATE


def write(name, data, peak=0.8):
    data = np.asarray(data, float)
    data = data / max(1e-9, np.abs(data).max()) * peak
    fade = min(len(data), int(RATE * 0.02))
    data[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
        f.writeframes((data * 32767).astype("<i2").tobytes())


def free(name, seconds):
    data, rate = sf.read(FREE / f"{name}.ogg")
    data = signal.resample_poly(data, RATE, rate)
    start = np.argmax(np.abs(data) > np.abs(data).max() * 0.08)
    return data[start:start + int(RATE * seconds)]


def mix(*parts):
    out = np.zeros(max(len(p) for p in parts))
    for p in parts:
        out[:len(p)] += p
    return out


voice = PiperVoice.load(str(VOICE / "id_ID-news_tts-medium.onnx"))


def say(text, speed, pitch):
    cfg = SynthesisConfig(length_scale=speed * pitch, noise_scale=0.8, noise_w_scale=0.9)
    audio = np.concatenate([c.audio_float_array for c in voice.synthesize(text, cfg)])
    return signal.resample(audio, int(len(audio) / pitch))


write("react_ketawa", free("male_laugh", 2.2), 0.8)
write("react_lucu", free("slide_whistle", 1.3), 0.6)
s = t(1.8)
stab = sum(signal.sawtooth(2 * np.pi * f * s) for f in (110, 116.5, 233, 466)) * np.exp(-2.2 * s)
stab = signal.sosfilt(signal.butter(3, 2600, "lowpass", fs=RATE, output="sos"), stab)
write("react_tegang", mix(free("thunder_crack", 2.6) * 2.0, stab * 0.35), 0.85)
s = t(0.9)
hit = sum(np.sin(2 * np.pi * f * s) for f in (523, 554, 740, 1109)) * np.exp(-4 * s)
write("react_kaget", mix(free("crash", 0.7), hit * 0.4), 0.85)
write("react_kesel", say("Iiiish! Hadeeeh.", 1.1, 0.82), 0.75)
write("react_heran", say("Haaah?", 1.5, 1.05), 0.6)
s = t(0.9)
breath = signal.sosfilt(signal.butter(2, [300, 1500], "bandpass", fs=RATE, output="sos"), rng.standard_normal(len(s)))
write("react_hela", breath * np.sin(np.pi * s / 0.9) ** 2 * np.linspace(1, 0.4, len(s)), 0.45)
ding = lambda f, at: np.concatenate([np.zeros(int(RATE * at)), np.sin(2 * np.pi * f * t(0.6)) * np.exp(-6 * t(0.6))])
write("react_semangat", mix(ding(1047, 0), ding(1319, 0.09), ding(1568, 0.18), ding(2093, 0.27)), 0.6)
s = t(2.6)
write("react_misteri", (np.sin(2 * np.pi * 110 * s) + 0.6 * np.sin(2 * np.pi * 164.8 * s) + 0.25 * np.sin(2 * np.pi * (660 + 5 * np.sin(12 * s)) * s))
      * np.sin(np.pi * s / 2.6) ** 1.5, 0.55)
# ketik: "tek" tombol + "tut" bernada, tiap tokoh beda tinggi
for who, f in (("leo", 392), ("ode", 494), ("sam", 294), ("thea", 659)):
    s = t(0.055)
    tut = signal.square(2 * np.pi * f * s) * np.minimum(1, s / 0.004) * np.minimum(1, (0.055 - s) / 0.012)
    tut = signal.sosfilt(signal.butter(2, 3000, "lowpass", fs=RATE, output="sos"), tut)
    click = rng.standard_normal(160) * np.linspace(1, 0, 160) ** 2
    write(f"blip_{who}", mix(tut * 0.8, click * 0.45), 0.5)
print("reaksi siap")
