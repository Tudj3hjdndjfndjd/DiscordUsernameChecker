# lean-check — machine-checked relative identity

`RelativeIdentity.lean` formalizes the slideshow's type-theoretic articulation
of Peter Geach's relative identity via the context function `Γ`, and completes
its final claim: *identity of types isn't absolute*.

* Toolchain: Lean 4.16.0 (see `lean-toolchain`). Core Lean only — no Mathlib.
* Every theorem is axiom-free (`#print axioms` output is in the report).

## Reproduce

```bash
# once: install elan (https://elan.lean-lang.org) — it reads lean-toolchain
lake build                          # type-checks RelativeIdentity.lean
lake env lean experiments.lean      # runs the companion experiments
lake env lean RelativeIdentity.lean # prints the #print axioms report
```

* `experiments.lean` — what core Lean can and cannot distinguish at the level
  of type constants (the "transport trick" vs the three failing probes).
* `../paper/relative-identity-report.md` — the full verification report.
* `../ci-logs/` — raw logs committed by `.github/workflows/lean-check.yml`.
