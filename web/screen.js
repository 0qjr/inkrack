const SCREEN_MARKUP = `
  <div class="screen-head"><span data-part="status"></span><span data-part="rate"></span></div>
  <div class="screen-cash" data-part="cash"></div>
  <div class="screen-foot">
    <div>
      <p><span data-label="capacity"></span><span data-part="tray"></span></p>
      <div class="level"><div data-level="tray"></div></div>
    </div>
    <div>
      <p><span data-label="paper"></span><span data-part="paper"></span></p>
      <div class="level"><div data-level="paper"></div></div>
    </div>
    <div>
      <p><span data-label="ink"></span><span data-part="ink"></span></p>
      <div class="level"><div data-level="ink"></div></div>
    </div>
    <div>
      <p><span data-label="heat"></span><span data-part="heat"></span></p>
      <div class="level"><div data-level="heat"></div></div>
    </div>
  </div>`;
const LONG_AMOUNT = 100000;

function formatMoney(amount) {
  return `$${amount.toLocaleString("en-US")}`;
}

function chooseStatus(view) {
  if (view.isPaused) {
    return "status_paused";
  }
  if (view.stage === "critical") {
    return "status_danger";
  }
  if (view.isPrinting) {
    return view.stage === "hot" ? "status_hot" : "status_printing";
  }
  if (view.paper <= 0) {
    return "status_no_paper";
  }
  return view.ink <= 0 ? "status_no_ink" : "status_full";
}

function createScreen(root) {
  root.classList.add("screen");
  root.innerHTML = SCREEN_MARKUP;
  const find = (kind, name) => root.querySelector(`[data-${kind}="${name}"]`);

  function showLevel(name, percent) {
    const shown = Math.min(Math.max(percent, 0), 100);
    find("part", name).textContent = `${Math.round(shown)}%`;
    find("level", name).style.width = `${shown}%`;
  }

  return function show(view, texts) {
    root.dataset.state = view.stage;
    for (const label of root.querySelectorAll("[data-label]")) {
      label.textContent = texts[label.dataset.label];
    }
    find("part", "status").textContent = texts[chooseStatus(view)];
    find("part", "rate").textContent = `${formatMoney(view.isPrinting ? view.cashPerMinute : 0)} / min`;
    find("part", "cash").textContent = formatMoney(view.cash);
    find("part", "cash").dataset.size = view.cash >= LONG_AMOUNT ? "long" : "normal";
    showLevel("tray", (view.cash / view.capacity) * 100);
    showLevel("paper", view.paper);
    showLevel("ink", view.ink);
    showLevel("heat", view.heat);
  };
}
