"""Suara Zakrya: musik suasana, kendaraan, klakson, air mendidih, keramaian, dan teriakan paket.
Jalankan: python3 tools/sound.py <folder berisi suara piper id_ID>  ->  tools/lost/a/amb/*.wav
Semua gratis: disintesis sendiri, suara orang dari Piper (model id_ID news_tts, lisensi CC BY-NC-SA 4.0)."""
import sys, wave
from pathlib import Path
import numpy as np
from scipy import signal
from piper import PiperVoice, SynthesisConfig

OUT = Path(__file__).parent / "lost" / "a" / "amb"
RATE = 22050
rng = np.random.default_rng(7)


def write(name, data, peak=0.8):
    data = np.asarray(data, float)
    data = data / max(1e-9, np.abs(data).max()) * peak
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
        f.writeframes((data * 32767).astype("<i2").tobytes())


t = lambda s: np.arange(int(RATE * s)) / RATE
band = lambda x, lo, hi: signal.sosfilt(signal.butter(2, [lo, hi], "bandpass", fs=RATE, output="sos"), x)
low = lambda x, hz: signal.sosfilt(signal.butter(3, hz, "lowpass", fs=RATE, output="sos"), x)
note = lambda n: 440 * 2 ** ((n - 69) / 12)


def pluck(freq, length, decay=6.0):
    x = t(length)
    return (np.sin(2 * np.pi * freq * x) + 0.35 * np.sin(4 * np.pi * freq * x)) * np.exp(-decay * x) * np.minimum(1, x / 0.005)


def place(track, start, sound, gain=1.0):
    """tempel suara ke lagu berulang: ekornya menyambung ke awal"""
    i = int(start * RATE) % len(track)
    np.add.at(track, (np.arange(len(sound)) + i) % len(track), sound * gain)


# ---- musik ----
def music_heran():  # petikan naik yang menggantung, seperti bertanya
    x = np.zeros(int(RATE * 8))
    for bar, root in enumerate((57, 55, 57, 58)):
        for step, n in enumerate((0, 3, 7, 10)):
            place(x, bar * 2 + step * 0.28, pluck(note(root + n + 12), 0.9, 7))
        place(x, bar * 2 + 1.45, pluck(note(root + 18), 1.0, 4), 0.7)
        place(x, bar * 2, pluck(note(root - 12), 1.6, 2.5), 0.8)
    return x


def music_lucu():  # lompat-lompat riang
    x = np.zeros(int(RATE * 6.4))
    tune = (72, 76, 79, 76, 77, 74, 71, 74, 72, 76, 79, 84, 83, 79, 74, 79)
    for i, n in enumerate(tune):
        place(x, i * 0.4, pluck(note(n), 0.3, 11))
        place(x, i * 0.4, pluck(note((48, 55)[i % 2] + (0, 0, 5, 7)[i // 4]), 0.35, 9), 0.9)
        click = band(rng.standard_normal(600), 2500, 6000) * np.linspace(1, 0, 600)
        place(x, i * 0.4 + 0.2, click, 0.25)
    return x


def music_tegang():  # dengung rendah, detak jantung, gesekan naik
    x = np.zeros(int(RATE * 8))
    s = t(8)
    x += 0.28 * np.sin(2 * np.pi * 55 * s) + 0.2 * np.sin(2 * np.pi * 58.25 * s)
    x += 0.07 * np.sin(2 * np.pi * (440 + 6 * np.sin(2 * np.pi * 5 * s)) * s) * (0.5 - 0.5 * np.cos(2 * np.pi * s / 8))
    for beat in range(8):
        for off, g in ((0.0, 1.0), (0.24, 0.6)):
            place(x, beat + off, pluck(62, 0.35, 14), g)
    for i in range(32):
        place(x, i * 0.25, pluck(note((69, 70)[i % 2]), 0.18, 22), 0.16)
    return x


def music_serius():  # nada panjang minor dan denyut pelan
    x = np.zeros(int(RATE * 8))
    for bar, chord in enumerate(((45, 52, 60), (41, 48, 57), (43, 50, 58), (40, 47, 56))):
        s = t(2.0)
        pad = sum(np.sin(2 * np.pi * note(n) * s) for n in chord) * np.sin(np.pi * s / 2.0) ** 0.6
        place(x, bar * 2, pad, 0.22)
        for k in range(4):
            place(x, bar * 2 + k * 0.5, pluck(note(chord[0]), 0.3, 12), 0.5)
    return x


def music_semangat():  # derap cepat yang terang
    x = np.zeros(int(RATE * 6))
    chord = ((60, 64, 67), (65, 69, 72), (67, 71, 74), (65, 69, 72))
    for bar in range(4):
        for k in range(6):
            place(x, bar * 1.5 + k * 0.25, pluck(note(chord[bar][k % 3] + 12), 0.25, 12), 0.7)
        for k in range(3):
            place(x, bar * 1.5 + k * 0.5, pluck(note(chord[bar][0] - 24), 0.3, 10), 0.9)
            place(x, bar * 1.5 + k * 0.5 + 0.25, band(rng.standard_normal(500), 4000, 8000) * np.linspace(1, 0, 500), 0.25)
    return x


write("lagu_serius", music_serius(), 0.65)
write("lagu_semangat", music_semangat(), 0.55)
write("lagu_heran", music_heran(), 0.6)
write("lagu_lucu", music_lucu(), 0.55)
write("lagu_tegang", music_tegang(), 0.75)


# ---- kendaraan ----
def engine(base, seconds, rough, hiss):
    s = t(seconds)
    env = np.exp(-((s - seconds / 2) / (seconds / 4.2)) ** 2)
    pitch = base * (1.12 - 0.24 / (1 + np.exp(-(s - seconds / 2) * 5)))  # nada turun saat lewat
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    wobble = 1 + rough * low(rng.standard_normal(len(s)), 30) * 8
    body = signal.sawtooth(phase) * wobble + 0.6 * signal.square(phase / 2)
    return env * (low(body, 900) + hiss * low(rng.standard_normal(len(s)), 2500))


write("deru_motor", engine(92, 3.4, 0.5, 0.35), 0.6)
write("deru_mobil", engine(52, 4.2, 0.3, 0.9), 0.65)


def horn(freqs, length):
    s = t(length)
    tone = sum(signal.square(2 * np.pi * f * s, 0.4) for f in freqs)
    return low(tone, 3200) * np.minimum(1, np.minimum(s / 0.012, (length - s) / 0.03))


gap = lambda s: np.zeros(int(RATE * s))
write("klakson_motor", np.concatenate([horn((587,), 0.11), gap(0.07), horn((587,), 0.2)]), 0.45)
write("klakson_mobil", np.concatenate([horn((349, 440), 0.18), gap(0.09), horn((349, 440), 0.34)]), 0.5)

# ---- air mendidih ----
x = low(rng.standard_normal(int(RATE * 6)), 500) * 0.5 + band(rng.standard_normal(int(RATE * 6)), 3500, 7500) * 0.12
for _ in range(190):
    length = rng.uniform(0.025, 0.07)
    s = t(length)
    f = rng.uniform(220, 640)
    bubble = np.sin(2 * np.pi * (f * s + f * 3 * s * s)) * np.sin(np.pi * s / length) ** 2
    place(x, rng.uniform(0, 6), bubble, rng.uniform(0.3, 1.1))
write("masak", x, 0.6)

# ---- suara orang (Piper) ----
voice = PiperVoice.load(str(Path(sys.argv[1]) / "id_ID-news_tts-medium.onnx"))


def say(text, speed=1.0, pitch=1.0):
    cfg = SynthesisConfig(length_scale=speed * pitch, noise_scale=0.7, noise_w_scale=0.8)
    audio = np.concatenate([c.audio_float_array for c in voice.synthesize(text, cfg)])
    return signal.resample(audio, int(len(audio) / pitch))  # naik/turunkan nada


paket = np.concatenate([say("Dopi, se o de!", 1.15, 0.92), gap(0.45), say("Dopi, se o de!", 1.2, 0.94)])
write("paket", band(paket, 180, 6000), 0.8)

lines = ["Bang, es tehnya dua ya.", "Eh, besok jadi berangkat nggak?", "Mie rebusnya satu, pedes.", "Iya, gue juga bingung.",
         "Berapa totalnya, Bu?", "Hujan lagi, ya ampun.", "Tugasnya dikumpul kapan sih?", "Wah, serius lo?",
         "Kembaliannya nih, Mas.", "Nanti gue kabarin deh.", "Ojeknya udah di depan.", "Harga bensin naik lagi katanya."]
crowd = np.zeros(int(RATE * 18))
for i, line in enumerate(lines * 2):
    place(crowd, i * 0.75 + rng.uniform(0, 0.5), say(line, rng.uniform(0.9, 1.15), rng.uniform(0.8, 1.3)), rng.uniform(0.35, 0.9))
echo = np.roll(crowd, int(RATE * 0.11)) * 0.45 + np.roll(crowd, int(RATE * 0.23)) * 0.3
crowd = band(crowd + echo, 180, 1500) + low(rng.standard_normal(len(crowd)), 350) * 0.05  # jauh dan teredam
write("keramaian", crowd, 0.55)
print("suara siap")
