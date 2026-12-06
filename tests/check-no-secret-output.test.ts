import { spawnSync } from "node:child_process";
import { copyFileSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { test } from "node:test";
import assert from "node:assert/strict";

const projectRoot = fileURLToPath(new URL("../", import.meta.url));
const sourceScript = resolve(projectRoot, "scripts/check-no-secret-output.sh");
const bash = process.platform === "win32" ? "C:\\Program Files\\Git\\bin\\bash.exe" : "bash";

function makeFixture(): { root: string; script: string } {
  const root = mkdtempSync(join(tmpdir(), "check-no-secret-output-"));
  mkdirSync(join(root, "scripts"));
  mkdirSync(join(root, "src"));
  mkdirSync(join(root, "py", "brightline_ap"), { recursive: true });
  const scriptPath = join(root, "scripts", "check-no-secret-output.sh");
  copyFileSync(sourceScript, scriptPath);
  return { root, script: "scripts/check-no-secret-output.sh" };
}

test("the output check passes when logging lines contain no credential names", () => {
  const { root, script } = makeFixture();
  try {
    writeFileSync(join(root, "src", "safe.ts"), 'console.info("invoice loaded");\n');
    const result = spawnSync(bash, [script], { cwd: root, encoding: "utf8" });
    assert.equal(result.status, 0, result.stderr);
    assert.match(result.stdout, /Output check passed/);
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});

test("the output check rejects a logging line that names a key", () => {
  const { root, script } = makeFixture();
  try {
    writeFileSync(join(root, "src", "unsafe.ts"), 'console.info("safe"); console.debug("request", api_key);\n');
    const result = spawnSync(bash, [script], { cwd: root, encoding: "utf8" });
    assert.notEqual(result.status, 0);
    assert.match(result.stderr, /unsafe\.ts:1/);
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});

test("the output check fails closed when a required folder is missing", () => {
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

