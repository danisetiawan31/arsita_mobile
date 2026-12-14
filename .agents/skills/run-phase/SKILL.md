---
name: run-phase
description: Execute one phase of the ARSITA Mobile plan. Use when the user asks to run, continue or finish a phase, for example "/run-phase 1".
---

# Run a plan phase

1. Read `.agents/AGENTS.md`, `.agents/plan/README.md` and the phase file for the requested number.
2. Check the phase's "Before you start" list. If something is missing, stop and say what.
3. Show a short task list and wait for approval.
4. Work task by task. Write the test with the code.
5. Run `tool/verify.sh`. Fix failures; do not skip or delete tests.
6. Tick finished boxes in the phase file, only for work you verified.
7. Report: what changed, what was verified and how, what needs a human. Then stop.
