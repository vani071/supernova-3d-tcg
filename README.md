# Supernova — 3D Celestial Tactical Trading Card Game

A 3D 1v1 competitive Trading Card Game built with **Three.js / WebGL** based on the **Supernova Game Design Document (GDD)**.

## Quick Start on Your Laptop

### Option 1: Zero-Install Single File (Instant Play)
Simply double-click **`supernova-laptop.html`** (or **`index.html`**) to open it directly in Chrome, Safari, Edge, or Firefox.

### Option 2: Run with a Local Development Server
```bash
git clone https://github.com/vani071/supernova-3d-tcg.git
cd supernova-3d-tcg
npm install
npx serve .
```
Or with Python:
```bash
python3 -m http.server 8080
```
Then open `http://localhost:8080` in your browser.

---

## Core GDD Features Implemented

- **7,000 Starting Life Points & Dual Win Conditions:** Win by reducing your opponent's LP to `0` or via **Deck-Out** (`0` cards remaining in their 40-card Main Deck when required to draw).
- **Pre-Game Partner Card Reveal & Coin Flip:** Both players reveal their chosen **Level 3 Partner Card** face-up in the Partner Zone before Turn 1. The coin toss winner chooses whether Turn 1 starts in **Day** or **Night** phase and chooses turn order.
- **Turn-by-Turn Day / Night Cycle:** Alternates automatically between **Day** and **Night** at the start of every turn, shifting 3D arena lighting, celestial bodies, and active card effect boxes.
- **Level 0–3 Sacrifice Summoning & Next-Turn Cooldown:**
  - **Level 0:** No sacrifice required.
  - **Level 1:** Sacrifice `1 × Level 0` card summoned on a previous turn.
  - **Level 2:** Sacrifice `2 × Level 1` cards summoned on a previous turn.
  - **Level 3 (including Partner Card):** Sacrifice `3 × Level 2` cards summoned on a previous turn.
  - Cards cannot be sacrificed on the same turn they are summoned (with card-specific exceptions for *SN-13 Chronos Gear-Wall* and *SN-24 Temporal Hourglass*).
- **Per-Type Summon Limit & Unified 5-Slot 3D Field:** Up to **1 Attack**, **1 Defense**, and **1 Support** summon per turn across 5 unified field slots. Support Hand-Trigger effects have no activation limit.
- **Vertical (Attack) vs. Horizontal (Defense) 3D Battle Positions:** Full Section 7 combat resolution and LP damage calculation, plus Partner Zone return upon Partner Card destruction.
- **Complete 35-Card Catalog & 2 Pre-Constructed 40-Card Starter Decks:**
  - **Starter Deck A:** *Solar Recursion* (Partner: `SN-10 Apocalypse Nova Dragon`)
  - **Starter Deck B:** *Lunar Eclipse Control* (Partner: `SN-20 Aethelgard, Eternal Bastion`)
