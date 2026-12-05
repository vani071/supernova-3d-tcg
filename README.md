# Supernova — 3D Celestial Tactical Trading Card Game (v1.1 Balanced)

A 3D 1v1 competitive Trading Card Game built with **Three.js / WebGL** based on the **Supernova Game Design Document (GDD v1.1)** — see [`GDD.md`](./GDD.md).

## Quick Start on Your Laptop

### Option 1: Zero-Install Single File (Instant Play)
Simply double-click **`supernova-laptop.html`** (or **`index.html`**) to open it directly in Chrome, Safari, Edge, or Firefox.

### Option 2: Run with the Local Node.js Server
```bash
git clone https://github.com/vani071/supernova-3d-tcg.git
cd supernova-3d-tcg
npm start
```
*(You can also run `npm run serve` or `node server.js`, then open `http://localhost:8080` in your browser.)*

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
