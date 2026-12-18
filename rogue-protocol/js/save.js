const KEY = "rogue-protocol-save-v1";

export const DEFAULT_SETTINGS = {
  sensitivity: 1,
  deadzone: 0.12,
  aimAssist: 0.45,
  hudOpacity: 1,
  hudSize: 1,
  ctrlOpacity: 0.92,
  ctrlSize: 1,
  graphics: "med",
  vibration: true,
  volume: 0.7,
  controls: {
    joy: { x: 18, y: 18 },
    attack: { x: 22, y: 22 },
    dodge: { x: 140, y: 36 },
    context: { x: 22, y: 58 },
  },
};

export const COSMETICS = [
  { id: "cyan", name: "Combinaison cyan", price: 0, color: "#5ce1ff" },
  { id: "ambre", name: "Visière ambre", price: 40, color: "#ffbf5a" },
  { id: "violet", name: "Liseré violet", price: 70, color: "#c084fc" },
  { id: "blanc", name: "Blindage blanc", price: 90, color: "#f2f7ff" },
];

function todayStamp() {
  const d = new Date();
  return `${d.getFullYear()}-${d.getMonth() + 1}-${d.getDate()}`;
}

export function defaultSave() {
  return {
    coins: 0,
    bestRoom: 0,
    runs: 0,
    wins: 0,
    kills: 0,
    tutorialDone: false,
    cosmeticsOwned: ["cyan"],
    cosmetic: "cyan",
    settings: structuredClone(DEFAULT_SETTINGS),
    daily: {
      stamp: todayStamp(),
      freeRuns: 3,
      adsWatched: 0,
      lastAdAt: 0,
      dailyClaimed: false,
    },
    creditedViews: [],
  };
}

function refreshDaily(data) {
  const stamp = todayStamp();
  if (!data.daily || data.daily.stamp !== stamp) {
    data.daily = {
      stamp,
      freeRuns: 3,
      adsWatched: 0,
      lastAdAt: 0,
      dailyClaimed: false,
    };
  }
  return data;
}

export function loadSave() {
  try {
    const raw = localStorage.getItem(KEY);
    if (!raw) return defaultSave();
    const parsed = JSON.parse(raw);
    const base = defaultSave();
    const merged = {
      ...base,
      ...parsed,
      settings: { ...base.settings, ...(parsed.settings || {}) },
      daily: { ...base.daily, ...(parsed.daily || {}) },
      creditedViews: Array.isArray(parsed.creditedViews) ? parsed.creditedViews.slice(-80) : [],
      cosmeticsOwned: Array.isArray(parsed.cosmeticsOwned) ? parsed.cosmeticsOwned : ["cyan"],
    };
    merged.settings.controls = {
      ...base.settings.controls,
      ...((parsed.settings && parsed.settings.controls) || {}),
    };
    return refreshDaily(merged);
  } catch {
    return defaultSave();
  }
}

export function writeSave(data) {
  refreshDaily(data);
  localStorage.setItem(KEY, JSON.stringify(data));
}

export function applySettingsCss(settings) {
  const root = document.documentElement;
  root.style.setProperty("--hud-op", String(settings.hudOpacity));
  root.style.setProperty("--hud-sz", String(settings.hudSize));
  root.style.setProperty("--ctrl-op", String(settings.ctrlOpacity));
  root.style.setProperty("--ctrl-sz", String(settings.ctrlSize));
}
