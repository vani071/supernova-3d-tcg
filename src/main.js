import { CARD_CATALOG, STARTER_DECKS } from './cards.js';
import { SupernovaScene3D } from './scene3d.js';

let instanceCounter = 1;
export function createCardInstance(cardId, owner) {
  const proto = CARD_CATALOG[cardId];
  return {
    uid: 'c_' + (instanceCounter++),
    id: proto.id,
    name: proto.name,
    level: proto.level,
    type: proto.type,
    baseAtk: proto.atk,
    baseDef: proto.def,
    dayText: proto.dayText,
    nightText: proto.nightText,
    handText: proto.handText || null,
    hasHandTrigger: !!proto.hasHandTrigger,
    hasDayActive: !!proto.hasDayActive,
    hasNightActive: !!proto.hasNightActive,
    mythicCreature: proto.mythicCreature || null,
    auraStyle: proto.auraStyle || null,
    artUrl: proto.artUrl || null,
    isPartner: false,
    owner,
    position: 'VERTICAL',
    turnSummoned: -1,
    switchedPosThisTurn: false,
    attackedThisTurn: false,
    usedDayEffectThisTurn: false,
    usedNightEffectThisTurn: false,
    usedOnceProtection: false,
    tempAtkMod: 0,
    tempDefMod: 0,
    permDefMod: 0,
    overrideCycle: null,
    bypassCooldownThisTurn: false,
    doublePartnerSacrifice: false,
    effectsNegatedUntilTurn: -1
  };
}

function shuffle(arr) {
  const a = [...arr];
  for (let i = a.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [a[i], a[j]] = [a[j], a[i]];
  }
  return a;
}

export const G = {
  turn: 1,
  baseCycle: 'DAY',
  overrideCycle: null,
  activePlayer: 'PLAYER',
  phase: 'MAIN1',
  gameOver: false,
  winner: null,
  winReason: '',
  selectedDeckKey: 'A',
  selectedPartnerId: 'SN-31',
  chosenStartCycle: 'DAY',
  chosenTurnOrder: 'FIRST',
  selectedSource: null,
  pendingSummon: null,
  pendingAttackSlot: null,
  players: {
    PLAYER: {
      lp: 7000, deck: [], hand: [], field: [null, null, null, null, null],
      underworld: [], banished: [], partner: null, partnerInZone: true,
      summonedTypesThisTurn: { Attack: 0, Defense: 0, Support: 0 }
    },
    AI: {
      lp: 7000, deck: [], hand: [], field: [null, null, null, null, null],
      underworld: [], banished: [], partner: null, partnerInZone: true,
      summonedTypesThisTurn: { Attack: 0, Defense: 0, Support: 0 }
    }
  }
};

let scene3D = null;

export function getGlobalCycle() {
  return G.overrideCycle || G.baseCycle;
}

export function getCardEffectiveCycle(card) {
  if (!card) return getGlobalCycle();
  const p = G.players[card.owner];
  const opp = G.players[card.owner === 'PLAYER' ? 'AI' : 'PLAYER'];
  const globalC = getGlobalCycle();
  const hasFriendlyChronovoreDay = p.field.some(
    c => c && c.id === 'SN-30' && c.effectsNegatedUntilTurn < G.turn && (c.overrideCycle || globalC) === 'DAY'
  );
  if (hasFriendlyChronovoreDay) {
    const otherAlly = p.field.find(c => c && c.id !== 'SN-30');
    if (card.id === 'SN-30' || (otherAlly && card.uid === otherAlly.uid)) return 'BOTH';
  }
  const cState = card.overrideCycle || globalC;
  if (cState === 'NIGHT') {
    const oppHasChronovoreNight = opp.field.some(
      c => c && c.id === 'SN-30' && c.effectsNegatedUntilTurn < G.turn && (c.overrideCycle || globalC) === 'NIGHT'
    );
    if (oppHasChronovoreNight) return 'NONE';
  }
  return cState;
}

export function isDayActiveFor(card) {
  if (!card || card.effectsNegatedUntilTurn >= G.turn) return false;
  if (card.id === 'SN-07' && getCardEffectiveCycle(card) === 'NIGHT') return false;
  const st = getCardEffectiveCycle(card);
  return st === 'DAY' || st === 'BOTH';
}

export function isNightActiveFor(card) {
  if (!card || card.effectsNegatedUntilTurn >= G.turn) return false;
  const st = getCardEffectiveCycle(card);
  return st === 'NIGHT' || st === 'BOTH';
}

export function getEffectiveStats(card, combatTarget = null) {
  if (!card) return { atk: 0, def: 0 };
  const ownerObj = G.players[card.owner];
  let atk = card.baseAtk + card.tempAtkMod;
  let def = card.baseDef + card.tempDefMod + card.permDefMod;

  // v1.1 Global Celestial Surges
  const globalC = getGlobalCycle();
  if (globalC === 'DAY' && card.type === 'Attack') atk += 200;
  if (globalC === 'NIGHT' && card.type === 'Defense') def += 200;

  const dayOn = isDayActiveFor(card);
  const nightOn = isNightActiveFor(card);

  if (card.id === 'SN-02' && dayOn && combatTarget && combatTarget.position === 'HORIZONTAL') atk += 300;
  if (card.id === 'SN-03' && nightOn) atk += 400;
  if (card.id === 'SN-04' && nightOn) atk += Math.min(800, ownerObj.underworld.length * 200);
  if (card.id === 'SN-07' && dayOn && G.phase === 'BATTLE' && G.activePlayer === card.owner) atk += 400;
  if (card.id === 'SN-09' && nightOn) atk += 400;
  if (card.id === 'SN-11' && dayOn) def += 300;
  if (card.id === 'SN-12' && nightOn) def += 500;
  if (card.id === 'SN-17' && dayOn) def += ownerObj.field.filter(s => s === null).length * 200;
  if (card.id === 'SN-19' && nightOn) def += 500;
  if (card.id === 'SN-29' && dayOn && ownerObj.partnerInZone) atk += 600;
  if (card.id === 'SN-P1' && dayOn && G.phase === 'BATTLE') atk += 600;
  if (card.id === 'SN-P2' && nightOn) def += 400;
  if (card.id === 'SN-P5' && dayOn) atk += ownerObj.underworld.filter(c => c.type === 'Attack').length * 500;
  if (card.id === 'SN-31' && nightOn) atk += Math.min(800, ownerObj.underworld.length * 400);

  const oppObj = G.players[card.owner === 'PLAYER' ? 'AI' : 'PLAYER'];
  for (const ally of ownerObj.field) {
    if (!ally) continue;
    if (ally.id === 'SN-22') {
      if (isDayActiveFor(ally) && card.type === 'Attack') atk += 200;
      if (isNightActiveFor(ally) && card.type === 'Defense') def += 200;
    }
    if (ally.id === 'SN-16' && isNightActiveFor(ally) && card.type === 'Support') def += 600;
    if (ally.id === 'SN-P3' && isDayActiveFor(ally) && card.type === 'Attack') atk += 300;
    if (ally.id === 'SN-P4' && isNightActiveFor(ally) && card.type === 'Support') def += 500;
    if (ally.id === 'SN-33' && isDayActiveFor(ally) && card.type === 'Support') atk += 500;
  }

  // SN-32 Astral Leviathan Day Effect: Opponent Attack-type cards lose 400 ATK during battle
  if (card.type === 'Attack' && G.phase === 'BATTLE' && oppObj.field.some(c => c && c.id === 'SN-32' && isDayActiveFor(c))) {
    atk = Math.max(0, atk - 400);
  }

  if (combatTarget && combatTarget.id === 'SN-14' && isDayActiveFor(combatTarget) && card.type === 'Attack') {
    atk = Math.max(0, atk - 300);
  }
  return { atk: Math.max(0, atk), def: Math.max(0, def) };
}

function getMaxSummonsForType(playerKey, cardType) {
  const p = G.players[playerKey];
  if (cardType === 'Support') {
    const hasPactKeeper = p.field.some(c => c && c.id === 'SN-29' && isDayActiveFor(c)) && p.partnerInZone;
    if (hasPactKeeper) return 2;
  }
  return 1;
}

function isCardEligibleForSacrifice(fieldCard, targetCard) {
  if (!fieldCard || !targetCard) return false;
  if (fieldCard.level !== targetCard.level - 1) return false;
  if (fieldCard.turnSummoned < G.turn) return true;
  if (fieldCard.bypassCooldownThisTurn && targetCard.level === 1) return true;
  if (fieldCard.id === 'SN-13' && isNightActiveFor(fieldCard) && targetCard.type === 'Defense') return true;
  return false;
}

function getEligibleSacrificeSlots(playerKey, targetCard) {
  const p = G.players[playerKey];
  const slots = [];
  p.field.forEach((c, idx) => {
    if (c && isCardEligibleForSacrifice(c, targetCard)) slots.push(idx);
  });
  return slots;
}

function getSacrificeWeight(fieldCard, targetCard) {
  if (targetCard.isPartner && targetCard.level === 3 && fieldCard.level === 2 && fieldCard.doublePartnerSacrifice) {
    return 2;
  }
  return 1;
}

function canSummonCard(playerKey, card) {
  const p = G.players[playerKey];
  const maxForType = getMaxSummonsForType(playerKey, card.type);
  if (p.summonedTypesThisTurn[card.type] >= maxForType) {
    return { ok: false, reason: `Already summoned ${card.type}-type card this turn (max ${maxForType}/turn).` };
  }
  if (card.level === 0) {
    if (!p.field.some(s => s === null)) return { ok: false, reason: 'All 5 unified field slots are full.' };
    return { ok: true, requiredCount: 0, eligibleSlots: [] };
  }
  // v1.1: LV1 -> 1xLV0, LV2 -> 2xLV1, LV3/Partner -> 2xLV2
  const reqCount = card.level === 3 ? 2 : card.level;
  const eligibleSlots = getEligibleSacrificeSlots(playerKey, card);
  let totalWeight = 0;
  for (const idx of eligibleSlots) totalWeight += getSacrificeWeight(p.field[idx], card);
  if (totalWeight < reqCount) {
    return { ok: false, reason: `Requires ${reqCount} × LV${card.level - 1} summoned on a previous turn (Ready: ${totalWeight}).` };
  }
  return { ok: true, requiredCount: reqCount, eligibleSlots };
}

function addLog(msg) {
  const box = document.getElementById('battle-log');
  if (!box) return;
  const div = document.createElement('div');
  div.textContent = msg;
  box.appendChild(div);
  box.scrollTop = box.scrollHeight;
}

function refreshAll() {
  if (scene3D) {
    scene3D.updateCelestialCycle(getGlobalCycle());
    scene3D.rebuildBoard(G, { getEffectiveStats, isDayActiveFor, isNightActiveFor });
  }
  syncUI();
}

function sendCardToUnderworldOrPartner(card, fromFieldSlot = null, wasBattleDestruction = false) {
  if (!card) return;
  const p = G.players[card.owner];
  if (fromFieldSlot !== null && p.field[fromFieldSlot] === card) p.field[fromFieldSlot] = null;
  card.tempAtkMod = 0; card.tempDefMod = 0; card.overrideCycle = null;
  card.bypassCooldownThisTurn = false; card.doublePartnerSacrifice = false;

  if (card.isPartner) {
    p.partnerInZone = true;
    card.position = 'VERTICAL';
    addLog(`⭐ ${card.name} returned face-up to ${card.owner === 'PLAYER' ? 'Your' : 'Rival'} Partner Zone!`);
    if (card.id === 'SN-31' && getGlobalCycle() === 'DAY') {
      const openIdx = p.field.findIndex(s => s === null);
      const uwIdx = p.underworld.findIndex(c => c.level === 1);
      if (openIdx !== -1 && uwIdx !== -1) {
        const revived = p.underworld.splice(uwIdx, 1)[0];
        revived.position = 'VERTICAL';
        revived.turnSummoned = G.turn;
        p.field[openIdx] = revived;
        addLog(`🔥 Sol-Phoenix Rebirth (Day): Revived ${revived.name} (LV1) from Underworld!`);
      }
    }
    return;
  }
  p.underworld.push(card);
  if (wasBattleDestruction && card.id === 'SN-11' && getGlobalCycle() === 'NIGHT') {
    p.lp += 500;
    addLog(`🌙 Sunstone Sentinel Night Effect: +500 LP!`);
  }
}

function drawCard(playerKey, count = 1) {
  const p = G.players[playerKey];
  for (let i = 0; i < count; i++) {
    if (p.deck.length === 0) {
      G.gameOver = true;
      G.winner = playerKey === 'PLAYER' ? 'AI' : 'PLAYER';
      G.winReason = `${playerKey === 'PLAYER' ? 'You' : 'AI Rival'} suffered a Deck-Out (0 cards remaining)!`;
      addLog(`🏆 MATCH OVER: ${G.winReason}`);
      refreshAll();
      return false;
    }
    p.hand.push(p.deck.pop());
  }
  return true;
}

function checkLPVictory() {
  if (G.players.PLAYER.lp <= 0) {
    G.players.PLAYER.lp = 0; G.gameOver = true; G.winner = 'AI';
    G.winReason = 'Your Life Points reached 0!';
    addLog(`🏆 AI Rival wins by Life Point Depletion!`);
    return true;
  }
  if (G.players.AI.lp <= 0) {
    G.players.AI.lp = 0; G.gameOver = true; G.winner = 'PLAYER';
    G.winReason = "AI Rival's Life Points reached 0!";
    addLog(`🏆 VICTORY! You reduced AI Rival's Life Points to 0!`);
    return true;
  }
  return false;
}

// v1.1 Damage-Trigger Momentum Draw: damaged player draws 1 card per opponent attack/damage-inflicting effect
function inflictOpponentDamage(damagedPlayerKey, amount, sourceLabel) {
  if (amount <= 0 || G.gameOver) return;
  G.players[damagedPlayerKey].lp -= amount;
  if (checkLPVictory()) return;
  addLog(`🃏 Damage Draw! ${damagedPlayerKey === 'PLAYER' ? 'You' : 'AI Rival'} drew 1 card from taking ${amount} LP damage (${sourceLabel})!`);
  drawCard(damagedPlayerKey, 1);
}

function executeSummon(playerKey, card, fromZone, handIndex, position, sacrificeSlots = []) {
  const p = G.players[playerKey];
  for (const sIdx of sacrificeSlots) {
    const sacCard = p.field[sIdx];
    if (sacCard) sendCardToUnderworldOrPartner(sacCard, sIdx, false);
  }
  const targetSlot = p.field.findIndex(s => s === null);
  if (targetSlot === -1) return false;
  if (fromZone === 'HAND') p.hand.splice(handIndex, 1);
  else if (fromZone === 'PARTNER') p.partnerInZone = false;

  card.position = position;
  card.turnSummoned = G.turn;
  card.switchedPosThisTurn = false;
  card.attackedThisTurn = false;
  p.field[targetSlot] = card;
  p.summonedTypesThisTurn[card.type] += 1;

  addLog(`✨ ${playerKey === 'PLAYER' ? 'You' : 'Rival'} summoned ${card.name} [LV${card.level} ${card.type}] (${position}).`);
  if (scene3D) scene3D.spawnSummonBurst(playerKey, targetSlot, card.type);
  refreshAll();
  return true;
}

function executeAttack(attackerOwner, attackerSlot, targetSlot = 'DIRECT') {
  const atkPlayer = G.players[attackerOwner];
  const defOwner = attackerOwner === 'PLAYER' ? 'AI' : 'PLAYER';
  const defPlayer = G.players[defOwner];
  const attacker = atkPlayer.field[attackerSlot];
  if (!attacker) return;

  attacker.attackedThisTurn = true;
  const atkStats = getEffectiveStats(attacker);
  const isAethelgardHoriz = attacker.id === 'SN-20' && isNightActiveFor(attacker) && attacker.position === 'HORIZONTAL';
  const atkVal = isAethelgardHoriz ? atkStats.def : atkStats.atk;

  if (targetSlot === 'DIRECT') {
    const directDmg = isAethelgardHoriz ? Math.ceil(atkVal / 2) : atkVal;
    addLog(`⚔️ Direct Attack! ${attacker.name} dealt ${directDmg} LP damage!`);
    if (scene3D) scene3D.triggerAttackAnim(attackerOwner, attackerSlot, defOwner, 2);
    inflictOpponentDamage(defOwner, directDmg, `${attacker.name} Direct Attack`);
    refreshAll();
    return;
  }

  const target = defPlayer.field[targetSlot];
  if (!target) return;
  const defStats = getEffectiveStats(target, attacker);
  if (scene3D) scene3D.triggerAttackAnim(attackerOwner, attackerSlot, defOwner, targetSlot);

  if (target.position === 'VERTICAL') {
    const diff = atkVal - defStats.atk;
    if (diff > 0) {
      const dmg = isAethelgardHoriz ? Math.ceil(diff / 2) : diff;
      sendCardToUnderworldOrPartner(target, targetSlot, true);
      addLog(`⚔️ ${attacker.name} destroyed ${target.name} (${dmg} LP damage)!`);
      inflictOpponentDamage(defOwner, dmg, `${attacker.name} Attack`);
    } else if (diff === 0) {
      sendCardToUnderworldOrPartner(target, targetSlot, true);
      sendCardToUnderworldOrPartner(attacker, attackerSlot, true);
      addLog(`💥 Mutual destruction!`);
    } else {
      const recoil = Math.abs(diff);
      sendCardToUnderworldOrPartner(attacker, attackerSlot, true);
      addLog(`🛡️ Counter-clash! ${attackerOwner} lost ${recoil} LP.`);
      inflictOpponentDamage(attackerOwner, recoil, `${target.name} Clash`);
    }
  } else {
    const diff = atkVal - defStats.def;
    if (diff > 0) {
      const dmg = isAethelgardHoriz ? Math.ceil(diff / 2) : diff;
      sendCardToUnderworldOrPartner(target, targetSlot, true);
      addLog(`⚔️ ${attacker.name} breached Defense ${target.name} (${dmg} LP damage)!`);
      inflictOpponentDamage(defOwner, dmg, `${attacker.name} Breach`);
    } else if (diff < 0) {
      const counterDmg = Math.ceil(Math.abs(diff) / 2);
      addLog(`🛡️ Defense Wall held! ${attackerOwner} took ${counterDmg} LP (50% counter-damage).`);
      inflictOpponentDamage(attackerOwner, counterDmg, `${target.name} Counter-Wall`);
    }
  }
  checkLPVictory();
  refreshAll();
}

function startTurn(playerKey, isFirstTurn = false) {
  if (G.gameOver) return;
  G.activePlayer = playerKey;
  G.pendingSummon = null;
  G.pendingAttackSlot = null;
  G.selectedSource = null;

  // v1.1 Staggered 2-Turn Day/Night Cycle (Day → Day → Night → Night)
  if (!isFirstTurn) {
    G.turn += 1;
    const roundIdx = Math.floor((G.turn - 1) / 2);
    G.baseCycle = (roundIdx % 2 === 0)
      ? G.chosenStartCycle
      : (G.chosenStartCycle === 'DAY' ? 'NIGHT' : 'DAY');
  }
  G.overrideCycle = null;

  const p = G.players[playerKey];
  p.summonedTypesThisTurn = { Attack: 0, Defense: 0, Support: 0 };
  p.field.forEach(c => {
    if (c) {
      c.switchedPosThisTurn = false;
      c.attackedThisTurn = false;
      c.tempAtkMod = 0;
      c.tempDefMod = 0;
    }
  });

  // v1.1 Turn 1 Protection: first player skips Draw Phase on Turn 1
  if (!isFirstTurn) {
    if (!drawCard(playerKey, 1)) return;
  } else {
    addLog(`🛡️ Turn 1 Protection: Opening player skips Turn 1 Draw & Battle Phase.`);
  }
  G.phase = 'MAIN1';
  refreshAll();

  if (playerKey === 'AI') {
    setTimeout(() => {
      const ai = G.players.AI;
      for (let i = ai.hand.length - 1; i >= 0; i--) {
        const c = ai.hand[i];
        const chk = canSummonCard('AI', c);
        if (chk.ok) {
          const pos = c.type === 'Defense' ? 'HORIZONTAL' : 'VERTICAL';
          executeSummon('AI', c, 'HAND', i, pos, chk.eligibleSlots.slice(0, chk.requiredCount));
        }
      }
      if (G.turn === 1) {
        startTurn('PLAYER', false);
        return;
      }
      G.phase = 'BATTLE';
      ai.field.forEach((atkCard, idx) => {
        if (!atkCard || atkCard.position !== 'VERTICAL') return;
        const plrSlots = G.players.PLAYER.field.map((c, i) => c ? i : -1).filter(i => i !== -1);
        if (plrSlots.length === 0) executeAttack('AI', idx, 'DIRECT');
        else executeAttack('AI', idx, plrSlots[0]);
      });
      startTurn('PLAYER', false);
    }, 600);
  }
}

function inspectCard(card) {
  if (!card) return;
  const stats = getEffectiveStats(card);
  const atkDelta = stats.atk - card.baseAtk;
  const defDelta = stats.def - card.baseDef;
  document.getElementById('insp-id').textContent = `LEVEL ${card.level}${card.level > 0 ? ' ' + '★'.repeat(card.level) : ''}`;
  document.getElementById('insp-type-badge').textContent = card.type.toUpperCase();
  document.getElementById('insp-name').textContent = card.name;
  const atkEl = document.getElementById('insp-atk');
  const defEl = document.getElementById('insp-def');
  atkEl.textContent = atkDelta !== 0 ? `${stats.atk} (${atkDelta > 0 ? '+' : ''}${atkDelta})` : `${stats.atk}`;
  atkEl.style.color = atkDelta > 0 ? '#4ade80' : (atkDelta < 0 ? '#fb7185' : '');
  defEl.textContent = defDelta !== 0 ? `${stats.def} (${defDelta > 0 ? '+' : ''}${defDelta})` : `${stats.def}`;
  defEl.style.color = defDelta > 0 ? '#4ade80' : (defDelta < 0 ? '#fb7185' : '');
  document.getElementById('insp-day-text').textContent = card.dayText;
  document.getElementById('insp-night-text').textContent = card.nightText;
}

function syncUI() {
  const plr = G.players.PLAYER;
  const ai = G.players.AI;
  const cycle = getGlobalCycle();
  const cycleStep = ((G.turn - 1) % 2) + 1;

  document.getElementById('plr-lp').textContent = `${plr.lp} LP`;
  document.getElementById('opp-lp').textContent = `${ai.lp} LP`;
  document.getElementById('plr-deck-count').textContent = plr.deck.length;
  document.getElementById('opp-deck-count').textContent = ai.deck.length;
  document.getElementById('plr-uw-count').textContent = plr.underworld.length;
  document.getElementById('opp-uw-count').textContent = ai.underworld.length;
  document.getElementById('plr-hand-count').textContent = plr.hand.length;
  document.getElementById('cycle-label').textContent = `${cycle === 'DAY' ? '☀️' : '🌙'} ${cycle} (${cycleStep}/2) · T${G.turn}`;

  const handContainer = document.getElementById('hand-container');
  handContainer.innerHTML = '';
  plr.hand.forEach((card, idx) => {
    const chk = canSummonCard('PLAYER', card);
    const stats = getEffectiveStats(card);
    const atkDelta = stats.atk - card.baseAtk;
    const defDelta = stats.def - card.baseDef;
    const atkStyle = atkDelta > 0 ? 'color:#4ade80;font-weight:700;' : (atkDelta < 0 ? 'color:#fb7185;font-weight:700;' : '');
    const defStyle = defDelta > 0 ? 'color:#4ade80;font-weight:700;' : (defDelta < 0 ? 'color:#fb7185;font-weight:700;' : '');
    const levelLabel = card.level === 0 ? 'LEVEL 0' : `LV ${card.level} ${'★'.repeat(card.level)}`;
    const div = document.createElement('div');
    div.className = 'hand-card-item';
    div.innerHTML = `
      <div style="display:flex;justify-content:space-between;font-family:var(--font-mono);font-size:11px;">
        <strong style="color:#fcd34d;">${levelLabel}</strong>
        <span>${card.type}</span>
      </div>
      <div style="font-weight:700;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${card.name}</div>
      <div style="font-family:var(--font-mono);font-size:11px;color:var(--text-secondary);"><span style="${atkStyle}">⚔${stats.atk}</span> / <span style="${defStyle}">🛡${stats.def}</span></div>
    `;
    div.addEventListener('click', () => {
      inspectCard(card);
      if (chk.ok && G.activePlayer === 'PLAYER' && (G.phase === 'MAIN1' || G.phase === 'MAIN2')) {
        const pos = card.type === 'Defense' ? 'HORIZONTAL' : 'VERTICAL';
        executeSummon('PLAYER', card, 'HAND', idx, pos, chk.eligibleSlots.slice(0, chk.requiredCount));
      }
    });
    handContainer.appendChild(div);
  });
}

function drawOpeningHandWithLevel0Guarantee(playerKey, handSize = 5) {
  const p = G.players[playerKey];
  drawCard(playerKey, handSize);
  if (!p.hand.some(c => c.level === 0)) {
    const lv0Indices = [];
    p.deck.forEach((c, idx) => {
      if (c.level === 0) lv0Indices.push(idx);
    });
    if (lv0Indices.length > 0 && p.hand.length > 0) {
      const pickDeckIdx = lv0Indices[Math.floor(Math.random() * lv0Indices.length)];
      const swapHandIdx = Math.floor(Math.random() * p.hand.length);
      const guaranteedLv0 = p.deck.splice(pickDeckIdx, 1)[0];
      const returnedCard = p.hand.splice(swapHandIdx, 1, guaranteedLv0)[0];
      p.deck.push(returnedCard);
      p.deck = shuffle(p.deck);
    }
  }
}

function initMatch() {
  const plrDeck = shuffle(STARTER_DECKS[G.selectedDeckKey].cards);
  const aiKey = G.selectedDeckKey === 'A' ? 'B' : 'A';
  const aiDeck = shuffle(STARTER_DECKS[aiKey].cards);

  G.turn = 1;
  G.baseCycle = G.chosenStartCycle;
  G.gameOver = false;

  G.players.PLAYER.lp = 7000;
  G.players.PLAYER.deck = plrDeck.map(id => createCardInstance(id, 'PLAYER'));
  G.players.PLAYER.hand = [];
  G.players.PLAYER.field = [null, null, null, null, null];
  G.players.PLAYER.underworld = [];
  G.players.PLAYER.partner = createCardInstance(G.selectedPartnerId, 'PLAYER');
  G.players.PLAYER.partner.isPartner = true;
  G.players.PLAYER.partnerInZone = true;

  G.players.AI.lp = 7000;
  G.players.AI.deck = aiDeck.map(id => createCardInstance(id, 'AI'));
  G.players.AI.hand = [];
  G.players.AI.field = [null, null, null, null, null];
  G.players.AI.underworld = [];
  G.players.AI.partner = createCardInstance(STARTER_DECKS[aiKey].partner, 'AI');
  G.players.AI.partner.isPartner = true;
  G.players.AI.partnerInZone = true;

  drawOpeningHandWithLevel0Guarantee('PLAYER', 5);
  drawOpeningHandWithLevel0Guarantee('AI', 5);
  inspectCard(G.players.PLAYER.partner);
  startTurn('PLAYER', true);
}

window.addEventListener('DOMContentLoaded', () => {
  scene3D = new SupernovaScene3D(
    document.getElementById('three-canvas'),
    document.getElementById('canvas-container'),
    {
      onObjectClick: (data) => {
        if (data.card) inspectCard(data.card);
        if (data.type === 'CARD_FIELD' && data.owner === 'PLAYER' && G.phase === 'BATTLE') {
          const card = G.players.PLAYER.field[data.slotIndex];
          if (card && card.position === 'VERTICAL' && !card.attackedThisTurn) {
            const aiIdx = G.players.AI.field.findIndex(c => c !== null);
            executeAttack('PLAYER', data.slotIndex, aiIdx === -1 ? 'DIRECT' : aiIdx);
          }
        }
      }
    }
  );

  document.getElementById('btn-next-phase').addEventListener('click', () => {
    if (G.phase === 'MAIN1') {
      if (G.turn === 1) { startTurn('AI', false); return; }
      G.phase = 'BATTLE';
      refreshAll();
    } else if (G.phase === 'BATTLE') { G.phase = 'MAIN2'; refreshAll(); }
    else startTurn('AI', false);
  });
  document.getElementById('btn-end-turn').addEventListener('click', () => startTurn('AI', false));
  document.getElementById('btn-cam-toggle').addEventListener('click', () => scene3D.toggleCamera());
  document.getElementById('btn-launch-match').addEventListener('click', () => {
    document.getElementById('modal-setup').classList.add('hidden');
    initMatch();
  });

  initMatch();
});
