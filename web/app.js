const UPGRADES = ["speed", "cooling", "capacity", "silencer"];
const WARM_LEVEL = 60;
const HOT_LEVEL = 85;
const panel = document.getElementById("panel");
let texts = {};
let sound;

function get(id) {
  return document.getElementById(id);
}

function send(name, data = {}) {
  return fetch(`https://${GetParentResourceName()}/${name}`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(data),
  });
}

function formatMoney(amount) {
  return `$${amount.toLocaleString("en-US")}`;
}

function chooseStatus(view) {
  if (view.heat >= HOT_LEVEL) {
    return "status_danger";
  }
  if (view.isPrinting) {
    return "status_printing";
  }
  return view.ink <= 0 ? "status_empty" : "status_full";
}

function chooseHeatLevel(heat) {
  if (heat >= HOT_LEVEL) {
    return "hot";
  }
  return heat >= WARM_LEVEL ? "warm" : "cold";
}

function showTexts() {
  for (const element of document.querySelectorAll("[data-text]")) {
    element.textContent = texts[element.dataset.text];
  }
}

function showView(view) {
  const status = chooseStatus(view);
  get("status").textContent = texts[status];
  get("status").dataset.state = status;
  get("amount").textContent = formatMoney(view.cash);
  get("rate").textContent = formatMoney(view.cashPerMinute);
  get("capacity").textContent = formatMoney(view.capacity);
  get("tray").style.width = `${Math.min((view.cash / view.capacity) * 100, 100)}%`;
  get("heat").textContent = `${Math.round(view.heat)}%`;
  get("heat-bar").style.width = `${view.heat}%`;
  get("heat-bar").parentElement.dataset.level = chooseHeatLevel(view.heat);
  get("ink").textContent = `${Math.ceil(view.ink)}%`;
  get("ink-bar").style.width = `${view.ink}%`;
  document.querySelector("[data-act=collect]").disabled = view.cash < 1;
  get("owner").hidden = !view.isOwner;
  if (view.isOwner) {
    showUpgrades(view.upgrades);
  }
}

function showUpgrades(upgrades) {
  const list = get("upgrades");
  if (!list.children.length) {
    list.append(...UPGRADES.map(createUpgradeRow));
  }
  UPGRADES.forEach((name, index) => updateUpgradeRow(list.children[index], upgrades[name]));
}

function createUpgradeRow(name) {
  const row = document.createElement("li");
  const label = document.createElement("span");
  label.dataset.text = `upgrade_${name}`;
  label.textContent = texts[label.dataset.text];
  const pips = document.createElement("span");
  pips.className = "pips";
  const button = document.createElement("button");
  button.type = "button";
  button.dataset.act = "upgrade";
  button.dataset.argument = name;
  row.append(label, pips, button);
  return row;
}

function updateUpgradeRow(row, upgrade) {
  const [, pips, button] = row.children;
  pips.replaceChildren(
    ...Array.from({ length: upgrade.maximum }, (_, index) => {
      const pip = document.createElement("span");
      pip.classList.toggle("filled", index < upgrade.level);
      return pip;
    }),
  );
  button.disabled = !upgrade.price;
  button.textContent = upgrade.price ? formatMoney(upgrade.price) : texts.maximum;
}

function createSound() {
  const context = new AudioContext();
  const output = context.createGain();
  output.gain.value = 0;
  output.connect(context.destination);
  const motor = context.createOscillator();
  motor.type = "sawtooth";
  motor.frequency.value = 62;
  const filter = context.createBiquadFilter();
  filter.type = "lowpass";
  filter.frequency.value = 240;
  motor.connect(filter).connect(output);
  motor.start();
  const head = createNoise(context, 1);
  const band = context.createBiquadFilter();
  band.type = "bandpass";
  band.frequency.value = 2600;
  const strokes = context.createGain();
  strokes.gain.value = 0;
  const rhythm = context.createOscillator();
  rhythm.type = "square";
  rhythm.frequency.value = 3;
  const depth = context.createGain();
  depth.gain.value = 0.25;
  rhythm.connect(depth).connect(strokes.gain);
  head.loop = true;
  head.connect(band).connect(strokes).connect(output);
  rhythm.start();
  head.start();
  return { context, output, motor, rhythm };
}

function createNoise(context, seconds) {
  const buffer = context.createBuffer(1, context.sampleRate * seconds, context.sampleRate);
  const samples = buffer.getChannelData(0);
  for (let index = 0; index < samples.length; index += 1) {
    samples[index] = Math.random() * 2 - 1;
  }
  const source = context.createBufferSource();
  source.buffer = buffer;
  return source;
}

function playSound({ volume, stage }) {
  sound ??= createSound();
  const now = sound.context.currentTime;
  const isStrained = stage === "critical";
  sound.output.gain.setTargetAtTime(volume * 0.25, now, 0.1);
  sound.motor.frequency.setTargetAtTime(isStrained ? 96 : 62, now, 0.4);
  sound.rhythm.frequency.setTargetAtTime(isStrained ? 6 : 3, now, 0.4);
}

function playExplosion() {
  sound ??= createSound();
  const { context } = sound;
  const blast = createNoise(context, 1.5);
  const filter = context.createBiquadFilter();
  filter.type = "lowpass";
  filter.frequency.setValueAtTime(900, context.currentTime);
  filter.frequency.exponentialRampToValueAtTime(50, context.currentTime + 1.4);
  const fade = context.createGain();
  fade.gain.setValueAtTime(0.6, context.currentTime);
  fade.gain.exponentialRampToValueAtTime(0.001, context.currentTime + 1.4);
  blast.connect(filter).connect(fade).connect(context.destination);
  blast.start();
}

const HANDLERS = {
  open: ({ view, texts: received }) => {
    texts = received;
    showTexts();
    showView(view);
    panel.hidden = false;
  },
  show: ({ view }) => showView(view),
  hide: () => {
    panel.hidden = true;
  },
  sound: playSound,
  explode: playExplosion,
};

addEventListener("message", ({ data }) => HANDLERS[data.action]?.(data));

addEventListener("keydown", (event) => {
  if (event.key === "Escape" && !panel.hidden) {
    send("close");
  }
});

document.addEventListener("click", (event) => {
  const button = event.target.closest("button");
  if (button?.dataset.act) {
    send("act", { name: button.dataset.act, argument: button.dataset.argument });
  } else if (button && "close" in button.dataset) {
    send("close");
  }
});
