const showOnMachine = createScreen(document.getElementById("screen"));

addEventListener("message", ({ data }) => {
  if (data.view) {
    showOnMachine(data.view, data.texts);
  }
});
