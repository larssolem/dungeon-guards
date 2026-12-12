"""Move Blender's embedded location PNGs to shared glTF image URIs."""
import json
import struct


def share_textures(path):
    data = path.read_bytes()
    magic, version, size, length, kind = struct.unpack_from("<4sIII4s", data)
    if (magic, version, size, kind) != (b"glTF", 2, len(data), b"JSON"):
        raise ValueError(path)
    scene = json.loads(data[20:20 + length])
    binary = data[28 + length:]
    removed = set()
    for image in scene["images"]:
        if "uri" in image:
            continue
        if image["mimeType"] != "image/png":
            raise ValueError(image)
        index = image.pop("bufferView")
        removed.add(index)
        view = scene["bufferViews"][index]
        start = view.get("byteOffset", 0)
        png = binary[start:start + view["byteLength"]]
        target = path.with_name(image["name"] + ".png")
        if target.exists() and target.read_bytes() != png:
            raise ValueError(f"Different images share the name {target}")
        if not target.exists():
            target.write_bytes(png)
        image["uri"] = target.name
    if not removed:
        return

    # Blender emits a single buffer and ordinary, non-sparse mesh accessors.
    views, packed, mapping = [], bytearray(), {}
    for i, view in enumerate(scene["bufferViews"]):
        if i in removed:
            continue
        start = view.get("byteOffset", 0)
        view["byteOffset"] = len(packed)
        packed.extend(binary[start:start + view["byteLength"]])
        packed.extend(bytes(-len(packed) % 4))
        mapping[i] = len(views)
        views.append(view)
    for accessor in scene["accessors"]:
        accessor["bufferView"] = mapping[accessor["bufferView"]]
    scene["bufferViews"] = views
    scene["buffers"][0]["byteLength"] = len(packed)
    meta = json.dumps(scene, separators=(",", ":")).encode()
    meta += b" " * (-len(meta) % 4)
    header = struct.pack("<4sIII4s", magic, version, 28 + len(meta) + len(packed), len(meta), kind)
    path.write_bytes(header + meta + struct.pack("<I4s", len(packed), b"BIN\0") + packed)
