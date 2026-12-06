# Weekend payment rule

## Intent

- Add an opt-in rule that moves Saturday and Sunday payment dates to the preceding Friday when `PAY_WEEKEND_RULE=on`.
- Keep the rule off by default; this change does not make the finance policy active.
- For cutoff `2027-03-05`, the TypeScript due list reports 8 invoices totaling `$19,229.53` with the rule off, and 10 invoices totaling `$33,109.53` with it on.
- The finance owner decides whether to enable the policy.

## Investigation

- The tests-first commit `bfc668f` added weekend cases before the implementation. At that point, `npm test` had 35 passes and 1 failure because `payBy` was not exported. `npm run typecheck` reported the missing export and two calls that supplied 4 arguments where 3 were expected.
- The completed weekend-rule branch adds the TypeScript and Python weekend-date helper tests and due-list coverage.
- Review found a remaining Python parity gap: the Python due-list and reconciliation scripts do not call the weekend helper. With a Saturday due date such as `2026-11-07`, Python still reports Saturday while TypeScript reports Friday when the rule is enabled.

## Evidence

- `npm test`: 44 passed, 0 failed.
- `npm run typecheck`: passed.
- `npm run test:py`: 27 passed.
- `npm run check:py`: 0 errors, 0 warnings, 0 informations; all checks passed.
- `npm run due -- 2027-03-05`: 8 invoices, `$19,229.53` total.
- `PAY_WEEKEND_RULE=on npm run due -- 2027-03-05`: 10 invoices, `$33,109.53` total.
- `bash scripts/check-tests-unchanged.sh main`: passed.
- These are local command results; no pull request check link is available for this branch.

## Review

- **Unresolved:** Python due-list and reconciliation behavior does not apply the weekend rule. Fix this gap or obtain an explicit decision to accept the TypeScript/Python difference before merge.
- Python tests cover the weekend helper, but the Python due-list with the flag enabled was not run.
- No decision to enable the finance policy was made; the flag remains off by default.

## Delivery

- Merging adds the optional rule but does not enable it. In the TypeScript runner, setting `PAY_WEEKEND_RULE=on` activates it.
- The change should not be accepted as complete until the Python parity finding is resolved or explicitly accepted by the finance owner.
- To undo the merged change, revert its merge commit; leaving the flag off preserves the existing default behavior.
