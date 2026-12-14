"""One side of a pressure frame. Mirror and repeat to build launch bays."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from mesh import (
    BLUE,
    BRONZE,
    DARK,
    GLASS,
    GOLD,
    IRON,
    LIGHT,
    RUST,
    SHELL,
    STRIPE,
    TITAN,
    Yard,
)

y = Yard()
box, tube = y.box, y.tube
# Floor. +X is port, deck at -9. Acoustic panels and illuminated inlaid guides.
box(IRON, (13, -9.86, 0), (26.0, 1.68, 17.992))
for i in range(5):
    x = 2.5 + 5 * i
    box(TITAN if i == 2 else IRON, (x, -9, 0), (4.912, 0.169, 17.79), 0.041)
    box(DARK, (x + 2.48, -8.96, 0), (0.137, 0.082, 17.86))
    box(DARK, (x, -8.918, -7.16), (4.13, 0.047, 0.173))
    for s in (-1, 1):
        box(DARK, (x + s * 1.937, -8.93, 6.613), (0.477, 0.066, 0.813))
for x, c, w in [(3.9, LIGHT, 0.184), (8.859, STRIPE, 0.299), (9.34, STRIPE, 0.086), (18.981, GOLD, 0.312)]:
    box(c, (x, -8.877, 0), (w, 0.102, 15.836))
for j in range(4):
    box(STRIPE, (12.52, -8.868, -1.62 + j * 0.84), (2.416, 0.094, 0.33), 0, (0, 0.44, 0))
box(IRON, (26.161, 7.0, 0), (4.22, 35.0, 18.014))
box(TITAN, (12.994, 23.78, 0), (26.0, 1.08, 18.01))
for x in [4.13, 6.42, 11.87, 14.36, 16.28, 19.9]:
    tube(DARK, (x, 23.14, -9.0), (x, 23.14, 9.0), 0.824, n=8)
for x in [4.93, 15.89]:
    box(IRON, (x, 22.116, 0), (2.82, 1.361, 18))
    box(LIGHT, (x, 21.345, 0), (1.764, 0.348, 13.641))
# Glazed departure lounge, tall cargo plugs, pipes, lamps and ribs.
box(DARK, (23.824, 5.5, 0), (1.06, 17.572, 17.954))
for z in [-4.437, 4.437]:
    box(IRON, (23.112, 2.86, z), (0.98, 13.34, 7.763), 0.122)
    box(TITAN, (22.458, 4.93, z), (0.48, 6.648, 7.17), 0.152)
    box(GLASS, (22.096, 5.97, z), (0.454, 1.722, 6.561))
    for j in range(7):
        box(LIGHT if j % 3 else GOLD, (21.818, 6.06, z - 2.657 + j * 0.913), (0.163, 0.853, 0.639))
    box(RUST, (22.109, 1.123, z), (1.0, 1.67, 7.183), 0.161)
    box(DARK, (21.612, 1.21, z), (0.313, 1.117, 5.312))
    box(GOLD, (21.386, 1.21, z), (0.201, 0.374, 4.989))
    box(IRON, (22.237, -3.107, z), (2.145, 4.26, 6.291), 0.313)
    for i in range(4):
        box(DARK, (21.026, -3.95 + 0.605 * i, z), (0.271, 0.416, 5.368))
    box(IRON, (22.41, 12.074, z), (1.414, 6.393, 7.223), 0.214)
    box(BLUE, (21.621, 12.876, z), (0.327, 4.73, 5.821))
    box(LIGHT, (21.654, 9.763, z), (0.345, 0.216, 5.51))
for y0, c, r in [
    (-6.75, BRONZE, 0.561),
    (-5.931, IRON, 0.329),
    (8.358, TITAN, 0.27),
    (16.01, RUST, 0.725),
    (17.67, TITAN, 0.61),
]:
    tube(c, (22.326, y0, -9), (22.326, y0, 9), r, n=8)
for z in [-8.316, 0.0]:
    box(IRON, (21.423, 5.44, z), (2.194, 22.886, 1.41), 0.104)
    box(SHELL, (20.22, 6.213, z), (0.439, 17.496, 1.151))
    box(DARK, (19.916, 6.31, z), (0.271, 13.66, 0.753))
    box(LIGHT, (19.717, 7.68, z), (0.162, 6.81, 0.386))
    box(RUST, (20.951, -3.617, z), (3.971, 4.66, 1.724), 0.202)
    for h in range(3):
        box(GOLD, (18.898, -2.87 - h * 0.654, z), (0.311, 0.327, 1.289))
    box(IRON, (10.332, 21.74, z), (21.69, 2.62, 1.791), 0.149)
    box(SHELL, (9.212, 20.43, z), (17.983, 0.631, 1.562))
    box(IRON, (17.61, 17.943, z), (2.913, 11.084, 1.91), 0.21, (0, 0, 0.8))
    tube(TITAN, (19.563, 12.87, z), (12.47, 20.06, z), 0.31, n=8)
    box(GOLD, (16.479, 17.357, z), (1.141, 6.591, 1.945), 0, (0, 0, 0.8))
    tube(IRON, (20.53, -1.27, z), (15.386, -9, z), 1.292, n=6)
    tube(TITAN, (20.53, -1.27, z + 0.942), (15.386, -9, z + 0.942), 0.579, n=7)
    tube(IRON, (20.53, -1.27, z - 0.716), (15.386, -9, z - 0.716), 0.533, n=7)
y.store("art/ports/slip.glb", 2.7, 14)
