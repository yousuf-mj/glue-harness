#!/usr/bin/env node
// Drive one step of the sample shop in headless Chrome and save its evidence.
//   node .claude/skills/verify-sample-web/scripts/drive.js --doctor
//   node .claude/skills/verify-sample-web/scripts/drive.js FEATURE STEP [--sign-in BUTTON] [--goto PATH]
//        [--click BUTTON [--in ITEM]] [--expect-status TEXT] [--expect-text TEXT] [--expect-no-text TEXT]
// The port is read from .verify-evidence/port. The actions run once at 1280x800; the
// resulting page is then checked again and captured at 390x844 in the same session.
// Writes FEATURE-STEP-laptop.png, -phone.png and -aria.txt to .verify-evidence/ and
// adds a row to .verify-evidence/summary.md. Exit 0 pass, 1 fail, 2 usage.
'use strict';
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright-core');

const EV = '.verify-evidence';
const SEED = { email: 'demo@example.test', password: 'demo-pass' }; // from server.js

function chrome() {
  const found = [process.env.CHROME_PATH, '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome']
    .find((p) => p && fs.existsSync(p));
  if (found) return found;
  for (const dir of (process.env.PATH || '').split(path.delimiter)) {
    for (const name of ['google-chrome', 'chromium']) {
      if (fs.existsSync(path.join(dir, name))) return path.join(dir, name);
    }
  }
  return null;
}

function parse(argv) {
  const [feature, step, ...rest] = argv;
  const o = { feature, step, goto: '/' };
  for (let i = 0; i < rest.length; i += 2) {
    const k = rest[i].replace(/^--/, '').replace(/-([a-z])/g, (_, c) => c.toUpperCase());
    if (rest[i + 1] === undefined) return null;
    o[k] = rest[i + 1];
  }
  return feature && step ? o : null;
}

function row(o, result) {
  const file = path.join(EV, 'summary.md');
  if (!fs.existsSync(file)) fs.writeFileSync(file, '| feature | step | result | files |\n| --- | --- | --- | --- |\n');
  const files = ['laptop.png', 'phone.png', 'aria.txt'].map((s) => `${o.feature}-${o.step}-${s}`).join(', ');
  fs.appendFileSync(file, `| ${o.feature} | ${o.step} | ${result} | ${files} |\n`);
}

async function check(page, o) {
  if (o.expectStatus !== undefined) {
    const got = (await page.getByRole('status').textContent() || '').trim();
    if (got !== o.expectStatus) return `status reads "${got}", expected "${o.expectStatus}"`;
  }
  if (o.expectText !== undefined && (await page.getByText(o.expectText, { exact: true }).count()) === 0) {
    return `no text "${o.expectText}"`;
  }
  if (o.expectNoText !== undefined && (await page.getByText(o.expectNoText, { exact: true }).count()) > 0) {
    return `text "${o.expectNoText}" is shown`;
  }
  return null;
}

async function main() {
  const exe = chrome();
  if (!exe) { console.error('no Chrome found: set CHROME_PATH'); return 1; }
  if (process.argv[2] === '--doctor') {
    const b = await chromium.launch({ executablePath: exe, headless: true });
    await b.close();
    console.log('browser ok');
    return 0;
  }
  const o = parse(process.argv.slice(2));
  if (!o) { console.error('usage: drive.js FEATURE STEP [--sign-in BUTTON] [--goto PATH] [--click BUTTON [--in ITEM]] [--expect-status TEXT] [--expect-text TEXT] [--expect-no-text TEXT]'); return 2; }
  const port = fs.readFileSync(path.join(EV, 'port'), 'utf8').trim();
  const base = `http://localhost:${port}`;
  const b = await chromium.launch({ executablePath: exe, headless: true });
  const ctx = await b.newContext({ viewport: { width: 1280, height: 800 } });
  const page = await ctx.newPage();
  const errors = [];
  page.on('console', (m) => {
    // the app has no favicon; the browser's request for it is not an app error
    if (m.type() === 'error' && !/\/favicon\.ico$/.test(m.location().url || '')) errors.push(m.text());
  });
  let problem = null;
  try {
    if (o.signIn !== undefined) {
      await page.goto(base + '/login');
      await page.getByLabel('Email').fill(SEED.email);
      await page.getByLabel('Password').fill(SEED.password);
      await page.getByRole('button', { name: o.signIn, exact: true }).click({ timeout: 5000 });
      await page.waitForLoadState();
    }
    await page.goto(base + o.goto);
    if (o.click !== undefined) {
      const scope = o.in !== undefined ? page.getByRole('listitem').filter({ hasText: o.in }) : page;
      await scope.getByRole('button', { name: o.click, exact: true }).click({ timeout: 5000 });
      await page.waitForLoadState();
    }
    problem = await check(page, o);
  } catch (e) {
    problem = e.message.split('\n')[0];
  }
  const out = (s) => path.join(EV, `${o.feature}-${o.step}-${s}`);
  await page.screenshot({ path: out('laptop.png'), fullPage: true });
  fs.writeFileSync(out('aria.txt'), await page.locator('body').ariaSnapshot());
  await page.setViewportSize({ width: 390, height: 844 });
  if (!problem) problem = await check(page, o);
  await page.screenshot({ path: out('phone.png'), fullPage: true });
  await b.close();
  if (!problem && errors.length) problem = 'console error: ' + errors[0];
  row(o, problem ? 'fail' : 'pass');
  console.log(problem ? `fail: ${problem}` : 'pass');
  return problem ? 1 : 0;
}

main().then((rc) => process.exit(rc), (e) => { console.error(e.message); process.exit(1); });
