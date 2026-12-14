"""Cargo hauler, autonomous interceptor and the warden. +Z is the bow."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from fleet import nozzle
from mesh import (
    BLUE,
    BRONZE,
    DARK,
    GLASS,
    GOLD,
    IRON,
    LIGHT,
    RED,
    RUST,
    SHELL,
    SIGNAL,
    STRIPE,
    TEAL,
    TITAN,
    WHITE,
    Yard,
)


def barge():
    y = Yard()
    box, tube, loft = y.box, y.tube, y.loft
    # A long load-bearing spine with a suspended bridge and a split thrust block.
    loft(
        IRON,
        [
            (-10, 0, 0.02, 2.1, 1.8),
            (-7.2, 0, 0.1, 2.31, 1.9),
            (8.2, 0, 0.1, 2.18, 1.81),
            (11.0, 0, 0.42, 1.41, 1.1),
        ],
        0.12,
    )
    loft(
        SHELL, [(-9.6, 0, 1.8, 1.85, 0.83), (-6.65, 0, 2.21, 1.89, 0.81), (-4.86, 0, 1.86, 1.62, 0.37)], 0.075
    )
    loft(
        STRIPE,
        [
            (6.61, 0, 0.58, 2.66, 1.95),
            (9.4, 0, 0.69, 2.87, 2.13),
            (11.57, 0, 0.63, 2.32, 1.69),
            (12.82, 0, 0.14, 1.36, 0.83),
        ],
        0.098,
    )
    loft(IRON, [(6.89, 0, 2.24, 2.21, 1.03), (8.2, 0, 2.77, 2.44, 1.06), (11.67, 0, 2.38, 1.27, 0.51)], 0.054)
    loft(GLASS, [(8.6, 0, 3.13, 2.61, 0.39), (11.25, 0, 2.8, 1.94, 0.44)])
    loft(
        SHELL,
        [(7.12, 0, 3.64, 1.43, 0.27), (8.79, 0, 3.94, 2.97, 0.34), (11.37, 0, 3.369, 2.01, 0.156)],
        0.076,
    )
    for i in range(-5, 6):
        box(TEAL, (i * 0.31, 2.822, 11.271), (0.24, 0.26, 0.037))
    for i in range(5):
        z = -5.38 + 2.48 * i
        tube(IRON, (0, 1.98, z), (0, 2.29, z), 0.949, n=12)
        tube(TITAN, (0, 2.29, z), (0, 2.31, z), 0.773, n=12)
    for s in (-1, 1):
        x = s * 2.82
        for j in range(3):
            tube(
                TITAN if j else BRONZE,
                (s * (1.08 + 0.239 * j), 2.0, -7.0),
                (s * (1.08 + 0.239 * j), 2.0, 7.0),
                0.094,
                n=7,
            )
        for i in range(5):
            z = -5.14 + 2.53 * i
            # Two stacks of refrigerated containers, offset to leave the spine visible.
            for k in range(2):
                h = 0.87 - k * 2.19
                c = [RUST, STRIPE, RUST, BLUE, WHITE, RUST][(i + k * 2 + s) % 6]
                box(c, (x, h, z), (2.62, 2.08, 2.43), 0.107)
                for j in range(4):
                    box(
                        BRONZE if c in [RUST, STRIPE] else IRON,
                        (s * 4.139, h, z - 0.71 + 0.461 * j),
                        (0.08, 1.49, 0.093),
                    )
                box(IRON, (s * 4.166, h + 0.63, z + 0.37), (0.075, 0.23, 0.91))
                box(LIGHT, (s * 4.208, h + 0.63, z + 0.61), (0.029, 0.12, 0.241))
                box(TITAN, (x, h, z - 1.163), (2.79, 2.13, 0.162))
                if not k:
                    box(IRON, (x, 1.93, z), (1.72, 0.13, 1.71))
                    box(c, (x, 2.03, z), (1.59, 0.12, 1.67))
                    for j in range(3):
                        box(DARK, (x - 0.389 + 0.38 * j, 2.102, z - 0.498), (0.236, 0.04, 0.397))
            box(DARK, (x, -0.206, z - 1.17), (2.88, 4.613, 0.252), 0.069)
            box(TEAL, (x, 2.128, z - 1.17), (0.38, 0.054, 0.153))
        loft(
            IRON,
            [
                (-11.86, x, 0.111, 1.474, 2.05),
                (-10.1, x, 0.452, 1.681, 2.262),
                (-7.39, x, 0.25, 1.37, 2.044),
                (-6.34, x, 0.19, 0.91, 1.393),
            ],
            0.11,
            0.456,
        )
        loft(
            RUST,
            [(-11.28, x, 1.38, 1.489, 1.32), (-9.63, x, 1.54, 1.75, 1.483), (-7.045, x, 1.241, 1.402, 0.994)],
            0.077,
            0.39,
        )
        box(SHELL, (x, 2.98, -9.64), (2.926, 0.295, 1.04), 0.057)
        box(DARK, (s * 4.431, 1.21, -9.159), (0.273, 1.25, 2.139), 0.047)
        for i in range(6):
            box(TITAN, (s * 4.59, 1.07, -9.95 + i * 0.31), (0.102, 0.971, 0.119))
        nozzle(y, x, 1.108, -11.676, 1.202)
        nozzle(y, x, -1.007, -11.704, 0.818)
        for i in range(2):
            box(IRON, (s * (4.02 + 0.52 * i), -0.36, -8.982), (1.07, 0.781, 1.825), 0.116)
        tube(TITAN, (s * 4.79, -0.44, -9.11), (s * 6.28, -0.67, -10.34), 0.224, 0.157, 8)
        box(GOLD, (s * 6.29, -0.67, -10.37), (0.23, 0.21, 0.27))
        tube(IRON, (s * 1.34, 3.92, 8.64), (s * 1.43, 5.461, 8.27), 0.166, 0.042, 6)
        box(SIGNAL, (s * 1.43, 5.47, 8.27), (0.145, 0.098, 0.128))
        for j in range(2):
            tube(
                TITAN,
                (s * (0.92 + 0.51 * j), -1.553, -10.0),
                (s * (0.92 + 0.51 * j), -1.55, -6.27),
                0.166,
                n=7,
            )
    box(DARK, (0, 0.02, -10.194), (2.831, 3.573, 0.491), 0.081)
    for j in range(9):
        box(TITAN, (0, -1.29 + j * 0.33, -10.498), (2.419, 0.179, 0.164))
    box(GOLD, (0, 1.83, -10.311), (1.163, 0.147, 0.137))
    y.store("art/ships/osprey.glb", 1.32, 16)


def drone():
    y = Yard()
    box, tube, loft, slab = y.box, y.tube, y.loft, y.slab
    loft(
        IRON,
        [
            (-2.47, 0, 0.07, 0.837, 0.714),
            (-1.22, 0, 0.07, 1.082, 0.773),
            (0.8, 0, 0.091, 0.733, 0.591),
            (1.833, 0, 0.118, 0.303, 0.348),
        ],
        0.061,
        0.63,
    )
    loft(
        RED,
        [(-1.85, 0, 0.572, 0.763, 0.481), (-0.568, 0, 0.684, 0.812, 0.466), (1.627, 0, 0.391, 0.389, 0.134)],
        0.037,
        0.55,
    )
    for s in (-1, 1):
        # Reverse-swept split wings. The two forks frame the sensor from the front.
        outline = [(0.54, -1.861), (2.674, -1.49), (4.784, 2.75), (2.429, 1.624), (0.49, 0.12)]

        def height(x, z):
            return 0.119 - 0.104 * abs(x) + z * 0.119

        def layer(c, shape, a, b, s=s):
            slab(
                c,
                [(s * x, z) for x, z in shape],
                lambda x, z: height(x, z) + a,
                lambda x, z: height(x, z) + b,
                0.032,
            )

        layer(IRON, outline, -0.186, 0.142)
        layer(RED, [(1.207, -1.549), (2.594, -1.391), (4.571, 2.51), (3.529, 1.82)], 0.142, 0.239)
        layer(TITAN, [(0.981, -1.331), (1.913, -0.716), (3.188, 1.643), (0.891, 0.212)], 0.133, 0.245)
        x = s * 2.497
        loft(
            DARK,
            [
                (-1.93, x, -0.134, 0.39, 0.484),
                (-0.19, x, -0.083, 0.617, 0.636),
                (0.682, x, -0.132, 0.394, 0.414),
                (2.6, x, -0.069, 0.124, 0.157),
            ],
            0.032,
            0.43,
        )
        loft(
            RED,
            [
                (-1.693, x, 0.154, 0.429, 0.248),
                (-0.476, x, 0.271, 0.54, 0.383),
                (1.499, x, 0.17, 0.224, 0.112),
            ],
            0.023,
        )
        for i in range(3):
            box(SIGNAL, (x, 0.588, -0.783 + 0.22 * i), (0.651, 0.092, 0.088))
        box(SIGNAL, (s * 4.271, -0.062, 2.311), (0.394, 0.085, 0.163))
        tube(IRON, (x, -0.144, -1.686), (x, -0.144, -2.101), 0.48, 0.41, 10)
        tube(GOLD, (x, -0.144, -2.105), (x, -0.144, -2.165), 0.292, n=10)
        tube(DARK, (s * 0.54, -0.295, 0.731), (s * 1.65, -1.416, -1.767), 0.247, 0.061, 5)
    for i, (r, z, c) in enumerate(
        [
            (0.589, 1.446, DARK),
            (0.497, 1.837, RED),
            (0.441, 1.911, DARK),
            (0.361, 2.019, SIGNAL),
            (0.249, 2.079, LIGHT),
        ]
    ):
        tube(c, (0, 0.086, z), (0, 0.086, z + (0.421 if not i else 0.131)), r, r * 0.98, 16)
    y.store("art/ships/thorn.glb", 0.589, 14)


if __name__ == "__main__":
    barge()
    drone()
