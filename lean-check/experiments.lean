/-
Experiments on the absoluteness of type-identity in core Lean 4.
Companion to `RelativeIdentity.lean`.  Everything below compiles
(verified: CI run on Lean 4.16.0, `EXPERIMENTS_EXIT=0`).
-/

import RelativeIdentity

/-! ### What can be distinguished in core Lean 4?

`Unit` and `Empty` are distinct type constants, and the **transport trick**
detects the difference without any special machinery: transporting a
`Unit`-inhabitant along a hypothetical `Unit = Empty` would produce an
element of `Empty`, and an element of `Empty` eliminates to anything. -/

example : ¬(Unit = Empty) := by
  intro h
  exact Empty.elim (Eq.mp h Unit.unit)

example : ¬(True = False) := by
  intro h
  exact Eq.mp h True.intro

/-- At the level of our *codes*, disequality is decidable. -/
example : UCode.codeT ≠ UCode.codeF := by decide

/-! ### Probes: is `Unit ≠ Bool` derivable in core Lean 4?

Three probes were run against Lean 4.16.0 (CI, see paper §4.3); outcomes
transcribed verbatim from the committed logs:

1. `example : Not (Unit = Bool) := by intro h; cases h`

   ```
   error: dependent elimination failed, failed to solve equation
     Bool = PUnit
   ```
   (Lean prints the elaborated form of `Unit`, namely `PUnit`.)

2. `example : Not (Unit = Bool) := fun h => nomatch h`

   ```
   error: missing cases:
   _
   ```

3. `example : Not (Unit = Bool) := by decide`

   ```
   error: failed to synthesize
     Decidable ¬Unit = Bool
   ```

**Verdict.**  Core Lean 4 cannot refute absolute identity between the type
constants `Unit` and `Bool` by `cases`, `nomatch`, or `decide`: there is no
decidable equality on universes, and the unifier will not discard the
impossible `rfl` case at this shape.  The instrument that *does* work is the
transport trick above — it requires one side to be empty (or two props
differing in inhabitedness).  "Which absolute identities of types can be
refuted" is thus instrument-relative even inside the verifier's own kernel;
see the paper, §5.3.
-/
