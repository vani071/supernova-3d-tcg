# Supernova — 3D Celestial Tactical Trading Card Game (v1.1 Balanced)

A 3D 1v1 competitive Trading Card Game built with **Three.js / WebGL** based on the **Supernova Game Design Document (GDD v1.1)** — see [`GDD.md`](./GDD.md).

## Quick Start on Your Laptop

### Option 1: Zero-Install Single File (Instant Play)
Simply double-click **`supernova-laptop.html`** (or **`index.html`**) to open it directly in Chrome, Safari, Edge, or Firefox.

### Option 2: Run with the Local Node.js Server (Web Version)
```bash
git clone https://github.com/vani071/supernova-3d-tcg.git
cd supernova-3d-tcg
npm start
```
*(You can also run `npm run serve` or `node server.js`, then open `http://localhost:8080` in your browser.)*

### Option 3: Open & Play in Godot 4 (Recommended for Desktop/Mobile + No-GPU Laptops)
The full game has been converted to a native **Godot 4 (GL Compatibility)** project inside [`godot/`](./godot/) — optimized to run smoothly on laptops without a dedicated GPU!

1. Download **Godot 4.3+** (Standard edition, free & open-source, ~100 MB) from [godotengine.org](https://godotengine.org/download/).
2. Open Godot → click **Import** → select **`supernova-3d-tcg/godot/project.godot`** → **Import & Edit**.
3. Press **`F5`** (Play) to launch the 3D Cosmic Arena!
4. Any PBR maps or `.glb` models generated via `scripts/generate_3d_assets.py` are **automatically mirrored** into `godot/assets/` and loaded onto 3D cards at runtime.


---

## Core GDD v1.1 Features Implemented

- **7,000 Starting Life Points & Dual Win Conditions:** Win by reducing your opponent's LP to `0` or via **Deck-Out** (`0` cards remaining in their 40-card Main Deck when required to draw).
- **Damage-Trigger Momentum Draw (New in v1.1):** Whenever a player takes LP damage (`> 0`) inflicted by an opponent's card attack or damage-inflicting effect (and LP remains `> 0`), the damaged player immediately draws **1 card** for each separate attack or damage effect! *(Self-paid LP costs do not trigger it; Deck-Out applies if at `0` cards.)*
- **Staggered 2-Turn Day / Night Cycle & Global Surges:** Flips every 2 turns (`Day → Day → Night → Night`) so both players act in every phase. During **Day**, all Attack-type cards gain **+200 ATK**; during **Night**, all Defense-type cards gain **+200 DEF**.
- **Turn 1 Protection:** The starting player opens with 5 cards (skips Turn 1 Draw Phase) and cannot enter Battle Phase on Turn 1.
- **Level 0–3 Sacrifice Summoning & Next-Turn Cooldown:**
  - **Level 0:** No sacrifice required.
  - **Level 1:** Sacrifice `1 × Level 0` card summoned on a previous turn.
  - **Level 2:** Sacrifice `2 × Level 1` cards summoned on a previous turn.
  - **Level 3 (including Partner Card):** Sacrifice **`2 × Level 2`** cards summoned on a previous turn.
  - Cards cannot be sacrificed on the same turn they are summoned (with card-specific exceptions for *SN-13 Chronos Gear-Wall*, *SN-24 Temporal Hourglass*, and *SN-33 Eclipse Kitsune*).
- **50% Horizontal Counter-Damage Cap:** When an attacker's ATK is lower than a Horizontal Defense target's DEF, the attacking player takes `50%` of `(Target DEF − Attacker ATK)` (rounded up) as counter-damage (which also triggers Damage-Trigger Draw!).
- **Per-Type Summon Limit & Unified 5-Slot 3D Field:** Up to **1 Attack**, **1 Defense**, and **1 Support** summon per turn across 5 unified field slots. Support Hand-Trigger effects have no activation limit.
- **Mythic Creature Partner Cards & Full 38-Card Illustrated Catalog:**
  - Includes 3 Mythic Creature Partners with custom 3D battlefield auras: **`SN-31 Sol-Phoenix`**, **`SN-32 Astral Leviathan`**, and **`SN-33 Eclipse Kitsune`**, plus `SN-01`–`SN-30` and `SN-P1`–`SN-P5`.
  - **Starter Deck A:** *Solar Recursion* (`17 ATK / 11 DEF / 12 SUP`, 40 cards)
  - **Starter Deck B:** *Lunar Eclipse Control* (`11 ATK / 17 DEF / 12 SUP`, 40 cards)

---

## Zero-GPU 3D Models & PBR Textures Pipeline (Gemini + Open Source)

Generate higher-detail **PBR maps** (Normal, Roughness, Emissive) and **3D `.glb` miniatures** from 2D card art on a laptop **without a dedicated GPU**:

- **Gemini API (`GEMINI_API_KEY`):** Analyzes each card's 2D artwork and outputs clean 3D silhouette/material specs & scale metadata.
- **CPU-Only PBR Generator (Pillow):** Synthesizes Normal, Roughness, and Emissive maps locally in ~2–3 seconds per card (no GPU or CUDA required). Pre-generated maps for `SN-31`, `SN-32`, and `SN-33` are included in [`assets/pbr/`](./assets/pbr/).
- **Free Cloud Open-Source 2D → 3D (Hugging Face Spaces):** Offloads `.glb` mesh generation to open-source **Hunyuan3D-2** (`tencent/Hunyuan3D-2`) or **TRELLIS** (`JeffreyXiang/TRELLIS`) via `gradio_client` (zero local GPU required).
- **WebGL Auto-Loader:** [`src/scene3d.js`](./src/scene3d.js) reads [`assets/models/manifest.json`](./assets/models/manifest.json) to automatically apply PBR maps to cards and float/animate generated `.glb` models above cards via `GLTFLoader` + `DRACOLoader`.

### Windows PowerShell Setup & Usage

1. **Install Python dependencies (lightweight, CPU-only):**
   ```powershell
   pip install -r scripts/requirements-3d.txt
   ```

2. **Generate PBR textures locally (100% offline, no API key needed):**
   ```powershell
   # Generate PBR maps for the 3 Mythic Partner cards
   python scripts/generate_3d_assets.py --cards SN-31,SN-32,SN-33 --mode pbr

   # Or generate PBR maps for all 38 cards
   python scripts/generate_3d_assets.py --cards all --mode pbr
   ```

3. **Generate Gemini-guided PBR + 3D `.glb` models (Free Cloud GPU):**
   ```powershell
   $env:GEMINI_API_KEY="your-gemini-api-key"

   # Uses Hunyuan3D-2 by default; --optimize compresses meshes with Draco + 512px WebP for smooth integrated-GPU playback
   python scripts/generate_3d_assets.py --cards SN-31,SN-32,SN-33 --mode all --optimize
   ```

   **Useful options:**
   - Switch 3D backend to Microsoft TRELLIS: `--space trellis`
   - Avoid free-tier Hugging Face queue limits with a free HF token: `--hf-token hf_xxx`
   - Skip Gemini vision analysis (run open-source 3D directly): `--skip-gemini`
   - Optional Draco/WebP optimizer prerequisite (Node.js): `npm install -g @gltf-transform/cli`

