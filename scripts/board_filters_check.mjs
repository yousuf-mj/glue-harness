// Spec 033 T6 (AC-33.9): drive board.html in headless Chrome over the DevTools protocol.
// Usage: node scripts/board_filters_check.mjs <board.html>
// Prints key=value facts for scripts/test_glue-board.sh to check. Needs Google Chrome; downloads nothing.
import { spawn } from "node:child_process";
import { mkdtempSync, readFileSync, existsSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { createServer } from "node:http";

const board = resolve(process.argv[2] || "");
const chrome = process.env.CHROME_BIN || "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";
if (!existsSync(chrome)) { console.log("error=no Chrome at " + chrome); process.exit(0); }

// Serve the page over local HTTP: headless Chrome sometimes reads localStorage as empty after a reload of a file:// page
// (about 1 reload in 9, measured), which made this check fail now and then. Over HTTP it kept it 200 times out of 200.
const server = createServer((req, res) => { res.setHeader("content-type", "text/html; charset=utf-8"); res.end(req.url === "/board.html" ? readFileSync(board) : ""); });
await new Promise((r) => server.listen(0, "127.0.0.1", r));
const boardUrl = `http://127.0.0.1:${server.address().port}/board.html`;

const profile = mkdtempSync(join(tmpdir(), "board-cdp-"));
const proc = spawn(chrome, ["--headless=new", "--remote-debugging-port=0", "--no-first-run",
  "--no-default-browser-check", "--user-data-dir=" + profile, "about:blank"], { stdio: "ignore" });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const done = (code) => { try { proc.kill(); } catch {} try { rmSync(profile, { recursive: true, force: true }); } catch {} process.exit(code); };

try {
  let port;
  for (let i = 0; i < 100 && !port; i++) {
    await sleep(100);
    const f = join(profile, "DevToolsActivePort");
    if (existsSync(f)) port = readFileSync(f, "utf8").split("\n")[0].trim();
  }
  if (!port) throw new Error("Chrome did not start");
  const pages = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json();
  const page = pages.find((p) => p.type === "page");
  const ws = new WebSocket(page.webSocketDebuggerUrl);
  await new Promise((r, j) => { ws.onopen = r; ws.onerror = j; });
  let id = 0; const waiting = new Map(); const events = [];
  ws.onmessage = (m) => {
    const d = JSON.parse(m.data);
    if (d.id && waiting.has(d.id)) { waiting.get(d.id)(d); waiting.delete(d.id); } else if (d.method) events.push(d.method);
  };
  const send = (method, params = {}) => new Promise((r) => { const n = ++id; waiting.set(n, r); ws.send(JSON.stringify({ id: n, method, params })); });
  const loaded = async (action) => {
    events.length = 0; await action();
    for (let i = 0; i < 300 && !events.includes("Page.loadEventFired"); i++) await sleep(50);
    if (!events.includes("Page.loadEventFired")) throw new Error("page did not load in 15 s");
  };
  const js = async (expr) => (await send("Runtime.evaluate", { expression: expr, returnByValue: true })).result.result.value;
  const visible = `[...document.querySelectorAll('li[data-cat]')].filter(r=>!r.hidden).map(r=>r.getAttribute('data-cat')).sort().join(',')`;
  const header = (sel) => `(document.querySelector('${sel}')||{}).textContent`;

  await send("Page.enable");
  await loaded(() => send("Page.navigate", { url: boardUrl }));
  const saved = `String(localStorage.getItem('glue-board-unticked'))`;
  console.log("saved_on_load=" + await js(saved));
  console.log("all_ticked=" + await js(`[...document.querySelectorAll('.filters input')].every(c=>c.checked)`));
  console.log("boxes=" + await js(`document.querySelectorAll('.filters input').length`));
  await js(`document.querySelector('.filters input[data-cat="build"]').click()`);
  console.log("build_hidden=" + await js(`[...document.querySelectorAll('li[data-cat="build"]')].every(r=>r.hidden)`));
  console.log("log_header=" + await js(header(".log-count")));
  await js(`document.querySelector('.filters button[data-set="none"]').click()`);
  await js(`document.querySelector('.filters input[data-cat="idea"]').click()`);
  console.log("visible_after_idea=" + await js(visible));
  console.log("ideas_header=" + await js(header(".idea-count")));
  await loaded(() => send("Page.reload"));
  console.log("kept_after_reload=" + await js(`[...document.querySelectorAll('.filters input')].filter(c=>c.checked).map(c=>c.getAttribute('data-cat')).join(',')`));
  console.log("visible_after_reload=" + await js(visible));
  done(0);
} catch (e) {
  console.log("error=" + e.message);
  done(0);
}
