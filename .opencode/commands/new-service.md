---
description: Scaffold a Knit service with Net definitions and a spec
agent: build
---

Scaffold service `$1` following the conventions in `docs/ARCHITECTURE.md`:

- `src/ServerScriptService/Server/Services/$1.luau` as a Knit service.
- Remote definitions in `src/ReplicatedStorage/Shared/Net/Definitions.luau`.
- A Lune spec in `tests/unit/$1.spec.luau`.

Validate every remote payload and rate limit it server-side. Do not add gameplay logic beyond the scaffold.
