/-
Experiments on the absoluteness of type-identity in core Lean 4.
Companion to `RelativeIdentity.lean`.  Everything below compiles.
The deliberately-failing probes (discussed in the paper) are recorded
as comments at the bottom; they are run separately in CI and their
outcomes transcribed here.
-/

import RelativeIdentity

/-! ### What can be distinguished in core Lean 4?

`Unit` and `Empty` are distinct type constants, and the **transport trick**
detects the difference without any special machinery: transporting a
`Unit`-inhabitant along a hypothetical `Unit = Empty` would produce an
element of `Empty`. -/

example : ¬(Unit = Empty) := by
  intro h
  exact Empty.elim (Eq.mp h Unit.unit)

example : ¬(True = False) := by
  intro h
  exact Eq.mp h True.intro

/-- At the level of our *codes*, disequality is decidable. -/
example : UCode.codeT ≠ UCode.codeF := by decide

/-! ### Probes (run in CI; outcomes transcribed after the run)

1. `example : Not (Unit = Bool) := by intro h; cases h`
2. `example : Not (Unit = Bool) := fun h => nomatch h`
3. `example : Not (Unit = Bool) := by decide`

Expected outcome of probe 3: failure — there is no `Decidable` instance for
equality of type constants, since `Unit = Bool` lives in `Type`, not in an
enumerated inductive type. Probes 1 and 2 test whether the kernel's
unifier discards the impossible `rfl` case.
-/
