import * as THREE from '../node_modules/three/build/three.module.js';

export const SLOT_X = [-4.4, -2.2, 0.0, 2.2, 4.4];
export const PLAYER_Z = 2.45;
export const AI_Z = -2.45;

export class SupernovaScene3D {
  constructor(canvas, container, callbacks) {
    this.canvas = canvas;
    this.container = container;
    this.callbacks = callbacks;
    this.textureCache = new Map();
    this.artImages = new Map();
    this.mythicAuraGroups = [];
    this.activeAnimations = [];
    this.cameraPresetIndex = 0;
    this.presets = [
      { pos: new THREE.Vector3(0, 12.2, 11.4), look: new THREE.Vector3(0, 0, -0.4), label: 'Commander View' },
      { pos: new THREE.Vector3(0, 15.8, 4.2),  look: new THREE.Vector3(0, 0, -0.2), label: 'Tactical Top-Down' },
      { pos: new THREE.Vector3(-6.2, 9.5, 10.5), look: new THREE.Vector3(0, 0, -0.3), label: 'Cinematic Angle' }
    ];
    this.init();
  }

  init() {
    const w = this.container.clientWidth || 800;
    const h = this.container.clientHeight || 500;

    this.scene = new THREE.Scene();
    this.scene.background = new THREE.Color(0x0b1021);

    this.camera = new THREE.PerspectiveCamera(42, w / h, 0.1, 200);
    this.camera.position.copy(this.presets[0].pos);
    this.camera.lookAt(this.presets[0].look);

    this.renderer = new THREE.WebGLRenderer({ canvas: this.canvas, antialias: true });
    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
    this.renderer.setSize(w, h);

    this.raycaster = new THREE.Raycaster();
    this.mouseNDC = new THREE.Vector2();

    this.ambientLight = new THREE.AmbientLight(0xfff4d8, 0.85);
    this.dirLight = new THREE.DirectionalLight(0xffd27d, 1.15);
    this.dirLight.position.set(6, 15, 8);
    this.pointLight = new THREE.PointLight(0xffaa44, 1.0, 45);
    this.pointLight.position.set(0, 5.5, -2.5);
    this.scene.add(this.ambientLight, this.dirLight, this.pointLight);

    this.boardGroup = new THREE.Group();
    this.cardsGroup = new THREE.Group();
    this.fxGroup = new THREE.Group();
    this.celestialGroup = new THREE.Group();
    this.scene.add(this.boardGroup, this.cardsGroup, this.fxGroup, this.celestialGroup);

    this.buildArena();
    this.buildCelestialBodies();

    window.addEventListener('resize', () => this.onResize());
    this.canvas.addEventListener('click', (e) => this.onClick(e));

    const loop = (now) => {
      requestAnimationFrame(loop);
      this.animate(now);
    };
    requestAnimationFrame(loop);
  }

  buildArena() {
    const tableGeom = new THREE.BoxGeometry(17.6, 0.35, 10.6);
    const tableMat = new THREE.MeshStandardMaterial({ color: 0x13192b, roughness: 0.55, metalness: 0.25 });
    const tableMesh = new THREE.Mesh(tableGeom, tableMat);
    tableMesh.position.set(0, -0.25, 0);
    this.boardGroup.add(tableMesh);

    const divGeom = new THREE.BoxGeometry(15.8, 0.04, 0.09);
    const divMat = new THREE.MeshBasicMaterial({ color: 0xd4a338 });
    const divMesh = new THREE.Mesh(divGeom, divMat);
    divMesh.position.set(0, -0.05, 0);
    this.boardGroup.add(divMesh);

    const createSlotPedestal = (x, z, colorHex, meta) => {
      const frameGeom = new THREE.BoxGeometry(1.92, 0.08, 2.38);
      const frameMat = new THREE.MeshStandardMaterial({ color: colorHex, roughness: 0.4, metalness: 0.3 });
      const frame = new THREE.Mesh(frameGeom, frameMat);
      frame.position.set(x, -0.05, z);
      frame.userData = meta;
      this.boardGroup.add(frame);

      const innerGeom = new THREE.BoxGeometry(1.76, 0.09, 2.22);
      const innerMat = new THREE.MeshStandardMaterial({ color: 0x0b0f1c, roughness: 0.6 });
      const inner = new THREE.Mesh(innerGeom, innerMat);
      inner.position.set(x, -0.04, z);
      inner.userData = meta;
      this.boardGroup.add(inner);
    };

    for (let i = 0; i < 5; i++) {
      createSlotPedestal(SLOT_X[i], PLAYER_Z, 0x2b4c7e, { type: 'SLOT', owner: 'PLAYER', slotIndex: i });
      createSlotPedestal(SLOT_X[i], AI_Z, 0x6e2b42, { type: 'SLOT', owner: 'AI', slotIndex: i });
    }

    createSlotPedestal(-6.9, PLAYER_Z, 0xd4a338, { type: 'PARTNER_ZONE', owner: 'PLAYER' });
    createSlotPedestal(-6.9, AI_Z, 0xd4a338, { type: 'PARTNER_ZONE', owner: 'AI' });

    createSlotPedestal(6.7, PLAYER_Z + 0.5, 0x2d6a4f, { type: 'DECK_ZONE', owner: 'PLAYER' });
    createSlotPedestal(6.7, AI_Z - 0.5, 0x2d6a4f, { type: 'DECK_ZONE', owner: 'AI' });

    createSlotPedestal(6.7, PLAYER_Z - 1.55, 0x7209b7, { type: 'UW_ZONE', owner: 'PLAYER' });
    createSlotPedestal(6.7, AI_Z + 1.55, 0x7209b7, { type: 'UW_ZONE', owner: 'AI' });
  }

  buildCelestialBodies() {
    const orbGeom = new THREE.SphereGeometry(1.15, 28, 20);
    const orbMat = new THREE.MeshBasicMaterial({ color: 0xffbe3d });
    this.sunMesh = new THREE.Mesh(orbGeom, orbMat);
    this.sunMesh.position.set(0, 4.1, -6.4);
    this.celestialGroup.add(this.sunMesh);

    const ringGeom = new THREE.RingGeometry(1.45, 1.72, 42);
    const ringMat = new THREE.MeshBasicMaterial({ color: 0xffdf7a, transparent: true, opacity: 0.7, side: THREE.DoubleSide });
    this.moonRingMesh = new THREE.Mesh(ringGeom, ringMat);
    this.moonRingMesh.position.set(0, 4.1, -6.4);
    this.moonRingMesh.rotation.x = 0.55;
    this.celestialGroup.add(this.moonRingMesh);

    const starCount = 260;
    const positions = new Float32Array(starCount * 3);
    for (let i = 0; i < starCount; i++) {
      positions[i * 3] = (Math.random() - 0.5) * 42;
      positions[i * 3 + 1] = Math.random() * 14 - 1;
      positions[i * 3 + 2] = -7 - Math.random() * 18;
    }
    const starGeom = new THREE.BufferGeometry();
    starGeom.setAttribute('position', new THREE.Float32BufferAttribute(positions, 3));
    const starMat = new THREE.PointsMaterial({ color: 0xaaccff, size: 0.16, transparent: true, opacity: 0.8 });
    this.starFieldPoints = new THREE.Points(starGeom, starMat);
    this.celestialGroup.add(this.starFieldPoints);
  }

  updateCelestialCycle(cycle) {
    if (cycle === 'DAY') {
      this.scene.background.setHex(0x11192e);
      this.ambientLight.color.setHex(0xfff1d0);
      this.ambientLight.intensity = 0.9;
      this.dirLight.color.setHex(0xffcf6e);
      this.dirLight.intensity = 1.2;
      this.pointLight.color.setHex(0xff9f38);
      this.sunMesh.material.color.setHex(0xffb733);
      this.moonRingMesh.material.color.setHex(0xffe484);
    } else {
      this.scene.background.setHex(0x060913);
      this.ambientLight.color.setHex(0x7c98d6);
      this.ambientLight.intensity = 0.7;
      this.dirLight.color.setHex(0x62b6ff);
      this.dirLight.intensity = 1.0;
      this.pointLight.color.setHex(0x38bdf8);
      this.sunMesh.material.color.setHex(0x38bdf8);
      this.moonRingMesh.material.color.setHex(0x93c5fd);
    }
  }

  toggleCamera() {
    this.cameraPresetIndex = (this.cameraPresetIndex + 1) % this.presets.length;
    const preset = this.presets[this.cameraPresetIndex];
    this.camera.position.copy(preset.pos);
    this.camera.lookAt(preset.look);
    return preset.label;
  }

  ensureArtLoaded(card) {
    if (!card || !card.artUrl) return null;
    if (this.artImages.has(card.id)) {
      const entry = this.artImages.get(card.id);
      return entry.loaded ? entry.img : null;
    }
    const img = new Image();
    const entry = { img, loaded: false };
    this.artImages.set(card.id, entry);
    img.onload = () => {
      entry.loaded = true;
      this.textureCache.clear();
      if (this._lastBoardState) {
        this.rebuildBoard(this._lastBoardState.G, this._lastBoardState.helpers);
      }
    };
    img.src = card.artUrl;
    return null;
  }

  createCardTexture(card, stats, dayOn, nightOn, sacReady, isSelected, isSacSelected, isOnField = true) {
    const artImg = this.ensureArtLoaded(card);
    const hasArt = !!artImg;
    const atkDelta = stats.atk - card.baseAtk;
    const defDelta = stats.def - card.baseDef;
    const cacheKey = `${card.id}_${stats.atk}_${stats.def}_${atkDelta}_${defDelta}_${dayOn}_${nightOn}_${sacReady}_${isSelected}_${isSacSelected}_${card.position}_${isOnField}_${hasArt}`;
    if (this.textureCache.has(cacheKey)) return this.textureCache.get(cacheKey);

    const cvs = document.createElement('canvas');
    cvs.width = 256;
    cvs.height = 356;
    const ctx = cvs.getContext('2d');

    const isMythic = !!card.mythicCreature;
    const isAtkStance = card.position === 'VERTICAL';
    const isAethelgardHoriz = card.id === 'SN-20' && nightOn && card.position === 'HORIZONTAL';
    const frameColors = isMythic
      ? ['#2d1b06', '#b45309', '#fbbf24']
      : ({
          Attack: ['#3b1219', '#991b1b', '#f87171'],
          Defense: ['#0f253e', '#1d4ed8', '#60a5fa'],
          Support: ['#0d2e26', '#047857', '#34d399']
        }[card.type] || ['#1e293b', '#475569', '#94a3b8']);

    const grad = ctx.createLinearGradient(0, 0, 256, 356);
    grad.addColorStop(0, frameColors[0]);
    grad.addColorStop(1, '#090d16');
    ctx.fillStyle = grad;
    ctx.fillRect(0, 0, 256, 356);

    ctx.lineWidth = isSelected || isSacSelected ? 10 : (isMythic ? 8 : 6);
    ctx.strokeStyle = isSacSelected ? '#f59e0b' : (isSelected ? '#38bdf8' : frameColors[2]);
    ctx.strokeRect(4, 4, 248, 348);

    ctx.fillStyle = 'rgba(0,0,0,0.68)';
    ctx.fillRect(12, 12, 232, 32);
    ctx.fillStyle = isMythic ? '#fde047' : '#ffffff';
    ctx.font = 'bold 15px monospace';
    ctx.fillText(`LEVEL ${card.level}${isMythic ? ' · MYTHIC' : ' · ' + card.type.toUpperCase()}`, 18, 33);

    ctx.fillStyle = '#fbbf24';
    ctx.font = 'bold 16px sans-serif';
    ctx.fillText(card.level === 0 ? '○' : '★'.repeat(card.level), 198, 33);

    ctx.fillStyle = '#f8fafc';
    ctx.font = 'bold 15px sans-serif';
    ctx.fillText(card.name.slice(0, 24), 16, 63);

    // Artwork box
    if (artImg) {
      ctx.save();
      ctx.beginPath();
      ctx.rect(18, 72, 220, 124);
      ctx.clip();
      const aspect = artImg.width / artImg.height;
      const boxW = 220, boxH = 124;
      const drawW = boxW;
      const drawH = drawW / aspect;
      ctx.drawImage(artImg, 18, 72 - (drawH - boxH) * 0.25, drawW, drawH);
      ctx.restore();
    } else {
      const artGrad = ctx.createRadialGradient(128, 134, 10, 128, 134, 85);
      if (card.type === 'Attack') {
        artGrad.addColorStop(0, '#fbbf24');
        artGrad.addColorStop(0.5, '#dc2626');
        artGrad.addColorStop(1, '#1e1b4b');
      } else if (card.type === 'Defense') {
        artGrad.addColorStop(0, '#bae6fd');
        artGrad.addColorStop(0.5, '#2563eb');
        artGrad.addColorStop(1, '#0f172a');
      } else {
        artGrad.addColorStop(0, '#a7f3d0');
        artGrad.addColorStop(0.5, '#059669');
        artGrad.addColorStop(1, '#0f172a');
      }
      ctx.fillStyle = artGrad;
      ctx.fillRect(18, 72, 220, 124);
    }
    ctx.strokeStyle = frameColors[2];
    ctx.lineWidth = isMythic ? 3 : 2;
    ctx.strokeRect(18, 72, 220, 124);

    // Bold Stance Banner: ATTACK ACTIVE vs DEFENSE ACTIVE
    if (isOnField) {
      const stanceBg = isAtkStance ? '#b91c1c' : (isAethelgardHoriz ? '#7c3aed' : '#1d4ed8');
      const stanceBorder = isAtkStance ? '#fca5a5' : (isAethelgardHoriz ? '#ddd6fe' : '#93c5fd');
      const stanceLabel = isAtkStance ? '⚔ ATTACK ACTIVE' : (isAethelgardHoriz ? '🛡 DEF-ATK ACTIVE' : '🛡 DEFENSE ACTIVE');
      ctx.fillStyle = stanceBg;
      ctx.fillRect(18, 200, 220, 24);
      ctx.strokeStyle = stanceBorder;
      ctx.lineWidth = 1.8;
      ctx.strokeRect(18, 200, 220, 24);
      ctx.fillStyle = '#ffffff';
      ctx.font = 'bold 14px monospace';
      ctx.textAlign = 'center';
      ctx.fillText(stanceLabel, 128, 217);
      ctx.textAlign = 'left';
    } else {
      ctx.fillStyle = '#78350f';
      ctx.fillRect(18, 200, 220, 24);
      ctx.strokeStyle = '#fbbf24';
      ctx.lineWidth = 1.8;
      ctx.strokeRect(18, 200, 220, 24);
      ctx.fillStyle = '#fef08a';
      ctx.font = 'bold 14px monospace';
      ctx.textAlign = 'center';
      ctx.fillText('★ PARTNER ZONE', 128, 217);
      ctx.textAlign = 'left';
    }

    ctx.fillStyle = 'rgba(9, 13, 22, 0.88)';
    ctx.fillRect(18, 228, 220, 48);
    ctx.font = 'bold 13px monospace';
    ctx.fillStyle = dayOn ? '#fde047' : '#64748b';
    ctx.fillText(`☀ DAY:${dayOn ? 'ON' : 'OFF'}`, 24, 247);
    ctx.fillStyle = nightOn ? '#38bdf8' : '#64748b';
    ctx.fillText(`🌙 NGT:${nightOn ? 'ON' : 'OFF'}`, 128, 247);

    const hasStatEffect = atkDelta !== 0 || defDelta !== 0;
    ctx.font = 'bold 12px monospace';
    if (hasStatEffect) {
      ctx.fillStyle = (atkDelta > 0 || defDelta > 0) ? '#4ade80' : '#fb7185';
      const fxParts = [];
      if (atkDelta !== 0) fxParts.push(`ATK${atkDelta > 0 ? '+' : ''}${atkDelta}`);
      if (defDelta !== 0) fxParts.push(`DEF${defDelta > 0 ? '+' : ''}${defDelta}`);
      ctx.fillText(`⚡ FX: ${fxParts.join(' ')}`, 24, 267);
    } else {
      ctx.fillStyle = isMythic ? '#fde047' : (sacReady ? '#4ade80' : '#f97316');
      ctx.fillText(isMythic ? `★ ${card.mythicCreature.toUpperCase()}` : (sacReady ? 'SACRIFICE: READY' : 'SAC COOLDOWN (1T)'), 24, 267);
    }

    const atkActiveOnBoard = isOnField && isAtkStance;
    const defActiveOnBoard = isOnField && !isAtkStance;

    // ATK Box
    ctx.fillStyle = atkDelta > 0
      ? 'rgba(20, 83, 45, 0.92)'
      : (atkDelta < 0 ? 'rgba(136, 19, 55, 0.92)' : (atkActiveOnBoard ? 'rgba(127, 29, 29, 0.85)' : '#0f172a'));
    ctx.fillRect(14, 282, 111, 58);
    ctx.strokeStyle = atkDelta > 0 ? '#4ade80' : (atkDelta < 0 ? '#fb7185' : (atkActiveOnBoard ? '#f87171' : '#334155'));
    ctx.lineWidth = (atkActiveOnBoard || atkDelta !== 0) ? 3 : 1.5;
    ctx.strokeRect(14, 282, 111, 58);
    ctx.font = 'bold 11px monospace';
    ctx.fillStyle = atkDelta > 0 ? '#86efac' : (atkDelta < 0 ? '#fda4af' : (atkActiveOnBoard ? '#fecaca' : '#64748b'));
    ctx.fillText(atkActiveOnBoard ? '⚔ ATK ●ACT' : '⚔ ATK', 20, 298);
    ctx.font = 'bold 21px monospace';
    ctx.fillStyle = atkDelta > 0 ? '#4ade80' : (atkDelta < 0 ? '#fb7185' : (atkActiveOnBoard ? '#ffffff' : '#94a3b8'));
    ctx.fillText(`${stats.atk}${atkDelta > 0 ? '▲' : (atkDelta < 0 ? '▼' : '')}`, 20, 328);

    // DEF Box
    ctx.fillStyle = defDelta > 0
      ? 'rgba(20, 83, 45, 0.92)'
      : (defDelta < 0 ? 'rgba(136, 19, 55, 0.92)' : (defActiveOnBoard ? 'rgba(30, 58, 138, 0.85)' : '#0f172a'));
    ctx.fillRect(131, 282, 111, 58);
    ctx.strokeStyle = defDelta > 0 ? '#4ade80' : (defDelta < 0 ? '#fb7185' : (defActiveOnBoard ? '#60a5fa' : '#334155'));
    ctx.lineWidth = (defActiveOnBoard || defDelta !== 0) ? 3 : 1.5;
    ctx.strokeRect(131, 282, 111, 58);
    ctx.font = 'bold 11px monospace';
    ctx.fillStyle = defDelta > 0 ? '#86efac' : (defDelta < 0 ? '#fda4af' : (defActiveOnBoard ? '#bfdbfe' : '#64748b'));
    ctx.fillText(defActiveOnBoard ? '🛡 DEF ●ACT' : '🛡 DEF', 137, 298);
    ctx.font = 'bold 21px monospace';
    ctx.fillStyle = defDelta > 0 ? '#4ade80' : (defDelta < 0 ? '#fb7185' : (defActiveOnBoard ? '#ffffff' : '#94a3b8'));
    ctx.fillText(`${stats.def}${defDelta > 0 ? '▲' : (defDelta < 0 ? '▼' : '')}`, 137, 328);

    const tex = new THREE.CanvasTexture(cvs);
    this.textureCache.set(cacheKey, tex);
    return tex;
  }

  createMythicPartnerAura(auraStyle, x, z) {
    const group = new THREE.Group();
    group.position.set(x, 0.45, z);
    group.userData = { auraStyle };

    if (auraStyle === 'phoenix') {
      // Blazing solar crest + twin flame wing halos
      const halo = new THREE.Mesh(
        new THREE.RingGeometry(0.65, 0.85, 28),
        new THREE.MeshBasicMaterial({ color: 0xfbbf24, transparent: true, opacity: 0.72, side: THREE.DoubleSide })
      );
      halo.rotation.x = -Math.PI / 2;
      group.add(halo);

      const leftWing = new THREE.Mesh(
        new THREE.RingGeometry(0.35, 0.52, 20),
        new THREE.MeshBasicMaterial({ color: 0xf97316, transparent: true, opacity: 0.8, side: THREE.DoubleSide })
      );
      leftWing.position.set(-0.65, 0.35, 0);
      leftWing.rotation.y = 0.55;
      group.add(leftWing);

      const rightWing = new THREE.Mesh(
        new THREE.RingGeometry(0.35, 0.52, 20),
        new THREE.MeshBasicMaterial({ color: 0xf97316, transparent: true, opacity: 0.8, side: THREE.DoubleSide })
      );
      rightWing.position.set(0.65, 0.35, 0);
      rightWing.rotation.y = -0.55;
      group.add(rightWing);

      const core = new THREE.Mesh(
        new THREE.SphereGeometry(0.18, 12, 10),
        new THREE.MeshBasicMaterial({ color: 0xfef08a })
      );
      core.position.set(0, 0.52, 0);
      group.add(core);
    } else if (auraStyle === 'leviathan') {
      // Twin sapphire cosmic tide rings + 4 orbiting lunar rune crystals
      const outerTide = new THREE.Mesh(
        new THREE.RingGeometry(0.75, 0.92, 32),
        new THREE.MeshBasicMaterial({ color: 0x38bdf8, transparent: true, opacity: 0.75, side: THREE.DoubleSide })
      );
      outerTide.rotation.x = -Math.PI / 2 + 0.25;
      group.add(outerTide);

      const innerTide = new THREE.Mesh(
        new THREE.RingGeometry(0.45, 0.58, 28),
        new THREE.MeshBasicMaterial({ color: 0x60a5fa, transparent: true, opacity: 0.8, side: THREE.DoubleSide })
      );
      innerTide.rotation.x = -Math.PI / 2 - 0.35;
      innerTide.position.y = 0.28;
      group.add(innerTide);

      for (let i = 0; i < 4; i++) {
        const a = (i / 4) * Math.PI * 2;
        const crystal = new THREE.Mesh(
          new THREE.SphereGeometry(0.11, 8, 8),
          new THREE.MeshBasicMaterial({ color: 0xbae6fd })
        );
        crystal.position.set(Math.cos(a) * 0.82, 0.22, Math.sin(a) * 0.82);
        group.add(crystal);
      }
    } else if (auraStyle === 'kitsune') {
      // 9 glowing celestial tail-fire spirit orbs orbiting around an eclipse ring
      const shrineRing = new THREE.Mesh(
        new THREE.RingGeometry(0.62, 0.72, 32),
        new THREE.MeshBasicMaterial({ color: 0x34d399, transparent: true, opacity: 0.65, side: THREE.DoubleSide })
      );
      shrineRing.rotation.x = -Math.PI / 2;
      group.add(shrineRing);

      for (let i = 0; i < 9; i++) {
        const a = (i / 9) * Math.PI * 2;
        const orb = new THREE.Mesh(
          new THREE.SphereGeometry(0.095, 10, 8),
          new THREE.MeshBasicMaterial({ color: i % 2 === 0 ? 0xfde047 : 0x6ee7b7 })
        );
        orb.position.set(Math.cos(a) * 0.86, 0.26 + Math.sin(a * 3) * 0.14, Math.sin(a) * 0.86);
        group.add(orb);
      }
    }

    this.cardsGroup.add(group);
    this.mythicAuraGroups.push(group);
  }

  rebuildBoard(G, helpers) {
    this._lastBoardState = { G, helpers };
    this.mythicAuraGroups = [];
    while (this.cardsGroup.children.length > 0) {
      this.cardsGroup.remove(this.cardsGroup.children[0]);
    }

    const renderSide = (playerKey, zCoord) => {
      const p = G.players[playerKey];
      for (let i = 0; i < 5; i++) {
        const card = p.field[i];
        if (!card) continue;
        const isSelected = G.selectedSource && G.selectedSource.zone === 'FIELD' &&
                           G.selectedSource.owner === playerKey && G.selectedSource.index === i;
        const isSacSelected = G.pendingSummon && G.pendingSummon.selectedSlots.includes(i) && playerKey === 'PLAYER';
        const stats = helpers.getEffectiveStats(card);
        const dayOn = helpers.isDayActiveFor(card);
        const nightOn = helpers.isNightActiveFor(card);
        const sacReady = card.turnSummoned < G.turn || card.bypassCooldownThisTurn;

        const tex = this.createCardTexture(card, stats, dayOn, nightOn, sacReady, isSelected, isSacSelected, true);
        const geom = new THREE.BoxGeometry(1.56, 0.08, 2.08);
        const mat = new THREE.MeshStandardMaterial({ map: tex, roughness: 0.35 });
        const mesh = new THREE.Mesh(geom, mat);
        mesh.position.set(SLOT_X[i], isSelected || isSacSelected ? 0.22 : 0.06, zCoord);
        mesh.rotation.y = card.position === 'HORIZONTAL' ? Math.PI / 2 : 0;
        mesh.userData = { type: 'CARD_FIELD', owner: playerKey, slotIndex: i, card };
        this.cardsGroup.add(mesh);

        // Glowing 3D Stance Base Plate (Red = Attack Active, Blue = Defense Active, Green = Effect Buff Active)
        const isBuffed = (card.position === 'VERTICAL' && stats.atk > card.baseAtk) || (card.position === 'HORIZONTAL' && stats.def > card.baseDef);
        const isDebuffed = (card.position === 'VERTICAL' && stats.atk < card.baseAtk) || (card.position === 'HORIZONTAL' && stats.def < card.baseDef);
        const stanceColor = isBuffed ? 0x22c55e : (isDebuffed ? 0xf43f5e : (card.position === 'VERTICAL' ? 0xef4444 : 0x38bdf8));
        const stancePad = new THREE.Mesh(
          new THREE.BoxGeometry(1.76, 0.014, 2.28),
          new THREE.MeshBasicMaterial({ color: stanceColor, transparent: true, opacity: 0.52 })
        );
        stancePad.rotation.y = card.position === 'HORIZONTAL' ? Math.PI / 2 : 0;
        stancePad.position.set(SLOT_X[i], 0.014, zCoord);
        this.cardsGroup.add(stancePad);

        if (card.auraStyle) {
          this.createMythicPartnerAura(card.auraStyle, SLOT_X[i], zCoord);
        }
      }

      if (p.partnerInZone && p.partner) {
        const isSel = G.selectedSource && G.selectedSource.zone === 'PARTNER' && G.selectedSource.owner === playerKey;
        const stats = helpers.getEffectiveStats(p.partner);
        const pTex = this.createCardTexture(p.partner, stats, helpers.isDayActiveFor(p.partner), helpers.isNightActiveFor(p.partner), true, isSel, false, false);
        const pGeom = new THREE.BoxGeometry(1.56, 0.1, 2.08);
        const pMat = new THREE.MeshStandardMaterial({ map: pTex, roughness: 0.3 });
        const pMesh = new THREE.Mesh(pGeom, pMat);
        pMesh.position.set(-6.9, 0.12, zCoord);
        pMesh.userData = { type: 'PARTNER_CARD', owner: playerKey, card: p.partner };
        this.cardsGroup.add(pMesh);

        if (p.partner.auraStyle) {
          this.createMythicPartnerAura(p.partner.auraStyle, -6.9, zCoord);
        }
      }

      if (p.deck.length > 0) {
        const stackH = Math.max(0.08, (p.deck.length / 40) * 0.75);
        const dGeom = new THREE.BoxGeometry(1.42, stackH, 1.9);
        const dMat = new THREE.MeshStandardMaterial({ color: 0x1e3a5f });
        const dMesh = new THREE.Mesh(dGeom, dMat);
        dMesh.position.set(6.7, stackH / 2, zCoord + (playerKey === 'PLAYER' ? 0.5 : -0.5));
        dMesh.userData = { type: 'DECK_STACK', owner: playerKey };
        this.cardsGroup.add(dMesh);
      }

      if (p.underworld.length > 0) {
        const topCard = p.underworld[p.underworld.length - 1];
        const stats = helpers.getEffectiveStats(topCard);
        const uwTex = this.createCardTexture(topCard, stats, false, false, false, false, false);
        const uwH = Math.min(0.6, 0.08 + p.underworld.length * 0.025);
        const uwGeom = new THREE.BoxGeometry(1.42, uwH, 1.9);
        const uwMat = new THREE.MeshStandardMaterial({ map: uwTex, color: 0xd8b4fe });
        const uwMesh = new THREE.Mesh(uwGeom, uwMat);
        uwMesh.position.set(6.7, uwH / 2, zCoord + (playerKey === 'PLAYER' ? -1.55 : 1.55));
        uwMesh.userData = { type: 'UW_STACK', owner: playerKey };
        this.cardsGroup.add(uwMesh);
      }
    };

    renderSide('PLAYER', PLAYER_Z);
    renderSide('AI', AI_Z);
  }

  spawnSummonBurst(playerKey, slotIndex, cardType) {
    const x = SLOT_X[slotIndex] || 0;
    const z = playerKey === 'PLAYER' ? PLAYER_Z : AI_Z;
    const colorHex = cardType === 'Attack' ? 0xf87171 : (cardType === 'Defense' ? 0x60a5fa : 0x34d399);

    const ringGeom = new THREE.RingGeometry(0.4, 0.75, 24);
    const ringMat = new THREE.MeshBasicMaterial({ color: colorHex, transparent: true, opacity: 0.95, side: THREE.DoubleSide });
    const ring = new THREE.Mesh(ringGeom, ringMat);
    ring.position.set(x, 0.15, z);
    ring.rotation.x = -Math.PI / 2;
    this.fxGroup.add(ring);

    const start = performance.now();
    this.activeAnimations.push((now) => {
      const t = Math.min(1, (now - start) / 550);
      const s = 1 + t * 2.2;
      ring.scale.set(s, s, 1);
      ring.material.opacity = 1 - t;
      if (t >= 1) {
        this.fxGroup.remove(ring);
        return false;
      }
      return true;
    });
  }

  triggerAttackAnim(atkOwner, atkSlot, defOwner, defSlot) {
    const startX = SLOT_X[atkSlot] || 0;
    const startZ = atkOwner === 'PLAYER' ? PLAYER_Z : AI_Z;
    const endX = SLOT_X[defSlot] !== undefined ? SLOT_X[defSlot] : 0;
    const endZ = defOwner === 'PLAYER' ? PLAYER_Z : AI_Z;

    const orbGeom = new THREE.SphereGeometry(0.28, 12, 10);
    const orbMat = new THREE.MeshBasicMaterial({ color: 0xfbbf24 });
    const orb = new THREE.Mesh(orbGeom, orbMat);
    orb.position.set(startX, 0.45, startZ);
    this.fxGroup.add(orb);

    const start = performance.now();
    this.activeAnimations.push((now) => {
      const t = Math.min(1, (now - start) / 380);
      orb.position.x = startX + (endX - startX) * t;
      orb.position.z = startZ + (endZ - startZ) * t;
      orb.position.y = 0.35 + Math.sin(t * Math.PI) * 1.1;
      if (t >= 1) {
        this.fxGroup.remove(orb);
        this.spawnSummonBurst(defOwner, defSlot, 'Attack');
        return false;
      }
      return true;
    });
  }

  onClick(e) {
    const rect = this.renderer.domElement.getBoundingClientRect();
    this.mouseNDC.x = ((e.clientX - rect.left) / rect.width) * 2 - 1;
    this.mouseNDC.y = -((e.clientY - rect.top) / rect.height) * 2 + 1;

    this.raycaster.setFromCamera(this.mouseNDC, this.camera);
    const hits = this.raycaster.intersectObjects([this.cardsGroup, this.boardGroup], true);
    if (hits.length > 0 && hits[0].object.userData && this.callbacks.onObjectClick) {
      this.callbacks.onObjectClick(hits[0].object.userData);
    }
  }

  onResize() {
    const w = this.container.clientWidth;
    const h = this.container.clientHeight;
    this.camera.aspect = w / h;
    this.camera.updateProjectionMatrix();
    this.renderer.setSize(w, h);
  }

  animate(now) {
    if (this.moonRingMesh) this.moonRingMesh.rotation.z = now * 0.0005;
    if (this.starFieldPoints) this.starFieldPoints.rotation.y = now * 0.00005;
    for (const aura of this.mythicAuraGroups) {
      aura.rotation.y = now * 0.0009;
      aura.position.y = 0.44 + Math.sin(now * 0.0025) * 0.09;
    }
    for (let i = this.activeAnimations.length - 1; i >= 0; i--) {
      if (!this.activeAnimations[i](now)) this.activeAnimations.splice(i, 1);
    }
    this.renderer.render(this.scene, this.camera);
  }
}
