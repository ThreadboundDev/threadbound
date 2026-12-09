"use strict";

const host = document.getElementById("terminal");
const terminal = new Terminal({
  fontFamily: 'Consolas, monospace',
  fontSize: 14,
  lineHeight: 1.18,
  scrollback: 2000,
  cursorBlink: true,
  theme: { background: "#141821", foreground: "#e7e0d6", cursor: "#edc78b", selectionBackground: "#43506a" }
});

terminal.open(host);
terminal.onData(text => window.chrome.webview.postMessage({ type: "input", text }));
window.chrome.webview.addEventListener("message", ({ data }) => {
  switch (data.type) {
    case "output":
      terminal.write(data.text);
      break;
    case "reset":
      terminal.reset();
      terminal.clear();
      terminal.write(data.text);
      break;
    case "paste":
      terminal.focus();
      terminal.paste(data.text);
      break;
  }
});

const metrics = document.createElement("canvas").getContext("2d");
function fit() {
  if (!host.clientWidth || !host.clientHeight) return;
  metrics.font = "14px Consolas, monospace";
  const columns = Math.max(10, Math.min(500, Math.floor((host.clientWidth - 45) / metrics.measureText("M").width)));
  const rows = Math.max(4, Math.min(300, Math.floor((host.clientHeight - 24) / 17)));
  if (terminal.cols !== columns || terminal.rows !== rows) terminal.resize(columns, rows);
  window.chrome.webview.postMessage({ type: "resize", columns, rows });
}

new ResizeObserver(fit).observe(host);
window.chrome.webview.postMessage({ type: "ready" });
fit();
