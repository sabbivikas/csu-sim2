"""Author the small streamed kit in metres, in BodyMesh.Builder's +Z-front space.

Each entry augments a base garment or replaces a covered part. Slots name the
same shared colours on skinned people and instanced crowds. No texture copies.
"""

from pathlib import Path
import hashlib
import json
import math
import base64

ROOT = Path(__file__).resolve().parents[2]
kit = {}
HEAD, CHEST = "mixamorig_Head", "mixamorig_Spine2"
HAT, HAIR, TOP, TRIM = "hat", "hair", "top", "trim"


def oval(bone, slot, x, y, z, rx, ry, rz):
    return ["oval", bone, slot, x, y, z, rx, ry, rz]


def rings(bone, slot, rows, sides=12):
    return ["rings", bone, slot, rows, sides]


def band(bone, slot, x, y, z, rx, rz, height, sides=12):
    return rings(bone, slot, [[x, y, z, rx, rz], [x, y + height, z, rx, rz]], sides)


def crown(slot, bottom=1.675, radius=0.121):
    return rings(
        HEAD,
        slot,
        [
            [0, bottom, -0.009, radius, radius],
            [0, 1.73, -0.009, radius, radius],
            [0, 1.78, -0.009, 0.081, 0.08],
            [0, 1.79, -0.009, 0.028, 0.029],
        ],
    )


def scarf(tail, face=False):
    pieces = [crown(HAT), oval(HEAD, HAT, 0, 1.635, -0.066, 0.12, 0.13, 0.068)]
    for side in [-1, 1]:
        pieces.append(oval(HEAD, HAT, 0.101 * side, 1.63, -0.003, 0.04, 0.116, 0.09))
    pieces += [
        rings(
            CHEST,
            HAT,
            [
                [0, 1.43, -0.002, 0.153, 0.121],
                [0, 1.49, -0.004, 0.12, 0.105],
                [0, 1.56, -0.008, 0.096, 0.087],
            ],
        )
    ]
    if tail:
        pieces.append(oval(CHEST, HAT, 0.079, 1.35, 0.084, 0.071, 0.154, 0.049))
    if face:
        pieces += [
            rings(
                HEAD,
                HAT,
                [
                    [0, 1.46, 0.044, 0.097, 0.095],
                    [0, 1.54, 0.038, 0.107, 0.107],
                    [0, 1.635, 0.038, 0.115, 0.111],
                ],
            )
        ]
    return pieces


kit["hat/hijabwrap"] = scarf(True)
kit["hat/sporthijab"] = scarf(False)
kit["hat/niqab"] = scarf(True, True)
kit["hat/patka"] = [
    crown(HAT, 1.657),
    oval(HEAD, HAT, 0, 1.787, 0.038, 0.056, 0.047, 0.057),
]
kit["hat/kippah"] = [oval(HEAD, HAT, 0, 1.771, -0.043, 0.086, 0.035, 0.088)]
kit["hat/headscarf"] = [
    crown(HAT),
    oval(HEAD, HAT, 0, 1.674, -0.118, 0.042, 0.03, 0.031),
    oval(HEAD, HAT, 0.023, 1.62, -0.12, 0.025, 0.06, 0.018),
]
kit["hat/gradcap"] = [
    band(HEAD, HAT, 0, 1.699, -0.009, 0.122, 0.122, 0.079),
    band(HEAD, HAT, 0, 1.78, -0.009, 0.205, 0.205, 0.014, 4),
    oval(HEAD, "badge", -0.15, 1.74, 0.03, 0.007, 0.052, 0.007),
]
kit["hair/afro"] = [oval(HEAD, HAIR, 0, 1.729, -0.025, 0.165, 0.135, 0.15)]
for i in range(12):
    a = i * math.tau / 12
    kit["hair/afro"].append(
        oval(
            HEAD,
            HAIR,
            0.133 * math.cos(a),
            1.737,
            -0.023 + 0.122 * math.sin(a),
            0.035,
            0.052,
            0.034,
        )
    )
for cut, width, count in [("boxbraids", 0.012, 13), ("twists", 0.015, 11)]:
    parts = []
    for i in range(count):
        a = math.pi * (0.83 + 1.34 * i / (count - 1))
        x, z = 0.113 * math.cos(a), -0.015 + 0.107 * math.sin(a)
        rows = [
            [
                x + 0.003 * math.cos(j * 2),
                1.43 + j * 0.039,
                z + 0.003 * math.sin(j * 2),
                width * (0.55 + 0.06 * j),
                width,
            ]
            for j in range(8)
        ]
        parts.append(rings(HEAD, HAIR, rows, 4 if cut == "boxbraids" else 6))
    kit["hair/" + cut] = parts
kit["hair/cornrows"] = []
for i in range(-3, 4):
    x = i * 0.028
    crown_y = 1.783 - abs(i) * 0.008
    for j in range(6):
        a = -1.60 + j * 0.54
        kit["hair/cornrows"].append(
            oval(
                HEAD,
                HAIR,
                x,
                1.693 + (crown_y - 1.693) * math.cos(a),
                -0.009 + 0.099 * math.sin(a),
                0.012,
                0.021,
                0.035,
            )
        )
kit["hair/waves"] = [
    band(HEAD, HAIR, 0, y, -0.012, r, r * 0.94, 0.004)
    for y, r in [(1.707, 0.117), (1.728, 0.112), (1.748, 0.102), (1.764, 0.081)]
]
kit["hair/topknot"] = [oval(HEAD, HAIR, 0, 1.798, -0.039, 0.06, 0.057, 0.055)]
kit["hair/taper"] = [oval(HEAD, HAIR, 0, 1.747, -0.007, 0.111, 0.056, 0.10)]
kit["hair/undercut"] = [oval(HEAD, HAIR, -0.026, 1.757, 0.001, 0.094, 0.06, 0.101)]
kit["hair/pixie"] = [
    oval(HEAD, HAIR, -0.031, 1.731, 0.05, 0.085, 0.053, 0.072),
    oval(HEAD, HAIR, 0.084, 1.687, 0.012, 0.021, 0.042, 0.049),
]
kit["facialHair/chevron"] = [
    oval(HEAD, HAIR, x, 1.605 - abs(x) * 0.1, 0.108, 0.022, 0.009, 0.008)
    for x in [-0.021, 0, 0.021]
]
kit["facialHair/pencil"] = [
    oval(HEAD, HAIR, x, 1.601, 0.106, 0.019, 0.0035, 0.007) for x in [-0.018, 0.018]
]
kit["facialHair/fullbeard"] = [
    rings(
        HEAD,
        HAIR,
        [
            [0, 1.477, 0.043, 0.035, 0.047],
            [0, 1.524, 0.028, 0.082, 0.079],
            [0, 1.57, 0.009, 0.11, 0.10],
            [0, 1.619, 0.002, 0.111, 0.102],
        ],
    )
]


# Long garments share a continuous skirt mesh with left/right leg influences.
# The renderer interpolates the hip, thigh and knee weights along each panel.
def drape(slot, hem, width, depth, split=False):
    return ["drape", slot, hem, width, depth, split]


def collar(slot):
    return band(CHEST, slot, 0, 1.481, 0.002, 0.077, 0.069, 0.038)


kit["top/kurta"] = [drape(TOP, 0.66, 0.20, 0.128, True), collar(TRIM)]
kit["top/kameez"] = [
    drape(TOP, 0.59, 0.211, 0.134, True),
    oval(CHEST, TRIM, 0, 1.425, 0.108, 0.026, 0.061, 0.013),
]
kit["top/aodai"] = [
    drape(TOP, 0.255, 0.218, 0.134, True),
    collar(TOP),
    oval(CHEST, TRIM, 0.061, 1.429, 0.10, 0.012, 0.06, 0.009),
]
kit["top/thobe"] = [
    drape(TOP, 0.159, 0.222, 0.15),
    collar(TOP),
    oval(CHEST, TRIM, 0, 1.397, 0.116, 0.01, 0.08, 0.008),
]
kit["top/gown"] = [drape(TOP, 0.234, 0.241, 0.152), collar(TRIM)]
for side in [-1, 1]:
    arm = "mixamorig_LeftForeArm" if side == 1 else "mixamorig_RightForeArm"
    kit["top/gown"].append(
        rings(
            arm,
            TOP,
            [
                [side * 0.209, 0.907, 0, 0.077, 0.08],
                [side * 0.209, 1.09, 0, 0.068, 0.068],
                [side * 0.209, 1.162, 0, 0.059, 0.06],
            ],
        )
    )
kit["top/sari"] = [
    drape(TOP, 0.149, 0.224, 0.153),
    rings(
        CHEST,
        "hat",
        [
            [0.103, 0.952, 0.087, 0.067, 0.034],
            [0.043, 1.145, 0.111, 0.065, 0.032],
            [-0.038, 1.308, 0.112, 0.068, 0.031],
            [-0.13, 1.45, 0.072, 0.059, 0.056],
            [-0.13, 1.487, 0, 0.058, 0.071],
        ],
    ),
    oval(CHEST, "hat", -0.119, 1.277, -0.094, 0.064, 0.211, 0.04),
]
kit["top/jeogori"] = [
    band(CHEST, TRIM, 0, 1.278, 0, 0.181, 0.126, 0.032),
    oval(CHEST, TRIM, 0.073, 1.331, 0.114, 0.03, 0.069, 0.013),
]
kit["top/dashiki"] = [
    drape(TOP, 0.805, 0.204, 0.128),
    oval(CHEST, "hat", 0, 1.402, 0.106, 0.07, 0.079, 0.014),
    oval(CHEST, TRIM, 0, 1.412, 0.115, 0.043, 0.063, 0.01),
]
kit["top/blazer"] = [
    rings(
        CHEST,
        "white",
        [
            [0, 1.18, 0.116, 0.009, 0.008],
            [0, 1.38, 0.115, 0.051, 0.012],
            [0, 1.477, 0.091, 0.062, 0.021],
        ],
    )
]
kit["top/polo"] = [
    collar(TRIM),
    oval(CHEST, TRIM, 0, 1.428, 0.113, 0.012, 0.045, 0.007),
]
kit["bottom/chima"] = [
    drape("pants", 0.148, 0.292, 0.172),
    band(CHEST, "pants", 0, 1.25, 0, 0.178, 0.126, 0.048),
    rings(
        CHEST,
        "pants",
        [
            [0, 0.925, 0, 0.208, 0.143],
            [0, 1.178, 0, 0.181, 0.129],
            [0, 1.268, 0, 0.178, 0.126],
        ],
    ),
]
for cut in ["wide", "salwar"]:
    parts = []
    for side in [-1, 1]:
        joint_side = "mixamorig_Left" if side == 1 else "mixamorig_Right"
        x = side * 0.094
        parts.append(
            rings(
                joint_side + "UpLeg",
                "pants",
                [
                    [x, 0.502, 0, 0.081, 0.084],
                    [x, 0.72, 0, 0.094, 0.099],
                    [x, 0.927, 0, 0.091, 0.099],
                ],
                10,
            )
        )
        hem = 0.05 if cut == "salwar" else 0.075
        parts.append(
            rings(
                joint_side + "Leg",
                "pants",
                [
                    [x, 0.117, -0.005, hem, hem],
                    [x, 0.235, -0.008, 0.083, 0.084],
                    [x, 0.376, -0.014, 0.089, 0.091],
                    [x, 0.52, 0, 0.079, 0.082],
                ],
                10,
            )
        )
    kit["bottom/" + cut] = parts

kit["bag/tote"] = [
    oval(CHEST, "bag", 0.235, 0.953, -0.048, 0.059, 0.155, 0.124),
    oval(CHEST, "bag", 0.182, 1.256, -0.044, 0.015, 0.208, 0.092),
]
kit["audio/headphones"] = [oval(HEAD, "dark", 0, 1.775, -0.017, 0.138, 0.029, 0.026)]
for side in [-1, 1]:
    kit["audio/headphones"] += [
        oval(HEAD, "dark", side * 0.123, 1.71, -0.013, 0.017, 0.076, 0.023),
        oval(HEAD, "hat", side * 0.133, 1.647, -0.004, 0.025, 0.048, 0.041),
    ]
    kit.setdefault("audio/earbuds", []).append(
        oval(HEAD, "white", side * 0.121, 1.642, 0.008, 0.013, 0.017, 0.013)
    )
    kit.setdefault("hearing/pair", []).append(
        oval(HEAD, "hat", side * 0.123, 1.646, -0.021, 0.012, 0.028, 0.014)
    )
    kit.setdefault("earring/studs", []).append(
        oval(HEAD, "badge", side * 0.122, 1.618, 0.004, 0.007, 0.007, 0.007)
    )
kit["nose/nosering"] = [
    ["hoop", HEAD, "badge", -0.015, 1.617, 0.123, 0.007, 0.009, 0.002]
]
kit["forehead/bindi"] = [oval(HEAD, "hat", 0, 1.682, 0.102, 0.006, 0.006, 0.003)]
kit["gloves/mittens"] = []
for side, joint in [(-1, "mixamorig_RightHand"), (1, "mixamorig_LeftHand")]:
    x = side * 0.209
    kit["gloves/mittens"].extend(
        [
            oval(joint, "hat", x, 0.877, 0.009, 0.047, 0.069, 0.043),
            oval(joint, "hat", x - side * 0.034, 0.889, 0.028, 0.019, 0.030, 0.018),
            band(joint, "hat", x, 0.927, 0.003, 0.047, 0.047, 0.014),
        ]
    )
kit["wrist/watch"] = [
    band("mixamorig_LeftForeArm", "dark", 0.209, 0.928, 0.003, 0.044, 0.045, 0.019, 8),
    oval("mixamorig_LeftForeArm", "badge", 0.249, 0.938, 0.005, 0.008, 0.016, 0.016),
]
kit["wrist/bangle"] = [
    band("mixamorig_LeftForeArm", "badge", 0.209, 0.93, 0.003, 0.044, 0.044, 0.01, 8)
]
kit["neckwear/keffiyeh"] = [
    rings(
        CHEST,
        "white",
        [
            [0, 1.312, 0.109, 0.015, 0.028],
            [0, 1.418, 0.055, 0.135, 0.093],
            [0, 1.502, 0, 0.113, 0.106],
        ],
    ),
    band(CHEST, "dark", 0, 1.458, 0.026, 0.126, 0.108, 0.012),
]
# Four 16px swatches in a single-channel atlas. Keep the geometry and textile
# pixels in one post-title request; the GPU sampler is shared by both LODs.
atlas = bytearray()
for y in range(16):
    for motif in range(4):
        for x in range(16):
            if motif == 0:
                ink = 142 if y in (3, 4, 5) else 255
            elif motif == 1:
                ink = 255 - (65 if x % 8 < 3 else 0) - (55 if y % 8 < 3 else 0)
            elif motif == 2:
                radius = abs(x - 8) + abs(y - 8)
                ink = 125 if radius in (4, 5, 9, 10) else 255
            else:
                ink = 90 if (x + y) % 8 < 2 or (x - y) % 8 < 2 else 248
            atlas.append(ink)
kit["rig"] = "mixamo22-four-weights"
kit["fabric"] = base64.b64encode(atlas).decode()
# Pleats and the lower border are part of the draped textile and inherit
# the same weights as the skirt. The diagonal shoulder end stays on the torso.
kit["top/sari"].append(["border", "hat", 0.15, 0.224, 0.153, False])
dest = ROOT / "assets/wardrobe/pieces.json"
dest.parent.mkdir(parents=True, exist_ok=True)
dest.write_text(json.dumps(kit, separators=(",", ":"), ensure_ascii=False) + "\n")
# Verify the entire kit before replacing a privacy placeholder, including after an interrupted update.
digest = hashlib.sha256(dest.read_bytes()).hexdigest()
(ROOT / "scripts/wardrobe/kit_digest.gd").write_text(
    f'extends RefCounted\n# Generated by tools/wardrobe/make_pieces.py\nconst SHA256 := "{digest}"\n'
)
