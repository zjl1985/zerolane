"""A rotating habitat, zero-g spine, approach lights, and an enclosed launch slip."""

import sys
from math import cos, pi, sin
from pathlib import Path
from random import Random

sys.path.insert(0, str(Path(__file__).resolve().parent))
from mesh import (
    ARRAY,
    DARK,
    GOLD,
    IRON,
    LIGHT,
    RUST,
    SHELL,
    SIGNAL,
    TEAL,
    TITAN,
    WHITE,
    Euler,
    V,
    Yard,
)


def arc():
    # One twelfth of the orbital city. Duplicate around Z, leaving the axis stationary.
    y = Yard()
    box, tube = y.box, y.tube
    rng = Random(173)

    def point(radius, angle, z):
        return (cos(angle) * radius, sin(angle) * radius, z)

    def block(c, r, a, z, dr, span, dz, bevel=0):
        box(c, point(r, a, z), (dr, span, dz), bevel, (0, 0, a))

    def band(c, a, b, r, width, z, d):
        y.solid(
            c,
            [
                [
                    point(v, t, h)
                    for v, h in [
                        (r - width / 2, z - d / 2),
                        (r + width / 2, z - d / 2),
                        (r + width / 2, z + d / 2),
                        (r - width / 2, z + d / 2),
                    ]
                ]
                for t in (a, b)
            ],
        )

    for i in range(4):
        t = pi / 24
        a = (-2 + i) * t
        band(IRON, a, a + t, 88, 10.7, 0, 16)
        band(TITAN, a + 0.002, a + t - 0.002, 88, 9.44, 0, 17)
        band(SHELL if i != 2 else RUST, a + 0.006, a + t - 0.006, 93.13, 1.46, 0, 13.52)
        band(DARK, a, a + t, 81.42, 3.01, 0, 9.6)
        band(GOLD, a + 0.003, a + t - 0.003, 79.864, 0.21, 0.52, 1.21)
        for s in (-1, 1):
            band(DARK, a, a + t, 91.4, 2.05, s * 8.73, 0.64)
            band(IRON, a, a + t, 85.2, 2.56, s * 8.73, 0.77)
            band(GOLD, a + 0.005, a + t - 0.006, 82.837, 0.416, s * 8.292, 0.267)
            band(SHELL if i % 3 else TITAN, a + 0.011, a + t - 0.011, 88.377, 2.14, s * 8.699, 1.293)
            for k in range(7):
                b = a + t * (k + 0.5) / 7
                if rng.random() < 0.71:
                    block(LIGHT if k % 4 else TEAL, 91.4, b, s * 9.124, 0.54, 1.089, 0.26)
                if k % 2 == 0:
                    block(IRON, 85.3, b, s * 9.16, 1.74, 1.09, 0.86)
        if i % 2:
            block(IRON, 94.3, a, 0, 5.24, 3.81, 17.74, 0.321)
            block(SHELL, 97.1, a, 0, 1.25, 3.64, 15.68)
            block(SIGNAL, 97.84, a, 0, 0.36, 1.452, 1.621)
    block(IRON, 86.5, 0, -0.5, 18.22, 9.1, 24.7, 0.91)
    block(TITAN, 88, 0, -10.24, 13.7, 7.81, 12.8, 0.61)
    block(DARK, 88, 0, -16.87, 11.185, 5.42, 1.871, 0.38)
    block(GOLD, 88, 0, -17.936, 8.221, 2.68, 0.347)
    for s in (-1, 1):
        tube(IRON, (16.0, s * 4.87, s * 10.0), (83, s * 2.15, s * 3.0), 1.741, 1.259, 6)
        tube(TITAN, (14.0, s * 5.33, -s * 11.0), (81, s * 1.37, -s * 3.0), 0.98, 0.642, 6)
        tube(TEAL, (22.0, s * 4.719, -11.17), (73, s * 2.11, -5.17), 0.238, 0.122, 5)
        for j in range(5):
            x = 21 + j * 11
            a = 8.6 - j * 0.99
            tube(
                IRON,
                (x, s * (4.0 - j * 0.46), s * a),
                (x + 10.98, -s * (3.53 - j * 0.46), s * (a - 0.99)),
                0.514,
                n=5,
            )
    box(TITAN, (47.117, 0, 0), (8.34, 7.847, 17.321), 0.799)
    box(DARK, (47.1, 0, -8.82), (5.86, 5.958, 0.826))
    box(LIGHT, (47.1, 0, -9.31), (3.72, 0.769, 0.32))
    y.store("art/ports/sector.glb", 3, 12)


def spindle():
    y = Yard()
    box, tube = y.box, y.tube

    def drum(c, z, d, r, r2=None, n=24):
        tube(c, (0, 0, z), (0, 0, z + d), r, r2, n, pi / n)

    drum(IRON, -63, 137, 10.1)
    drum(IRON, -29, 58, 19.36)
    for s in (-1, 1):
        for i, (c, h, r) in enumerate(
            [
                (TITAN, 18, 23),
                (DARK, 2, 20),
                (RUST, 4, 21.4),
                (SHELL, 7, 19.68),
                (IRON, 3, 18.3),
                (TEAL, 0.91, 18.42),
                (TITAN, 4, 18.71),
                (IRON, 13, 15.147),
                (SHELL, 6, 16.1),
                (TITAN, 7, 12.238),
                (DARK, 2.419, 10.31),
                (GOLD, 0.91, 9.8),
            ]
        ):
            if i == 0:
                z = 0
            drum(c, z if s > 0 else -z - h, h, r)
            z += h
        drum(IRON, 67 if s > 0 else -73, 6, 8.13)
        drum(SHELL, 73 if s > 0 else -75, 2, 6.53)
        drum(DARK, 75 if s > 0 else -77, 2, 5.11)
        drum(TEAL, 77 if s > 0 else -77.42, 0.42, 3.819)
    for i in range(12):
        a = i * pi / 6

        def part(c, r, z, dims, a=a):
            box(c, (cos(a) * r, sin(a) * r, z), dims, 0, (0, 0, a))

        part(IRON, 22.81, 0, (1.31, 5.62, 34.7))
        part(SHELL, 24.13, 0, (1.53, 4.347, 24.8))
        for s in (-1, 1):
            part(DARK, 19.217, s * 28, (2.583, 3.183, 11.86))
            for j in range(3):
                part(LIGHT, 20.619, s * (24.9 + j * 2.46), (0.437, 2.19, 1.11))
            part(IRON, 15.07, s * 44, (4.326, 5.619, 13.3))
            part(TITAN, 17.7, s * 44, (1.361, 4.71, 12.611))
    # Large radiator spars and hinged solar wings.
    for s in (-1, 1):
        z = 47 * s
        tube(IRON, (s * 12, 0, z), (s * 171, 0, z), 2.96, 1.119, 8)
        tube(TITAN, (s * 21, 0, z + 4), (s * 169, 0, z + 2), 1.194, 0.77, 7)
        tube(IRON, (s * 15, -5, z - 9), (s * 86, 0, z), 1.091, 0.522, 7)
        for j in range(6):
            x = (58 + j * 19) * s
            box(TITAN, (x, 0, z), (2.14, 7.8, 8.561))
            for k in (-1, 1):
                m = Euler((0.328 * s, 0, 0)).to_matrix()
                centre = V((x, 0, z)) + m @ V((0, k * 21, 0))
                box(TITAN, centre, (17.418, 34.7, 1.08), 0, m)
                box(ARRAY, centre, (16.76, 33.86, 1.32), 0, m)
                for f in range(-1, 2):
                    box(IRON, centre + m @ V((0, f * 8.7, 0)), (17.4, 0.41, 1.67), 0, m)
        box(SIGNAL, (s * 171, 0, z), (1.31, 1.81, 1.86))
        for i in range(4):
            x = s * (26 + i * 6.1)
            tube(IRON, (x, 0, z), (x, 6 + i * 3.64, z), 0.62, 0.26, 6)
            box(LIGHT, (x, 6 + i * 3.64, z), (0.68, 0.647, 0.68))
    y.store("art/ports/spindle.glb", 6, 12)


def gate():
    # A short segment of a lit guidance beacon. It can be repeated at arbitrary scales.
    y = Yard()
    box = y.box
    box(IRON, (0, 17, 0), (6.672, 1.781, 2.528), 0.18)
    box(TITAN, (0, 17, -1.43), (6.2, 1.37, 0.374), 0.05)
    box(DARK, (0, 16.8, -1.713), (5.781, 0.792, 0.243))
    box(GOLD, (0, 16.8, -1.843), (5.069, 0.51, 0.071))
    box(GOLD, (0, 16.01, 0), (5.713, 0.148, 1.39))
    box(IRON, (2.874, 17.16, 0), (0.531, 2.179, 3.37))
    box(WHITE, (2.873, 17.08, -1.723), (0.419, 1.43, 0.139))
    for k in (-1, 1):
        box(IRON, (k * 2.43, 17.813, -0.3), (0.31, 0.537, 2.58))
        box(LIGHT, (k * 2.39, 17.457, -1.683), (0.481, 0.148, 0.216))
    y.store("art/ports/beacon.glb", 0.95, 12)


if __name__ == "__main__":
    arc()
    spindle()
    gate()
