---
name: run-phase
description: Execute one phase of the ARSITA Mobile plan. Use when the user asks to run, continue or finish a phase, for example "/run-phase 2" or "/run-phase 3b".
---

# Run a plan phase

1. Read `.agents/AGENTS.md`, `.agents/plan/README.md` and the phase file for the requested number.
2. Read the documents the phase names (design screens, `docs/api-contract.md`).
3. Check the phase's "Before you start" list. If something is missing, stop and say what.
4. Show a short task list and wait for approval.
5. Work task by task. Write the test with the code. Never invent an endpoint, field or server behaviour:
   if the contract does not say, stop and ask.
6. Run `tool/verify.sh`. Fix failures; do not skip or delete tests.
7. Tick finished boxes in the phase file, only for work you verified.
8. Write `.agents/reports/YYYY-MM-DD_phase-N-report.md`: what changed, what was verified and how, what
   needs a human. Then stop.
