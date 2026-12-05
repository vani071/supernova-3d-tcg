import * as THREE from '../node_modules/three/build/three.module.js';
import { GLTFLoader } from '../node_modules/three/examples/jsm/loaders/GLTFLoader.js';
import { DRACOLoader } from '../node_modules/three/examples/jsm/loaders/DRACOLoader.js';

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
    this.pbrTexCache = new Map();
    this.gltfCache = new Map();
    this.assetManifest = { models: {}, pbr: {} };
    this.mythicAuraGroups = [];
    this.floating3DModels = [];
    this.activeAnimations = [];
    this.texLoader = new THREE.TextureLoader();
    this.gltfLoader = new GLTFLoader();
    const dracoLoader = new DRACOLoader();
    dracoLoader.setDecoderPath('../node_modules/three/examples/jsm/libs/draco/');
    this.gltfLoader.setDRACOLoader(dracoLoader);
    this.cameraPresetIndex = 0;
    this.presets = [
      { pos: new THREE.Vector3(0, 12.2, 11.4), look: new THREE.Vector3(0, 0, -0.4), label: 'Commander View' },
      { pos: new THREE.Vector3(0, 15.8, 4.2),  look: new THREE.Vector3(0, 0, -0.2), label: 'Tactical Top-Down' },
      { pos: new THREE.Vector3(-6.2, 9.5, 10.5), look: new THREE.Vector3(0, 0, -0.3), label: 'Cinematic Angle' }
    ];
    this.init();
    this.loadAssetManifest();
  }

  async loadAssetManifest() {
    try {
      const res = await fetch('./assets/models/manifest.json');
      if (!res.ok) return;
      const data = await res.json();
      this.assetManifest = { models: data.models || {}, pbr: data.pbr || {} };
      if (this._lastBoardState) {
        this.rebuildBoard(this._lastBoardState.G, this._lastBoardState.helpers);
      }
    } catch {
      // Manifest is optional; silently continue with procedural cards & auras
    }
  }

  applyPBRMapsToCardMaterial(mat, card) {
    const pbr = this.assetManifest.pbr && this.assetManifest.pbr[card.id];
    if (!pbr) return;
    const getTex = (url) => {
      if (!url) return null;
      if (!this.pbrTexCache.has(url)) {
        this.pbrTexCache.set(url, this.texLoader.load(url));
      }
      return this.pbrTexCache.get(url);
    };
    if (pbr.normalMap) {
      mat.normalMap = getTex(pbr.normalMap);
      mat.normalScale = new THREE.Vector2(0.55, 0.55);
    }
    if (pbr.roughnessMap) {
      mat.roughnessMap = getTex(pbr.roughnessMap);
      mat.metalness = card.mythicCreature ? 0.35 : 0.18;
    }
  }

  attachCard3DModel(card, x, z, isPartnerZone = false) {
    const info = this.assetManifest.models && this.assetManifest.models[card.id];
    if (!info || !info.modelUrl) return;

    const placeClone = (sceneTemplate) => {
      const clone = sceneTemplate.clone(true);
      const box = new THREE.Box3().setFromObject(clone);
      const size = new THREE.Vector3();
      const center = new THREE.Vector3();
      box.getSize(size);
      box.getCenter(center);
      const maxDim = Math.max(size.x, size.y, size.z) || 1;
      const targetScale = (info.target_scale || 1.35) * (isPartnerZone ? 0.85 : 1.0);
      const scaleFactor = targetScale / maxDim;
      clone.scale.setScalar(scaleFactor);
      clone.position.set(
        x - center.x * scaleFactor,
        (info.hover_height || 0.48) - box.min.y * scaleFactor,
        z - center.z * scaleFactor
      );
      clone.userData = { baseY: clone.position.y, phase: x * 0.7 + z };
      this.cardsGroup.add(clone);
      this.floating3DModels.push(clone);
    };

    const cached = this.gltfCache.get(card.id);
    if (cached && cached.scene) {
      placeClone(cached.scene);
      return;
    }
    if (cached === 'LOADING' || cached === 'FAILED') return;

    this.gltfCache.set(card.id, 'LOADING');
    this.gltfLoader.load(
      info.modelUrl,
      (gltf) => {
        this.gltfCache.set(card.id, gltf);
        if (this._lastBoardState) {
          this.rebuildBoard(this._lastBoardState.G, this._lastBoardState.helpers);
        }
      },
      undefined,
      () => {
        this.gltfCache.set(card.id, 'FAILED');
      }
    );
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

  createNebulaSkyTexture(mode) {
    const cvs = document.createElement('canvas');
    cvs.width = 512;
    cvs.height = 256;
    const ctx = cvs.getContext('2d');
    const bg = ctx.createLinearGradient(0, 0, 512, 256);
    if (mode === 'DAY') {
      bg.addColorStop(0, '#070a1c');
      bg.addColorStop(0.5, '#191330');
      bg.addColorStop(1, '#090b18');
    } else {
      bg.addColorStop(0, '#02040d');
      bg.addColorStop(0.5, '#09122d');
      bg.addColorStop(1, '#040614');
    }
    ctx.fillStyle = bg;
    ctx.fillRect(0, 0, 512, 256);
    const clouds = mode === 'DAY'
      ? [[115, 92, 120, 'rgba(245,158,11,0.32)'], [260, 125, 155, 'rgba(236,72,153,0.22)'], [390, 95, 130, 'rgba(56,189,248,0.25)'], [256, 128, 95, 'rgba(253,224,71,0.26)']]
      : [[110, 95, 130, 'rgba(56,189,248,0.34)'], [260, 120, 160, 'rgba(124,58,237,0.30)'], [395, 100, 135, 'rgba(16,185,129,0.24)'], [256, 132, 95, 'rgba(96,165,250,0.28)']];
    for (const [cx, cy, r, col] of clouds) {
      const g = ctx.createRadialGradient(cx, cy, 4, cx, cy, r);
      g.addColorStop(0, col);
      g.addColorStop(1, 'rgba(0,0,0,0)');
      ctx.fillStyle = g;
      ctx.fillRect(0, 0, 512, 256);
    }
    for (let i = 0; i < 240; i++) {
      const sx = (Math.sin(i * 127.1) * 0.5 + 0.5) * 512;
      const sy = (Math.sin(i * 311.7) * 0.5 + 0.5) * 256;
      ctx.fillStyle = i % 5 === 0 ? '#fde68a' : (i % 3 === 0 ? '#bae6fd' : '#ffffff');
      ctx.globalAlpha = 0.45 + (i % 6) * 0.09;
      ctx.beginPath();
      ctx.arc(sx, sy, (i % 7 === 0) ? 1.8 : 0.9, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.globalAlpha = 1;
    return new THREE.CanvasTexture(cvs);
  }

  createPlanetTexture(c1, c2, c3, bandColor) {
    const cvs = document.createElement('canvas');
    cvs.width = 256;
    cvs.height = 128;
    const ctx = cvs.getContext('2d');
    const g = ctx.createLinearGradient(0, 0, 0, 128);
    g.addColorStop(0, c1); g.addColorStop(0.45, c2); g.addColorStop(1, c3);
    ctx.fillStyle = g;
    ctx.fillRect(0, 0, 256, 128);
    ctx.fillStyle = bandColor;
    for (let y = 14; y < 118; y += 18) {
      ctx.globalAlpha = 0.24;
      ctx.fillRect(0, y, 256, 7);
    }
    ctx.globalAlpha = 1;
    return new THREE.CanvasTexture(cvs);
  }

  buildCelestialBodies() {
    this.floatingAsteroids = [];
    this.spaceComets = [];

    this.nebulaDayTex = this.createNebulaSkyTexture('DAY');
    this.nebulaNightTex = this.createNebulaSkyTexture('NIGHT');
    this.nebulaBackdropMesh = new THREE.Mesh(
      new THREE.PlaneGeometry(96, 48),
      new THREE.MeshBasicMaterial({ map: this.nebulaDayTex })
    );
    this.nebulaBackdropMesh.position.set(0, 7.2, -34);
    this.celestialGroup.add(this.nebulaBackdropMesh);

    this.sunMesh = new THREE.Mesh(
      new THREE.SphereGeometry(1.35, 28, 20),
      new THREE.MeshBasicMaterial({ color: 0xffbe3d })
    );
    this.sunMesh.position.set(0, 4.7, -8.8);
    this.celestialGroup.add(this.sunMesh);

    this.sunCoronaMesh = new THREE.Mesh(
      new THREE.SphereGeometry(1.82, 22, 16),
      new THREE.MeshBasicMaterial({ color: 0xffd56b, transparent: true, opacity: 0.22 })
    );
    this.sunCoronaMesh.position.set(0, 4.7, -8.8);
    this.celestialGroup.add(this.sunCoronaMesh);

    this.moonRingMesh = new THREE.Mesh(
      new THREE.RingGeometry(1.95, 2.22, 42),
      new THREE.MeshBasicMaterial({ color: 0xffdf7a, transparent: true, opacity: 0.72, side: THREE.DoubleSide })
    );
    this.moonRingMesh.position.set(0, 4.7, -8.8);
    this.moonRingMesh.rotation.x = 0.62;
    this.celestialGroup.add(this.moonRingMesh);

    this.moonRingMesh2 = new THREE.Mesh(
      new THREE.RingGeometry(2.55, 2.72, 44),
      new THREE.MeshBasicMaterial({ color: 0x38bdf8, transparent: true, opacity: 0.45, side: THREE.DoubleSide })
    );
    this.moonRingMesh2.position.set(0, 4.7, -8.8);
    this.moonRingMesh2.rotation.x = -0.78;
    this.moonRingMesh2.rotation.y = 0.4;
    this.celestialGroup.add(this.moonRingMesh2);

    this.moonRingMesh3 = new THREE.Mesh(
      new THREE.RingGeometry(3.25, 3.36, 48),
      new THREE.MeshBasicMaterial({ color: 0xa78bfa, transparent: true, opacity: 0.34, side: THREE.DoubleSide })
    );
    this.moonRingMesh3.position.set(0, 4.7, -8.8);
    this.moonRingMesh3.rotation.x = 1.1;
    this.moonRingMesh3.rotation.y = -0.35;
    this.celestialGroup.add(this.moonRingMesh3);

    // Ringed Gas Giant
    this.ringedPlanetGroup = new THREE.Group();
    this.ringedPlanetGroup.position.set(-12.2, 6.8, -16.5);
    this.ringedPlanetGroup.add(new THREE.Mesh(
      new THREE.SphereGeometry(2.05, 24, 18),
      new THREE.MeshStandardMaterial({ map: this.createPlanetTexture('#7c2d12', '#d97706', '#3b0764', '#fef08a') })
    ));
    const saturnRing = new THREE.Mesh(
      new THREE.RingGeometry(2.55, 3.55, 40),
      new THREE.MeshBasicMaterial({ color: 0xfbbf24, transparent: true, opacity: 0.55, side: THREE.DoubleSide })
    );
    saturnRing.rotation.x = Math.PI / 2 - 0.32;
    saturnRing.rotation.y = 0.25;
    this.ringedPlanetGroup.add(saturnRing);
    this.celestialGroup.add(this.ringedPlanetGroup);

    // Astral Ice Planet + Orbiting Moon
    this.icePlanetGroup = new THREE.Group();
    this.icePlanetGroup.position.set(12.8, 5.8, -15.2);
    this.icePlanetGroup.add(new THREE.Mesh(
      new THREE.SphereGeometry(1.55, 24, 18),
      new THREE.MeshStandardMaterial({ map: this.createPlanetTexture('#0c4a6e', '#0284c7', '#1e1b4b', '#a5f3fc') })
    ));
    this.orbitingMoonMesh = new THREE.Mesh(
      new THREE.SphereGeometry(0.32, 12, 10),
      new THREE.MeshBasicMaterial({ color: 0xe2e8f0 })
    );
    this.orbitingMoonMesh.position.set(2.45, 0.3, 0);
    this.icePlanetGroup.add(this.orbitingMoonMesh);
    this.celestialGroup.add(this.icePlanetGroup);

    // Orbital Under-Ring beneath Battlefield Table
    this.arenaOrbitRingMesh = new THREE.Mesh(
      new THREE.RingGeometry(9.8, 10.35, 56),
      new THREE.MeshBasicMaterial({ color: 0x38bdf8, transparent: true, opacity: 0.28, side: THREE.DoubleSide })
    );
    this.arenaOrbitRingMesh.rotation.x = -Math.PI / 2;
    this.arenaOrbitRingMesh.position.set(0, -0.45, 0);
    this.celestialGroup.add(this.arenaOrbitRingMesh);

    // Floating Space Crystals & Asteroids
    const spots = [
      [-11.8, 1.2, -5.2, 0.55], [-13.4, -0.5, 1.8, 0.68], [-10.8, 2.4, 5.4, 0.42],
      [11.8, 1.5, -5.8, 0.62], [13.2, -0.3, 2.1, 0.52], [10.6, 2.2, 5.8, 0.45],
      [-7.5, 3.6, -11.5, 0.48], [7.8, 3.9, -11.8, 0.54]
    ];
    spots.forEach(([ax, ay, az, sc], idx) => {
      const isCrystal = idx % 2 === 0;
      const geom = isCrystal ? new THREE.CylinderGeometry(0.05, sc * 0.65, sc * 2.1, 6) : new THREE.BoxGeometry(sc, sc * 0.82, sc * 0.92);
      const mat = new THREE.MeshStandardMaterial({ color: isCrystal ? (idx % 4 === 0 ? 0x38bdf8 : 0x34d399) : 0x475569 });
      const rock = new THREE.Mesh(geom, mat);
      rock.position.set(ax, ay, az);
      rock.userData = { baseY: ay, speed: 0.0004 + (idx % 4) * 0.00025, phase: idx * 1.1 };
      this.celestialGroup.add(rock);
      this.floatingAsteroids.push(rock);
    });

    // Multi-Layer Deep-Space Starfield
    const makeLayer = (count, sx, sy, zStart, zDepth, color, size, opacity) => {
      const positions = new Float32Array(count * 3);
      for (let i = 0; i < count; i++) {
        positions[i * 3] = (Math.random() - 0.5) * sx;
        positions[i * 3 + 1] = Math.random() * sy - 4;
        positions[i * 3 + 2] = zStart - Math.random() * zDepth;
      }
      const g = new THREE.BufferGeometry();
      g.setAttribute('position', new THREE.Float32BufferAttribute(positions, 3));
      const pts = new THREE.Points(g, new THREE.PointsMaterial({ color, size, transparent: true, opacity }));
      this.celestialGroup.add(pts);
      return pts;
    };
    this.starFieldPoints = makeLayer(420, 76, 30, -6, 25, 0xdbeafe, 0.16, 0.85);
    this.goldStarPoints = makeLayer(180, 66, 26, -7, 23, 0xfde68a, 0.22, 0.72);
    this.nebulaStarPoints = makeLayer(140, 60, 24, -8, 22, 0xc084fc, 0.26, 0.55);

    // Shooting Comets
    for (let i = 0; i < 3; i++) {
      const comet = new THREE.Group();
      comet.add(new THREE.Mesh(new THREE.SphereGeometry(0.14, 8, 8), new THREE.MeshBasicMaterial({ color: i === 0 ? 0xfef08a : 0x7dd3fc })));
      const tail = new THREE.Mesh(new THREE.CylinderGeometry(0.01, 0.11, 2.4, 6), new THREE.MeshBasicMaterial({ color: i === 0 ? 0xf59e0b : 0x38bdf8, transparent: true, opacity: 0.55 }));
      tail.rotation.z = Math.PI / 2;
      tail.position.set(-1.2, 0, 0);
      comet.add(tail);
      comet.rotation.z = -0.25;
      comet.userData = { offset: i * 4200, period: 12000 + i * 3500, startY: 8.5 + i * 2.2, z: -18 - i * 3.5 };
      this.celestialGroup.add(comet);
      this.spaceComets.push(comet);
    }
  }

  updateCelestialCycle(cycle) {
    if (cycle === 'DAY') {
      this.scene.background.setHex(0x0b1024);
      this.ambientLight.color.setHex(0xfff1d0);
      this.ambientLight.intensity = 0.9;
      this.dirLight.color.setHex(0xffcf6e);
      this.dirLight.intensity = 1.2;
      this.pointLight.color.setHex(0xff9f38);
      if (this.sunMesh) this.sunMesh.material.color.setHex(0xffb733);
      if (this.sunCoronaMesh) this.sunCoronaMesh.material.color.setHex(0xfde047);
      if (this.moonRingMesh) this.moonRingMesh.material.color.setHex(0xffe484);
      if (this.moonRingMesh2) this.moonRingMesh2.material.color.setHex(0xf97316);
      if (this.arenaOrbitRingMesh) this.arenaOrbitRingMesh.material.color.setHex(0xf59e0b);
      if (this.nebulaBackdropMesh && this.nebulaDayTex) {
        this.nebulaBackdropMesh.material.map = this.nebulaDayTex;
        this.nebulaBackdropMesh.material.needsUpdate = true;
      }
    } else {
      this.scene.background.setHex(0x040712);
      this.ambientLight.color.setHex(0x7c98d6);
      this.ambientLight.intensity = 0.7;
      this.dirLight.color.setHex(0x62b6ff);
      this.dirLight.intensity = 1.0;
      this.pointLight.color.setHex(0x38bdf8);
      if (this.sunMesh) this.sunMesh.material.color.setHex(0x38bdf8);
      if (this.sunCoronaMesh) this.sunCoronaMesh.material.color.setHex(0x818cf8);
      if (this.moonRingMesh) this.moonRingMesh.material.color.setHex(0x93c5fd);
      if (this.moonRingMesh2) this.moonRingMesh2.material.color.setHex(0x34d399);
      if (this.arenaOrbitRingMesh) this.arenaOrbitRingMesh.material.color.setHex(0x38bdf8);
      if (this.nebulaBackdropMesh && this.nebulaNightTex) {
        this.nebulaBackdropMesh.material.map = this.nebulaNightTex;
        this.nebulaBackdropMesh.material.needsUpdate = true;
      }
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
    this.floating3DModels = [];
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
        this.applyPBRMapsToCardMaterial(mat, card);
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
        stancePad.userData = mesh.userData;
        this.cardsGroup.add(stancePad);

        if (card.auraStyle) {
          this.createMythicPartnerAura(card.auraStyle, SLOT_X[i], zCoord);
        }
        this.attachCard3DModel(card, SLOT_X[i], zCoord, false);
      }

      if (p.partnerInZone && p.partner) {
        const isSel = G.selectedSource && G.selectedSource.zone === 'PARTNER' && G.selectedSource.owner === playerKey;
        const stats = helpers.getEffectiveStats(p.partner);
        const pTex = this.createCardTexture(p.partner, stats, helpers.isDayActiveFor(p.partner), helpers.isNightActiveFor(p.partner), true, isSel, false, false);
        const pGeom = new THREE.BoxGeometry(1.56, 0.1, 2.08);
        const pMat = new THREE.MeshStandardMaterial({ map: pTex, roughness: 0.3 });
        this.applyPBRMapsToCardMaterial(pMat, p.partner);
        const pMesh = new THREE.Mesh(pGeom, pMat);
        pMesh.position.set(-6.9, 0.12, zCoord);
        pMesh.userData = { type: 'PARTNER_CARD', owner: playerKey, card: p.partner };
        this.cardsGroup.add(pMesh);

        if (p.partner.auraStyle) {
          this.createMythicPartnerAura(p.partner.auraStyle, -6.9, zCoord);
        }
        this.attachCard3DModel(p.partner, -6.9, zCoord, true);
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
    if (this.sunCoronaMesh) {
      const pulse = 1 + Math.sin(now * 0.0022) * 0.06;
      this.sunCoronaMesh.scale.set(pulse, pulse, pulse);
    }
    if (this.moonRingMesh) this.moonRingMesh.rotation.z = now * 0.00045;
    if (this.moonRingMesh2) {
      this.moonRingMesh2.rotation.z = -now * 0.00032;
      this.moonRingMesh2.rotation.y = 0.4 + Math.sin(now * 0.0003) * 0.25;
    }
    if (this.moonRingMesh3) this.moonRingMesh3.rotation.z = now * 0.00022;
    if (this.ringedPlanetGroup) {
      this.ringedPlanetGroup.rotation.y = now * 0.00018;
      this.ringedPlanetGroup.position.y = 6.8 + Math.sin(now * 0.0007) * 0.28;
    }
    if (this.icePlanetGroup) {
      this.icePlanetGroup.rotation.y = -now * 0.00022;
      this.icePlanetGroup.position.y = 5.8 + Math.cos(now * 0.0008) * 0.24;
    }
    if (this.orbitingMoonMesh) {
      const a = now * 0.0011;
      this.orbitingMoonMesh.position.set(Math.cos(a) * 2.45, Math.sin(a * 0.7) * 0.45, Math.sin(a) * 2.45);
    }
    if (this.arenaOrbitRingMesh) this.arenaOrbitRingMesh.rotation.z = now * 0.00018;
    for (const rock of (this.floatingAsteroids || [])) {
      const ud = rock.userData;
      rock.rotation.x = now * ud.speed + ud.phase;
      rock.rotation.y = now * ud.speed * 1.3 + ud.phase;
      rock.position.y = ud.baseY + Math.sin(now * 0.0012 + ud.phase) * 0.32;
    }
    for (const comet of (this.spaceComets || [])) {
      const ud = comet.userData;
      const cycleT = ((now + ud.offset) % ud.period) / ud.period;
      if (cycleT < 0.28) {
        const p = cycleT / 0.28;
        comet.visible = true;
        comet.position.set(-28 + p * 56, ud.startY - p * 8.5, ud.z);
      } else {
        comet.visible = false;
      }
    }
    if (this.starFieldPoints) this.starFieldPoints.rotation.y = now * 0.00004;
    if (this.goldStarPoints) this.goldStarPoints.rotation.y = -now * 0.00006;
    if (this.nebulaStarPoints) this.nebulaStarPoints.rotation.y = now * 0.00008;
    for (const aura of this.mythicAuraGroups) {
      aura.rotation.y = now * 0.0009;
      aura.position.y = 0.44 + Math.sin(now * 0.0025) * 0.09;
    }
    for (const model of (this.floating3DModels || [])) {
      model.rotation.y = now * 0.00065;
      if (model.userData && model.userData.baseY !== undefined) {
        model.position.y = model.userData.baseY + Math.sin(now * 0.0022 + (model.userData.phase || 0)) * 0.08;
      }
    }
    for (let i = this.activeAnimations.length - 1; i >= 0; i--) {
      if (!this.activeAnimations[i](now)) this.activeAnimations.splice(i, 1);
    }
    this.renderer.render(this.scene, this.camera);
  }
}
