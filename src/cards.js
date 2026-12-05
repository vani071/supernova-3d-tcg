// Supernova GDD Complete 35-Card Catalog (SN-01..SN-30 Starter Set + 5 Section 9 Prototypes)
export const CARD_CATALOG = {
  'SN-01': {
    id: 'SN-01', artUrl: './assets/card_sn01.jpg', name: 'Dawnblade Scout', level: 0, type: 'Attack', atk: 1400, def: 300,
    dayText: 'When summoned, look at top 2 cards of your deck; add 1 Level 1 card to your hand and place the other on the bottom of your deck.',
    nightText: 'This card can attack your opponent directly if they only control cards in Horizontal (Defense) Position.'
  },
  'SN-02': {
    id: 'SN-02', artUrl: './assets/card_sn02.jpg', name: 'Emberfang Ravager', level: 0, type: 'Attack', atk: 1500, def: 200,
    dayText: 'Gains +300 ATK when attacking a Horizontal (Defense) Position card.',
    nightText: 'When destroyed and sent to Underworld Zone, switch 1 opponent field card between Vertical and Horizontal Position.'
  },
  'SN-03': {
    id: 'SN-03', artUrl: './assets/card_sn03.jpg', name: 'Duskstalker Assassin', level: 0, type: 'Attack', atk: 1300, def: 400,
    dayText: 'Cannot be targeted for attacks while you control a Defense-type card on the field.',
    nightText: 'Gains +400 ATK. Once per turn, banish 1 card from opponent Underworld Zone to deal 300 burn damage to their LP.',
    hasNightActive: true
  },
  'SN-04': {
    id: 'SN-04', artUrl: './assets/card_sn04.jpg', name: 'Graveflare Striker', level: 0, type: 'Attack', atk: 1200, def: 500,
    dayText: 'Once per turn, discard 1 card from your hand to return 1 Level 0 card from your Underworld Zone to your hand.',
    nightText: 'Gains +200 ATK for each card in your Underworld Zone (max +800 ATK).',
    hasDayActive: true
  },
  'SN-05': {
    id: 'SN-05', artUrl: './assets/card_sn05.jpg', name: 'Helion Lancer', level: 1, type: 'Attack', atk: 2100, def: 500,
    dayText: 'When this card destroys an opponent Horizontal (Defense) Position card in battle, inflict 600 bonus burn damage.',
    nightText: 'Once per turn, you may switch this card from Vertical (Attack) to Horizontal (Defense) Position (even after attacking).',
    hasNightActive: true
  },
  'SN-06': {
    id: 'SN-06', artUrl: './assets/card_sn06.jpg', name: 'Umbral Soulreaper', level: 1, type: 'Attack', atk: 2000, def: 600,
    dayText: 'When summoned, return 1 Attack-type card from your Underworld Zone to your hand.',
    nightText: 'Whenever this card destroys an opponent card in battle, send the top 2 cards of opponent deck to their Underworld Zone.'
  },
  'SN-07': {
    id: 'SN-07', artUrl: './assets/card_sn07.jpg', name: 'Solar Berserker', level: 1, type: 'Attack', atk: 2300, def: 400,
    dayText: 'Gains +400 ATK during your Battle Phase, but must attack if able.',
    nightText: 'Negates Day Effect. Once per turn, sacrifice 1 other friendly card (summoned on a previous turn) to destroy 1 opponent Vertical (Attack) card.',
    hasNightActive: true
  },
  'SN-08': {
    id: 'SN-08', artUrl: './assets/card_sn08.jpg', name: 'Corona Dreadknight', level: 2, type: 'Attack', atk: 2700, def: 800,
    dayText: 'Once per turn, target 1 opponent Horizontal (Defense) card; switch it to Vertical (Attack) Position and reduce its ATK by 500 until End Phase.',
    nightText: 'When destroyed and sent to Underworld Zone, special summon 1 Level 1 card from your Underworld Zone in Vertical (Attack) Position.',
    hasDayActive: true
  },
  'SN-09': {
    id: 'SN-09', artUrl: './assets/card_sn09.jpg', name: 'Voidrift Executioner', level: 2, type: 'Attack', atk: 2600, def: 900,
    dayText: 'Once per turn, banish 2 cards from your Underworld Zone to destroy 1 Support-type card on the field.',
    nightText: 'Gains +400 ATK. Your opponent cannot activate hand-triggered Support effects during your Battle Phase.',
    hasDayActive: true
  },
  'SN-10': {
    id: 'SN-10', artUrl: './assets/card_sn10.jpg', name: 'Apocalypse Nova Dragon', level: 3, type: 'Attack', atk: 3600, def: 1600, isPartnerEligible: true,
    dayText: 'When summoned, destroy up to 2 opponent cards with DEF < 1,800. Once per turn, revive 1 Level 1 or Level 2 Attack-type card from your Underworld Zone.',
    nightText: 'Once per turn, force the global field state to become Day until the End Phase. When dealing battle damage in Night, banish top 2 cards of opponent deck.',
    hasDayActive: true, hasNightActive: true
  },
  'SN-11': {
    id: 'SN-11', artUrl: './assets/card_sn11.jpg', name: 'Sunstone Sentinel', level: 0, type: 'Defense', atk: 300, def: 1600,
    dayText: 'Gains +300 DEF. While in Horizontal (Defense) Position, opponent cannot target other Level 0 cards for attacks.',
    nightText: 'When this card is destroyed in battle, gain 500 Life Points.'
  },
  'SN-12': {
    id: 'SN-12', artUrl: './assets/card_sn12.jpg', name: 'Nocturne Gargoyle', level: 0, type: 'Defense', atk: 400, def: 1500,
    dayText: 'At the start of your End Phase, if this card is in Vertical (Attack) Position, switch it to Horizontal (Defense) Position.',
    nightText: 'Gains +500 DEF. Cannot be destroyed by opponent Day/Night card effects while in Horizontal (Defense) Position.'
  },
  'SN-13': {
    id: 'SN-13', artUrl: './assets/card_sn13.svg', name: 'Chronos Gear-Wall', level: 0, type: 'Defense', atk: 200, def: 1700,
    dayText: 'Once per turn, place 1 card from your Underworld Zone on bottom of your deck; gain +300 DEF until your next turn.',
    nightText: 'Can be sacrificed on the same turn it was summoned if used to summon a Defense-type card (bypasses next-turn sacrifice cooldown).',
    hasDayActive: true
  },
  'SN-14': {
    id: 'SN-14', artUrl: './assets/card_sn14.jpg', name: 'Mirror-Shard Guardian', level: 0, type: 'Defense', atk: 500, def: 1400,
    dayText: 'Whenever an opponent Attack-type card declares an attack against this card, that attacker loses 300 ATK during damage calculation.',
    nightText: 'When this card is sacrificed for a Level 1 summon, draw 1 card.'
  },
  'SN-15': {
    id: 'SN-15', artUrl: './assets/card_sn15.svg', name: 'Obsidian Aegis Knight', level: 1, type: 'Defense', atk: 600, def: 2400,
    dayText: 'All opponent attacks must target this card if it is in Horizontal (Defense) Position.',
    nightText: 'Once per turn, if this card would be destroyed in battle, banish 1 Defense-type card from your Underworld Zone instead.'
  },
  'SN-16': {
    id: 'SN-16', artUrl: './assets/card_sn16.jpg', name: 'Sanctum Warden', level: 1, type: 'Defense', atk: 700, def: 2200,
    dayText: 'When summoned, return 1 Level 0 Defense-type card from your Underworld Zone to your hand.',
    nightText: 'Friendly Support-type cards on the field gain +600 DEF and cannot be targeted by opponent card effects.'
  },
  'SN-17': {
    id: 'SN-17', artUrl: './assets/card_sn17.svg', name: 'Lunar Ironclad', level: 1, type: 'Defense', atk: 500, def: 2500,
    dayText: 'Gains +200 DEF for each open slot on your field.',
    nightText: 'Whenever an opponent card attacks this Horizontal (Defense) card and takes counter-damage (ATK < DEF), inflict an extra 400 burn damage.'
  },
  'SN-18': {
    id: 'SN-18', artUrl: './assets/card_sn18.jpg', name: 'Celestial Citadel', level: 2, type: 'Defense', atk: 800, def: 3100,
    dayText: 'Once per turn, target 1 card in your Underworld Zone; summon it onto an open slot in Horizontal (Defense) Position.',
    nightText: 'Friendly cards in Horizontal (Defense) Position cannot be switched to Vertical (Attack) Position by opponent card effects.',
    hasDayActive: true
  },
  'SN-19': {
    id: 'SN-19', artUrl: './assets/card_sn19.svg', name: 'Eclipse Dread-Wall', level: 2, type: 'Defense', atk: 900, def: 2900,
    dayText: 'Once per turn, pay 500 LP to negate 1 opponent Support card effect on the field until End Phase.',
    nightText: 'Gains +500 DEF. Once per turn / start of battle, switch 1 opponent Vertical (Attack) Position card to Horizontal (Defense) Position.',
    hasDayActive: true, hasNightActive: true
  },
  'SN-20': {
    id: 'SN-20', artUrl: './assets/card_sn20.svg', name: 'Aethelgard, Eternal Bastion', level: 3, type: 'Defense', atk: 1500, def: 3500, isPartnerEligible: true,
    dayText: 'Friendly cards on the field cannot be destroyed by card effects. Once per turn, gain 400 LP for each card you control on the field.',
    nightText: 'May attack while in Horizontal (Defense) Position using its DEF stat as its ATK (deals 50% battle damage). When destroying an opponent card, return 1 card from Underworld Zone to hand.',
    hasDayActive: true
  },
  'SN-21': {
    id: 'SN-21', artUrl: './assets/card_sn21.jpg', name: 'Soul-Lantern Shepherd', level: 0, type: 'Support', atk: 600, def: 900,
    handText: 'During Main Phase, discard this card from your hand to Underworld Zone; return 1 Level 0 or Level 1 card from your Underworld Zone to your hand.',
    dayText: 'On Field: Gain 400 Life Points whenever a card is returned from your Underworld Zone (or activate once per turn to gain 400 LP).',
    nightText: 'On Field: Once per turn, summon 1 Level 0 card from your Underworld Zone onto an open field slot in Horizontal (Defense) Position.',
    hasHandTrigger: true, hasDayActive: true, hasNightActive: true
  },
  'SN-22': {
    id: 'SN-22', artUrl: './assets/card_sn22.svg', name: 'Equinox Pendulum', level: 0, type: 'Support', atk: 700, def: 800,
    handText: 'During Main Phase, discard this card from your hand to Underworld Zone; switch the global field state (Day <-> Night) until the End Phase.',
    dayText: 'On Field: Friendly Attack-type cards gain +200 ATK.',
    nightText: 'On Field: Friendly Defense-type cards gain +200 DEF.',
    hasHandTrigger: true
  },
  'SN-23': {
    id: 'SN-23', artUrl: './assets/card_sn23.svg', name: 'Astral Scribe', level: 0, type: 'Support', atk: 500, def: 1000,
    dayText: 'On Field: Once per turn, draw 1 card, then discard 1 card from your hand to the Underworld Zone.',
    nightText: 'On Field: Once per turn, look at the top 3 cards of opponent deck and send 1 to their Underworld Zone.',
    hasDayActive: true, hasNightActive: true
  },
  'SN-24': {
    id: 'SN-24', artUrl: './assets/card_sn24.svg', name: 'Temporal Hourglass', level: 0, type: 'Support', atk: 600, def: 800,
    handText: 'Discard this card from your hand to the Underworld Zone; switch 1 friendly card on the field between Vertical and Horizontal Position.',
    dayText: 'On Field: Once per turn, target 1 friendly Level 0 card summoned this turn; it may be sacrificed this turn for a Level 1 summon.',
    nightText: 'On Field: Opponent Level 1 and Level 2 cards require 1 additional card in their Underworld Zone to activate effects.',
    hasHandTrigger: true, hasDayActive: true
  },
  'SN-25': {
    id: 'SN-25', artUrl: './assets/card_sn25.svg', name: 'Starlight Alchemist', level: 0, type: 'Support', atk: 800, def: 700,
    dayText: 'On Field: Once per turn, shuffle up to 3 cards from your Underworld Zone back into your deck, then gain 300 Life Points.',
    nightText: 'On Field: Once per turn, sacrifice this card (if summoned on a previous turn) to add 1 Level 2 card from your deck to your hand.',
    hasDayActive: true, hasNightActive: true
  },
  'SN-26': {
    id: 'SN-26', artUrl: './assets/card_sn26.svg', name: 'Twilight Oracle', level: 1, type: 'Support', atk: 1200, def: 1500,
    dayText: 'On Field: Once per turn, target 1 face-up card on the field; it treats the current field state as Night instead of Day until End Phase.',
    nightText: 'On Field: Once per turn, target 1 face-up card on the field; it treats the current field state as Day instead of Night until End Phase.',
    hasDayActive: true, hasNightActive: true
  },
  'SN-27': {
    id: 'SN-27', artUrl: './assets/card_sn27.jpg', name: 'Rift-Weaver Conduit', level: 1, type: 'Support', atk: 1300, def: 1400,
    dayText: 'On Field: Whenever you perform a Sacrifice Summon, draw 1 card.',
    nightText: 'On Field: Once per turn, return 1 Level 1 card from your Underworld Zone to your hand, and opponent discards 1 random card.',
    hasNightActive: true
  },
  'SN-28': {
    id: 'SN-28', artUrl: './assets/card_sn28.svg', name: 'Necropolis Bell-Ringer', level: 2, type: 'Support', atk: 1700, def: 2000,
    dayText: 'On Field: Once per turn, pay 800 Life Points; revive 1 Level 1 or Level 2 card from your Underworld Zone onto an open field slot.',
    nightText: 'On Field: Cards in your opponent Underworld Zone cannot be returned to hand or field by card effects.',
    hasDayActive: true
  },
  'SN-29': {
    id: 'SN-29', artUrl: './assets/card_sn29.svg', name: 'Celestial Pact-Keeper', level: 2, type: 'Support', atk: 1800, def: 1900,
    dayText: 'On Field: While your Partner Card is face-up in Partner Zone, gains +600 ATK and you may perform 1 additional Support summon per turn.',
    nightText: 'On Field: Once per turn, target 1 Level 2 card you control; it counts as 2 × Level 2 sacrifices when summoning your Partner Card!',
    hasNightActive: true
  },
  'SN-30': {
    id: 'SN-30', artUrl: './assets/card_sn30.svg', name: 'Chronovore, Architect of Eclipse', level: 3, type: 'Support', atk: 2400, def: 2700, isPartnerEligible: true,
    dayText: 'On Field: This card and 1 other friendly field card have BOTH Day and Night Effects active simultaneously. Once per turn, return 1 card from Underworld Zone to hand.',
    nightText: 'On Field: Negate Night Effects of all opponent cards. Once per turn, send top 2 cards of opponent deck to Underworld Zone.',
    hasDayActive: true, hasNightActive: true
  },
  'SN-P1': {
    id: 'SN-P1', artUrl: './assets/card_snp1.svg', name: 'Solar Flare Vanguard', level: 2, type: 'Attack', atk: 2400, def: 600,
    dayText: 'Gains +600 ATK during battle. When this card destroys an opponent card, deal 500 burn damage to opponent Life Points.',
    nightText: 'Cannot declare a direct attack. Once per turn, discard 1 card to destroy 1 Defense-type card on the field.',
    hasNightActive: true
  },
  'SN-P2': {
    id: 'SN-P2', artUrl: './assets/card_snp2.svg', name: 'Eclipse Bastion Golem', level: 1, type: 'Defense', atk: 500, def: 2600,
    dayText: 'Opponent Attack-type cards must target this card first if able.',
    nightText: 'Gains +400 DEF. Whenever this card survives an attack, draw 1 card.'
  },
  'SN-P3': {
    id: 'SN-P3', artUrl: './assets/card_snp3.svg', name: 'Twilight Astrolabe', level: 0, type: 'Support', atk: 800, def: 1000,
    dayText: 'Once per turn, draw 1 card, then place 1 card from your hand on bottom of deck. Friendly Attack-type cards gain +300 ATK.',
    nightText: 'Once per turn, negate 1 opponent card Night Effect until end of turn. Friendly Defense-type cards cannot be destroyed by card effects.',
    hasDayActive: true, hasNightActive: true
  },
  'SN-P4': {
    id: 'SN-P4', artUrl: './assets/card_snp4.svg', name: 'Celestial Prism', level: 0, type: 'Support', atk: 600, def: 1200,
    handText: 'During Main Phase, discard this card from hand to Underworld Zone; draw 1 card, and if Night, 1 friendly card gains +400 ATK/+400 DEF.',
    dayText: 'On Field: Once per turn, switch 1 friendly card battle position between Vertical (Attack) and Horizontal (Defense).',
    nightText: 'On Field: All friendly Support-type cards on the field gain +500 DEF.',
    hasHandTrigger: true, hasDayActive: true
  },
  'SN-P5': {
    id: 'SN-P5', artUrl: './assets/card_snp5.svg', name: 'Supernova Archon', level: 3, type: 'Attack', atk: 3500, def: 2000, isPartnerEligible: true,
    dayText: 'Gains +500 ATK for each Attack-type card in your Underworld Zone. Once per turn, destroy 1 opponent card on the field.',
    nightText: 'Immune to opponent Support card effects. When dealing battle damage to opponent, banish the top 2 cards of their deck.',
    hasDayActive: true
  },
  // MYTHIC CREATURE PARTNER CARDS (SN-31 to SN-33 — v1.1 Balanced)
  'SN-31': {
    id: 'SN-31', name: 'Sol-Phoenix, Sovereign of Ash & Dawn', level: 3, type: 'Attack', atk: 3400, def: 1900,
    isPartnerEligible: true, mythicCreature: 'Celestial Phoenix', auraStyle: 'phoenix',
    artUrl: './assets/partner_sol_phoenix.jpg',
    dayText: 'Once per turn, deal 500 Solar Burn damage to opponent LP and grant all friendly Attack-type cards +300 ATK until End Phase. If destroyed during Day, revive 1 Level 1 card from your Underworld Zone.',
    nightText: 'Gains +400 ATK for each card in your Underworld Zone (max +800 ATK). When this card destroys an opponent card in battle, return 1 Level 0 or Level 1 card from your Underworld Zone to your hand.',
    hasDayActive: true
  },
  'SN-32': {
    id: 'SN-32', name: 'Astral Leviathan, Abyssal Serpent', level: 3, type: 'Defense', atk: 1800, def: 3500,
    isPartnerEligible: true, mythicCreature: 'Cosmic Leviathan', auraStyle: 'leviathan',
    artUrl: './assets/partner_astral_leviathan.jpg',
    dayText: 'Opponent Attack-type cards lose 400 ATK during battle. Once per turn, switch 1 opponent Vertical (Attack) Position card to Horizontal (Defense) Position.',
    nightText: 'Whenever an opponent card attacks this Horizontal (Defense) card and takes counter-damage, mill top 2 cards of opponent deck to Underworld. Once per turn, draw 1 card and gain 400 LP.',
    hasDayActive: true, hasNightActive: true
  },
  'SN-33': {
    id: 'SN-33', name: 'Eclipse Kitsune, Nine-Tailed Weaver', level: 3, type: 'Support', atk: 2500, def: 2600,
    isPartnerEligible: true, mythicCreature: 'Celestial Kitsune', auraStyle: 'kitsune',
    artUrl: './assets/partner_eclipse_kitsune.jpg',
    dayText: 'Friendly Support-type cards gain +500 ATK. Once per turn, summon 1 Level 0 card from your Underworld Zone onto an open slot (may be sacrificed this turn, bypassing cooldown).',
    nightText: 'Once per turn, switch the global Day/Night cycle until End Phase and banish the top 1 card of your opponent deck.',
    hasDayActive: true, hasNightActive: true
  }
};

// Rebalanced v1.1 Starter Decks (40 cards each · 18 LV0 / 12 LV1 / 8 LV2 / 2 LV3)
export const STARTER_DECKS = {
  A: {
    name: 'Starter Deck A: Solar Recursion (17 ATK / 11 DEF / 12 SUP)',
    partner: 'SN-31',
    cards: [
      // Level 0 (18): 7 ATK, 6 DEF, 5 SUP
      'SN-01','SN-01','SN-01', 'SN-02','SN-02', 'SN-04','SN-04',
      'SN-11','SN-11','SN-11', 'SN-14','SN-14','SN-14',
      'SN-21','SN-21','SN-21', 'SN-22','SN-22',
      // Level 1 (12): 6 ATK, 3 DEF, 3 SUP
      'SN-05','SN-05', 'SN-06','SN-06', 'SN-07','SN-07',
      'SN-15','SN-15','SN-15', 'SN-27','SN-27','SN-27',
      // Level 2 (8): 3 ATK, 2 DEF, 3 SUP
      'SN-08','SN-08', 'SN-09', 'SN-18','SN-18', 'SN-28','SN-28','SN-28',
      // Level 3 (2): 1 ATK, 1 SUP
      'SN-10', 'SN-30'
    ]
  },
  B: {
    name: 'Starter Deck B: Lunar Eclipse Control (11 ATK / 17 DEF / 12 SUP)',
    partner: 'SN-32',
    cards: [
      // Level 0 (18): 5 ATK, 8 DEF, 5 SUP
      'SN-03','SN-03','SN-03', 'SN-04','SN-04',
      'SN-12','SN-12','SN-12', 'SN-13','SN-13','SN-13', 'SN-14','SN-14',
      'SN-23','SN-23','SN-23', 'SN-24','SN-24',
      // Level 1 (12): 4 ATK, 6 DEF, 2 SUP
      'SN-06','SN-06', 'SN-05','SN-05',
      'SN-16','SN-16', 'SN-17','SN-17', 'SN-15','SN-15',
      'SN-26','SN-26',
      // Level 2 (8): 2 ATK, 3 DEF, 3 SUP
      'SN-09','SN-09', 'SN-18','SN-18', 'SN-19', 'SN-29','SN-29','SN-29',
      // Level 3 (2): 2 SUP
      'SN-30','SN-30'
    ]
  }
};
