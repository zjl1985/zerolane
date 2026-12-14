"""An autonomous salvage ship. The halves turn about the central eye."""

import sys
from math import cos, pi, sin
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from mesh import BRONZE, DARK, GOLD, IRON, LIGHT, RED, SIGNAL, TITAN, V, Yard

y = Yard()
box, tube, loft = y.box, y.tube, y.loft
loft(
    IRON,
    [
        (-8.0, 0, 0.33, 1.48, 1.87),
        (-4.31, 0, 0.22, 3.35, 3.77),
        (1.14, 0, 0.1, 3.84, 3.09),
        (3.41, 0, 0.07, 2.62, 2.64),
    ],
    0.119,
    0.575,
)
for i, (c, z, r, h) in enumerate(
    [
        (DARK, 2.11, 3.12, 1.05),
        (TITAN, 3.16, 2.928, 0.42),
        (RED, 3.58, 2.85, 0.372),
        (DARK, 3.952, 2.52, 0.28),
        (SIGNAL, 4.232, 2.234, 0.11),
        (DARK, 4.342, 2.045, 0.183),
        (IRON, 4.525, 1.821, 0.33),
        (GOLD, 4.855, 1.56, 0.152),
        (SIGNAL, 5.007, 1.426, 0.318),
        (LIGHT, 5.325, 1.183, 0.217),
    ]
):
    tube(c, (0, 0, z), (0, 0, z + h), r, n=24, phase=pi / 24)
for j in range(12):
    a = pi * (j + 0.5) / 6
    p = V((cos(a), sin(a), 0))
    box(RED if j % 3 else IRON, p * 3.027 + V((0, 0, 2.45)), (0.79, 1.14, 2.441), 0.083, (0, 0, a))
    box(IRON, p * 2.922 + V((0, 0, 3.971)), (0.372, 0.985, 1.05), 0.052, (0, 0, a))
    box(SIGNAL, p * 2.915 + V((0, 0, 4.51)), (0.141, 0.507, 0.033), 0, (0, 0, a))
for s in (1, -1):
    y.part("Port" if s > 0 else "Starboard")

    def link(c, a, b, r, r2, n=8, s=s):
        tube(c, (s * a[0], a[1], a[2]), (s * b[0], b[1], b[2]), r, r2, n)

    # The forward barbs articulate on staggered radial spars.
    for k in (-1, 1):
        h = k * 1.718
        link(IRON, (1.271, h, -2.68), (8.173, h * 1.91, -4.254), 1.676, 1.112)
        link(BRONZE, (2.712, h, -1.153), (8.391, h * 1.84, -2.68), 0.449, 0.347)
        link(TITAN, (3.53, h, -0.792), (7.71, h * 1.811, -1.715), 0.123, 0.167)
        profiles = [
            (-5.97, 7.52, 1.98, 0.68, 0.73),
            (-3.91, 8.83, 2.84, 2.15, 2.25),
            (-1.85, 9.43, 3.68, 2.47, 1.89),
            (2.87, 11.43, 4.81, 1.54, 1.37),
            (6.72, 12.73, 6.27, 0.78, 0.69),
            (9.342, 13.077, 6.827, 0.192, 0.178),
        ]

        def spar(c, dx, dy, scale, turns, s=s, k=k):
            loft(
                c,
                [(z, s * (x + dx), k * (dy + g), w * scale, t * scale) for z, x, g, w, t in turns],
                0.072,
                0.47,
            )

        spar(IRON, 0, 0, 1.0, profiles)
        spar(RED, 0.637, 0.54, 0.78, profiles[1:5])
        spar(TITAN, -0.48, -0.57, 0.64, profiles[1:4])
        spar(DARK, -1.03, -0.85, 0.52, profiles[1:4])
        spar(RED, 0.054, 0.021, 1.083, profiles[4:])
        for i in range(5):
            z = -1.48 + i * 0.78
            box(
                SIGNAL,
                (s * (8.364 + i * 0.41), k * (2.06 + i * 0.248), z),
                (1.64, 0.147, 0.303),
                0,
                (0, 0.39 * s, k * s * 0.226),
            )
        x = s * 9.61
        link(DARK, (9.14, k * 2.34, -2.82), (9.61, k * 1.93, 2.994), 1.298, 0.986, 12)
        tube(RED, (x, k * 1.93, 2.994), (x, k * 1.93, 3.529), 1.012, 0.82, 12)
        tube(SIGNAL, (x, k * 1.93, 3.53), (x, k * 1.93, 3.784), 0.677, 0.49, 12)
        tube(LIGHT, (x, k * 1.93, 3.786), (x, k * 1.93, 3.82), 0.396, 0.37, 12)
        link(IRON, (9.33, k * 2.84, -2.669), (13.69, k * 4.01, -4.387), 0.671, 0.116, 6)
    x = s * 6.711
    loft(
        TITAN,
        [(-5.832, x, 0.311, 1.118, 1.217), (-2.875, x, 0.112, 1.728, 2.531), (0.916, x, 0, 1.096, 1.193)],
        0.129,
    )
    box(DARK, (x, 0.11, 0.834), (1.812, 1.792, 0.72), 0.163)
    for j in range(4):
        box(SIGNAL, (x, 0.626 - j * 0.35, 1.236), (1.443, 0.153, 0.139))
    link(IRON, (4.211, 0, -0.836), (10.236, 0, -0.974), 0.824, 0.68)
    tube(IRON, (x, 0.321, -5.611), (x, 0.321, -6.121), 1.106, 0.964, 12)
    tube(GOLD, (x, 0.321, -6.126), (x, 0.321, -6.304), 0.713, 0.558, 12)
y.store("art/ships/warden.glb", 1.36, 18)
