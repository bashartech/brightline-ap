import { spawnSync } from "node:child_process";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { test } from "node:test";
import assert from "node:assert/strict";

const projectRoot = fileURLToPath(new URL("../", import.meta.url));
const script = resolve(projectRoot, "scripts/check-tests-unchanged.sh");
const bash = process.platform === "win32" ? "C:\\Program Files\\Git\\bin\\bash.exe" : "bash";

function git(cwd: string, ...args: string[]): string {
  const result = spawnSync("git", args, { cwd, encoding: "utf8" });
  assert.equal(result.status, 0, result.stderr);
  return result.stdout.trim();
}

function runGuard(options: {
  baseBranch?: string;
  headContent?: string;
  allowTestChanges?: boolean;
  baseRef?: string;
} = {}): { status: number | null; stdout: string; stderr: string } {
  const cwd = mkdtempSync(join(tmpdir(), "check-tests-unchanged-"));
  try {
    git(cwd, "init", "-b", "review");
    git(cwd, "config", "user.name", "CI test");
    git(cwd, "config", "user.email", "ci@example.invalid");
    mkdirSync(join(cwd, "tests"));
    writeFileSync(join(cwd, "tests", "sample.test.ts"), "unchanged\n");
    git(cwd, "add", "tests");
    git(cwd, "commit", "-m", "base");
    const baseCommit = git(cwd, "rev-parse", "HEAD");
    git(cwd, "update-ref", "refs/remotes/origin/main", baseCommit);

    writeFileSync(join(cwd, "tests", "sample.test.ts"), options.headContent ?? "unchanged\n");
    git(cwd, "add", "tests");
    git(cwd, "commit", "--allow-empty", "-m", "pull request");

    const result = spawnSync(
      bash,
      [script, options.baseBranch ?? "main", options.baseRef ?? "origin/main"],
      {
        cwd,
        encoding: "utf8",
        env: { ...process.env, ALLOW_TEST_CHANGES: options.allowTestChanges ? "true" : "false" },
      },
    );
    return { status: result.status, stdout: result.stdout, stderr: result.stderr };
  } finally {
    rmSync(cwd, { recursive: true, force: true });
  }
}

test("the guard fails closed for a missing base ref", () => {
  const result = runGuard({ baseBranch: "missing", baseRef: "origin/missing" });
  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /Base branch ref not found/);
});

test("the guard rejects removed test lines unless explicitly allowed", () => {
  const rejected = runGuard({ headContent: "changed\n" });
  assert.notEqual(rejected.status, 0);
  assert.match(rejected.stderr, /Test changes are not allowed/);

  const allowed = runGuard({ headContent: "changed\n", allowTestChanges: true });
  assert.equal(allowed.status, 0, allowed.stderr);
});

test("the guard rejects a newly added disabled test even when edits are allowed", () => {
  const disabledTest = "test" + "." + "skip" + "(() => {});\n";
  const result = runGuard({ headContent: disabledTest, allowTestChanges: true });
  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /may disable a test/);
});
