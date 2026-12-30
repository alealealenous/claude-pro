"""Bunyi reaksi dialog (semua drum dan perkusi) serta bunyi ketik ala game tani. Disintesis sendiri.
Jalankan: python3 tools/react.py  ->  tools/lost/a/amb/react_*.wav, blip_*.wav"""
import wave
from pathlib import Path
import numpy as np
from scipy import signal

OUT = Path(__file__).parent / "lost" / "a" / "amb"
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


def filt(x, kind, hz):
    return signal.sosfilt(signal.butter(2, hz, kind, fs=RATE, output="sos"), x)


def drum(freq, length, decay, drop=0.6, skin=0.25):
    """membran dipukul: nada turun cepat + ketukan stik"""
    s = t(length)
    phase = 2 * np.pi * np.cumsum(freq * (1 + drop * np.exp(-28 * s))) / RATE
    hit = filt(rng.standard_normal(len(s)), "lowpass", 2500) * np.exp(-90 * s)
    return np.sin(phase) * np.exp(-decay * s) + hit * skin


def cymbal(length, decay):
    s = t(length)
    return filt(rng.standard_normal(len(s)), "highpass", 5000) * np.exp(-decay * s)


def beat(length, *hits):
    out = np.zeros(int(RATE * length))
    for at, sound, gain in hits:
        i = int(at * RATE)
        n = min(len(sound), len(out) - i)
        out[i:i + n] += sound[:n] * gain
    return out


tom = lambda f: drum(f, 0.45, 10)
taiko = drum(62, 1.6, 3.0, 0.9, 0.5)
snare = lambda: drum(190, 0.16, 28, 0.2, 0.1) + filt(rng.standard_normal(int(RATE * 0.16)), "highpass", 1800) * np.exp(-30 * t(0.16)) * 0.6

write("react_ketawa", beat(1.3, (0.0, tom(180), 1), (0.17, tom(120), 1), (0.42, cymbal(0.8, 5), 0.6), (0.42, drum(80, 0.5, 9), 1)), 0.7)
write("react_lucu", beat(0.8, (0.0, drum(330, 0.2, 22), 1), (0.13, drum(330, 0.2, 22), 0.8), (0.3, drum(440, 0.3, 16, -0.3), 1)), 0.65)
def brass(notes, length, decay):
    """akor terompet/gesek yang tajam: "jreng" """
    s = t(length)
    wave_sum = sum(signal.sawtooth(2 * np.pi * f * d * s) for f in notes for d in (0.996, 1.0, 1.005))
    env = np.minimum(1, s / 0.012) * np.exp(-decay * s)
    return filt(wave_sum / len(notes) / 2, "lowpass", 3800) * env


def sizzle(length, attack, decay):
    """simbal "tesss" panjang"""
    s = t(length)
    noise = filt(rng.standard_normal(len(s)), "highpass", 4200)
    return noise * np.minimum(1, s / attack) * np.exp(-decay * s)


drone = lambda length: (lambda s: (np.sin(2 * np.pi * 73.4 * s) + 0.7 * np.sin(2 * np.pi * 77.8 * s) + 0.3 * filt(signal.sawtooth(2 * np.pi * 146.8 * s), "lowpass", 600))
                        * np.minimum(1, s / 0.5) * np.minimum(1, (length - s) / 0.8))(t(length))
# seram: "tess... tesssss" dengan dengung rendah
write("react_tegang", beat(3.8, (0.0, sizzle(0.6, 0.005, 7), 0.8), (0.0, taiko, 0.8), (0.55, sizzle(3.2, 0.02, 1.1), 0.9), (0.3, drone(3.5), 0.35)), 0.85)
# kaget: "jreng... JRENGGG"
low, high = (146.8, 174.6, 207.7, 293.7), (155.6, 185.0, 220.0, 311.1, 622.3)
write("react_kaget", beat(2.4, (0.0, brass(low, 0.3, 7), 1.0), (0.0, taiko, 0.7), (0.34, brass(high, 2.0, 1.4), 1.2), (0.34, taiko, 1.0), (0.34, cymbal(1.6, 2.6), 0.4)), 0.9)
write("react_kesel", beat(0.9, (0.0, tom(105), 1), (0.16, tom(90), 1.2)), 0.75)
s = t(0.5)
talking = np.sin(2 * np.pi * np.cumsum(140 + 190 * s / 0.5) / RATE) * np.exp(-5 * s)
write("react_heran", beat(0.8, (0.0, drum(150, 0.2, 20), 0.8), (0.15, talking, 1)), 0.7)
brush = filt(rng.standard_normal(int(RATE * 0.7)), "bandpass", [2000, 6000]) * np.sin(np.pi * t(0.7) / 0.7) ** 2
write("react_hela", beat(0.8, (0.0, brush, 1)), 0.35)
write("react_semangat", beat(1.2, *[(i * 0.06, snare(), 0.3 + i * 0.09) for i in range(7)], (0.46, cymbal(0.7, 5), 0.8), (0.46, drum(75, 0.5, 8), 1.2)), 0.7)
write("react_misteri", beat(3.0, (0.0, sizzle(2.8, 0.9, 1.0), 0.45), (0.0, drone(2.9), 0.5), (0.0, taiko, 0.5), (1.3, taiko, 0.35)), 0.65)

# ketik: "tek" tombol + "tut" bernada, tiap tokoh beda tinggi
for who, f in (("leo", 392), ("ode", 494), ("sam", 294), ("thea", 659)):
    s = t(0.055)
    tut = signal.square(2 * np.pi * f * s) * np.minimum(1, s / 0.004) * np.minimum(1, (0.055 - s) / 0.012)
    tut = filt(tut, "lowpass", 3000)
    click = rng.standard_normal(160) * np.linspace(1, 0, 160) ** 2
    write(f"blip_{who}", beat(0.06, (0.0, tut, 0.8), (0.0, click, 0.45)), 0.5)
print("reaksi siap")
