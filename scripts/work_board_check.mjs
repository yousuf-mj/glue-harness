// Work board page (profiles/work/board/index.html) in headless Chrome over the DevTools protocol,
// with the stand-in database in tests/fixtures/work-board/. Usage: node scripts/work_board_check.mjs <page> <fixture dir>
// Prints key=value facts for scripts/test_work-board.sh. Needs Google Chrome (CHROME_BIN to override); downloads nothing.
import { spawn } from "node:child_process";
import { mkdtempSync, readFileSync, writeFileSync, existsSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { pathToFileURL } from "node:url";

const pagePath = resolve(process.argv[2] || ""), fx = resolve(process.argv[3] || "");
const chrome = process.env.CHROME_BIN || "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";
if (!existsSync(chrome)) { console.log("error=no Chrome at " + chrome); process.exit(0); }
const profile = mkdtempSync(join(tmpdir(), "work-board-"));
const html = readFileSync(pagePath, "utf8").replace("<script>", "<script>window.__DATA=" + readFileSync(join(fx, "data.json"), "utf8") + ";" + readFileSync(join(fx, "mockdb.js"), "utf8") + "</script><script>");
const file = join(profile, "page.html"); writeFileSync(file, html);
const proc = spawn(chrome, ["--headless=new", "--remote-debugging-port=0", "--no-first-run", "--no-sandbox",
  "--no-default-browser-check", "--user-data-dir=" + profile, "about:blank"], { stdio: "ignore" });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const done = (code) => { try { proc.kill(); } catch {} try { rmSync(profile, { recursive: true, force: true }); } catch {} process.exit(code); };

try {
  let port;
  for (let i = 0; i < 100 && !port; i++) { await sleep(100); const f = join(profile, "DevToolsActivePort"); if (existsSync(f)) port = readFileSync(f, "utf8").split("\n")[0].trim(); }
  if (!port) throw new Error("Chrome did not start");
  const page = (await (await fetch(`http://127.0.0.1:${port}/json/list`)).json()).find((p) => p.type === "page");
  const ws = new WebSocket(page.webSocketDebuggerUrl);
  await new Promise((r, j) => { ws.onopen = r; ws.onerror = j; });
  let id = 0; const waiting = new Map(); const errors = [];
  ws.onmessage = (m) => { const d = JSON.parse(m.data);
    if (d.id && waiting.has(d.id)) { waiting.get(d.id)(d); waiting.delete(d.id); }
    else if (d.method === "Runtime.exceptionThrown") errors.push(d.params.exceptionDetails.text); };
  const send = (method, params = {}) => new Promise((r) => { const n = ++id; waiting.set(n, r); ws.send(JSON.stringify({ id: n, method, params })); });
  const js = async (expr) => (await send("Runtime.evaluate", { expression: expr, returnByValue: true, awaitPromise: true })).result.result.value;
  const open = async (width) => {
    await send("Emulation.setDeviceMetricsOverride", { width, height: 900, deviceScaleFactor: 1, mobile: width < 600 });
    await send("Page.navigate", { url: pathToFileURL(file).href }); await sleep(800);
  };
  await send("Page.enable"); await send("Runtime.enable");

  await open(1280);
  console.log("loaded=" + await js(`document.getElementById('status').textContent===''`));
  console.log("undefined_shown=" + await js(`document.body.innerText.includes('undefined')`));
  await js(`document.querySelector('details.epic[data-e="glue"]').open=true`); await sleep(100);
  console.log("board_schema_row=" + await js(`(()=>{const li=document.querySelector('[data-t="glue-x1"]');return li?li.querySelector('.num').textContent+'|'+li.querySelector('.tt').textContent+'|'+(li.querySelector('.ds')||{}).textContent:'missing'})()`));
  console.log("created_dates_in_rows=" + await js(`document.querySelectorAll('.it .right .num').length`));
  console.log("due_late=" + await js(`[...document.querySelectorAll('.due.late')].map(x=>x.textContent).join(',')`));
  console.log("focus_buttons=" + await js(`[...document.querySelectorAll('#focus .ext')].map(e=>[...e.querySelectorAll('button')].map(b=>b.textContent).join('+')).join(' / ')`));
  console.log("next_is_main=" + await js(`document.getElementById('fNext').classList.contains('go-next')`));
  console.log("now_row=" + await js(`(document.querySelector('#today li.now .w')||{}).textContent`));

  await open(390);
  console.log("phone_meta_below_title=" + await js(`[...document.querySelectorAll('.it')].filter(li=>li.offsetParent).every(li=>{const r=li.querySelector('.right');return !r.textContent||r.getBoundingClientRect().top>=li.querySelector('.tt').getBoundingClientRect().bottom-1})`));
  console.log("phone_titles_wide=" + await js(`[...document.querySelectorAll('.it .tt')].filter(t=>t.offsetParent).every(t=>t.getBoundingClientRect().width>150)`));
  console.log("phone_no_sideways=" + await js(`document.documentElement.scrollWidth<=390`));

  await open(1280);
  await js(`document.getElementById('fNext').click()`); await sleep(600);
  console.log("next_writes=" + await js(`window.__writes.join(',')`));
  console.log("linked_item_done=" + await js(`window.__D.tickets.find(t=>t.id==='t-5').state`));
  console.log("new_focus=" + await js(`(()=>{const f=window.__D.owl.filter(d=>d.status==='active');return f.map(d=>d.focus+'|'+d.ticketId).join(',')})()`));
  console.log("page_errors=" + errors.length);
  done(0);
} catch (e) { console.log("error=" + e.message); done(0); }
