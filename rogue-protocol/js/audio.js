let ctx = null;

function ac() {
  if (!ctx) ctx = new (window.AudioContext || window.webkitAudioContext)();
  if (ctx.state === "suspended") ctx.resume();
  return ctx;
}

export function beep(freq, dur, type, volume, gainValue) {
  if (volume <= 0) return;
  try {
    const audio = ac();
    const osc = audio.createOscillator();
    const gain = audio.createGain();
    osc.type = type || "square";
    osc.frequency.value = freq;
    gain.gain.value = (gainValue ?? 0.05) * volume;
    osc.connect(gain);
    gain.connect(audio.destination);
    osc.start();
    gain.gain.exponentialRampToValueAtTime(0.0001, audio.currentTime + dur);
    osc.stop(audio.currentTime + dur);
  } catch {
    /* audio optional */
  }
}

export const sfx = {
  shoot: (v) => beep(420, 0.07, "square", v, 0.04),
  hit: (v) => beep(180, 0.09, "sawtooth", v, 0.05),
  dodge: (v) => beep(620, 0.08, "triangle", v, 0.04),
  hurt: (v) => beep(110, 0.16, "sawtooth", v, 0.06),
  pickup: (v) => beep(760, 0.12, "triangle", v, 0.05),
  ui: (v) => beep(520, 0.05, "square", v, 0.03),
  win: (v) => beep(660, 0.2, "triangle", v, 0.05),
  lose: (v) => beep(90, 0.28, "sawtooth", v, 0.06),
};
