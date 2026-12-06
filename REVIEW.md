# Brightline AP Review Guide

Review for failures that could affect invoice money, due dates, AP business rules, secrets, or test confidence. Report only actionable problems.

## Start with the finding count

Begin with the total number of findings. If there are none, respond exactly:

`No issues found.`

For every finding, include a precise file and line, the impact, and the smallest input that triggers it:

```text
Finding 1 — High — src/due-date.ts:42
Impact: The invoice is treated as due one day early.
Breaking input: invoice date ..., terms ..., cutoff ...
```

If you cannot identify a breaking input, ask the author for the smallest input that demonstrates the problem before presenting it as a confirmed finding. Do not report a finding without a file and line.

Limit nits to three total. Never comment on formatting, whitespace, naming, or style.

## What to check

- **Money:** Catch incorrect cents and invoice amounts. Keep monetary values in whole cents; check that calculations and displayed amounts agree.
- **Dates:** Catch incorrect due-date calculations, cutoff-boundary errors, incorrect weekend handling, and invalid date formats.
- **Business rules:** Check invoice status handling and workflow or policy flags. Treat turning on any policy flag as a high-tier change.
- **Secrets:** Catch exposed credentials, bank details written to logs, and weakened environment-file protections. Never inspect or quote `.env` contents or keys.
- **Tests:** Catch removed or weakened assertions, skipped tests, and tests that pass without exercising real behavior. For each concern, identify an input that demonstrates the problem.

## Risk tiers and human review

A human reviewer means a person. An agent's approval never counts as a human approval.

Apply the highest tier that matches any changed path or behavior. A specific high-tier rule overrides a broader path rule.

### Low — no tier-level human review

Paths:

- `README.md`
- `NOTES.md`
- `ports/`
- `changes/`
- `exercises/`

No person is needed for the review tier once every required check is green. GitHub's `main` merge gate may still require an approval for these changes.

### Medium — one person

Paths:

- `src/`
- `py/brightline_ap/`
- `scripts/`
- New test files under `tests/` or `py/tests/`

General scripts are Medium; check scripts are High. New test files are Medium; changes to existing test files are High.

### High — two people, including a code owner

High-tier changes include:

- Due-date logic: `src/due-date.ts`, `py/brightline_ap/due_date.py`
- Due-list logic: `src/due-by-friday.ts`, `py/brightline_ap/due_by_friday.py`
- Money formatting, including `src/money.ts`
- `data/`
- `.github/`
- `CODEOWNERS`
- `REVIEW.md`
- `ARCHITECTURE.md`
- Check scripts
- Test and type-check settings, including `package.json`, `tsconfig.json`, and `py/pyproject.toml`
- `.env.example`
- Any change to an existing test file
- Turning on any policy flag

High-tier changes need two different human reviewers; at least one must be a code owner.

## GitHub enforcement for `main`

Configure GitHub to require one human approval for every pull request into `main`. Add owners for every high-tier path in `CODEOWNERS` and enable required code-owner review.

The high-tier policy also requires a second, distinct human reviewer. Check that both approvals are from different people and that one is a code owner; do not assume a code-owner approval alone supplies two people.

**Current repository state:** `main` is not protected and the repository has no `CODEOWNERS` file, so these GitHub approval requirements are not active yet. Branch protection or a ruleset and a `CODEOWNERS` file must be configured to enforce them.

## Paths to skip

Do not review generated, dependency, cache, or local-secret contents in:

- `.git/`
- `node_modules/`
- `py/.venv/`
- `__pycache__/`
- `.pytest_cache/`
- `.ruff_cache/`
- `out/`
- `.env`

`data/` is never skipped; it is High tier. Review `.env.example`, not a local `.env` file.
