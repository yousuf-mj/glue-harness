'use strict';
const http = require('http');
const crypto = require('crypto');
const path = require('path');
const basket = require('./basket');

const PORT = Number(process.env.PORT || 4317);
const DATA_DIR = path.resolve(process.env.DATA_DIR || './data');
const SEED = { email: 'demo@example.test', password: 'demo-pass' };
const sessions = new Set(); // in memory: valid until the server restarts

function page(body, signedIn) {
  const who = signedIn ? `<p>Signed in as ${SEED.email}</p>` : '<p><a href="/login">Sign in</a></p>';
  return `<!doctype html><html lang="en"><head><meta charset="utf-8"><title>Sample shop</title>` +
    `<meta name="viewport" content="width=device-width, initial-scale=1"></head><body>${who}${body}</body></html>`;
}

function parseForm(req, cb) {
  let raw = '';
  req.on('data', (c) => { raw += c; });
  req.on('end', () => cb(Object.fromEntries(new URLSearchParams(raw))));
}

function sid(req) {
  const m = /(?:^|;\s*)sid=([^;]+)/.exec(req.headers.cookie || '');
  return m ? m[1] : null;
}

function send(res, status, body, headers) {
  res.writeHead(status, Object.assign({ 'Content-Type': 'text/html; charset=utf-8' }, headers || {}));
  res.end(body);
}

const server = http.createServer((req, res) => {
  const signedIn = sessions.has(sid(req));
  if (req.method === 'GET' && req.url === '/health') return send(res, 200, 'ok', { 'Content-Type': 'text/plain' });
  if (req.method === 'GET' && req.url === '/') {
    const rows = Object.entries(basket.ITEMS).map(([key, name]) =>
      `<li>${name} <form method="post" action="/basket/add"><input type="hidden" name="item" value="${key}">` +
      `<button type="submit">Add to basket</button></form></li>`).join('');
    const body = `<h1>Sample shop</h1><ul>${rows}</ul><p role="status">${basket.LABEL}: ${basket.count(DATA_DIR)}</p>`;
    return send(res, 200, page(body, signedIn));
  }
  if (req.method === 'GET' && req.url === '/login') {
    return send(res, 200, page('<h1>Sign in</h1><form method="post" action="/login">' +
      '<label>Email <input name="email" type="email"></label>' +
      '<label>Password <input name="password" type="password"></label>' +
      '<button type="submit">Sign in</button></form>', false));
  }
  if (req.method === 'POST' && req.url === '/login') {
    return parseForm(req, (f) => {
      if (f.email === SEED.email && f.password === SEED.password) {
        const token = crypto.randomBytes(16).toString('hex');
        sessions.add(token);
        return send(res, 303, '', { Location: '/', 'Set-Cookie': `sid=${token}; Path=/; HttpOnly` });
      }
      return send(res, 401, page('<p>Wrong email or password</p>', false));
    });
  }
  if (req.method === 'POST' && req.url === '/basket/add') {
    return parseForm(req, (f) => {
      if (!signedIn) return send(res, 303, '', { Location: '/login' });
      if (!Object.prototype.hasOwnProperty.call(basket.ITEMS, f.item)) return send(res, 422, 'Unknown item', { 'Content-Type': 'text/plain' });
      basket.add(DATA_DIR, f.item);
      return send(res, 303, '', { Location: '/' });
    });
  }
  return send(res, 404, 'Not found', { 'Content-Type': 'text/plain' });
});

server.listen(PORT, () => console.log(`sample-web listening on ${PORT}`));
