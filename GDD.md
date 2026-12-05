# Supernova — Game Design Document (GDD v1.1 Balanced Edition)

## 1. Game Overview

* **Project Title:** Supernova
* **Genre:** Strategic Collectible / Trading Card Game (CCG / TCG)
* **Players:** 2 Players (1v1 Competitive)
* **Core Hook:** Every card features dual-state mechanics governed by a dynamic Day/Night cycle that shifts across rounds. Players adapt their board strategy, card timing, comeback Damage-Draw momentum, and deck management as the battlefield shifts between Day and Night.

---

## 2. Core Rules & Win Conditions

* **Starting Life Points (LP):** Each player starts with **7,000 Life Points**.
* **Victory Conditions:** A player wins the match when their opponent meets either defeat condition:
  1. **Life Point Depletion:** The opponent's Life Points are reduced to `0` or below.
  2. **Deck-Out:** The opponent has `0` cards remaining in their deck when required to draw (including Turn Draw Phase, card effects, or Damage-Trigger Draw).
* **Pre-Game Setup & Coin Flip:** Before Turn 1 begins, each player reveals ("shows") their chosen Level 3 **Partner Card** face-up in the Partner Zone. A coin flip determines who goes first, and the coin flip winner chooses whether the match begins in **Day** or **Night** phase and decides turn order.
* **Turn 1 Protection:**
  * **No Turn 1 Draw for Player 1:** Player 1 opens with 5 cards and skips the Draw Phase on Turn 1. Player 2 draws to 6 cards on Turn 2.
  * **No Turn 1 Battle Phase:** Player 1 cannot declare attacks on Turn 1; combat begins starting on Turn 2.
* **Damage-Trigger Momentum Draw (New v1.1 Rule):**
  * Whenever a player takes **Life Point damage (> 0) inflicted by an opponent's card**—whether from an opponent's **battle attack** (Direct Attack, ATK vs. ATK, ATK vs. DEF breach), an opponent's **Horizontal Defense counter-damage**, or an opponent's **card-effect / burn damage**—the damaged player immediately **draws 1 card** for **each separate attack or damage-inflicting effect instance**.
  * *Exceptions:* Self-paid LP activation costs (e.g., SN-19 paying 500 LP or SN-28 paying 800 LP) do not trigger Damage Draw. If a player's LP reaches `0`, the match ends immediately prior to drawing. If a player's deck is at `0` cards when a Damage Draw triggers, they lose immediately by Deck-Out.

---

## 3. The Day / Night Cycle Mechanic (v1.1 Staggered Cadence)

* **2-Turn Round Alternation (`Day → Day → Night → Night`):** To ensure both players experience both celestial states on their own active turns, the global field state flips **every 2 turns (once per full round)**:
  * Example (starting in Day): `Turn 1 (P1): Day → Turn 2 (P2): Day → Turn 3 (P1): Night → Turn 4 (P2): Night → Turn 5 (P1): Day`.
* **Global Celestial Surges:**
  * **Day Solar Surge:** All Attack-type cards on the field gain **`+200 ATK`** while Day is active.
  * **Night Lunar Fortification:** All Defense-type cards on the field gain **`+200 DEF`** while Night is active.
* **Dual-State Card Text:** Every card possesses two distinct effect boxes:
  * **Day Effect:** Active only while the field state is Day.
  * **Night Effect:** Active only while the field state is Night.

---

## 4. Card Anatomy & Card Types

Every card in Supernova contains:
* **Card Name & Card Level (Level 0–3):** Indicates tier and sacrifice requirement.
* **Card Type:** Attack, Defense, or Support.
* **Combat Stats:** Attack Points (ATK) and Defense Points (DEF).
* **Dual Effect Box:** Day Description and Night Description (plus optional Hand Trigger Effect for Support cards).

| Card Type | Stat Distribution | Primary Battlefield Role | Effect Focus |
| :--- | :--- | :--- | :--- |
| **Attack** | High ATK / Low DEF | Primary damage dealers and board clearers | Offensive triggers, burn damage, combat buffs, Day Solar Surge (`+200 ATK`) |
| **Defense** | Low ATK / High DEF | Frontline protectors and Life Point shields | Damage mitigation, taunt/redirect, counter-damage, Night Lunar Fortification (`+200 DEF`) |
| **Support** | Balanced or Low ATK / DEF | Utility engines and tactical enablers | Multi-layered Day/Night effects, Underworld recursion, cycle manipulation, hand triggers |

* **Per-Type Summon Limit & Support Activation:** Each card type (**Attack**, **Defense**, and **Support**) can only be **summoned once per turn** onto the field (up to 1 Attack, 1 Defense, and 1 Support summon per turn across Main Phase 1 and Main Phase 2 combined). There is **no maximum limit** to Support effect activations per turn.
* **Support Persistence & Hand Triggers:** Summoned Support cards occupy one of the 5 unified field slots as persistent units with ATK/DEF. Hand-triggered Support effects activate directly from the hand without occupying a field slot or consuming your once-per-turn Support summon.

---

## 5. Card Leveling & Summoning Mechanism (v1.1 Tuned Curve)

* **Core Leveling Rules:**
  * Cards range from **Level 0** to a maximum of **Level 3**.
  * **Type-Agnostic Sacrifices:** Sacrificed cards may be of any type (Attack, Defense, or Support)—only the required Level matters.
  * **Next-Turn Sacrifice Cooldown:** A card **cannot be sacrificed on the same turn it is summoned** onto the field (eligible starting on the controlling player's next turn, unless bypassed by specific card effects such as `SN-13`, `SN-24`, or `SN-33`).

| Card Level | Sacrifice Requirement | Eligible Sacrifice Types | Deployment Rule |
| :--- | :--- | :--- | :--- |
| **Level 0** | None (`0` cards) | N/A | Immediate deployment (eligible as sacrifice next turn) |
| **Level 1** | `1 × Level 0` card | Any | Sacrifice 1 Level 0 card summoned on a previous turn |
| **Level 2** | `2 × Level 1` cards | Any | Sacrifice 2 Level 1 cards summoned on a previous turn |
| **Level 3 / Partner** | **`2 × Level 2` cards** *(v1.1 Balanced)* | Any | Sacrifice 2 Level 2 cards summoned on a previous turn (Max Level) |

* **Unified 5-Slot Field Capacity:** Each player controls a maximum of **5 cards simultaneously** across 5 unified slots shared by Attack, Defense, and Support units.

### Partner Card Mechanic
* **Partner Card Designation & Pre-Game Reveal:** Before Turn 1, each player selects **1 Level 3 Partner-Eligible card** (including the 3 Mythic Creature Partners `SN-31`, `SN-32`, `SN-33`) kept face-up in the dedicated **Partner Zone** outside the 40–50 card main deck.
* **Summoning Requirements:** Sacrifice **`2 × Level 2`** cards summoned on a previous turn during Main Phase 1 or Main Phase 2 (respecting the 5-slot limit and once-per-type-per-turn summon limit).
* **Destruction & Return to Partner Zone:** When destroyed in battle or by a card effect, a Partner Card is **never sent to the Underworld Zone**—it returns face-up to its owner's Partner Zone and may be re-summoned later.

---

## 6. Deck Construction Rules

* **Main Deck Size:** 40–50 cards (plus 1 separate Level 3 Partner Card in the Partner Zone).
* **Copy Cap:** Maximum **3 copies** per card name.
* **Type Balance Guideline:** Because players can summon 1 Attack, 1 Defense, and 1 Support per turn, balanced decks target roughly `11–17` Attack, `11–17` Defense, and `12` Support cards.

---

## 7. Combat, Battle Positions & Damage-Draw Resolution

* **Attack Position (Vertical):** Can declare attacks during Battle Phase; uses **ATK**.
* **Defense Position (Horizontal):** Cannot declare attacks (except `SN-20` at Night); uses **DEF**.
* **Underworld Zone:** Destroyed regular cards move immediately to their owner's Underworld Zone (Partner Cards return to the Partner Zone).

| Matchup & Orientation | Stat Comparison | Card Outcome | Life Point (LP) Reduction | Damage-Trigger Draw |
| :--- | :--- | :--- | :--- | :--- |
| **Attack (Vertical) vs. Attack (Vertical)** | `Attacker ATK > Target ATK` | Target destroyed | Defending player loses `(Attacker ATK - Target ATK)` | Defending player draws **1 card** |
| **Attack (Vertical) vs. Attack (Vertical)** | `Attacker ATK = Target ATK` | Both destroyed | `0` LP damage | None |
| **Attack (Vertical) vs. Attack (Vertical)** | `Attacker ATK < Target ATK` | Attacker destroyed | Attacking player loses `(Target ATK - Attacker ATK)` | Attacking player draws **1 card** |
| **Attack (Vertical) vs. Defense (Horizontal)** | `Attacker ATK > Target DEF` | Target destroyed | Defending player loses `(Attacker ATK - Target DEF)` | Defending player draws **1 card** |
| **Attack (Vertical) vs. Defense (Horizontal)** | `Attacker ATK = Target DEF` | Neither destroyed | `0` LP damage | None |
| **Attack (Vertical) vs. Defense (Horizontal)** | `Attacker ATK < Target DEF` | Target survives | Attacking player loses **`50%` of `(Target DEF - Attacker ATK)`** *(v1.1 Balanced)* | Attacking player draws **1 card** |
| **Direct Attack (Empty Opponent Field)** | Opponent controls `0` cards | Direct strike | Defending player loses Attacker's full `ATK` | Defending player draws **1 card** |
| **Opponent Card Burn / Effect Damage** | Opponent effect deals `> 0` LP damage | Per card text | Damaged player loses stated LP | Damaged player draws **1 card** per damage effect instance |

---

## 8. Turn Structure

1. **Cycle & Start Phase:** Every 2 turns (start of each new round), the global field state flips (`Day ↔ Night`). Trigger Start of Turn / On Cycle Shift effects.
2. **Draw Phase:** The active player draws 1 card *(Skipped by Player 1 on Turn 1)*. If 0 cards remain when required to draw, that player loses immediately.
3. **Main Phase 1:** Deploy Level 0–3 cards (max 1 Attack, 1 Defense, 1 Support per turn; 5-slot cap; next-turn sacrifice cooldown), switch positions of previously summoned cards once per turn, and activate any number of on-field or hand-triggered Support/Day/Night effects.
4. **Battle Phase:** *(Skipped on Turn 1)*. Declare attacks with Vertical cards against opponent field cards or directly. Resolve LP damage and trigger **1 card Damage Draw** for each damaging attack/effect.
5. **Main Phase 2:** Summon remaining unused card types for the turn, switch positions of cards that did not attack or switch in Main Phase 1, and activate remaining effects.
6. **End Phase:** Resolve End of Turn triggers, clear temporary cycle shifts, and pass the turn.

---

## 9. Sample Prototype Cards (`SN-P1` – `SN-P5`)

* **SN-P1 | Solar Flare Vanguard** — LV2 Attack | `2,400 ATK / 600 DEF`
  * **Day:** `+600 ATK` during battle. On battle kill, deal `500` burn damage (triggers opponent Damage Draw).
  * **Night:** Cannot direct attack. Once per turn, discard 1 card to destroy 1 Defense-type card.
* **SN-P2 | Eclipse Bastion Golem** — LV1 Defense | `500 ATK / 2,600 DEF`
  * **Day:** Opponent Attack-type cards must target this card first if able.
  * **Night:** `+400 DEF`. Whenever this card survives an attack, draw 1 card.
* **SN-P3 | Twilight Astrolabe** — LV0 Support | `800 ATK / 1,000 DEF`
  * **Day:** Once per turn, draw 1 card, then place 1 card from hand on bottom of deck. Friendly Attack cards gain `+300 ATK`.
  * **Night:** Once per turn, negate 1 opponent card's Night Effect until End Phase. Friendly Defense cards cannot be destroyed by card effects.
* **SN-P4 | Celestial Prism** — LV0 Support | `600 ATK / 1,200 DEF`
  * **Hand Trigger:** Discard to Underworld; draw 1 card, and if Night, 1 friendly card gains `+400 ATK / +400 DEF`.
  * **Day (Field):** Once per turn, switch 1 friendly card's battle position.
  * **Night (Field):** Friendly Support cards gain `+500 DEF`.
* **SN-P5 | Supernova Archon (Partner-Eligible)** — LV3 Attack (`2 × LV2`) | `3,500 ATK / 2,000 DEF`
  * **Day:** Gains `+500 ATK` per Attack card in your Underworld. Once per turn, destroy 1 opponent card.
  * **Night:** Immune to opponent Support effects. On battle damage, banish top 2 cards of opponent's deck.

---

## 10. Complete Starter Set & Mythic Partner Card Catalog (`SN-01` – `SN-33`)

### Attack-Type Variants (`SN-01` – `SN-10`)
* **SN-01 | Dawnblade Scout** — LV0 Attack | `1,400 ATK / 300 DEF` — **Day:** On summon, look at top 2 deck cards; add 1 LV1 to hand, bottom the other. **Night:** May direct attack if opponent only controls Horizontal cards.
* **SN-02 | Emberfang Ravager** — LV0 Attack | `1,500 ATK / 200 DEF` — **Day:** `+300 ATK` vs. Horizontal cards. **Night:** On battle destruction, switch 1 opponent card's position.
* **SN-03 | Duskstalker Assassin** — LV0 Attack | `1,300 ATK / 400 DEF` — **Day:** Cannot be targeted for attacks while you control a Defense card. **Night:** `+400 ATK`; once per turn, banish 1 card from opponent Underworld to deal `300` burn damage.
* **SN-04 | Graveflare Striker** — LV0 Attack | `1,200 ATK / 500 DEF` — **Day:** Once per turn, discard 1 card to recover 1 LV0 from Underworld. **Night:** `+200 ATK` per card in your Underworld (max `+800`).
* **SN-05 | Helion Lancer** — LV1 Attack | `2,100 ATK / 500 DEF` — **Day:** On destroying a Horizontal card in battle, deal `600` bonus burn damage. **Night:** Once per turn, switch to Horizontal Defense at end of Battle Phase.
* **SN-06 | Umbral Soulreaper** — LV1 Attack | `2,000 ATK / 600 DEF` — **Day:** On summon, recover 1 Attack card from Underworld. **Night:** On battle kill, mill top 2 cards of opponent's deck.
* **SN-07 | Solar Berserker** — LV1 Attack | `2,300 ATK / 400 DEF` — **Day:** `+400 ATK` during Battle Phase; must attack if able. **Night:** Negates Day Effect; once per turn, sacrifice 1 eligible ally to destroy 1 opponent Vertical card.
* **SN-08 | Corona Dreadknight** — LV2 Attack | `2,700 ATK / 800 DEF` — **Day:** Once per turn, switch 1 opponent Horizontal card to Vertical (`-500 ATK`). **Night:** On destruction, revive 1 LV1 card from Underworld in Vertical Position.
* **SN-09 | Voidrift Executioner** — LV2 Attack | `2,600 ATK / 900 DEF` — **Day:** Once per turn, banish 2 Underworld cards to destroy 1 Support card. **Night:** `+400 ATK`; opponent cannot use hand triggers during your Battle Phase.
* **SN-10 | Apocalypse Nova Dragon (Partner-Eligible)** — LV3 Attack (`2 × LV2`) | `3,600 ATK / 1,600 DEF` *(v1.1 Tuned)* — **Day:** On summon, destroy up to **2** opponent cards with `DEF < 1,800`. Once per turn, revive 1 LV1/LV2 Attack card from Underworld. **Night:** Once per turn, shift global state to Day until End Phase. On battle damage in Night, banish top **2** cards of opponent's deck.

### Defense-Type Variants (`SN-11` – `SN-20`)
* **SN-11 | Sunstone Sentinel** — LV0 Defense | `300 ATK / 1,600 DEF` — **Day:** `+300 DEF`; while Horizontal, opponent cannot attack other LV0 cards. **Night:** On battle destruction, gain `500` LP.
* **SN-12 | Nocturne Gargoyle** — LV0 Defense | `400 ATK / 1,500 DEF` — **Day:** Auto-shifts to Horizontal at End Phase. **Night:** `+500 DEF`; cannot be destroyed by opponent card effects while Horizontal.
* **SN-13 | Chronos Gear-Wall** — LV0 Defense | `200 ATK / 1,700 DEF` — **Day:** Once per turn, bottom 1 Underworld card to gain `+300 DEF`. **Night:** May be sacrificed same turn summoned for a Defense summon.
* **SN-14 | Mirror-Shard Guardian** — LV0 Defense | `500 ATK / 1,400 DEF` — **Day:** Attack-type attackers lose `300 ATK` when attacking this card. **Night:** When sacrificed for a LV1 summon, draw 1 card.
* **SN-15 | Obsidian Aegis Knight** — LV1 Defense | `600 ATK / 2,400 DEF` — **Day:** All opponent attacks must target this card while Horizontal. **Night:** Once per turn, banish 1 Defense card from Underworld to survive battle destruction.
* **SN-16 | Sanctum Warden** — LV1 Defense | `700 ATK / 2,200 DEF` — **Day:** On summon, recover 1 LV0 Defense card from Underworld. **Night:** Friendly Support cards gain `+600 DEF` and targeting immunity.
* **SN-17 | Lunar Ironclad** — LV1 Defense | `500 ATK / 2,500 DEF` — **Day:** `+200 DEF` per open slot on your field. **Night:** When an attacker takes counter-damage against this Horizontal card, inflict `+400` bonus burn damage.
* **SN-18 | Celestial Citadel** — LV2 Defense | `800 ATK / 3,100 DEF` — **Day:** Once per turn, revive 1 Underworld card in Horizontal Defense (effects negated 1 turn). **Night:** Friendly Horizontal cards cannot be forced Vertical by opponent effects.
* **SN-19 | Eclipse Dread-Wall** — LV2 Defense | `900 ATK / 2,900 DEF` — **Day:** Once per turn, pay `500` LP to negate 1 opponent Support card. **Night:** `+500 DEF`; at opponent Battle Phase start, switch 1 opponent Vertical card to Horizontal.
* **SN-20 | Aethelgard, Eternal Bastion (Partner-Eligible)** — LV3 Defense (`2 × LV2`) | `1,500 ATK / 3,500 DEF` *(v1.1 Tuned)* — **Day:** Friendly cards cannot be destroyed by card effects. Once per turn, gain `400` LP per friendly field card. **Night:** May attack while Horizontal using its DEF as ATK (dealing **50% battle damage**). On battle kill, recover 1 card from Underworld.

### Support-Type Variants (`SN-21` – `SN-30`)
* **SN-21 | Soul-Lantern Shepherd** — LV0 Support | `600 ATK / 900 DEF` — **Hand Trigger:** Discard to recover 1 LV0/LV1 from Underworld. **Day:** Gain `400` LP on Underworld recovery. **Night:** Once per turn, revive 1 LV0 in Horizontal Defense.
* **SN-22 | Equinox Pendulum** — LV0 Support | `700 ATK / 800 DEF` — **Hand Trigger:** Discard to shift Day ↔ Night until End Phase. **Day:** Friendly Attack cards `+200 ATK`. **Night:** Friendly Defense cards `+200 DEF`.
* **SN-23 | Astral Scribe** — LV0 Support | `500 ATK / 1,000 DEF` — **Day:** Once per turn, draw 1 then discard 1. **Night:** Once per turn, mill 1 of opponent's top 3 deck cards.
* **SN-24 | Temporal Hourglass** — LV0 Support | `600 ATK / 800 DEF` — **Hand Trigger:** Discard to switch 1 friendly card's position. **Day:** Target 1 LV0 summoned this turn to bypass sacrifice cooldown. **Night:** Opponent LV1–2 effects require +1 card in Underworld.
* **SN-25 | Starlight Alchemist** — LV0 Support | `800 ATK / 700 DEF` — **Day:** Shuffle up to 3 Underworld cards into deck & gain `300` LP. **Night:** Sacrifice self (if eligible) to tutor 1 LV2 card from deck.
* **SN-26 | Twilight Oracle** — LV1 Support | `1,200 ATK / 1,500 DEF` — **Day/Night:** Once per turn, shift 1 face-up card's personal cycle alignment until End Phase.
* **SN-27 | Rift-Weaver Conduit** — LV1 Support | `1,300 ATK / 1,400 DEF` — **Day:** Draw 1 card whenever you perform a Sacrifice Summon. **Night:** Once per turn, recover 1 LV1 from Underworld & opponent discards 1 random card.
* **SN-28 | Necropolis Bell-Ringer** — LV2 Support | `1,700 ATK / 2,000 DEF` — **Day:** Pay `800` LP to revive 1 LV1/LV2 from Underworld. **Night:** Opponent cannot recover cards from their Underworld.
* **SN-29 | Celestial Pact-Keeper** — LV2 Support | `1,800 ATK / 1,900 DEF` — **Day:** While Partner is in Partner Zone, `+600 ATK` and +1 Support summon/turn. **Night:** Target 1 LV2 you control; it counts as `2 × LV2` sacrifices for your Partner Card.
* **SN-30 | Chronovore, Architect of Eclipse (Partner-Eligible)** — LV3 Support (`2 × LV2`) | `2,400 ATK / 2,700 DEF` *(v1.1 Tuned)* — **Day:** Chronovore + 1 other friendly field card have BOTH Day and Night Effects active simultaneously; once per turn, recover **1** card from Underworld. **Night:** Negate opponent Night Effects; once per turn, mill top **2** cards of opponent deck.

### Mythic Creature Partner Cards (`SN-31` – `SN-33` — New Mythic Edition)
* **SN-31 | Sol-Phoenix, Sovereign of Ash & Dawn (Mythic Phoenix · Partner-Eligible)** — LV3 Attack (`2 × LV2`) | `3,400 ATK / 1,900 DEF`
  * **Day:** Once per turn, deal **`500`** Solar Burn damage to opponent LP (triggers opponent Damage Draw) and grant all friendly Attack-type cards `+300 ATK` until End Phase. If destroyed during Day, revive 1 **Level 1** card from your Underworld Zone.
  * **Night:** Gains `+400 ATK` per card in your Underworld Zone (max **`+800 ATK`**). On battle kill, return 1 LV0 or LV1 card from your Underworld Zone to hand.
* **SN-32 | Astral Leviathan, Abyssal Serpent (Mythic Leviathan · Partner-Eligible)** — LV3 Defense (`2 × LV2`) | `1,800 ATK / 3,500 DEF`
  * **Day:** Opponent Attack-type cards lose `400 ATK` during battle. Once per turn, switch **1** opponent Vertical (Attack) card to Horizontal (Defense) Position.
  * **Night:** Whenever an opponent card attacks this Horizontal card and takes counter-damage, send the top **2** cards of opponent's deck to their Underworld. Once per turn, draw 1 card and gain `400` LP.
* **SN-33 | Eclipse Kitsune, Nine-Tailed Weaver (Mythic Kitsune · Partner-Eligible)** — LV3 Support (`2 × LV2`) | `2,500 ATK / 2,600 DEF`
  * **Day:** Friendly Support-type cards gain `+500 ATK`. Once per turn, summon 1 **Level 0** card from your Underworld Zone onto an open slot (may be sacrificed this turn, bypassing cooldown).
  * **Night:** Once per turn, switch the global Day/Night cycle until End Phase and banish the top **1** card of opponent's deck.

---

## 11. Pre-Constructed 40-Card Starter Decks (v1.1 Balanced Ratios)

### Starter Deck A: Solar Recursion (`17 Attack / 11 Defense / 12 Support`)
* **Partner Zone (1 Card):** `SN-31 | Sol-Phoenix, Sovereign of Ash & Dawn` (LV3 Mythic Attack)
* **Main Deck (40 Cards):**
  * **Level 0 (18):** 3× SN-01, 2× SN-02, 2× SN-04, 3× SN-11, 3× SN-14, 3× SN-21, 2× SN-22
  * **Level 1 (12):** 2× SN-05, 2× SN-06, 2× SN-07, 3× SN-15, 3× SN-27
  * **Level 2 (8):** 2× SN-08, 1× SN-09, 2× SN-18, 3× SN-28
  * **Level 3 (2):** 1× SN-10, 1× SN-30

### Starter Deck B: Lunar Eclipse Control (`11 Attack / 17 Defense / 12 Support`)
* **Partner Zone (1 Card):** `SN-32 | Astral Leviathan, Abyssal Serpent` (LV3 Mythic Defense)
* **Main Deck (40 Cards):**
  * **Level 0 (18):** 3× SN-03, 2× SN-04, 3× SN-12, 3× SN-13, 2× SN-14, 3× SN-23, 2× SN-24
  * **Level 1 (12):** 2× SN-06, 2× SN-05, 2× SN-16, 2× SN-17, 2× SN-15, 2× SN-26
  * **Level 2 (8):** 2× SN-09, 2× SN-18, 1× SN-19, 3× SN-29
  * **Level 3 (2):** 2× SN-30
