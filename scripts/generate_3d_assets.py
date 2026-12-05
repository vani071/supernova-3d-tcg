#!/usr/bin/env python3
"""
Supernova 3D — Zero-Local-GPU Open-Source 3D & PBR Texture Pipeline
===================================================================
Integrates your GEMINI_API_KEY with free open-source cloud 3D models
(Tencent Hunyuan3D-2 / Microsoft TRELLIS via Hugging Face Gradio API)
and fast CPU PBR texture map synthesis (Normal, Roughness, Emissive).

Designed for laptops WITHOUT a dedicated GPU.

Quick Start (Windows PowerShell):
  pip install -r scripts/requirements-3d.txt
  $env:GEMINI_API_KEY="your-gemini-api-key"
  python scripts/generate_3d_assets.py --cards SN-31,SN-32,SN-33 --mode all

Offline CPU PBR Textures Only (no API key needed):
  python scripts/generate_3d_assets.py --cards SN-31,SN-32,SN-33 --mode pbr
"""

import argparse
import json
import math
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageFilter

REPO_ROOT = Path(__file__).resolve().parent.parent
ASSETS_DIR = REPO_ROOT / "assets"
PBR_DIR = ASSETS_DIR / "pbr"
REF_DIR = ASSETS_DIR / "turnarounds"
MODELS_DIR = ASSETS_DIR / "models"
CARDS_JS = REPO_ROOT / "src" / "cards.js"

HF_SPACES = {
    "hunyuan": "tencent/Hunyuan3D-2",
    "trellis": "JeffreyXiang/TRELLIS",
}


def parse_card_catalog(cards_js_path: Path) -> dict:
    """Parse card ID, name, type, level, and artUrl from src/cards.js without needing Node."""
    text = cards_js_path.read_text(encoding="utf-8")
    catalog = {}
    pattern = re.compile(
        r"'(SN-[A-Z0-9]+)'\s*:\s*\{(?P<body>[^}]+)\}",
        re.MULTILINE,
    )
    for m in pattern.finditer(text):
        cid = m.group(1)
        body = m.group("body")

        def extract_str(field: str, default: str = "") -> str:
            fm = re.search(rf"{field}\s*:\s*'([^']*)'", body)
            return fm.group(1) if fm else default

        def extract_int(field: str, default: int = 0) -> int:
            fm = re.search(rf"{field}\s*:\s*(\d+)", body)
            return int(fm.group(1)) if fm else default

        art_rel = extract_str("artUrl")
        catalog[cid] = {
            "id": cid,
            "name": extract_str("name", cid),
            "type": extract_str("type", "Attack"),
            "level": extract_int("level", 0),
            "mythicCreature": extract_str("mythicCreature", ""),
            "artUrl": art_rel,
        }
    return catalog


def resolve_card_image(card: dict) -> Path | None:
    """Find the local raster image (JPG/PNG) for a card in assets/."""
    art_rel = card.get("artUrl", "")
    if art_rel:
        cand = (REPO_ROOT / art_rel.lstrip("./")).resolve()
        if cand.exists() and cand.suffix.lower() in {".jpg", ".jpeg", ".png", ".webp"}:
            return cand
    slug = card["id"].lower().replace("-", "")
    for ext in (".jpg", ".png", ".webp"):
        cand = ASSETS_DIR / f"card_{slug}{ext}"
        if cand.exists():
            return cand
    return None


def generate_cpu_pbr_maps(card_id: str, src_image: Path, strength: float = 2.6) -> dict:
    """
    Generate Three.js PBR Normal, Roughness, and Emissive maps on CPU using pure Pillow (<1 sec/card).
    Saves PNG maps into assets/pbr/.
    """
    PBR_DIR.mkdir(parents=True, exist_ok=True)
    img = Image.open(src_image).convert("RGB")
    w, h = img.size
    target_w = 512
    target_h = max(64, int(round(h * (target_w / w))))
    img = img.resize((target_w, target_h), Image.LANCZOS)

    # Grayscale height field smoothed slightly to avoid JPEG block artifacts
    lum_img = img.convert("L").filter(ImageFilter.GaussianBlur(radius=0.8))
    lum_bytes = lum_img.tobytes()
    rgb_bytes = img.tobytes()

    # 1. Tangent-space Normal Map via Sobel X/Y
    normal_out = bytearray(target_w * target_h * 3)
    inv255 = 1.0 / 255.0
    for y in range(target_h):
        ym = (y - 1) if y > 0 else 0
        yp = (y + 1) if y < target_h - 1 else target_h - 1
        row_m = ym * target_w
        row_c = y * target_w
        row_p = yp * target_w
        for x in range(target_w):
            xm = (x - 1) if x > 0 else 0
            xp = (x + 1) if x < target_w - 1 else target_w - 1
            tl = lum_bytes[row_m + xm] * inv255
            tc = lum_bytes[row_m + x] * inv255
            tr = lum_bytes[row_m + xp] * inv255
            ml = lum_bytes[row_c + xm] * inv255
            mr = lum_bytes[row_c + xp] * inv255
            bl = lum_bytes[row_p + xm] * inv255
            bc = lum_bytes[row_p + x] * inv255
            br = lum_bytes[row_p + xp] * inv255

            gx = (tr + 2.0 * mr + br) - (tl + 2.0 * ml + bl)
            gy = (bl + 2.0 * bc + br) - (tl + 2.0 * tc + tr)
            nx = -gx * strength
            ny = -gy * strength
            nz = 1.0
            inv_len = 1.0 / math.sqrt(nx * nx + ny * ny + nz * nz)
            idx = (row_c + x) * 3
            normal_out[idx] = int(max(0, min(255, round((nx * inv_len * 0.5 + 0.5) * 255))))
            normal_out[idx + 1] = int(max(0, min(255, round((ny * inv_len * 0.5 + 0.5) * 255))))
            normal_out[idx + 2] = int(max(0, min(255, round((nz * inv_len * 0.5 + 0.5) * 255))))

    normal_path = PBR_DIR / f"{card_id}_normal.png"
    Image.frombytes("RGB", (target_w, target_h), bytes(normal_out)).save(normal_path, optimize=True)

    # 2. Roughness Map: bright metallic/crystal areas glossier (darker), shadows rougher (brighter)
    rough_img = lum_img.point(lambda v: int(max(46, min(235, round((0.88 - 0.58 * (v / 255.0)) * 255)))))
    roughness_path = PBR_DIR / f"{card_id}_roughness.png"
    rough_img.save(roughness_path, optimize=True)

    # 3. Emissive Glow Map: isolate glowing eyes, runes, solar fire & arcane energy
    emissive_out = bytearray(target_w * target_h * 3)
    for i in range(target_w * target_h):
        lv = lum_bytes[i] * inv255
        if lv > 0.62:
            m = ((lv - 0.62) / 0.38) ** 1.5
            bi = i * 3
            emissive_out[bi] = int(rgb_bytes[bi] * m)
            emissive_out[bi + 1] = int(rgb_bytes[bi + 1] * m)
            emissive_out[bi + 2] = int(rgb_bytes[bi + 2] * m)

    emissive_path = PBR_DIR / f"{card_id}_emissive.png"
    Image.frombytes("RGB", (target_w, target_h), bytes(emissive_out)).save(emissive_path, optimize=True)

    return {
        "normalMap": f"./assets/pbr/{normal_path.name}",
        "roughnessMap": f"./assets/pbr/{roughness_path.name}",
        "emissiveMap": f"./assets/pbr/{emissive_path.name}",
    }


def gemini_prepare_3d_reference(card: dict, src_image: Path, api_key: str) -> tuple[Path, dict]:
    """
    Use Gemini API (via GEMINI_API_KEY) to:
      1. Generate a clean material & scale JSON spec for Three.js.
      2. Generate an isolated, neutral-gray studio 3D concept turnaround image
         that gives Hunyuan3D-2 / TRELLIS much cleaner geometry.
    """
    from google import genai
    from google.genai import types

    client = genai.Client(api_key=api_key)
    REF_DIR.mkdir(parents=True, exist_ok=True)
    pil_src = Image.open(src_image).convert("RGB")

    # 1. Material & 3D staging metadata via fast Gemini Flash
    spec_prompt = (
        f"You are a 3D Technical Artist for a Three.js celestial trading card game.\n"
        f"Card: {card['name']} ({card['id']}, Level {card['level']} {card['type']}).\n"
        f"Analyze the attached card illustration and return ONLY valid JSON with keys:\n"
        f'  "subject_summary": concise 1-sentence 3D sculpt description (no background),\n'
        f'  "emissive_hex": hex color string like "#fbbf24" for glowing parts,\n'
        f'  "metalness": float 0.0-1.0,\n'
        f'  "roughness": float 0.1-0.9,\n'
        f'  "hover_height": float 0.25-0.75,\n'
        f'  "target_scale": float 1.1-1.6\n'
    )
    material_spec = {
        "subject_summary": card["name"],
        "emissive_hex": "#fbbf24" if card["type"] == "Attack" else ("#38bdf8" if card["type"] == "Defense" else "#34d399"),
        "metalness": 0.45,
        "roughness": 0.38,
        "hover_height": 0.42,
        "target_scale": 1.35,
    }
    try:
        resp = client.models.generate_content(
            model="gemini-2.5-flash",
            contents=[spec_prompt, pil_src],
            config=types.GenerateContentConfig(response_mime_type="application/json"),
        )
        if resp.text:
            parsed = json.loads(resp.text)
            material_spec.update(parsed)
    except Exception as exc:
        print(f"  [Gemini spec fallback] {exc}")

    # 2. Clean studio-isolated 3D reference image via Gemini Image model
    ref_path = REF_DIR / f"{card['id']}_studio_ref.png"
    iso_prompt = (
        f"Transform the main creature/subject from this card illustration ({card['name']}) into a "
        f"full-body 3D game character sculpt render, centered front 3/4 view, standing/hovering in a clean "
        f"readable silhouette on a solid flat neutral light-gray studio background (#d8d8d8). "
        f"Remove all background scenery, fire clouds, fog, frames, and text. "
        f"Even soft studio lighting, sharp sculptural details, ready for 3D mesh reconstruction."
    )
    try:
        img_resp = client.models.generate_content(
            model="gemini-2.5-flash-image",
            contents=[iso_prompt, pil_src],
            config=types.GenerateContentConfig(response_modalities=["IMAGE"]),
        )
        saved_image = False
        for cand in getattr(img_resp, "candidates", []) or []:
            for part in getattr(cand.content, "parts", []) or []:
                inline = getattr(part, "inline_data", None)
                if inline and getattr(inline, "data", None):
                    ref_path.write_bytes(inline.data)
                    saved_image = True
                    break
            if saved_image:
                break
        if saved_image:
            print(f"  [Gemini] Saved clean 3D studio reference -> {ref_path.relative_to(REPO_ROOT)}")
            return ref_path, material_spec
    except Exception as exc:
        print(f"  [Gemini image step skipped, using original card art] {exc}")

    return src_image, material_spec


def generate_glb_via_hf_space(
    card_id: str,
    ref_image: Path,
    space_key: str = "hunyuan",
    hf_token: str | None = None,
) -> Path | None:
    """
    Send the clean 2D reference image to a free open-source Hugging Face Space
    (Tencent Hunyuan3D-2 or Microsoft TRELLIS) via gradio_client and save .glb.
    """
    from gradio_client import Client, handle_file

    MODELS_DIR.mkdir(parents=True, exist_ok=True)
    space_id = HF_SPACES.get(space_key, space_key)
    print(f"  [HF Cloud GPU] Connecting to open-source space '{space_id}'...")
    client = Client(space_id, hf_token=hf_token or os.getenv("HF_TOKEN") or None)

    out_glb = MODELS_DIR / f"{card_id}.glb"
    raw_result = None

    if space_key == "hunyuan":
        # Hunyuan3D-2 Gradio endpoint (generates textured GLB mesh)
        try:
            raw_result = client.predict(
                caption="",
                image=handle_file(str(ref_image)),
                mv_image_front=None,
                mv_image_back=None,
                mv_image_left=None,
                mv_image_right=None,
                steps=25,
                guidance_scale=5.0,
                seed=1234,
                octree_resolution=256,
                check_box_rembg=True,
                num_chunks=8000,
                randomize_seed=False,
                api_name="/generation_all",
            )
        except Exception:
            # Fallback to shape-only endpoint if texture quota is busy
            raw_result = client.predict(
                caption="",
                image=handle_file(str(ref_image)),
                steps=25,
                guidance_scale=5.0,
                seed=1234,
                octree_resolution=256,
                check_box_rembg=True,
                api_name="/shape_generation",
            )
    else:
        # Microsoft TRELLIS Space
        client.predict(api_name="/start_session")
        raw_result = client.predict(
            image=handle_file(str(ref_image)),
            seed=1234,
            ss_guidance_strength=7.5,
            ss_sampling_steps=12,
            slat_guidance_strength=3.0,
            slat_sampling_steps=12,
            api_name="/image_to_3d",
        )
        raw_result = client.predict(
            mesh_simplify=0.92,
            texture_size=512,
            api_name="/extract_glb",
        )

    # Extract .glb file path from Gradio tuple/dict/string response
    glb_src = find_glb_in_result(raw_result)
    if not glb_src or not Path(glb_src).exists():
        print(f"  [Warning] Could not locate .glb in Space response: {raw_result}")
        return None

    shutil.copy2(glb_src, out_glb)
    print(f"  [3D Mesh] Saved {out_glb.relative_to(REPO_ROOT)} ({out_glb.stat().st_size // 1024} KB)")
    return out_glb


def find_glb_in_result(obj) -> str | None:
    if isinstance(obj, str) and obj.lower().endswith((".glb", ".gltf")):
        return obj
    if isinstance(obj, dict):
        for k in ("value", "path", "name"):
            v = obj.get(k)
            found = find_glb_in_result(v)
            if found:
                return found
        for v in obj.values():
            found = find_glb_in_result(v)
            if found:
                return found
    if isinstance(obj, (list, tuple)):
        for item in obj:
            found = find_glb_in_result(item)
            if found:
                return found
    return None


def optimize_glb_for_integrated_gpu(glb_path: Path) -> None:
    """Compress .glb using MIT-licensed @gltf-transform/cli (Draco + 512px WebP) if npx is available."""
    npx = shutil.which("npx")
    if not npx:
        print("  [Optimize] npx not found; skipping Draco/WebP compression.")
        return
    tmp_out = glb_path.with_suffix(".opt.glb")
    cmd = [
        npx,
        "--yes",
        "@gltf-transform/cli",
        "optimize",
        str(glb_path),
        str(tmp_out),
        "--compress",
        "draco",
        "--texture-compress",
        "webp",
        "--texture-size",
        "512",
    ]
    print("  [Optimize] Compressing mesh (Draco + 512px WebP) for integrated GPU...")
    res = subprocess.run(cmd, capture_output=True, text=True)
    if res.returncode == 0 and tmp_out.exists():
        before_kb = glb_path.stat().st_size // 1024
        tmp_out.replace(glb_path)
        after_kb = glb_path.stat().st_size // 1024
        print(f"  [Optimize] Shrunk {glb_path.name}: {before_kb} KB -> {after_kb} KB")
    else:
        if tmp_out.exists():
            tmp_out.unlink()
        print(f"  [Optimize skipped] {res.stderr.strip()[:200]}")


def load_manifest() -> dict:
    manifest_path = MODELS_DIR / "manifest.json"
    if manifest_path.exists():
        return json.loads(manifest_path.read_text(encoding="utf-8"))
    return {"models": {}, "pbr": {}}


def save_manifest(manifest: dict) -> None:
    MODELS_DIR.mkdir(parents=True, exist_ok=True)
    manifest_path = MODELS_DIR / "manifest.json"
    manifest_path.write_text(json.dumps(manifest, indent=2), encoding="utf-8")

    # Automatically mirror generated PBR textures, .glb models & res:// manifest into Godot 4 project
    godot_dir = REPO_ROOT / "godot"
    if godot_dir.exists():
        g_pbr_dir = godot_dir / "assets" / "pbr"
        g_models_dir = godot_dir / "assets" / "models"
        g_pbr_dir.mkdir(parents=True, exist_ok=True)
        g_models_dir.mkdir(parents=True, exist_ok=True)
        for png in PBR_DIR.glob("*.png"):
            shutil.copy2(png, g_pbr_dir / png.name)
        for glb in MODELS_DIR.glob("*.glb"):
            shutil.copy2(glb, g_models_dir / glb.name)
        godot_manifest = {"models": {}, "pbr": {}}
        for cid, m in manifest.get("models", {}).items():
            url = m.get("modelUrl", "")
            godot_manifest["models"][cid] = {
                **m,
                "modelPath": ("res://" + url.lstrip("./")) if url else "",
            }
        for cid, p in manifest.get("pbr", {}).items():
            godot_manifest["pbr"][cid] = {
                k: ("res://" + v.lstrip("./")) if isinstance(v, str) and v else ""
                for k, v in p.items()
            }
        (g_models_dir / "manifest.json").write_text(json.dumps(godot_manifest, indent=2), encoding="utf-8")
        print("  [Godot Sync] Mirrored PBR/GLB assets & manifest -> godot/assets/models/manifest.json")


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Supernova 3D Zero-GPU Open-Source 3D & PBR Pipeline (Gemini + Hunyuan3D-2/TRELLIS)"
    )
    parser.add_argument(
        "--cards",
        default="SN-31,SN-32,SN-33",
        help="Comma-separated card IDs (e.g. SN-31,SN-32,SN-33) or 'all' (default: Mythic Partners)",
    )
    parser.add_argument(
        "--mode",
        choices=["pbr", "3d", "all"],
        default="all",
        help="pbr = CPU Normal/Roughness/Emissive maps only; 3d = GLB models; all = both",
    )
    parser.add_argument(
        "--space",
        choices=["hunyuan", "trellis"],
        default="hunyuan",
        help="Open-source Hugging Face Space for 2D->3D generation (default: hunyuan)",
    )
    parser.add_argument("--skip-gemini", action="store_true", help="Skip Gemini reference cleanup step")
    parser.add_argument("--optimize", action="store_true", help="Run @gltf-transform/cli Draco+WebP optimization")
    parser.add_argument("--hf-token", default=None, help="Optional free Hugging Face token for higher ZeroGPU quota")
    args = parser.parse_args()

    catalog = parse_card_catalog(CARDS_JS)
    if args.cards.strip().lower() == "all":
        selected_ids = list(catalog.keys())
    else:
        selected_ids = [c.strip().upper() for c in args.cards.split(",") if c.strip()]

    api_key = os.getenv("GEMINI_API_KEY", "").strip()
    if args.mode in ("3d", "all") and not args.skip_gemini and not api_key:
        print("Note: GEMINI_API_KEY is not set. Set $env:GEMINI_API_KEY='...' to enable Gemini turnaround cleanup,")
        print("      or pass --skip-gemini to send raw card artwork directly to the open-source 3D Space.")

    manifest = load_manifest()

    for cid in selected_ids:
        card = catalog.get(cid)
        if not card:
            print(f"[Skip] Unknown card ID: {cid}")
            continue
        src_img = resolve_card_image(card)
        if not src_img:
            print(f"[Skip] {cid} ({card['name']}): SVG artwork — generate a raster PNG/JPG first for 3D/PBR.")
            continue

        print(f"\n=== Processing {cid} · {card['name']} ({src_img.name}) ===")

        # 1. CPU PBR Texture Maps
        if args.mode in ("pbr", "all"):
            pbr_info = generate_cpu_pbr_maps(cid, src_img)
            manifest["pbr"][cid] = pbr_info
            print(f"  [PBR CPU] Generated normal, roughness, and emissive maps in assets/pbr/")

        # 2. Gemini Cleanup + Free Cloud Open-Source 3D Mesh (.glb)
        if args.mode in ("3d", "all"):
            ref_img = src_img
            mat_spec = {}
            if api_key and not args.skip_gemini:
                ref_img, mat_spec = gemini_prepare_3d_reference(card, src_img, api_key)
            try:
                glb_path = generate_glb_via_hf_space(cid, ref_img, space_key=args.space, hf_token=args.hf_token)
                if glb_path:
                    if args.optimize:
                        optimize_glb_for_integrated_gpu(glb_path)
                    manifest["models"][cid] = {
                        "modelUrl": f"./assets/models/{glb_path.name}",
                        "space": HF_SPACES[args.space],
                        **mat_spec,
                    }
            except Exception as exc:
                print(f"  [3D Error for {cid}] {exc}")
                print("  Tip: If Hugging Face ZeroGPU daily free quota is busy, pass --hf-token <free_hf_token> or --space trellis.")

    save_manifest(manifest)
    print(f"\nDone! Manifest updated -> {(MODELS_DIR / 'manifest.json').relative_to(REPO_ROOT)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
