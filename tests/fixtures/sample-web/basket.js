'use strict';
const fs = require('fs');
const path = require('path');

const LABEL = 'Basket';
const ITEMS = { tea: 'Tea', coffee: 'Coffee' };

function file(dataDir) {
  fs.mkdirSync(dataDir, { recursive: true });
  return path.join(dataDir, 'basket.json');
}

function load(dataDir) {
  try {
    return JSON.parse(fs.readFileSync(file(dataDir), 'utf8'));
  } catch (e) {
    return {};
  }
}

function add(dataDir, item) {
  const basket = load(dataDir);
  basket[item] = (basket[item] || 0) + 1;
  fs.writeFileSync(file(dataDir), JSON.stringify(basket));
  return basket;
}

function count(dataDir) {
  return Object.values(load(dataDir)).reduce((a, b) => a + b, 0);
}

module.exports = { LABEL, ITEMS, load, add, count };
