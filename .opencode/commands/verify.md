---
description: Run the full verification gate
agent: build
---

Run the repository verification gate and report a pass/fail table. Do not edit files.

1. `rojo build default.project.json -o build/verify.rbxlx`
2. `stylua --check src tests`
3. `selene src tests`
4. `lune run tests/run`

If a step fails, stop and show the exact command and error output.
