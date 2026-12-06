"""Read the character team's adapted Blender cuts in bind space for artist editing and skinning."""

from array import array
from pathlib import Path
from struct import unpack_from
from types import SimpleNamespace
import zlib


def levels(path: Path):
    data = zlib.decompress(path.read_bytes()[4:])
    cursor = 0
    result = []
    for _ in range(2):
        n, count = unpack_from("<II", data, cursor)
        cursor += 8
        coordinates = array("f")
        coordinates.frombytes(data[cursor : cursor + 12 * n])
        points = list(zip(coordinates[::3], coordinates[1::3], coordinates[2::3]))
        cursor += 12 * n
        normals = array("f")
        normals.frombytes(data[cursor : cursor + 12 * n])
        # Generated hair keeps its authored normals (soft coil masses, two-sided cards).
        normals = list(zip(normals[::3], normals[1::3], normals[2::3]))
        cursor += 12 * n
        codes = data[cursor : cursor + 4 * n]
        channels = list(zip(codes[::4], codes[1::4], codes[2::4], codes[3::4]))
        cursor += 24 * n  # Dye and fit channels plus the original four joint influences.
        indices = array("I")
        indices.frombytes(data[cursor : cursor + 4 * count])
        cursor += 4 * count
        faces = list(zip(indices[2::3], indices[1::3], indices[::3]))
        result.append(SimpleNamespace(points=points, codes=channels, faces=faces, normals=normals))
    if cursor != len(data):
        raise ValueError(f"Unexpected data in {path}")
    return result
