const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { files, createServer } = require("./serve.cjs");

test("grouped table and scripts respond over a local HTTP connection", async () => {
  const http = require("node:http");
  const server = createServer();
  await new Promise((resolve, reject) => {
    server.once("error", reject);
    server.listen(0, "127.0.0.1", resolve);
  });
  try {
    for (const name of ["harbor-comparison.html", "harbor-comparison.js", "harbor-comparison-ui.js"]) {
      const response = await new Promise((resolve, reject) => {
        http.get({ host: "127.0.0.1", port: server.address().port, path: "/" + name }, res => {
          const chunks = [];
          res.on("data", chunk => chunks.push(chunk));
          res.on("end", () => resolve({ status: res.statusCode, type: res.headers["content-type"], body: Buffer.concat(chunks) }));
          res.on("error", reject);
        }).on("error", reject);
      });
      assert.equal(response.status, 200);
      assert.equal(response.type, files.get("/" + name)[1]);
      assert.deepEqual(response.body, fs.readFileSync(path.join(__dirname, name)));
    }
  } finally {
    await new Promise(resolve => server.close(resolve));
  }
});

function requestRoute(method, url) {
  return new Promise(resolve => {
    let status, headers;
    const response = {
      writeHead(code, values) { status = code; headers = values; return this; },
      end(body) { resolve({ status, headers, body }); }
    };
    createServer().emit("request", { method, url }, response);
  });
}

test("quest review routes return their expected content types and files", async () => {
  for (const name of ["quest-review.html", "quest-review.css", "quest-review.js", "quest-review-ui.js", "boat-scene.svg"]) {
    const result = await requestRoute("GET", "/" + name);
    assert.equal(result.status, 200);
    assert.equal(result.headers["Content-Type"], files.get("/" + name)[1]);
    assert.deepEqual(result.body, fs.readFileSync(path.join(__dirname, name)));
  }
});

test("the preview rejects unsupported methods and unlisted paths", async () => {
  assert.equal((await requestRoute("POST", "/quest-review.html")).status, 404);
  assert.equal((await requestRoute("GET", "/../serve.cjs")).status, 404);
  assert.equal((await requestRoute("GET", "/missing.html")).status, 404);
});

test("every exercise page and its local dependencies are served", () => {
  const pages = fs.readdirSync(__dirname).filter(name => name.endsWith(".html"));
  const visited = new Set();
  function inspect(name) {
    if (visited.has(name)) return;
    visited.add(name);
    const route = files.get("/" + name);
    assert.ok(route, `Missing route for ${name}`);
    assert.ok(fs.existsSync(path.join(__dirname, route[0])), `Missing file for ${name}`);
    const source = fs.readFileSync(path.join(__dirname, route[0]), "utf8");
    const refs = name.endsWith(".html")
      ? [...source.matchAll(/(?:href|src)="([^"]+)"/g)].map(match => match[1])
      : name.endsWith(".css")
        ? [...source.matchAll(/url\(["']?([^"'()]+)["']?\)/g)].map(match => match[1])
        : [];
    for (const ref of refs) {
      if (/^(?:#|https?:|data:)/.test(ref)) continue;
      inspect(path.posix.normalize(path.posix.join(path.posix.dirname(name), ref)));
    }
  }
  pages.forEach(inspect);
});
