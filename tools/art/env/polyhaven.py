"""Small Poly Haven client: download CC0 assets by id into a cache folder.

Used by the env build scripts. Poly Haven's API (https://api.polyhaven.com) is public; every asset is CC0.
"""
import json
import os
import urllib.request

CACHE = os.environ.get("PH_CACHE", os.path.join(os.path.dirname(os.path.abspath(__file__)), ".cache"))

_op = urllib.request.build_opener()
_op.addheaders = [("User-Agent", "asset-fetch/1.0")]


def _get(url: str) -> bytes:
    with _op.open(url) as r:
        return r.read()


def files(asset: str) -> dict:
    return json.loads(_get(f"https://api.polyhaven.com/files/{asset}"))


def fetch(url: str) -> str:
    """Download a URL into the cache (once) and return the local path."""
    rel = url.split("/ph-assets/")[-1]
    path = os.path.join(CACHE, rel)
    if not os.path.exists(path):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        data = _get(url)
        with open(path, "wb") as f:
            f.write(data)
    return path


def texture(asset: str, kind: str, res: str = "1k", fmt: str = "jpg") -> str:
    """kind: Diffuse, nor_gl, Rough, Displacement, AO, arm"""
    return fetch(files(asset)[kind][res][fmt]["url"])


def hdri(asset: str, res: str = "2k", fmt: str = "hdr") -> str:
    return fetch(files(asset)["hdri"][res][fmt]["url"])


def gltf(asset: str, res: str = "1k") -> str:
    """Download a model's glTF with its .bin and textures; return the .gltf path."""
    g = files(asset)["gltf"][res]["gltf"]
    main = fetch(g["url"])
    base = os.path.dirname(main)
    for rel, v in g.get("include", {}).items():
        p = fetch(v["url"])
        want = os.path.join(base, rel)
        if os.path.abspath(p) != os.path.abspath(want):
            os.makedirs(os.path.dirname(want), exist_ok=True)
            if not os.path.exists(want):
                os.link(p, want) if hasattr(os, "link") else None
    return main
