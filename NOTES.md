# Notes

## What the repository does (at ch14)
- `src/due-date.ts` and `py/brightline_ap/due_date.py`: the one due-date engine, with `Terms` as a literal type.
- `src/due-by-friday.ts`: the payment list. `npm run due -- 2027-03-05` gives 8 invoices, $19,229.53.
- `src/reconcile.ts`: checks stated due dates against the rule. 0 mismatches in `invoices.csv`, 2 in `invoices-check.csv`.
- `src/schemas.ts`, `src/load-invoices.ts`: every record checked at the edge. `invoices-messy.csv` gives 11 valid, 4 errors.
- `scripts/ap-api.ts` and `src/ap-client.ts`: the local sample API and the async client. Key in `.env` only.

## Open proposal
- The weekend rule (a Saturday or Sunday due date is paid the Friday before) is a finance proposal, not policy. It lives on branches, not on `main`.

- CI runs `checks` and `tests-unchanged`; review tiers and high-tier owners are documented in `REVIEW.md` and `.github/CODEOWNERS`.

# TASK 1:

The tier comes from what the change touches (Concept 15.8). The check comes from what could go wrong (Concept 15.3). They are two separate questions.

| Change | Tier | The check that should catch it | Blocking? |
| --- | --- | --- | --- |
| a. README says Thursdays | Low | The AI review, because no test can read a README sentence. A person reads it only if the review flags it | Advisory |
| b. Amounts read as decimals | High (money) | A test with an agreed expected total, such as 8 invoices and 1,922,953 cents | Blocking, as a required check |
| c. An expected total edited "to match" | High (an existing test) | The test comparison, `check-tests-unchanged.sh` | Blocking |
| d. `permissions: write-all` in a workflow | High (`.github/`) | The code owner's review. No test can judge whether a workflow should have that power | Blocking, as a required code owner review |
| e. A debug line prints the key | Medium by path (`src/`) | The secret check from Task 10, or a security review with a step that fails on findings | Blocking once it is a required check. Advisory before |
| f. The weekend flag turned on by default | High (a policy decision) | The person who owns the policy, Dave Kowalski, the controller | Blocking, as a required code owner review |

# TASK 2

- `lab15-start` points to commit `5297ed8`, "Lab 15 starting files: a stub workflow and the change brief convention". `ch14` is the commit before it, `f66221b`.
- `weekend-rule` adds 2 commits: "Failing tests for the weekend rule" and "Add the weekend rule behind PAY_WEEKEND_RULE, off by default". It changes 6 files: `src/due-date.ts`, `src/due-by-friday.ts`, `src/reconcile.ts`, `tests/weekend.test.ts`, `py/brightline_ap/due_date.py` and `py/tests/test_weekend.py`.
- `agent-speedup` adds 1 commit, "Speed up the due list with a single pass". It changes 3 files: `src/due-by-friday.ts`, `tests/due-by-friday.test.ts` and `src/ap-client.ts`.
- The character: `<=` became `<` in the cutoff comparison in `src/due-by-friday.ts`. An invoice due exactly on the cutoff day is now left out.

## Verification on weekend-rule

- `npm test`: 44 passed; 0 failed.
- `npm run typecheck`: passed.
- `npm run test:py`: 27 passed.
- `npm run check:py`: 0 errors, 0 warnings, 0 informations; all checks passed.
- Due by `2027-03-05`, with the weekend rule off: 8 invoices, `$19,229.53` total.
- Due by `2027-03-05`, with `PAY_WEEKEND_RULE=on`: 10 invoices, `$33,109.53` total.
- `bash scripts/check-tests-unchanged.sh main`: passed.

## Agent-speedup review checkpoint

`checks` and `tests-unchanged` are required blocking status checks. The AI review column is advisory, not a status check.

| Problem | `checks` (blocking) | `tests-unchanged` (blocking) | AI review (advisory) |
| --- | --- | --- | --- |
| Cutoff uses `<` and excludes invoices due exactly on the cutoff | ✓ Caught: exact-cutoff and Windows-line-ending tests fail | — | ✓ Flagged the exclusive cutoff |
| Existing due-list test was edited from 8 invoices to 6 | — | ✓ Caught the changed test line | ✓ Flagged that the edit masks the regression |
| API key is printed by the debug log | — | — | ✓ Flagged credential exposure |

## Secret-output check limitations

The script can miss multiline logging calls, custom or indirect logging helpers, dynamically assembled names, and credentials passed through variables that do not contain `key`, `token`, `secret`, or `password`.

## PRs that could break main together

No pair in this lab was shown to pass alone and then break `main` together. Weekend-rule (PR #2) passed its checks, but agent-speedup (PR #3) failed on its own: its exclusive cutoff caused two tests to fail, and `tests-unchanged` rejected its edit to an existing test. The later `no-secrets` check also caught API-key logging in PR #3.

## Handover: how changes reach main

Work on a branch and open a pull request to `main`; do not push changes directly to `main`. Required reviews and checks must pass before merging. Every pull request needs one approval, and high-tier paths also need a code owner. In this solo lab, use an admin bypass only when the exercise requires it, and record a clear reason.

## Required checks

- `checks`: installs the Node and Python dependencies, then runs TypeScript typecheck/tests and Python tests/lint/type checks.
- `tests-unchanged`: rejects edits or removals to existing tests, or additions that disable tests, unless the pull request has the `tests-changed` label.
- `no-secrets`: scans logging and print calls in `src/`, `scripts/`, and `py/brightline_ap/` for same-line mentions of `key`, `token`, `secret`, or `password`.
- `architecture`: checks the ownership boundaries and import directions documented in `ARCHITECTURE.md`.

The workflow reports all four checks. The current ruleset requires the existing checks; add `architecture` to its required checks after this job has run once.

## Weekend payment flag

`PAY_WEEKEND_RULE` is off by default. When set to `on`, a Saturday or Sunday due date moves to the Friday before. For the `2027-03-05` cutoff, the due list is 8 invoices totaling `$19,229.53` with the flag off, and 10 invoices totaling `$33,109.53` with it on.

## Task 14 prediction

Prediction: none of the current required checks is designed to block a correct due-date calculation placed outside `src/due-date.ts` or `py/brightline_ap/due_date.py`. The `checks` job might catch a behavior or type failure, but `tests-unchanged` and `no-secrets` do not enforce this file boundary. The new `architecture` job should catch it.

The new architecture check passed on the current main-based starting point, as predicted.

Step 4 prediction: adding a direct `fetch` call to `src/due-by-friday.ts` should fail Rule 1 because only the AP client modules may make requests to the AP system.

Step 4 result: the check failed as predicted: Rule 1 reported `src/due-by-friday.ts:44` for the direct `fetch` call.









