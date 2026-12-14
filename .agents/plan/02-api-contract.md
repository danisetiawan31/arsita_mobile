# Phase 2: API contract (with the Rust team)

Goal: one written contract both sides build against. This is mostly a human task.

- [ ] Go through `../docs/api-requirements.md` with the backend developers
- [ ] Ask them for an OpenAPI file; keep a copy in `.agents/docs/openapi.yaml`
      (check first that they are happy for it to be in a public repository)
- [ ] Agree a staging base URL, test accounts and test data
- [ ] Then add `lib/data/services/api_client.dart` (with the `http` package) and `providersRemote`,
      with `main_staging.dart` as its entry point
- [ ] Pass the base URL with `--dart-define=API_BASE_URL=...`; never commit a server address

Accept: the contract is written down and agreed; the client reaches staging over HTTPS from Android 5.0;
errors and timeouts are tested. (Signing in belongs to phase 3.)
