# Phase 4: QR attendance (core feature)

Before you start: phases 1c and 3. Phase 1c built the scan screen, gate and submit check: keep them, and
replace the simulated QR source and fake repository. Read `../Web/client_web/js/scan.js` for the behaviour only.

- [ ] Add `mobile_scanner: 7.0.1` and the tested `geolocator` version (`../docs/compatibility.md`)
- [ ] Camera and location permissions: ask when needed, explain, handle "denied" and "denied forever"
- [ ] Use `CheckLocationUseCase` from phase 1b; start locating when the scanner opens, so a fix is ready
      before the QR expires
- [ ] Never invent or round coordinates or accuracy; the server decides if the employee is in range
- [ ] Send the QR text unchanged; it expires in seconds, so never queue it offline or retry it blindly
- [ ] Today's check-in and check-out status on the home screen
- [ ] Clear result messages (and sound, as on the web)
- [ ] When phase 2 is done and the endpoints exist: real repositories for scanning and today's status, tested against staging

Accept: tests for denied permission, GPS off, mocked fix, out of range, expired QR, cooldown, no network.
Human: scan a real QR on a real Android 5/6 phone and on a current phone.
