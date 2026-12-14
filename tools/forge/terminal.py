"""The exterior of a cargo berth and the sliding, two-leaf pressure doors."""

import sys
from pathlib import Path
from random import Random

sys.path.insert(0, str(Path(__file__).resolve().parent))
from mesh import BLUE, DARK, GOLD, IRON, LIGHT, RUST, SHELL, SIGNAL, TEAL, TITAN, Yard


def envelope():
    y = Yard()
    box, tube = y.box, y.tube
    rng = Random(247)
    # An armoured brow projects in front of the slip at z = 0.
    for h in (-17.1, 31.1):
        box(IRON, (0, h, 28.74), (78.3, 14.0, 62.12), 1.41)
        box(DARK, (0, h, -2.341), (74.741, 12.79, 2.842), 0.734)
        for j in range(-4, 5):
            x = j * 8.03
            box(TITAN if j % 3 else SHELL, (x, h + 2.12, -4.165), (7.752, 6.75, 2.521), 0.469)
            box(IRON, (x, h - 3.62, -4.761), (7.741, 3.321, 3.75), 0.34)
            if h < 0:
                box(DARK, (x, h + 1.386, -5.46), (6.77, 1.923, 0.634))
                for k in range(-2, 3):
                    box(GOLD if k % 2 else LIGHT, (x + 1.254 * k, h + 1.143, -5.871), (0.74, 0.682, 0.229))
            else:
                box(DARK, (x, h + 0.961, -5.416), (7.186, 1.842, 0.583))
                box(TEAL if j % 4 else GOLD, (x, h + 0.895, -5.773), (5.821, 0.621, 0.227))
        for s in (-1, 1):
            box(GOLD, (s * 13.47, h + (6.626 if h < 0 else -6.417), -2.66), (19.482, 0.722, 0.802))
    for s in (-1, 1):
        x = s * 34.7
        box(IRON, (x, 7.0, 29.77), (20.462, 36.72, 63.432), 1.02)
        box(TITAN, (x, 7.0, -2.0), (19.64, 34.747, 5.7), 0.723)
        box(DARK, (x, 6.612, -4.721), (17.22, 32.8, 2.467), 0.61)
        for j in range(4):
            h = -4.0 + j * 7.23
            box(SHELL if j % 2 else TITAN, (s * 38, h, -6.13), (10.61, 6.97, 2.513), 0.47)
            box(IRON, (s * 38, h, -7.66), (8.724, 4.852, 1.6), 0.297)
            for k in range(3):
                box(RUST if j == 2 else TITAN, (s * 38, h - 1.294 + k * 1.26, -8.717), (7.613, 0.781, 0.932))
            box(RUST, (s * 28.544, h, -6.467), (4.827, 6.849, 3.41), 0.182)
            box(GOLD, (s * 28.534, h, -8.343), (1.241, 5.421, 0.488))
        # Gantry cranes and a glassed observation deck on each shoulder.
        box(IRON, (s * 47.2, 13.22, 17.48), (11.854, 28.127, 44.237), 1.29)
        box(TITAN, (s * 49.8, 23.2, 6.77), (15.98, 26.291, 18.738), 0.814)
        for j in range(5):
            h = 14.8 + j * 4.157
            box(DARK, (s * 50.5, h, -3.162), (13.921, 2.832, 3.087), 0.238)
            for k in range(7):
                if rng.random() > 0.126:
                    box(
                        LIGHT if k % 4 else GOLD,
                        (s * 50.5 - 5.187 + k * 1.788, h, -4.814),
                        (1.329, 1.303, 0.362),
                    )
        box(IRON, (s * 43, 36.711, 3.214), (31.651, 3.174, 9.432), 0.38)
        tube(TITAN, (s * 53, 32, 7), (s * 63, -15, 10), 1.81, 0.62, 6)
        tube(IRON, (s * 40, -13, 13), (s * 63, -15, 10), 1.747, n=6)
        tube(IRON, (s * 43, 29, 7), (s * 59, -1, 10), 1.18, n=6)
        for x0, h in [(47, 57), (51, 47), (54, 66)]:
            tube(IRON, (s * x0, 37.0, 5), (s * x0, h, 5), 1.151, 0.315, 7)
            box(SIGNAL, (s * x0, h, 5), (0.963, 1.169, 0.977))
        # Segmented traffic guide pylons extend out along the flight line.
        for k in range(6):
            z = -10.0 - k * 10.86
            box(IRON, (s * 37, -4.14, z), (5.74, 4.86, 10.92), 0.42)
            box(TITAN, (s * 37, -1.536, z), (5.28, 1.046, 10.6))
            box(DARK, (s * 34.03, -3.8, z), (0.57, 2.896, 9.86))
            box(TEAL, (s * 33.647, -3.87, z), (0.33, 0.79, 6.298))
            box(GOLD, (s * 37, -0.782, z), (2.435, 0.61, 6.479))
            if k % 2 == 1:
                box(RUST, (s * 37, 0.14, z), (5.941, 9.761, 2.348), 0.531)
                box(LIGHT, (s * 37, 5.192, z), (3.211, 0.741, 0.948))
        tube(IRON, (s * 39.0, -5, -69.2), (s * 39.0, -19.0, 5.0), 0.769, n=7)
        tube(TITAN, (s * 35.0, -5, -69.2), (s * 35.0, -19.0, 5.0), 0.769, n=7)
    # Central sign and luminous approach arrows.
    box(IRON, (0, 31.613, -6.821), (37.514, 13.135, 4.96), 1.164)
    box(BLUE, (0, 31.61, -9.472), (33.07, 10.81, 0.661), 0.241)
    for i in [-1, 1]:
        for j in range(3):
            x = i * (7 + j * 3)
            for k in [-1, 1]:
                box(GOLD, (x, 31.64 + 1.231 * k, -9.966), (1.281, 3.421, 0.39), 0, (0, 0, -0.69 * k * i))
    y.store("art/ports/terminal.glb", 4, 12)


def doors():
    y = Yard()
    box = y.box
    box(IRON, (0, 6.93, 0), (48.12, 31.46, 1.17), 0.441)
    for s in (-1, 1):
        for j in range(6):
            h = -5.84 + j * 5.138
            box(TITAN, (s * 11.991, h, -0.831), (23.5, 4.917, 0.981), 0.133)
            box(IRON, (s * 12.376, h, -1.452), (20.756, 3.831, 0.539))
            box(DARK, (s * 11.91, h, -1.798), (15.422, 2.966, 0.372))
            for i in range(4):
                box(TITAN, (s * 11.881, h - 1.037 + i * 0.696, -2.07), (15.333, 0.411, 0.598))
        box(IRON, (s * 1.449, 7.1, -2.18), (2.681, 30.07, 1.028))
        box(GOLD, (s * 1.683, 7.1, -2.921), (0.463, 26.371, 0.581))
    box(DARK, (0, 7.13, -3.348), (25.41, 8.718, 1.471), 0.371)
    box(BLUE, (0, 7.14, -4.08), (24.35, 7.28, 0.63))
    y.store("art/ports/doors.glb", 2.2, 12)


if __name__ == "__main__":
    envelope()
    doors()
