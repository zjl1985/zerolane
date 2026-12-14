"""Civilian navigation relay and salvage capsule, authored in Godot axes."""

import sys
from math import cos, pi, sin, tau
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from mesh import (
    ARRAY,
    BRONZE,
    DARK,
    GOLD,
    IRON,
    LIGHT,
    RED,
    SHELL,
    SIGNAL,
    STRIPE,
    TEAL,
    TITAN,
    WHITE,
    Yard,
)


def relay():
    yard = Yard()
    tube, box = yard.tube, yard.box
    # Sealed bus, service panels and thermal radiators aft of the dish.
    tube(IRON, (0, 0, -1), (0, 0, 8.85), 3.5, 2.24, 12)
    for z, radius, width, paint in [
        (0.1, 3.66, 1.3, SHELL),
        (0.9, 3.77, 0.32, RED),
        (1.5, 3.56, 0.52, WHITE),
        (5.9, 3.25, 1.9, TITAN),
        (7.1, 3.29, 0.35, STRIPE),
        (7.9, 3.02, 1.13, SHELL),
    ]:
        tube(paint, (0, 0, z - width / 2), (0, 0, z + width / 2), radius, n=12)
    for i in range(12):
        a = (i + 0.5) * tau / 12
        box(SHELL, (3.02 * cos(a), 3.02 * sin(a), 3.35), (0.62, 1.39, 2.91), 0.09, (0, 0, a))
        for k in range(6):
            box(DARK, (3.34 * cos(a), 3.34 * sin(a), 2.42 + k * 0.32), (0.083, 0.91, 0.16), 0, (0, 0, a))

    # A recessed, faceted paraboloid. Each radial rib supports its own petal.
    def panel(r, a, z=0):
        return (r * cos(a), r * sin(a), z - 1.1 - 0.037 * r * r)

    for i in range(24):
        a = tau * i / 24
        b = tau * (i + 1) / 24
        for j in range(3):
            u, v = 1.61 + j * 2.17, 3.77 + j * 2.17
            col = WHITE if j == 1 or i % 4 in (1, 2) else SHELL
            yard.solid(
                col,
                [
                    [
                        panel(r, a + 0.008, -0.19),
                        panel(r, b - 0.008, -0.19),
                        panel(r, b - 0.008, 0.01),
                        panel(r, a + 0.008, 0.01),
                    ]
                    for r in (u, v)
                ],
            )
            tube(IRON, panel(u, a), panel(v, a), 0.127, n=6)
        tube(BRONZE, panel(8.18, a), panel(8.18, b), 0.147, n=6)
        if i % 6 == 0:
            tube(TITAN, panel(7.98, a, -0.1), (0, 0, -8.55), 0.121, n=6)
        if i % 3 == 0:
            tube(IRON, panel(7.82, a, 0.11), (2.61 * cos(a), 2.61 * sin(a), 0.6), 0.18, n=6)
    tube(DARK, (0, 0, -8.73), (0, 0, -6.11), 0.42, 1.0, 12)
    tube(GOLD, (0, 0, -8.73), (0, 0, -9.12), 0.57, n=12)
    tube(SIGNAL, (0, 0, -9.16), (0, 0, -9.34), 0.38, n=12)
    for side in (-1, 1):
        # Power trusses, each with two banks of independent photovoltaic cells.
        for i in (-1, 1):
            tube(SHELL, (side * 2.0, i * 0.57, 5.3), (side * 33.0, i * 0.57, 5.3), 0.18, n=6)
        for i in range(14):
            x = side * (4.0 + i * 2.0)
            tube(TITAN, (x, 0.56, 5.3), (x + side, -0.56, 5.3), 0.117, n=5)
            tube(TITAN, (x + side, -0.56, 5.3), (x + side * 2.0, 0.56, 5.3), 0.117, n=5)
        for j in range(6):
            x = side * (10.61 + 4.03 * j)
            for up in (-1, 1):
                y = 4.35 * up
                box(IRON, (x, y, 5.3), (3.87, 7.4, 0.26), 0.061)
                box(ARRAY, (x, y, 5.1), (3.68, 7.16, 0.24))
                for k in (-1, 0, 1):
                    box(BRONZE, (x, y + k * 1.777, 4.947), (3.67, 0.066, 0.056))
                box(TITAN, (x, y, 4.947), (0.047, 7.12, 0.083))
                box(STRIPE, (x, y + 3.49 * up, 4.974), (3.23, 0.126, 0.087))
        tube(WHITE, (side * 32.84, 0, 5.3), (side * 32.84, 0, 2.8), 0.19, n=8)
        tube(SIGNAL, (side * 32.84, 0, 2.75), (side * 32.84, 0, 2.48), 0.243)
    yard.store("art/ports/relay.glb", 0.66, 12)


def capsule():
    yard = Yard()
    box, tube = yard.box, yard.tube
    tube(DARK, (0, 0, -1.44), (0, 0, 1.44), 1.16, n=8)
    for sign in [-1, 1]:
        for z, r, w, c in [
            (0.52, 1.22, 0.73, WHITE),
            (1.04, 1.23, 0.27, STRIPE),
            (1.26, 1.2, 0.07, TEAL),
            (1.44, 1.34, 0.24, TITAN),
            (1.62, 1.09, 0.19, IRON),
            (1.72, 0.77, 0.12, TEAL),
            (1.79, 0.49, 0.14, DARK),
        ]:
            tube(c, (0, 0, sign * (z - w * 0.5)), (0, 0, sign * (z + w * 0.5)), r, n=8)
    tube(TEAL, (0, 0, -0.118), (0, 0, 0.118), 1.21, n=8)
    for i in range(4):
        a = i * pi * 0.5 + pi * 0.25
        box(IRON, (1.17 * cos(a), 1.17 * sin(a), 0), (0.28, 0.32, 3.18), 0.07, (0, 0, a))
        box(LIGHT, (1.319 * cos(a), 1.319 * sin(a), 0), (0.04, 0.089, 1.27), 0, (0, 0, a))
    yard.store("art/ports/capsule.glb", 0.19, 10)


if __name__ == "__main__":
    relay()
    capsule()
