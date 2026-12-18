const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { wilson } = require("./ux-metrics.cjs");
const html = fs.readFileSync(path.join(__dirname, "chart.html"), "utf8");

test("chart bars, table values and Wilson intervals agree", () => {
  const rows = [...html.matchAll(/<tr data-success="(\d+)" data-total="(\d+)">(.*?)<\/tr>/g)];
  const bars = [...html.matchAll(/class="bar" style="width:(\d+)%"/g)];
  assert.equal(rows.length, 3);
  assert.equal(bars.length, rows.length);
  rows.forEach((row, i) => {
    const result = wilson(Number(row[1]), Number(row[2]));
    const percent = value => (100 * value).toFixed(1);
    assert.equal(Number(bars[i][1]), 100 * result.rate);
    assert.ok(row[3].includes(`<td>${Math.round(100 * result.rate)}%</td>`));
    assert.ok(row[3].includes(`${percent(result.lower)}%–${percent(result.upper)}%`));
  });
});
test("the chart includes a text summary and linked structured values", () => {
  assert.match(html, /<figcaption>/);
  assert.match(html, /class="chart-visual" aria-hidden="true"/);
  assert.match(html, /href="#values"/);
  assert.match(html, /<caption>Independent task completion<\/caption>/);
  assert.equal((html.match(/scope="row"/g) || []).length, 3);
});
