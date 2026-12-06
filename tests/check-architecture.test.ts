import { spawnSync } from "node:child_process";
import { copyFileSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { test } from "node:test";
import assert from "node:assert/strict";

const projectRoot = fileURLToPath(new URL("../", import.meta.url));
const sourceScript = resolve(projectRoot, "scripts/check-architecture.sh");
const bash = process.platform === "win32" ? "C:\\Program Files\\Git\\bin\\bash.exe" : "bash";

function makeFixture(): { root: string; script: string } {
  const root = mkdtempSync(join(tmpdir(), "check-architecture-"));
  mkdirSync(join(root, "scripts"));
  mkdirSync(join(root, "src"));
  mkdirSync(join(root, "py", "brightline_ap"), { recursive: true });
  const scriptPath = join(root, "scripts", "check-architecture.sh");
  copyFileSync(sourceScript, scriptPath);
  return { root, script: "scripts/check-architecture.sh" };
}

test("the architecture check accepts code within the allowed module boundaries", () => {
  const { root, script } = makeFixture();
  try {
    writeFileSync(join(root, "src", "ap-client.ts"), "export const client = true;\n");
    writeFileSync(join(root, "scripts", "ap-api.ts"), 'import "../src/client.ts";\n');
    writeFileSync(join(root, "py", "brightline_ap", "api_client.py"), "AP_API_KEY = 'configured'\n");
    const result = spawnSync(bash, [script], { cwd: root, encoding: "utf8" });
    assert.equal(result.status, 0, result.stderr);
    assert.match(result.stdout, /Architecture check passed/);
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});

test("the architecture check identifies a direct AP call outside the client", () => {
  const { root, script } = makeFixture();
  try {
    writeFileSync(join(root, "src", "due-by-friday.ts"), "fetch('/invoices');\n");
    const result = spawnSync(bash, [script], { cwd: root, encoding: "utf8" });
    assert.notEqual(result.status, 0);
    assert.match(result.stderr, /Rule 1 violation: src\/due-by-friday\.ts:1/);
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});

test("the architecture check fails closed when a required folder is missing", () => {
  const { root, script } = makeFixture();
  try {
    rmSync(join(root, "py", "brightline_ap"), { recursive: true, force: true });
    const result = spawnSync(bash, [script], { cwd: root, encoding: "utf8" });
    assert.notEqual(result.status, 0);
    assert.match(result.stderr, /Required directory missing: py\/brightline_ap/);
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});
