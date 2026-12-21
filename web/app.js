const UPGRADES = ["speed", "cooling", "capacity", "silencer"];
const panel = document.getElementById("panel");
const takeButton = document.getElementById("take");
const upgradeTable = document.getElementById("upgrades");
const showOnMenu = createScreen(document.getElementById("screen"));
let texts = {};

function send(name, data = {}) {
  return fetch(`https://${GetParentResourceName()}/${name}`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(data),
  });
}

function createUpgradeRow(name) {
  const row = upgradeTable.tBodies[0].insertRow();
  row.insertCell().textContent = texts[`upgrade_${name}`];
  row.insertCell().className = "level-count";
  const button = document.createElement("button");
  button.type = "button";
  button.dataset.act = "upgrade";
  button.dataset.argument = name;
  row.insertCell().append(button);
}

function showUpgrade(row, { level, maximum, price }) {
  const button = row.cells[2].firstElementChild;
  row.cells[1].textContent = `${texts.level} ${level}/${maximum}`;
  button.disabled = !price;
  button.textContent = price ? formatMoney(price) : texts.maximum;
}

function show(view) {
  showOnMenu(view, texts);
  takeButton.textContent = texts.take.replace("%s", formatMoney(view.cash));
  takeButton.disabled = view.cash < 1;
  UPGRADES.forEach((name, index) => showUpgrade(upgradeTable.rows[index], view.upgrades[name]));
}

function open({ view, isOwner, texts: received }) {
  texts = received;
  for (const element of document.querySelectorAll("[data-text]")) {
    element.textContent = texts[element.dataset.text];
  }
  upgradeTable.tBodies[0].replaceChildren();
  UPGRADES.forEach(createUpgradeRow);
  upgradeTable.hidden = !isOwner;
  document.getElementById("pickup").hidden = !isOwner;
  show(view);
  panel.hidden = false;
}

const HANDLERS = {
  open,
  show: ({ view }) => show(view),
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
  if (button?.id === "close") {
    send("close");
  } else if (button) {
    send("act", { name: button.dataset.act, argument: button.dataset.argument });
  }
});
