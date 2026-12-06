# Architecture rules

1. Only `src/ap-client.ts` and `py/brightline_ap/api_client.py` may make requests to the AP system; this keeps AP access in the client modules. Enforced by the `architecture` check.
2. Only `src/ap-client.ts`, `py/brightline_ap/api_client.py`, and `scripts/ap-api.ts` may read `AP_API_KEY`; the practice server needs it to authenticate requests. Enforced by the `architecture` check.
3. Only `src/due-date.ts` and `py/brightline_ap/due_date.py` may calculate due dates; `src/schemas.ts` may validate dates. Enforced by the `architecture` check.
4. Application code in `src/`, `scripts/`, and `py/brightline_ap/` may not write project files; this protects project data. Enforced by the `architecture` check.
5. `src/` may import from `src/`; `scripts/` may import from `src/` and `scripts/`; Python modules may import within `py/brightline_ap/`; cross-language imports and reverse imports are not allowed. Enforced by the `architecture` check.
