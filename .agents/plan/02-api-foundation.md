# Phase 2: API foundation

Goal: one tested way to reach the server. No new screens.

Before you start: read `../docs/api-contract.md`. Once `env/dev.example.json` exists, a person copies it
to `env/dev.json` and fills in the server address and a test account. The agent asks and waits: those
values are not in the repository.

## Tasks

- [x] Add `http: 1.7.0`, `uuid: 4.7.0`, and `intl: any` (Flutter pins its version)
- [x] `env/dev.example.json` with `API_BASE_URL`, `DEVICE_ID`, `TEST_PIN`, all empty. Ignore `env/*.json`
      except the example
- [x] `config/app_config.dart`: move `AppConfig` here; read `API_BASE_URL` with `String.fromEnvironment`.
      Release builds refuse a non-HTTPS URL. Missing or refused URL shows a clear screen, not a crash
- [x] `data/services/api/api_client.dart`: GET, POST, DELETE over an injectable `http.Client`
  - adds `Authorization` and `X-Device-Id` from providers given in the constructor
  - returns `Result<T>`; failures are `ApiException(code, message, retryAfterSeconds, httpStatus)`,
    with app codes for offline, timeout and unreadable response
  - 10 s timeout; **no automatic retry** here
  - reports `SESSION_EXPIRED` and `DEVICE_MISMATCH` to one `onSessionLost` callback
  - never logs tokens, PINs or bodies
- [x] `data/services/api/models/`: one DTO with `fromJson` per response in the contract. Unknown extra
      fields are ignored; a missing required field is an error, not a silent default
- [x] `utils/wib_time.dart`: parse server timestamps as UTC+7, format them in Indonesian, and keep a
      server clock from the HTTP `Date` header (offset applied to a monotonic stopwatch). Tests must pass
      with the machine in another time zone (`TZ=America/New_York`)
- [x] `main.dart` uses `providersRemote`; `main_development.dart` keeps the fakes
- [x] `INTERNET` permission in the **main** manifest, and `android:allowBackup="false"`
- [x] `tool/api_smoke.sh`: reads `env/dev.json`, logs in with the test account, calls every GET, prints
      the JSON **shapes** (keys and types, no values), logs out. Uses a generic User-Agent
- [x] Run it. Fill the "Not documented" part of the contract with what it shows. Any mismatch: stop and report
- [x] `tool/verify.sh`: format `testing/` too; pass `--dart-define-from-file="$ARSITA_ENV_FILE"` to the
      build when set; fail if the APK lacks `INTERNET`; fail if a tracked or unignored file contains a
      private network address

## Tests

`http`'s `MockClient`, with fixtures in `testing/fixtures/` shaped like the contract (invented values).
Cover: each DTO, each error shape, offline, timeout, HTML instead of JSON, headers present, the callback
fired once.

## Accept

`tool/verify.sh` passes; the smoke script succeeds against the test server.
Note that logging in revokes the test account's other sessions: tell whoever shares it.
