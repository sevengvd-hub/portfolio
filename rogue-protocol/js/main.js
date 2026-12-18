import { loadSave, writeSave, applySettingsCss, DEFAULT_SETTINGS, COSMETICS } from "./save.js";
import { createGame } from "./game.js";
import { sfx } from "./audio.js";
import {
  AD_DURATION_MS, PLACEMENTS, adAvailability, createAdSession, creditView,
} from "./ads.js";

const save = loadSave();
applySettingsCss(save.settings);

const $ = (id) => document.getElementById(id);
const screens = {
  menu: $("screen-menu"),
  tutorial: $("screen-tutorial"),
  pause: $("screen-pause"),
  reward: $("screen-reward"),
  results: $("screen-results"),
  settings: $("screen-settings"),
  shop: $("screen-shop"),
  privacy: $("screen-privacy"),
  ad: $("screen-ad"),
};

let game;
let settingsFrom = "menu";
let editingControls = false;
let adSession = null;
let adTimer = 0;
let adTick = 0;
let adOnDone = null;
let adOnDecline = null;
let pendingRunBonus = 0;
let lastResult = null;
let toastTimer = 0;

function show(name) {
  Object.entries(screens).forEach(([key, el]) => {
    if (key === "tutorial" && name !== "tutorial" && game && game.state.tutorial && game.state.mode === "play") return;
    el.classList.add("hidden");
  });
  if (name && screens[name]) screens[name].classList.remove("hidden");
}

function toast(text) {
  const el = $("toast");
  el.textContent = text;
  el.classList.remove("hidden");
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => el.classList.add("hidden"), 2200);
}

function persist() { writeSave(save); }

function refreshMenu() {
  $("menu-coins").textContent = `${save.coins} pièces`;
  $("menu-best").textContent = `Meilleure salle : ${save.bestRoom}`;
  $("menu-runs").textContent = `Runs : ${save.runs}`;
}

function applyControlLayout() {
  const c = save.settings.controls;
  const joy = $("joy-base");
  joy.style.left = `${c.joy.x}px`;
  joy.style.bottom = `${c.joy.y}px`;
  $("btn-attack").style.right = `${c.attack.x}px`;
  $("btn-attack").style.bottom = `${c.attack.y}px`;
  $("btn-dodge").style.right = `${c.dodge.x}px`;
  $("btn-dodge").style.bottom = `${c.dodge.y}px`;
  $("btn-context").style.right = `${c.context.x}px`;
  $("btn-context").style.top = `${c.context.y}px`;
}

function setPlayUi(on) {
  $("hud").classList.toggle("hidden", !on);
  $("controls").classList.toggle("hidden", !on);
}

function updateHud() {
  if (!game) return;
  const snap = game.snapshot();
  const p = snap.player;
  if (!p) return;
  $("hp-fill").style.width = `${(p.hp / p.maxHp) * 100}%`;
  $("hp-text").textContent = `${Math.ceil(p.hp)}`;
  $("weapon-chip").textContent = `${p.weapon.name}  ${p.weapon.ammo}/${p.weapon.bag}`;
  $("room-label").textContent = snap.tutorial ? "TUTORIEL" : `SALLE ${snap.roomIndex + 1} / ${snap.roomsTotal}`;
  $("objective-label").textContent = snap.room.objective || "";
  $("time-label").textContent = `TEMPS ×${snap.timeScale.toFixed(2)}`;
  $("danger-label").classList.toggle("hidden", !game.danger());
  const ctxLabel = game.contextLabel();
  $("btn-context").classList.toggle("hidden", !ctxLabel);
  $("btn-context").textContent = ctxLabel || "Recharger";
}

const TUTO = [
  { title: "Déplacement", text: "Glissez le joystick en bas à gauche pour vous déplacer. Le rythme du monde suit votre vitesse." },
  { title: "Attaque", text: "Maintenez Attaque en bas à droite. L’aide à la visée peut être réglée dans Paramètres." },
  { title: "Esquive", text: "Touchez Esquive pour un dash dans la direction du déplacement, avec une courte invulnérabilité." },
  { title: "Rechargement", text: "Quand le chargeur n’est plus plein, le bouton Recharger apparaît en haut à droite." },
  { title: "Récompenses", text: "Après chaque salle, choisissez une carte. Les vidéos bonus restent facultatives et hors combat." },
];

function showTutorialStep(step) {
  const item = TUTO[Math.min(step, TUTO.length - 1)];
  $("tuto-title").textContent = item.title;
  $("tuto-text").textContent = item.text;
  show("tutorial");
}

function finishRun(won) {
  const snap = game.snapshot();
  const coins = snap.runCoins + (won ? 30 : 8) + pendingRunBonus;
  pendingRunBonus = 0;
  save.runs += 1;
  save.kills += snap.stats.kills;
  if (won) save.wins += 1;
  save.bestRoom = Math.max(save.bestRoom, snap.stats.rooms);
  save.coins += coins;
  persist();
  $("toast").classList.add("hidden");
  lastResult = { won, coins, doubled: false, stats: snap.stats, secondChanceUsed: snap.secondChanceUsed };
  $("result-kicker").textContent = won ? "Protocole rétabli" : "Signal perdu";
  $("result-title").textContent = won ? "Victoire" : "Défaite";
  $("result-stats").innerHTML = `
    <li>Salles : ${snap.stats.rooms}</li>
    <li>Éliminations : ${snap.stats.kills}</li>
    <li>Dégâts subis : ${Math.round(snap.stats.damageTaken)}</li>
    <li>Pièces : ${coins}</li>
  `;
  const offers = $("result-offers");
  offers.innerHTML = "";
  if (!won && !snap.secondChanceUsed) {
    const b = document.createElement("button");
    b.className = "btn";
    b.type = "button";
    b.textContent = "Seconde chance (vidéo facultative)";
    b.onclick = () => offerAd("second_chance", () => {
      game.resumeAfterSecondChance();
      setPlayUi(true);
      show(null);
      b.remove();
    }, () => {});
    offers.appendChild(b);
  }
  const d = document.createElement("button");
  d.className = "btn";
  d.type = "button";
  d.id = "btn-double-coins";
  d.textContent = "Doubler les pièces (vidéo facultative)";
  d.onclick = () => offerAd("double_coins", () => {
    if (!lastResult.doubled) {
      save.coins += lastResult.coins;
      lastResult.doubled = true;
      persist();
      toast(`Pièces doublées : +${lastResult.coins}`);
      refreshMenu();
      d.remove();
    }
  }, () => {});
  offers.appendChild(d);
  setPlayUi(false);
  show("results");
}

function startPlay(tutorial) {
  screens.menu.classList.add("hidden");
  show(null);
  setPlayUi(true);
  game.startRun({ tutorial });
  if (tutorial) showTutorialStep(0);
}

function tryStartRun() {
  if (save.daily.freeRuns > 0) {
    save.daily.freeRuns -= 1;
    persist();
    startPlay(false);
    return;
  }
  offerAd("extra_run", () => {
    pendingRunBonus = 15;
    startPlay(false);
  }, () => {
    startPlay(false);
  });
}

function offerAd(placement, onReward, onDecline) {
  const meta = PLACEMENTS[placement];
  const avail = adAvailability(save);
  adSession = createAdSession(placement);
  adOnDone = onReward;
  adOnDecline = onDecline;
  $("ad-title").textContent = meta.title;
  $("ad-copy").textContent = avail.ok
    ? `Regarder une vidéo d’environ 30 s pour : ${meta.reward}`
    : avail.reason;
  $("ad-meta").textContent = avail.ok
    ? "Durée approximative : 30 secondes. Simulation locale, aucune publicité réelle."
    : "Aucune vidéo disponible. La partie continue sans bonus.";
  $("btn-ad-watch").classList.toggle("hidden", !avail.ok);
  $("btn-ad-decline").textContent = avail.ok ? "Refuser" : meta.decline;
  $("ad-offer-actions").classList.remove("hidden");
  $("ad-play-actions").classList.add("hidden");
  $("toast").classList.add("hidden");
  show("ad");
}

function stopAdTimers() {
  clearTimeout(adTimer);
  clearInterval(adTick);
}

function finishAd(completed) {
  stopAdTimers();
  if (!adSession) return;
  adSession.completed = completed;
  adSession.interrupted = !completed;
  const placement = adSession.placement;
  if (completed) {
    const credited = creditView(save, adSession);
    if (credited.ok) {
      persist();
      toast("Récompense accordée.");
      if (adOnDone) adOnDone();
    } else {
      toast("Cette vue a déjà été créditée ou n’est pas valide.");
    }
  } else {
    toast("Vidéo interrompue : aucune récompense.");
    if (adOnDecline) adOnDecline();
  }
  adSession = null;
  if (game && game.state.mode === "play") {
    setPlayUi(true);
    show(null);
  } else if (game && game.state.mode === "results") {
    show("results");
  } else if (placement === "daily") {
    refreshMenu();
    show("menu");
  } else {
    show(null);
  }
}

function beginSimulatedAd() {
  const avail = adAvailability(save);
  if (!avail.ok) {
    toast(avail.reason);
    return;
  }
  if (!adSession) adSession = createAdSession("unknown");
  adSession.startedAt = Date.now();
  $("ad-offer-actions").classList.add("hidden");
  $("ad-play-actions").classList.remove("hidden");
  const start = Date.now();
  const fill = $("ad-sim-fill");
  const label = $("ad-sim-time");
  adTick = setInterval(() => {
    const t = Date.now() - start;
    const left = Math.max(0, Math.ceil((AD_DURATION_MS - t) / 1000));
    fill.style.width = `${Math.min(100, (t / AD_DURATION_MS) * 100)}%`;
    label.textContent = `${left} s`;
  }, 200);
  adTimer = setTimeout(() => finishAd(true), AD_DURATION_MS);
}

function bindHold(el, on, off) {
  const start = (e) => { e.preventDefault(); on(); };
  const end = (e) => { e.preventDefault(); off(); };
  el.addEventListener("pointerdown", start);
  el.addEventListener("pointerup", end);
  el.addEventListener("pointercancel", end);
  el.addEventListener("pointerleave", end);
}

function bindJoystick() {
  const zone = $("joy-zone");
  const base = $("joy-base");
  const knob = $("joy-knob");
  let pid = null;
  const setKnob = (dx, dy) => {
    knob.style.transform = `translate(${dx}px, ${dy}px)`;
  };
  const handle = (e) => {
    const rect = base.getBoundingClientRect();
    const cx = rect.left + rect.width / 2;
    const cy = rect.top + rect.height / 2;
    let dx = e.clientX - cx;
    let dy = e.clientY - cy;
    const max = rect.width * 0.42;
    const m = Math.hypot(dx, dy);
    if (m > max) { dx = (dx / m) * max; dy = (dy / m) * max; }
    setKnob(dx, dy);
    game.input.mx = dx / max;
    game.input.my = dy / max;
  };
  zone.addEventListener("pointerdown", (e) => {
    if (editingControls) return;
    pid = e.pointerId;
    zone.setPointerCapture(pid);
    handle(e);
  });
  zone.addEventListener("pointermove", (e) => {
    if (pid === e.pointerId) handle(e);
  });
  const clear = (e) => {
    if (pid !== e.pointerId) return;
    pid = null;
    game.input.mx = 0;
    game.input.my = 0;
    setKnob(0, 0);
  };
  zone.addEventListener("pointerup", clear);
  zone.addEventListener("pointercancel", clear);
}

function enableControlDrag() {
  const map = [
    [$("joy-base"), "joy", "left", "bottom"],
    [$("btn-attack"), "attack", "right", "bottom"],
    [$("btn-dodge"), "dodge", "right", "bottom"],
    [$("btn-context"), "context", "right", "top"],
  ];
  map.forEach(([el, key, ax, ay]) => {
    el.addEventListener("pointerdown", (e) => {
      if (!editingControls) return;
      e.preventDefault();
      e.stopPropagation();
      const startX = e.clientX;
      const startY = e.clientY;
      const orig = { ...save.settings.controls[key] };
      const move = (ev) => {
        const dx = ev.clientX - startX;
        const dy = ev.clientY - startY;
        save.settings.controls[key][ax === "left" ? "x" : "x"] = Math.max(8, orig.x + (ax === "right" ? -dx : dx));
        if (ay === "bottom") save.settings.controls[key].y = Math.max(8, orig.y - dy);
        else save.settings.controls[key].y = Math.max(8, orig.y + dy);
        applyControlLayout();
      };
      const up = () => {
        window.removeEventListener("pointermove", move);
        window.removeEventListener("pointerup", up);
        persist();
      };
      window.addEventListener("pointermove", move);
      window.addEventListener("pointerup", up);
    });
  });
}

function fillSettings() {
  const s = save.settings;
  $("set-sens").value = s.sensitivity;
  $("set-dead").value = s.deadzone;
  $("set-aim").value = s.aimAssist;
  $("set-hud-op").value = s.hudOpacity;
  $("set-hud-sz").value = s.hudSize;
  $("set-ctrl-op").value = s.ctrlOpacity;
  $("set-ctrl-sz").value = s.ctrlSize;
  $("set-gfx").value = s.graphics;
  $("set-vib").checked = s.vibration;
  $("set-vol").value = s.volume;
}

function readSettings() {
  const s = save.settings;
  s.sensitivity = Number($("set-sens").value);
  s.deadzone = Number($("set-dead").value);
  s.aimAssist = Number($("set-aim").value);
  s.hudOpacity = Number($("set-hud-op").value);
  s.hudSize = Number($("set-hud-sz").value);
  s.ctrlOpacity = Number($("set-ctrl-op").value);
  s.ctrlSize = Number($("set-ctrl-sz").value);
  s.graphics = $("set-gfx").value;
  s.vibration = $("set-vib").checked;
  s.volume = Number($("set-vol").value);
  applySettingsCss(s);
  persist();
}

function renderShop() {
  const list = $("shop-list");
  list.innerHTML = "";
  COSMETICS.forEach((item) => {
    const owned = save.cosmeticsOwned.includes(item.id);
    const btn = document.createElement("button");
    btn.className = "shop-item";
    btn.type = "button";
    btn.innerHTML = `<h3>${item.name}</h3><p>${owned ? (save.cosmetic === item.id ? "Équipé" : "Possédé") : `${item.price} pièces`}</p>`;
    btn.onclick = () => {
      if (!owned) {
        if (save.coins < item.price) { toast("Pas assez de pièces."); return; }
        save.coins -= item.price;
        save.cosmeticsOwned.push(item.id);
      }
      save.cosmetic = item.id;
      persist();
      refreshMenu();
      renderShop();
    };
    list.appendChild(btn);
  });
}

function bindUi() {
  $("btn-play").onclick = () => { sfx.ui(save.settings.volume); tryStartRun(); };
  $("btn-tutorial").onclick = () => startPlay(true);
  $("btn-daily").onclick = () => {
    if (save.daily.dailyClaimed) { toast("Récompense déjà prise aujourd’hui."); return; }
    offerAd("daily", () => {
      save.coins += 25;
      save.daily.dailyClaimed = true;
      persist();
      refreshMenu();
      show("menu");
    }, () => show("menu"));
  };
  $("btn-shop").onclick = () => { renderShop(); show("shop"); };
  $("btn-settings").onclick = () => { settingsFrom = "menu"; fillSettings(); show("settings"); };
  $("btn-privacy").onclick = () => show("privacy");
  $("btn-privacy-back").onclick = () => show("menu");
  $("btn-shop-back").onclick = () => show("menu");
  $("btn-settings-back").onclick = () => {
    readSettings();
    editingControls = false;
    document.body.classList.remove("editing");
    $("edit-banner").classList.add("hidden");
    $("btn-context").classList.add("hidden");
    if (settingsFrom === "pause") show("pause");
    else show("menu");
  };
  $("btn-edit-ctrls").onclick = () => {
    editingControls = true;
    document.body.classList.add("editing");
    $("controls").classList.remove("hidden");
    $("btn-context").classList.remove("hidden");
    $("edit-banner").classList.remove("hidden");
    show(null);
    toast("Glissez les commandes, puis rouvrez Paramètres.");
  };
  $("btn-reset-ctrls").onclick = () => {
    save.settings.controls = structuredClone(DEFAULT_SETTINGS.controls);
    applyControlLayout();
    persist();
  };
  ["set-sens", "set-dead", "set-aim", "set-hud-op", "set-hud-sz", "set-ctrl-op", "set-ctrl-sz", "set-gfx", "set-vib", "set-vol"]
    .forEach((id) => { $(id).addEventListener("input", readSettings); });

  $("btn-pause").onclick = () => {
    if (!game || game.state.mode !== "play") return;
    game.setPaused(true);
    show("pause");
  };
  $("btn-resume").onclick = () => { game.setPaused(false); show(null); };
  $("btn-pause-settings").onclick = () => { settingsFrom = "pause"; fillSettings(); show("settings"); };
  $("btn-quit").onclick = () => {
    game.state.mode = "menu";
    setPlayUi(false);
    refreshMenu();
    show("menu");
  };
  $("btn-restart").onclick = () => tryStartRun();
  $("btn-results-menu").onclick = () => { refreshMenu(); show("menu"); };
  $("btn-tuto-skip").onclick = () => {
    save.tutorialDone = true;
    persist();
    game.state.mode = "menu";
    setPlayUi(false);
    show("menu");
  };
  $("btn-tuto-next").onclick = () => {
    game.state.tutoStep += 1;
    if (game.state.tutoStep >= TUTO.length) {
      save.tutorialDone = true;
      persist();
      game.state.mode = "menu";
      setPlayUi(false);
      show("menu");
      toast("Tutoriel terminé.");
      return;
    }
    showTutorialStep(game.state.tutoStep);
    setPlayUi(true);
  };

  $("btn-ad-decline").onclick = () => {
    stopAdTimers();
    adSession = null;
    const decline = adOnDecline;
    if (decline) decline();
    if (game && game.state.mode === "play") {
      setPlayUi(true);
      show(null);
    } else if (game && game.state.mode === "results") show("results");
    else { refreshMenu(); show("menu"); }
  };
  $("btn-ad-watch").onclick = () => beginSimulatedAd();
  $("btn-ad-interrupt").onclick = () => finishAd(false);

  bindJoystick();
  bindHold($("btn-attack"), () => { if (!editingControls) game.input.attack = true; }, () => { game.input.attack = false; });
  $("btn-dodge").addEventListener("pointerdown", (e) => {
    e.preventDefault();
    if (!editingControls) game.input.dodge = true;
  });
  $("btn-context").addEventListener("pointerdown", (e) => {
    e.preventDefault();
    if (!editingControls) game.input.context = true;
  });
  enableControlDrag();

  window.addEventListener("keydown", (e) => {
    if (!game) return;
    if (e.key === "z" || e.key === "w" || e.key === "ArrowUp") game.input.my = -1;
    if (e.key === "s" || e.key === "ArrowDown") game.input.my = 1;
    if (e.key === "q" || e.key === "a" || e.key === "ArrowLeft") game.input.mx = -1;
    if (e.key === "d" || e.key === "ArrowRight") game.input.mx = 1;
    if (e.key === " ") game.input.attack = true;
    if (e.key === "Shift") game.input.dodge = true;
    if (e.key === "r") game.input.context = true;
    if (e.key === "Escape") $("btn-pause").click();
  });
  window.addEventListener("keyup", (e) => {
    if (!game) return;
    if (["z", "w", "s", "q", "a", "d", "ArrowUp", "ArrowDown", "ArrowLeft", "ArrowRight"].includes(e.key)) {
      game.input.mx = 0; game.input.my = 0;
    }
    if (e.key === " ") game.input.attack = false;
  });
}

game = createGame($("view"), save, {
  onHud: updateHud,
  onToast: toast,
  onReward: (choices) => {
    setPlayUi(false);
    const root = $("reward-cards");
    root.innerHTML = "";
    choices.forEach((c) => {
      const btn = document.createElement("button");
      btn.className = "card";
      btn.type = "button";
      btn.innerHTML = `<h3>${c.title}</h3><p>${c.text}</p>`;
      btn.onclick = () => {
        game.applyReward(c.id);
        setPlayUi(true);
        show(null);
      };
      root.appendChild(btn);
    });
    show("reward");
  },
  onWin: () => finishRun(true),
  onLose: () => finishRun(false),
  onTutorial: (step) => {
    game.state.tutoStep = step;
    showTutorialStep(step);
  },
});

applyControlLayout();
refreshMenu();
bindUi();
show("menu");
setPlayUi(false);

window.__RP = {
  save,
  game,
  offerAd,
  finishAd,
};
