import { sfx } from "./audio.js";
import { COSMETICS } from "./save.js";

const WEAPONS = {
  pistol: { id: "pistol", name: "Pistolet", mag: 12, reserve: 48, rate: 0.22, speed: 520, dmg: 16, spread: 0.04, auto: false, pellets: 1, reload: 0.85 },
  shotgun: { id: "shotgun", name: "Fusil à pompe", mag: 6, reserve: 24, rate: 0.55, speed: 460, dmg: 11, spread: 0.22, auto: false, pellets: 5, reload: 1.15 },
  smg: { id: "smg", name: "Mitraillette", mag: 28, reserve: 84, rate: 0.08, speed: 560, dmg: 9, spread: 0.1, auto: true, pellets: 1, reload: 1.05 },
};

const REWARDS = [
  { id: "hp", title: "Blindage", text: "+25 santé max et soin." },
  { id: "dmg", title: "Munitions perforantes", text: "+20 % de dégâts." },
  { id: "rate", title: "Servomoteur", text: "Cadence de tir accrue." },
  { id: "dodge", title: "Propulseurs", text: "Esquive plus rapide à recharger." },
  { id: "ammo", title: "Chargeur étendu", text: "Plus de munitions de réserve." },
  { id: "speed", title: "Servos de course", text: "+12 % de vitesse." },
  { id: "shotgun", title: "Fusil à pompe", text: "Arme à dispersion, fort impact." },
  { id: "smg", title: "Mitraillette", text: "Tir automatique tant que le bouton est maintenu." },
  { id: "heal", title: "Kit médical", text: "Restaure 40 points de santé." },
];

function clamp(v, a, b) { return Math.max(a, Math.min(b, v)); }
function len(x, y) { return Math.hypot(x, y); }
function norm(x, y) {
  const l = Math.hypot(x, y) || 1;
  return { x: x / l, y: y / l };
}
function rand(a, b) { return a + Math.random() * (b - a); }
function pick(arr) { return arr[(Math.random() * arr.length) | 0]; }

function vibrate(save, ms) {
  if (save.settings.vibration && navigator.vibrate) navigator.vibrate(ms);
}

export function createGame(canvas, save, hooks) {
  const ctx = canvas.getContext("2d");
  const view = { w: 1, h: 1, dpr: 1 };
  const input = {
    mx: 0, my: 0, attack: false, dodge: false, context: false,
  };

  const state = {
    mode: "menu",
    tutorial: false,
    tutoStep: 0,
    paused: false,
    roomIndex: 0,
    roomsTotal: 5,
    timeScale: 1,
    cam: { x: 0, y: 0, zoom: 1 },
    player: null,
    enemies: [],
    bullets: [],
    traps: [],
    particles: [],
    pillars: [],
    room: { w: 920, h: 540 },
    stats: null,
    rewardChoices: [],
    secondChanceUsed: false,
    pendingDouble: false,
    runCoins: 0,
    gfx: save.settings.graphics,
  };

  function resize() {
    view.dpr = Math.min(window.devicePixelRatio || 1, save.settings.graphics === "low" ? 1.25 : 2);
    view.w = window.innerWidth;
    view.h = window.innerHeight;
    canvas.width = Math.floor(view.w * view.dpr);
    canvas.height = Math.floor(view.h * view.dpr);
    canvas.style.width = `${view.w}px`;
    canvas.style.height = `${view.h}px`;
    ctx.setTransform(view.dpr, 0, 0, view.dpr, 0, 0);
  }

  function playerColor() {
    return (COSMETICS.find((c) => c.id === save.cosmetic) || COSMETICS[0]).color;
  }

  function makePlayer() {
    const w = WEAPONS.pistol;
    return {
      x: 120, y: 270, r: 16, hp: 100, maxHp: 100,
      speed: 210, vx: 0, vy: 0, facing: 0,
      weapon: { ...w, ammo: w.mag, bag: w.reserve },
      fireCd: 0, reloadT: 0, dodgeCd: 0, dodgeT: 0, iframe: 0,
      dmgMul: 1, rateMul: 1, dodgeMul: 1,
    };
  }

  function roomSpec(i) {
    const specs = [
      { name: "Sas d’entrée", objective: "Éliminer les drones", enemies: [["drone", 3]], traps: [], pillars: 2 },
      { name: "Couloir laser", objective: "Traverser et nettoyer", enemies: [["drone", 2], ["shooter", 2]], traps: ["laser", "laser"], pillars: 3 },
      { name: "Atelier", objective: "Détruire les unités", enemies: [["shooter", 2], ["drone", 3]], traps: ["mine", "mine", "mine"], pillars: 3 },
      { name: "Noyau", objective: "Neutraliser la garde", enemies: [["tank", 1], ["shooter", 2], ["drone", 2]], traps: ["laser", "mine"], pillars: 4 },
      { name: "Protocole", objective: "Vaincre le gardien", enemies: [["boss", 1], ["shooter", 2]], traps: ["laser", "laser", "mine"], pillars: 3 },
    ];
    return specs[i];
  }

  function spawnEnemy(kind, x, y, roomI) {
    const scale = 1 + roomI * 0.12;
    const base = {
      drone: { r: 15, hp: 34, speed: 92, dmg: 10, score: 8, color: "#ff7a59" },
      shooter: { r: 15, hp: 30, speed: 70, dmg: 8, score: 10, color: "#ffb347" },
      tank: { r: 22, hp: 90, speed: 48, dmg: 16, score: 18, color: "#ff4d5a" },
      boss: { r: 28, hp: 220, speed: 58, dmg: 14, score: 40, color: "#ff3355" },
    }[kind];
    return {
      kind, x, y, ...base,
      hp: Math.round(base.hp * scale),
      maxHp: Math.round(base.hp * scale),
      speed: base.speed * (1 + roomI * 0.04),
      cd: rand(0.4, 1.1),
      telegraph: 0,
      aim: 0,
      alive: true,
    };
  }

  function loadRoom(i) {
    const spec = roomSpec(i);
    state.roomIndex = i;
    state.enemies = [];
    state.bullets = [];
    state.traps = [];
    state.particles = [];
    state.pillars = [];
    state.room = { w: 920 + i * 20, h: 520 + i * 8, name: spec.name, objective: spec.objective };
    const p = state.player;
    p.x = 110;
    p.y = state.room.h * 0.5;
    p.vx = 0;
    p.vy = 0;
    state.cam.x = p.x;
    state.cam.y = p.y;
    for (let n = 0; n < spec.pillars; n += 1) {
      state.pillars.push({
        x: rand(260, state.room.w - 180),
        y: rand(90, state.room.h - 90),
        r: rand(18, 28),
      });
    }
    spec.enemies.forEach(([kind, count]) => {
      for (let n = 0; n < count; n += 1) {
        state.enemies.push(spawnEnemy(kind, rand(state.room.w * 0.45, state.room.w - 80), rand(70, state.room.h - 70), i));
      }
    });
    spec.traps.forEach((kind, idx) => {
      if (kind === "laser") {
        state.traps.push({
          kind, x: 240 + idx * 160, y: 40, w: 10, h: state.room.h - 80,
          period: 2.4 - i * 0.12, t: idx * 0.6, on: false, telegraph: 0,
        });
      } else {
        state.traps.push({
          kind, x: rand(280, state.room.w - 140), y: rand(80, state.room.h - 80),
          r: 16, armed: true, telegraph: 0,
        });
      }
    });
    hooks.onHud();
  }

  function startRun({ tutorial = false } = {}) {
    state.tutorial = tutorial;
    state.tutoStep = 0;
    state.paused = false;
    state.mode = "play";
    state.secondChanceUsed = false;
    state.pendingDouble = false;
    state.runCoins = 0;
    state.stats = { kills: 0, rooms: 0, damageTaken: 0, shots: 0, started: Date.now() };
    state.player = makePlayer();
    state.gfx = save.settings.graphics;
    if (tutorial) {
      state.roomIndex = 0;
      state.enemies = [spawnEnemy("drone", 620, 260, 0)];
      state.enemies[0].hp = 20;
      state.enemies[0].speed = 40;
      state.bullets = [];
      state.traps = [{ kind: "mine", x: 420, y: 340, r: 16, armed: true, telegraph: 0 }];
      state.pillars = [];
      state.particles = [];
      state.room = { w: 860, h: 500, name: "Simulateur", objective: "Suivre le tutoriel" };
      state.cam.x = state.player.x;
      state.cam.y = state.player.y;
      hooks.onTutorial(0);
    } else {
      loadRoom(0);
    }
    hooks.onHud();
  }

  function blocked(x, y, r) {
    const m = 28;
    if (x < m + r || y < m + r || x > state.room.w - m - r || y > state.room.h - m - r) return true;
    return state.pillars.some((p) => len(x - p.x, y - p.y) < r + p.r);
  }

  function moveBody(body, dx, dy) {
    const nx = body.x + dx;
    const ny = body.y + dy;
    if (!blocked(nx, body.y, body.r)) body.x = nx;
    if (!blocked(body.x, ny, body.r)) body.y = ny;
  }

  function nearestEnemy(from, maxDist) {
    let best = null;
    let bestD = maxDist;
    state.enemies.forEach((e) => {
      if (!e.alive) return;
      const d = len(e.x - from.x, e.y - from.y);
      if (d < bestD) { bestD = d; best = e; }
    });
    return best;
  }

  function spawnParticles(x, y, color, n) {
    if (state.gfx === "low") n = Math.min(n, 3);
    for (let i = 0; i < n; i += 1) {
      state.particles.push({
        x, y, vx: rand(-80, 80), vy: rand(-80, 80), life: rand(0.18, 0.4), color,
      });
    }
  }

  function fire() {
    const p = state.player;
    if (p.reloadT > 0 || p.fireCd > 0) return;
    if (p.weapon.ammo <= 0) {
      if (!p.emptyWarned) {
        p.emptyWarned = true;
        hooks.onToast("Chargeur vide — rechargez");
      }
      return;
    }
    p.emptyWarned = false;
    p.weapon.ammo -= 1;
    p.fireCd = p.weapon.rate / p.rateMul;
    state.stats.shots += 1;
    let ang = p.facing;
    const assist = save.settings.aimAssist;
    if (assist > 0) {
      const t = nearestEnemy(p, 280);
      if (t) {
        const desired = Math.atan2(t.y - p.y, t.x - p.x);
        let diff = desired - ang;
        while (diff > Math.PI) diff -= Math.PI * 2;
        while (diff < -Math.PI) diff += Math.PI * 2;
        if (Math.abs(diff) < 0.7) ang += diff * assist;
      }
    }
    for (let i = 0; i < p.weapon.pellets; i += 1) {
      const a = ang + rand(-p.weapon.spread, p.weapon.spread);
      state.bullets.push({
        x: p.x + Math.cos(a) * 18,
        y: p.y + Math.sin(a) * 18,
        vx: Math.cos(a) * p.weapon.speed,
        vy: Math.sin(a) * p.weapon.speed,
        r: 3.2,
        dmg: p.weapon.dmg * p.dmgMul,
        life: 0.9,
        friendly: true,
      });
    }
    sfx.shoot(save.settings.volume);
    hooks.onHud();
  }

  function tryReload() {
    const p = state.player;
    if (p.reloadT > 0) return;
    if (p.weapon.ammo >= p.weapon.mag || p.weapon.bag <= 0) return;
    p.reloadT = p.weapon.reload;
  }

  function hurtPlayer(amount) {
    const p = state.player;
    if (p.iframe > 0 || state.mode !== "play") return;
    p.hp = Math.max(0, p.hp - amount);
    state.stats.damageTaken += amount;
    p.iframe = 0.45;
    sfx.hurt(save.settings.volume);
    vibrate(save, 30);
    spawnParticles(p.x, p.y, "#ff4d5a", 8);
    hooks.onHud();
    if (p.hp <= 0) lose();
  }

  function lose() {
    state.mode = "results";
    sfx.lose(save.settings.volume);
    hooks.onLose();
  }

  function winRoom() {
    state.stats.rooms = state.roomIndex + 1;
    save.bestRoom = Math.max(save.bestRoom, state.stats.rooms);
    if (state.tutorial) {
      hooks.onTutorial(4);
      return;
    }
    if (state.roomIndex >= state.roomsTotal - 1) {
      state.mode = "results";
      sfx.win(save.settings.volume);
      hooks.onWin();
      return;
    }
    state.mode = "reward";
    const pool = REWARDS.filter((r) => {
      if (r.id === "shotgun" && state.player.weapon.id === "shotgun") return false;
      if (r.id === "smg" && state.player.weapon.id === "smg") return false;
      return true;
    });
    const choices = [];
    while (choices.length < 3 && pool.length) {
      const item = pool.splice((Math.random() * pool.length) | 0, 1)[0];
      choices.push(item);
    }
    state.rewardChoices = choices;
    hooks.onReward(choices);
  }

  function applyReward(id) {
    const p = state.player;
    if (id === "hp") { p.maxHp += 25; p.hp = Math.min(p.maxHp, p.hp + 25); }
    if (id === "dmg") p.dmgMul += 0.2;
    if (id === "rate") p.rateMul += 0.18;
    if (id === "dodge") p.dodgeMul += 0.22;
    if (id === "ammo") p.weapon.bag += 24;
    if (id === "speed") p.speed *= 1.12;
    if (id === "heal") p.hp = Math.min(p.maxHp, p.hp + 40);
    if (id === "shotgun" || id === "smg") {
      const w = WEAPONS[id];
      p.weapon = { ...w, ammo: w.mag, bag: w.reserve + 12 };
    }
    sfx.pickup(save.settings.volume);
    state.mode = "play";
    loadRoom(state.roomIndex + 1);
  }

  function update(dtReal) {
    if (state.mode !== "play" || state.paused) return;
    const p = state.player;
    const sens = save.settings.sensitivity;
    let mx = input.mx;
    let my = input.my;
    const mag = len(mx, my);
    const dz = save.settings.deadzone;
    if (mag < dz) { mx = 0; my = 0; }
    else {
      const scaled = ((mag - dz) / (1 - dz)) * sens;
      const n = norm(mx, my);
      mx = n.x * clamp(scaled, 0, 1.4);
      my = n.y * clamp(scaled, 0, 1.4);
    }
    const speedNow = clamp(len(mx, my), 0, 1);
    state.timeScale = 0.16 + speedNow * 0.84;
    const dt = dtReal;
    const wdt = dtReal * state.timeScale;

    if (input.dodge && p.dodgeCd <= 0) {
      const dir = speedNow > 0.1 ? norm(mx, my) : { x: Math.cos(p.facing), y: Math.sin(p.facing) };
      p.dodgeT = 0.16;
      p.iframe = 0.22;
      p.dodgeCd = 0.85 / p.dodgeMul;
      p.vx = dir.x * 520;
      p.vy = dir.y * 520;
      sfx.dodge(save.settings.volume);
      vibrate(save, 12);
      input.dodge = false;
    }

    if (p.dodgeT > 0) {
      p.dodgeT -= dt;
      moveBody(p, p.vx * dt, p.vy * dt);
    } else {
      p.vx = mx * p.speed;
      p.vy = my * p.speed;
      moveBody(p, p.vx * dt, p.vy * dt);
    }
    if (speedNow > 0.08) p.facing = Math.atan2(my, mx);
    else {
      const t = nearestEnemy(p, 340);
      if (t) p.facing = Math.atan2(t.y - p.y, t.x - p.x);
    }

    p.fireCd = Math.max(0, p.fireCd - dt);
    p.dodgeCd = Math.max(0, p.dodgeCd - dt);
    p.iframe = Math.max(0, p.iframe - dt);
    if (p.reloadT > 0) {
      p.reloadT -= dt;
      if (p.reloadT <= 0) {
        const need = p.weapon.mag - p.weapon.ammo;
        const take = Math.min(need, p.weapon.bag);
        p.weapon.ammo += take;
        p.weapon.bag -= take;
        hooks.onHud();
      }
    }
    if (input.context) {
      tryReload();
      input.context = false;
    }
    if (input.attack && (p.weapon.auto || p.fireCd <= 0)) fire();

    state.enemies.forEach((e) => {
      if (!e.alive) return;
      e.cd -= wdt;
      const dx = p.x - e.x;
      const dy = p.y - e.y;
      const dist = len(dx, dy) || 1;
      if (e.kind === "drone" || e.kind === "tank" || e.kind === "boss") {
        if (e.telegraph > 0) {
          e.telegraph -= wdt;
          if (e.telegraph <= 0) {
            if (dist < e.r + p.r + (e.kind === "tank" ? 28 : 18)) hurtPlayer(e.dmg);
            spawnParticles(e.x, e.y, "#ff4d5a", 6);
            e.cd = e.kind === "boss" ? 1.1 : 1.35;
          }
        } else {
          moveBody(e, (dx / dist) * e.speed * wdt, (dy / dist) * e.speed * wdt);
          if (dist < e.r + p.r + 26 && e.cd <= 0) e.telegraph = e.kind === "boss" ? 0.55 : 0.7;
        }
        if (e.kind === "boss" && e.cd <= 0 && e.telegraph <= 0 && dist > 80) {
          const a = Math.atan2(dy, dx);
          state.bullets.push({
            x: e.x, y: e.y, vx: Math.cos(a) * 240, vy: Math.sin(a) * 240,
            r: 5, dmg: e.dmg, life: 2.2, friendly: false,
          });
          e.cd = 1.3;
        }
      } else if (e.kind === "shooter") {
        const desired = 210;
        const dir = dist > desired ? 1 : -0.6;
        moveBody(e, (dx / dist) * e.speed * dir * wdt, (dy / dist) * e.speed * dir * wdt);
        e.aim = Math.atan2(dy, dx);
        if (e.telegraph > 0) {
          e.telegraph -= wdt;
          if (e.telegraph <= 0) {
            state.bullets.push({
              x: e.x, y: e.y,
              vx: Math.cos(e.aim) * 280, vy: Math.sin(e.aim) * 280,
              r: 4.5, dmg: e.dmg, life: 2, friendly: false,
            });
            e.cd = 1.45;
          }
        } else if (e.cd <= 0) e.telegraph = 0.65;
      }
    });

    state.traps.forEach((tr) => {
      if (tr.kind === "laser") {
        tr.t += wdt;
        const cycle = tr.t % tr.period;
        tr.telegraph = cycle > tr.period - 0.7 && cycle < tr.period - 0.28 ? 1 : 0;
        tr.on = cycle >= tr.period - 0.28;
        if (tr.on && p.x > tr.x - 10 && p.x < tr.x + 18 && p.y > tr.y && p.y < tr.y + tr.h) hurtPlayer(12);
      } else if (tr.armed) {
        const d = len(p.x - tr.x, p.y - tr.y);
        tr.telegraph = d < 54 ? 1 : 0;
        if (d < tr.r + p.r + 4) {
          tr.armed = false;
          hurtPlayer(18);
          spawnParticles(tr.x, tr.y, "#ff4d5a", 10);
        }
      }
    });

    state.bullets.forEach((b) => {
      b.life -= b.friendly ? dt : wdt;
      const step = b.friendly ? dt : wdt;
      b.x += b.vx * step;
      b.y += b.vy * step;
      if (blocked(b.x, b.y, b.r)) b.life = 0;
      if (b.friendly) {
        state.enemies.forEach((e) => {
          if (!e.alive) return;
          if (len(b.x - e.x, b.y - e.y) < e.r + b.r) {
            e.hp -= b.dmg;
            b.life = 0;
            sfx.hit(save.settings.volume);
            spawnParticles(e.x, e.y, "#5ce1ff", 5);
            if (e.hp <= 0) {
              e.alive = false;
              state.stats.kills += 1;
              state.runCoins += e.score;
              spawnParticles(e.x, e.y, e.color, 10);
            }
          }
        });
      } else if (len(b.x - p.x, b.y - p.y) < p.r + b.r) {
        b.life = 0;
        hurtPlayer(b.dmg);
      }
    });
    state.bullets = state.bullets.filter((b) => b.life > 0);
    state.particles.forEach((pt) => {
      pt.life -= dt;
      pt.x += pt.vx * dt;
      pt.y += pt.vy * dt;
    });
    state.particles = state.particles.filter((pt) => pt.life > 0);

    state.cam.x += (p.x - state.cam.x) * 0.12;
    state.cam.y += (p.y - state.cam.y) * 0.12;

    if (state.enemies.every((e) => !e.alive) && state.mode === "play") winRoom();
    hooks.onHud();
  }

  function project(x, y, z) {
    const room = state.room;
    const zoom = Math.min((view.w - 20) / room.w, (view.h - 36) / (room.h * 0.62));
    state.cam.zoom = zoom;
    const look = 0.18;
    const cx = room.w * 0.5 + (state.player.x - room.w * 0.5) * look;
    const cy = room.h * 0.5 + (state.player.y - room.h * 0.5) * look;
    return {
      x: view.w * 0.5 + (x - cx) * zoom,
      y: view.h * 0.52 + (y - cy) * zoom * 0.62 - z * zoom,
    };
  }

  function drawShadow(x, y, r) {
    const p = project(x, y, 0);
    ctx.beginPath();
    ctx.ellipse(p.x, p.y + 6, r * state.cam.zoom * 1.1, r * state.cam.zoom * 0.45, 0, 0, Math.PI * 2);
    ctx.fillStyle = "rgba(0,0,0,0.35)";
    ctx.fill();
  }

  function drawBody(x, y, r, h, color, facing) {
    drawShadow(x, y, r);
    const base = project(x, y, 0);
    const top = project(x, y, h);
    ctx.fillStyle = color;
    ctx.beginPath();
    ctx.ellipse(base.x, base.y, r * state.cam.zoom, r * state.cam.zoom * 0.55, 0, 0, Math.PI * 2);
    ctx.fill();
    ctx.fillRect(base.x - r * state.cam.zoom * 0.7, top.y, r * state.cam.zoom * 1.4, base.y - top.y);
    ctx.beginPath();
    ctx.ellipse(top.x, top.y, r * state.cam.zoom * 0.72, r * state.cam.zoom * 0.4, 0, 0, Math.PI * 2);
    ctx.fillStyle = "#0b1220";
    ctx.fill();
    ctx.strokeStyle = color;
    ctx.lineWidth = 2;
    ctx.beginPath();
    ctx.moveTo(top.x, top.y);
    ctx.lineTo(top.x + Math.cos(facing) * 18, top.y + Math.sin(facing) * 10);
    ctx.stroke();
  }

  function draw() {
    ctx.clearRect(0, 0, view.w, view.h);
    const g = ctx.createLinearGradient(0, 0, 0, view.h);
    g.addColorStop(0, "#0a1220");
    g.addColorStop(1, "#05080e");
    ctx.fillStyle = g;
    ctx.fillRect(0, 0, view.w, view.h);

    if (!state.player || state.mode === "menu") {
      ctx.fillStyle = "rgba(92,225,255,0.08)";
      for (let i = 0; i < 8; i += 1) ctx.fillRect(40 + i * 90, 80 + (i % 3) * 40, 50, 8);
      return;
    }

    const room = state.room;
    ctx.strokeStyle = "rgba(92,225,255,0.18)";
    ctx.lineWidth = 1;
    for (let x = 40; x < room.w; x += 40) {
      const a = project(x, 30, 0);
      const b = project(x, room.h - 30, 0);
      ctx.beginPath(); ctx.moveTo(a.x, a.y); ctx.lineTo(b.x, b.y); ctx.stroke();
    }
    for (let y = 40; y < room.h; y += 40) {
      const a = project(30, y, 0);
      const b = project(room.w - 30, y, 0);
      ctx.beginPath(); ctx.moveTo(a.x, a.y); ctx.lineTo(b.x, b.y); ctx.stroke();
    }
    const corners = [[28, 28], [room.w - 28, 28], [room.w - 28, room.h - 28], [28, room.h - 28]].map(([x, y]) => project(x, y, 0));
    ctx.strokeStyle = "rgba(92,225,255,0.55)";
    ctx.lineWidth = 3;
    ctx.beginPath();
    ctx.moveTo(corners[0].x, corners[0].y);
    corners.slice(1).forEach((c) => ctx.lineTo(c.x, c.y));
    ctx.closePath();
    ctx.stroke();

    state.pillars.forEach((p) => drawBody(p.x, p.y, p.r, 34, "#243044", 0));

    state.traps.forEach((tr) => {
      if (tr.kind === "laser") {
        const a = project(tr.x, tr.y, 0);
        const b = project(tr.x, tr.y + tr.h, 0);
        ctx.strokeStyle = tr.on ? "#ff4d5a" : tr.telegraph ? "rgba(255,77,90,0.7)" : "rgba(255,77,90,0.18)";
        ctx.lineWidth = tr.on ? 4 : 2;
        ctx.beginPath(); ctx.moveTo(a.x, a.y); ctx.lineTo(b.x, b.y); ctx.stroke();
      } else if (tr.armed) {
        const p = project(tr.x, tr.y, 0);
        ctx.beginPath();
        ctx.arc(p.x, p.y, (tr.telegraph ? 22 : 12) * state.cam.zoom, 0, Math.PI * 2);
        ctx.strokeStyle = tr.telegraph ? "#ff4d5a" : "rgba(255,77,90,0.45)";
        ctx.stroke();
      }
    });

    const drawables = [];
    state.enemies.forEach((e) => { if (e.alive) drawables.push({ y: e.y, draw: () => {
      if (e.telegraph > 0) {
        const p = project(e.x, e.y, 0);
        ctx.beginPath();
        ctx.arc(p.x, p.y, (e.r + 22) * state.cam.zoom, 0, Math.PI * 2);
        ctx.strokeStyle = "rgba(255,77,90,0.9)";
        ctx.lineWidth = 3;
        ctx.stroke();
        if (e.kind === "shooter") {
          const a = project(e.x, e.y, 8);
          const b = project(e.x + Math.cos(e.aim) * 180, e.y + Math.sin(e.aim) * 180, 8);
          ctx.beginPath(); ctx.moveTo(a.x, a.y); ctx.lineTo(b.x, b.y); ctx.stroke();
        }
      }
      drawBody(e.x, e.y, e.r, e.kind === "boss" ? 36 : 22, e.color, Math.atan2(state.player.y - e.y, state.player.x - e.x));
      const hp = project(e.x, e.y, 40);
      ctx.fillStyle = "#1a1014";
      ctx.fillRect(hp.x - 16, hp.y, 32, 4);
      ctx.fillStyle = "#ff4d5a";
      ctx.fillRect(hp.x - 16, hp.y, 32 * (e.hp / e.maxHp), 4);
    } }); });
    drawables.push({ y: state.player.y, draw: () => {
      if (state.player.iframe > 0) ctx.globalAlpha = 0.55;
      drawBody(state.player.x, state.player.y, state.player.r, 26, playerColor(), state.player.facing);
      ctx.globalAlpha = 1;
    } });
    drawables.sort((a, b) => a.y - b.y).forEach((d) => d.draw());

    state.bullets.forEach((b) => {
      const p = project(b.x, b.y, 12);
      ctx.fillStyle = b.friendly ? "#9af0ff" : "#ff6b76";
      ctx.beginPath();
      ctx.arc(p.x, p.y, b.r * state.cam.zoom, 0, Math.PI * 2);
      ctx.fill();
    });
    if (state.gfx !== "low") {
      state.particles.forEach((pt) => {
        const p = project(pt.x, pt.y, 10);
        ctx.globalAlpha = clamp(pt.life * 3, 0, 1);
        ctx.fillStyle = pt.color;
        ctx.fillRect(p.x, p.y, 3, 3);
        ctx.globalAlpha = 1;
      });
    }
  }

  let last = performance.now();
  function loop(now) {
    const dt = Math.min(0.033, (now - last) / 1000);
    last = now;
    update(dt);
    draw();
    requestAnimationFrame(loop);
  }

  resize();
  window.addEventListener("resize", resize);
  requestAnimationFrame(loop);

  return {
    state,
    input,
    startRun,
    applyReward,
    tryReload,
    setPaused(v) { state.paused = v; },
    resumeAfterSecondChance() {
      state.player.hp = 35;
      state.player.iframe = 1.2;
      state.mode = "play";
      state.secondChanceUsed = true;
    },
    contextLabel() {
      const p = state.player;
      if (!p) return "";
      if (p.reloadT > 0) return "Recharge…";
      if (p.weapon.ammo < p.weapon.mag && p.weapon.bag > 0) return "Recharger";
      return "";
    },
    danger() {
      return state.enemies.some((e) => e.alive && e.telegraph > 0) || state.traps.some((t) => t.telegraph);
    },
    snapshot() {
      return {
        roomIndex: state.roomIndex,
        roomsTotal: state.roomsTotal,
        room: state.room,
        player: state.player,
        timeScale: state.timeScale,
        stats: state.stats,
        runCoins: state.runCoins,
        tutorial: state.tutorial,
        secondChanceUsed: state.secondChanceUsed,
      };
    },
  };
}
