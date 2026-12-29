"""Gerak kaki samping: paha dan betis dengan sendi lutut. Menghadap kiri (maju = x negatif)."""
import math

# per frame: (sudut paha dari tegak, positif = ke depan; tekukan lutut)
# 0 tumit menyentuh (lurus), 1 menahan beban, 2 di bawah badan, 3 mendorong (lurus ke belakang),
# 4 lepas (mulai nekuk), 5 tumit naik (nekuk penuh), 6 lutut ke depan (masih nekuk), 7 diluruskan lagi
POSES = {
    "walk": [(34, 0), (18, 14), (0, 4), (-24, 4), (-32, 48), (-6, 100), (34, 82), (44, 20)],
    "run": [(40, 8), (22, 28), (-4, 12), (-36, 6), (-40, 70), (-4, 125), (48, 105), (56, 30)],
}
HOP = {"walk": [0, 0, 0, 1, 0, 0, 0, 1], "run": [0, 0, 1, 3, 0, 0, 1, 3]}  # badan terangkat

def joints(mode, i, thigh, shin):
    """Posisi lutut dan mata kaki relatif terhadap pinggul."""
    a, flex = POSES[mode][i % 8]
    knee = (-thigh * math.sin(math.radians(a)), thigh * math.cos(math.radians(a)))
    ankle = (knee[0] - shin * math.sin(math.radians(a - flex)), knee[1] + shin * math.cos(math.radians(a - flex)))
    return knee, ankle

def hip_height(mode, i, ground, thigh, shin):
    """Pinggul diatur supaya kaki yang menapak pas menyentuh tanah."""
    reach = max(joints(mode, i + k, thigh, shin)[1][1] for k in (0, 4))
    return ground - reach - HOP[mode][i]
