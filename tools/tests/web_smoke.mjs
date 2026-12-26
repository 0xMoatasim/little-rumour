// Playwright Web Smoke Test for LITTLE RUMOUR (Godot 4.8 HTML5, Thread Support OFF).
// Usage:
//   npx playwright install chromium   (first time)
//   node little-rumour/tools/tests/web_smoke.mjs
//
// Serves little-rumour/build/web over HTTP WITHOUT Cross-Origin-Opener-Policy /
// Cross-Origin-Embedder-Policy headers, proving SharedArrayBuffer is NOT required.

import http from "node:http";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const WEB_DIR = path.resolve(__dirname, "../../build/web");
const SHOT_PATH = path.resolve(__dirname, "web_smoke_screenshot.png");

const MIME = {
  ".html": "text/html; charset=utf-8",
  ".js": "application/javascript; charset=utf-8",
  ".wasm": "application/wasm",
  ".pck": "application/octet-stream",
  ".png": "image/png",
  ".svg": "image/svg+xml",
  ".json": "application/json",
};

function startStaticServer(rootDir) {
  return new Promise((resolve) => {
    const server = http.createServer((req, res) => {
      const urlPath = (req.url || "/").split("?")[0];
      let filePath = path.join(rootDir, urlPath === "/" ? "index.html" : urlPath);
      if (!fs.existsSync(filePath) || fs.statSync(filePath).isDirectory()) {
        res.writeHead(404);
        res.end("Not found");
        return;
      }
      const ext = path.extname(filePath).toLowerCase();
      res.writeHead(200, { "Content-Type": MIME[ext] || "application/octet-stream" });
      fs.createReadStream(filePath).pipe(res);
    });
    server.listen(0, "127.0.0.1", () => {
      const addr = server.address();
      resolve({ server, port: addr.port });
    });
  });
}

async function main() {
  if (!fs.existsSync(path.join(WEB_DIR, "index.html"))) {
    console.error(`[web_smoke] Missing Web export at ${WEB_DIR}. Run Godot Web export first.`);
    process.exit(1);
  }
  let playwright;
  try {
    playwright = await import("playwright");
  } catch {
    console.error("[web_smoke] Playwright package not installed. Run: npm i -D playwright");
    process.exit(1);
  }

  const { server, port } = await startStaticServer(WEB_DIR);
  const errors = [];
  const browser = await playwright.chromium.launch({ headless: true });
  try {
    const page = await browser.newPage({ viewport: { width: 1280, height: 720 } });
    page.on("console", (msg) => {
      if (msg.type() === "error") errors.push(`console.error: ${msg.text()}`);
    });
    page.on("pageerror", (err) => errors.push(`pageerror: ${err.message}`));

    await page.goto(`http://127.0.0.1:${port}/`, { waitUntil: "networkidle" });
    await page.waitForSelector("canvas", { timeout: 20000 });

    const sabDefined = await page.evaluate(() => typeof SharedArrayBuffer !== "undefined" && self.crossOriginIsolated === true);
    if (sabDefined) {
      errors.push("Expected crossOriginIsolated=false (Thread Support OFF)");
    }

    // Wait for Godot boot, click canvas to unlock audio & start, skip tutorial, pause/resume
    await page.waitForTimeout(2500);
    await page.mouse.click(640, 360);
    await page.keyboard.press("Enter");
    await page.waitForTimeout(1000);
    await page.keyboard.press("Tab");
    await page.waitForTimeout(500);
    await page.keyboard.press("Escape");
    await page.waitForTimeout(400);
    await page.keyboard.press("Escape");
    await page.waitForTimeout(400);

    await page.screenshot({ path: SHOT_PATH });
    console.log(`[web_smoke] Screenshot saved to ${SHOT_PATH}`);

    if (errors.length > 0) {
      console.error("[web_smoke] FAILURES:\n" + errors.join("\n"));
      process.exitCode = 1;
    } else {
      console.log("[web_smoke] ALL WEB SMOKE CHECKS PASSED");
    }
  } finally {
    await browser.close();
    server.close();
  }
}

main();
