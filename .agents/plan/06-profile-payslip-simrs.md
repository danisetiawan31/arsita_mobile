# Phase 6: profile, payslip, doctor access

Before you start: phase 3. Do these as three separate tasks.

- [ ] Profile: view and edit, change PIN, photo upload (compressed JPEG; limits come from the API).
      `image_picker`, version per `../docs/compatibility.md`
- [ ] Payslip: choose a month, download or open the PDF with `url_launcher`; treat the link as secret
      and short-lived
- [ ] SIMRS access for doctors: scan the QR on the computer, choose the account, confirm before taking
      over another session. Read `../Web/client_web/js/scan_simrs.js` for behaviour
- [ ] When phase 2 is done and the endpoints exist: real repositories for profile, payslip and doctor access, tested against staging

Accept: tests per repository and view model; role-based features hidden from employees who lack them.
