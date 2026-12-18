import { writeSave } from "./save.js";

export const AD_DURATION_MS = 30000;
export const AD_DAILY_CAP = 6;
export const AD_MIN_DELAY_MS = 20000;

export const PLACEMENTS = {
  extra_run: {
    title: "Run supplémentaire",
    reward: "Démarrer une run bonus avec 15 pièces.",
    decline: "Continuer sans bonus",
  },
  second_chance: {
    title: "Seconde chance",
    reward: "Reprendre une fois avec 35 points de santé.",
    decline: "Voir le résultat",
  },
  double_coins: {
    title: "Bonus de fin de run",
    reward: "Doubler les pièces gagnées pendant cette run.",
    decline: "Continuer sans bonus",
  },
  daily: {
    title: "Récompense quotidienne",
    reward: "Recevoir 25 pièces.",
    decline: "Plus tard",
  },
};

function uid() {
  return `view_${Date.now()}_${Math.random().toString(36).slice(2, 10)}`;
}

export function adAvailability(save, now = Date.now()) {
  if (save.daily.adsWatched >= AD_DAILY_CAP) {
    return { ok: false, reason: "Plafond quotidien atteint. Revenez plus tard ou continuez sans bonus." };
  }
  if (save.daily.lastAdAt && now - save.daily.lastAdAt < AD_MIN_DELAY_MS) {
    const wait = Math.ceil((AD_MIN_DELAY_MS - (now - save.daily.lastAdAt)) / 1000);
    return { ok: false, reason: `Délai minimum entre deux vidéos : encore ${wait} s. Vous pouvez continuer sans bonus.` };
  }
  return { ok: true, reason: "" };
}

export function createAdSession(placement) {
  return {
    id: uid(),
    placement,
    startedAt: 0,
    completed: false,
    interrupted: false,
    credited: false,
  };
}

export function creditView(save, session) {
  if (!session || session.credited) return { ok: false, reason: "already" };
  if (!session.completed || session.interrupted) return { ok: false, reason: "incomplete" };
  if (save.creditedViews.includes(session.id)) return { ok: false, reason: "duplicate" };
  save.creditedViews.push(session.id);
  save.daily.adsWatched += 1;
  save.daily.lastAdAt = Date.now();
  session.credited = true;
  writeSave(save);
  return { ok: true };
}
