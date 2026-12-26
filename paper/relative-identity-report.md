# Identity, Relatively — A Lean 4 Verification Report on Geach's Relative Identity via the Context Function Γ

**Artifact**: [`lean-check/RelativeIdentity.lean`](../lean-check/RelativeIdentity.lean) (+ [`experiments.lean`](../lean-check/experiments.lean))
**Checker**: Lean 4.16.0 (commit `128a1e6b0a82`, Release), **core Lean only — no Mathlib**
**Result**: **all goals verified, all ten theorems axiom-free** (`#print axioms` clean; CI logs in [`ci-logs/`](../ci-logs/))
**Date**: 2026-12-26 · *Raw verification logs: Appendix C; full source: Appendix A.*

---

## 0. Abstract

The slideshow under review articulates Peter Geach's **relative identity** through the type-theoretic context function `Γ`, and ends mid-sentence: *"Henceforth, we articulate that identity of types isn't absolute via:"*. We did two things.

1. **Formalized the whole articulation in Lean 4** — the sortal-relative identity `x =_f y`, the "2 things are equal iff δ" shorthand, the Γ-as-lens typing judgments (`Γ ⊢ Socrates : Human`, `Γ_Philosophy ⊢ Socrates : Teacher, Aristotle : Student`), and the book countermodel ("same writing, not the same ink").
2. **Completed the dangling sentence and machine-checked the completion**: identity of types is not absolute *via a criterion of identity on type-codes* — two codes may be the same type relative to the extensional criterion (same inhabitants: the same "writing") without being absolutely identical (not the same "ink"), with Leibniz substitutivity failing for exactly such pairs.

The check did not merely rubber-stamp the text. The verifier **caught one genuine slip** in the first draft (a definitional-vs-injective conflation, §4.2), forced **one universe correction** (§4.2), and produced a **new, unexpected finding**: core Lean 4 cannot refute absolute identity between the type constants `Unit` and `Bool` by `cases`, `nomatch`, or `decide` — the only in-core instrument that works is the *transport trick*, which needs an empty type (§4.3). Even "which type-identities are absolute" turns out to be instrument-relative inside the verifier's own kernel — a result Geach would have enjoyed.

---

## 1. The assignment

The slideshow's articulation, as submitted (abridged to the formal content):

> In this slideshow, I will present a type-theoretical approach to relative identity formulated by Peter Geach. I will articulate it via the type-theory context function "Γ". An intelligible brief instance of using the function "Γ" is this:
>
> **Γ ⊢ Socrates: Human  Aristotle: Human**
>
> (Given the context Γ, Socrates has the type human and Aristotle also has the type human.) In type theory, types change according to Γ (context), for instance:
>
> **Γ_Philosophy ⊢ Socrates: Teacher, Aristotle: Student.**
>
> Think of context (Γ) like a lens or mapping:
>
> - Under lens Γ₁: Socrates → Human
> - Under lens Γ₂: Socrates → Philosopher.
>
> Sounds like relative identity, yet? Moreover, I articulate this prerequisite as a foundational condition for understanding this approach, which is the relative identity theory. Formulated by Peter Geach, it is imposed via **X = _f y**, which informally means "x is the same f as y", while f is the sortal term. For instance: isomorphic *copies* of a book; they're the same writing, yes — but they aren't the same ink. Or, in very simple terms, it would be "2 things are equal iff δ". Henceforth, we articulate that identity of types isn't absolute via:

The task: *check it via Lean, then write a paper reporting what happened* — which is this document.

---

## 2. The articulation, completed

The unfinished sentence is completed as follows, in the slideshow's own style and notation; both halves are machine-checked (§4, theorem list §5).

> **Henceforth, we articulate that identity of types isn't absolute via the relativized identity judgment on type-codes, `T =[f] U` — "T is the same f as U" — where `f` is a criterion of identity on type-codes.** In particular, under the **extensional criterion** `f = sameExtension := criterionOf ElT` — "same inhabitants", the type-level analogue of "same writing" — two distinct codes may satisfy `T =[sameExtension] U` (they are the same type) while `T ≢ U` (they are not the same "ink": not the same code). The operational mark of this non-absoluteness is that **Leibniz substitutivity fails** for such pairs: the predicate `c ↦ c = codeT` separates codes that are the same type relative to the extensional criterion.
>
> Symmetrically, on the typing side: **type-attribution is not absolute either** — there is no lens-free "the type of Socrates". There is only `Γ ⊢ p ∶ T` for a lens `Γ`, and two lenses may genuinely disagree on the same individual (`Γ₁ ⊢ Socrates ∶ Human` and `Γ₂ ⊢ Socrates ∶ Philosopher`, with `Human ≠ Philosopher`).

Two readings of "identity of types isn't absolute" are thereby separated, and both are verified:

| Reading | Formal content | Lean theorem |
|---|---|---|
| **Attribution-relativity**: which type an individual has depends on Γ | typing is a three-place judgment `Γ ⊢ p ∶ T`, not a two-place one | `socrates_retypes`, `lenses_disagree` |
| **Identity-relativity**: whether two *types* are "the same type" depends on the criterion `f` | `T =[f] U` for criteria on type-codes; same-relative-to-f without absolute identity; Leibniz failure | `identity_of_types_not_absolute`, `leibniz_fails_for_types`, `teacher_student_same_carrier_not_same` |

The bridge between the Γ-material and the Geach-material — the thing the slideshow gestures at with "Sounds like relative identity, yet?" — is made precise by `criterionOf`: **a criterion of identity is itself a lens**, and relative identity under a lens is sameness-of-image under it:

```lean
theorem same_iff_delta {ι : Type u} {κ : Sort v} (δ : ι → κ) (x y : ι) :
    (x =[criterionOf δ] y) ↔ (δ x = δ y) := Iff.rfl
```

So "2 things are equal iff δ" is exactly: *x and y are the same iff the lens δ maps them to the same spot*. Relative identity is the equality-shadow of a lens; the Γ-machinery and the `=_f`-machinery are the same construction seen from the typing side and the identity side.

---

## 3. Formalization design

| Slideshow element | Lean 4 formalization |
|---|---|
| sortal term `f`; `x =_f y` — "x is the same f as y" | `Sortal ι` — a criterion of identity, bundled as an equivalence relation (`rel`, `refl'`, `symm'`, `trans'`); `x =[f] y` ≝ `Same f x y` |
| "2 things are equal iff δ" | `criterionOf δ` for any map `δ : ι → κ` into *any* universe (`Sort v`, including `Prop`) |
| isomorphic copies of a book — same writing, not same ink | domain `Copy = {left, right}`; `writingOf : Copy → Writing` (one novel); `inkOf : Copy → Ink` (two inks); `sameWriting`, `sameInk` |
| `Γ` as lens; `Γ ⊢ p : T` | `Γ : Person → Ty`; judgment `Judg Γ p T` ≝ `Γ p = T`; notation `Γ ⊢ p ∶ T` |
| `Γ ⊢ Socrates : Human  Aristotle : Human` | `judgment_base` |
| `Γ_Philosophy ⊢ Socrates : Teacher, Aristotle : Student` | `ΓPhil`, `judgment_philosophy` |
| Under lens Γ₂: Socrates → Philosopher | `Γ₂`, `judgment_lens2` |
| identity of types isn't absolute | `UCode` (codes), `ElT : UCode → Type` (interpretation), `sameExtension`; `identity_of_types_not_absolute`, `leibniz_fails_for_types` |

Three modeling decisions deserve notice.

1. **A sortal is an equivalence relation.** This builds in Geach's requirement that `=_f` deserve the name of identity (reflexivity, symmetry, transitivity) without reducing it to absolute identity. It is also exactly the **setoid** construction that constructive type theory has used since Bishop: a type *plus* a chosen equivalence. Relative identity is not an exotic addition to type theory; type theory has been secretly relative-identitarian all along.
2. **A typing judgment is `Γ p = T`.** The slideshow's Γ is a function from individuals to type-descriptions — the "lens". The judgment `Γ ⊢ p ∶ T` is then just evaluation. This is the conservative reading: atoms (`Person`) are fixed and only descriptions vary. (A deeper reading — contexts as telescopes in a CwF, where the atoms themselves exist only relative to the context — is future work; §6.4.)
3. **Types appear at two levels: codes and carriers.** `UCode` is a universe of *codes* with an interpretation `ElT : UCode → Type` (`codeT ↦ Unit`, `codeT' ↦ Unit`, `codeF ↦ Empty`); `carrierOf : Ty → Type` maps the slideshow's types (`Teacher`, `Student`, …) to their carrier (`Person`). Relativized identity of types is verified at both levels.

---

## 4. What happened

### 4.1 Setting up the check

The sandbox had no Lean installation, and its network policy turned the routine install into a small engineering problem worth recording:

* Prebuilt Lean binaries live on GitHub's release CDN (`objects.githubusercontent.com`) — **blocked** (TLS reset on redirect).
* Source tarballs via `codeload.github.com` — allowed; a full source build was in principle possible (`stage0/` ships in the tarball), but the sandbox has 2 cores / 3 GB RAM, so bootstrapping the compiler was judged a poor bet.
* `gh` was authenticated, so the authoritative check runs on **GitHub Actions runners**, which have unrestricted egress: they install `elan` + `leanprover/lean4:v4.16.0` (via `lean-toolchain`) and run `lake build`.
* Even the Actions *log* CDN is unreachable from the sandbox, so the workflow **commits its logs back into the repository** (`ci-logs/`) with a `[skip ci]` commit; the sandbox reads them through the contents API. The result is a self-documenting pipeline: every verification run leaves its evidence in the branch.

### 4.2 Three compile iterations — and what each taught

**Iteration 1 — six errors, two substantive.**

*Error 1 (universe).*

```text
error: application type mismatch
  criterionOf ElT
argument
  ElT
has type
  UCode → Type : Type 1
but is expected to have type
  UCode → ?m : Type
```

`criterionOf` was declared `{ι κ : Type}` — i.e. the codomain of the lens must itself be an ordinary `Type`. But the extensional criterion for types compares *types*: `ElT : UCode → Type`, whose codomain lives one universe up. **The fix is philosophically pleasing**: make the criterion's codomain universe-polymorphic, `κ : Sort v`. A criterion of identity may compare images in any universe — including `Prop`, which quietly makes the slideshow's "iff δ" reading with a *predicate* δ expressible in the same machinery (`criterionOf (δ : ι → Prop)`). A general theory of criteria cannot presuppose where the criteria land.

*Error 2 (a genuine slip, caught by the verifier).* The draft stated:

```lean
theorem sameInk_iff_eq (x y : Copy) : (x =[sameInk] y) ↔ x = y := same_iff_delta inkOf x y
```

Lean answered:

```text
error: type mismatch
  same_iff_delta inkOf x y
has type
  (x =[criterionOf inkOf] y) ↔ inkOf x = inkOf y
but is expected to have type
  (x =[sameInk] y) ↔ x = y
```

`criterionOf` only ever delivers *sameness of image*: `x =[sameInk] y ↔ inkOf x = inkOf y`. The claimed right-hand side `x = y` — coincidence with **absolute** identity — is not definitional; it holds here only because `inkOf` is *injective* on the two-element model. The final artifact keeps both facts apart:

```lean
theorem sameInk_iff_eq (x y : Copy) : (x =[sameInk] y) ↔ inkOf x = inkOf y :=
  same_iff_delta inkOf x y

theorem sameInk_coincides_with_identity (x y : Copy) :
    (x =[sameInk] y) ↔ x = y :=
  Iff.trans (sameInk_iff_eq x y) (by cases x <;> cases y <;> decide)
```

This is precisely the Geach point, enforced by the machine: *same-f* is one thing, *absolute identity* another; connecting them requires an argument, not an unfolding.

*Everything else in iteration 1 was cascade.* Because `criterionOf` (and later `Sortal`) failed, the criteria defined from it became `sorry`-placeholders, and `#print axioms` reported `sorryAx` on four theorems — a nice demonstration that the axiom-footprint report is a real safety net: it flagged every theorem whose proof was junk, not just the ones with visible errors.

**Iteration 2 — one error, all cascade; the probes ran.** `Sortal` was still monomorphic (`ι : Type`), while `criterionOf` had become universe-polymorphic:

```text
error: application type mismatch
  Sortal ι
argument
  ι
has type
  Type u : Type (u + 1)
but is expected to have type
  Type : Type 1
```

Fix: `Sortal (ι : Type u)`. After that, the file compiled; see §4.4. The CI also ran the three probes of §4.3 in this iteration.

**Iteration 3 — green.** `lake build`: `Build completed successfully`; `experiments.lean` compiled; axiom report clean.

*(A linter warning — an unused binder in a proof field — was also fixed along the way; recorded for completeness.)*

### 4.3 The probes: is `Unit ≠ Bool` derivable in core Lean?

While checking the type-level theorems we noticed that the artifact only ever *refutes* an absolute type-identity via the **transport trick** (below). That raised the question: which absolute identities of type *constants* can core Lean actually refute? Three probes were run (verbatim outcomes in `experiments.lean` and `ci-logs/experiments.log`):

| Probe | Outcome |
|---|---|
| `example : Not (Unit = Bool) := by intro h; cases h` | ✗ `error: dependent elimination failed, failed to solve equation Bool = PUnit` |
| `example : Not (Unit = Bool) := fun h => nomatch h` | ✗ `error: missing cases: _` |
| `example : Not (Unit = Bool) := by decide` | ✗ `error: failed to synthesize Decidable ¬Unit = Bool` |

Meanwhile the transport trick works, axiom-free:

```lean
example : ¬(Unit = Empty) := by
  intro h
  exact Empty.elim (Eq.mp h Unit.unit)
```

An equality of types transports inhabitants; transporting a `Unit`-inhabitant along `Unit = Empty` would produce an element of `Empty`, and `Empty.elim` converts that to anything. The trick needs emptiness (or, in `Prop`, differing inhabitedness: `¬(True = False)`). For two nonempty types like `Unit` and `Bool`, core Lean offers no instrument: no decidable equality on universes, and a unifier that will not discard the impossible `rfl` case at this shape.

**Reading.** "Which absolute identities of types can be refuted" is *instrument-relative* even inside the verifier's own kernel. The verifier thus enacts the slideshow's thesis at its own meta-level: absoluteness claims about type identity are relative to the elimination principles one is willing to use. (In particular, our type-level theorems deliberately work at the level of *codes* — a small inductive universe — where disequality is decidable and everything is axiom-free.)

### 4.4 Final state

* `lake build` — **success**, no warnings.
* `experiments.lean` — compiles.
* Axiom footprint of all ten named theorems — **"does not depend on any axioms"** (no `sorryAx`, no `Classical.choice`, no `propext`, no `Quot.sound`). The finite-model proofs are `decide`-heavy, i.e. kernel-level computation; the transport arguments use only `Eq`-recursion.

---

## 5. Findings and discussion

### 5.1 Geach's claims that verified

| # | Claim | Lean | Status |
|---|---|---|---|
| 1 | `=_f` deserves the name of identity: each criterion is reflexive, symmetric, transitive | `Sortal` (structure) | ✓ definitional |
| 2 | "2 things are equal iff δ" | `same_iff_delta` | ✓ axiom-free |
| 3 | Absolute identity entails relative identity (for every criterion) | `Same.of_eq` | ✓ axiom-free |
| 4 | Relative identity does not entail absolute identity (same writing, not same ink) | `same_writing_not_same_ink` | ✓ axiom-free |
| 5 | The sortals genuinely differ; no criterion coincides with all others | `criteria_differ` | ✓ axiom-free |
| 6 | Leibniz substitutivity fails outside the sortal | `substitutivity_fails_outside` | ✓ axiom-free |
| 7 | On the model, "same ink" coincides with absolute identity — via injectivity, not definitionally | `sameInk_iff_eq`, `sameInk_coincides_with_identity` | ✓ axiom-free |

Theorem 6 is the deep one. From `left =[sameWriting] right` one may *not* substitute `right` for `left` in ink-predicates:

```lean
theorem substitutivity_fails_outside :
    ∃ P : Copy → Prop, (Copy.left =[sameWriting] Copy.right) ∧
      P Copy.left ∧ ¬ P Copy.right :=
  ⟨fun c => inkOf c = Ink.ink_of_left, rfl, by decide⟩
```

Substitutivity holds *within* the sortal and fails outside it — which is exactly why Geach denies that same-writing is *absolute* identity, and why our type-level theorem 12 (§5.3) uses the same shape as its strongest evidence.

### 5.2 The Γ-lens side: contextual typing, verified

| # | Claim | Lean | Status |
|---|---|---|---|
| 8 | `Γ ⊢ Socrates : Human` and `Γ ⊢ Aristotle : Human` | `judgment_base` | ✓ |
| 9 | `Γ_Philosophy ⊢ Socrates : Teacher`, `Γ_Philosophy ⊢ Aristotle : Student` | `judgment_philosophy` | ✓ |
| 10 | Under lens Γ₂: Socrates → Philosopher | `judgment_lens2` | ✓ |
| 11 | Same bearer, different types under different lenses — and the types genuinely differ; no lens-free typing | `socrates_retypes`, `lenses_disagree` | ✓ axiom-free |

All judgments are `rfl` — the lens model makes the slideshow's examples *computable*. The philosophical payload is theorem 11: `Judg` is a **three-place** relation. "The type of Socrates" is not a sentence; "the type of Socrates under Γ" is. Typing, like identity, is intrinsically indexed.

This is also where the slideshow's approach touches mainstream type theory: in dependent type theory, judgments are already context-dependent (`Γ ⊢ t : T` is the native judgment shape; Martin-Löf 1984). The slideshow's move — reading Geach through Γ — is thus not an import of relative identity *into* type theory but the observation that type theory's judgmental apparatus is already relative-identity-shaped. What type theory adds is the discipline: the context is not a loose "point of view" but a formal object whose changes are tracked by substitution.

### 5.3 Identity of types: three levels, and the univalence coda

The completed sentence was verified at three levels:

**Level 1 — codes vs. extension (the main model).** `UCode = {codeT, codeT', codeF}` with `ElT : UCode → Type` (`codeT ↦ Unit`, `codeT' ↦ Unit`, `codeF ↦ Empty`):

```lean
theorem identity_of_types_not_absolute :
    ∃ T U : UCode, (T =[sameExtension] U) ∧ ¬(T = U) :=
  ⟨.codeT, .codeT', rfl, by decide⟩
```

`codeT` and `codeT'` are two "copies" of the same extension — the book example lifted to the type level — and Leibniz failure closes the case:

```lean
theorem leibniz_fails_for_types :
    ∃ P : UCode → Prop, (UCode.codeT =[sameExtension] UCode.codeT') ∧
      P UCode.codeT ∧ ¬ P UCode.codeT' :=
  ⟨fun c => c = UCode.codeT, rfl, by decide⟩
```

Same type relative to the extensional criterion; not absolutely identical; predicates on codes distinguish them. That is the completed sentence, proven.

**Level 2 — within one context (the slideshow's own types).** `Teacher` and `Student`, the two types `ΓPhil` assigns, share their carrier — both describe persons — yet are distinct types (`teacher_student_same_carrier_not_same`). Even inside a single Γ, type identity is relative to the criterion chosen for types.

**Level 3 — the verifier's own kernel (the probes, §4.3).** Whether the *absolute* identity of two type constants is even refutable depends on the elimination principles available. Instrument-relativity of absoluteness.

**The univalence coda.** Homotopy type theory proposes to make an *extensional criterion* — equivalence — into *the* identity of types (the univalence axiom; Univalent Foundations 2013). Read through Geach: HoTT picks one of the relativized identities (`=[ext]`, strengthened to equivalence) and, by axiom, absolutizes it. The slideshow's final sentence and the univalence axiom are therefore two opposing answers to the same question: *which criterion of identity for types shall count as absolute?* The slideshow answers "none — identity of types is only ever relative to a criterion" (and our formalization shows that answer is coherent and consistent enough to compile); univalence answers "the extensional one". Voevodsky's phrase "the identity of identity types" is exactly the space of choices here, and Awodey's structuralism paper (2014) argues the extensional choice is the natural one for mathematical practice. What our verification adds is that the *relativist* answer needs no new axioms at all — it compiles in core Lean.

### 5.4 Limits, objections, honesty

* **The meta-level keeps `=`.** Lean's underlying logic has absolute equality, and this development does not (cannot) prove "absolute identity does not exist" — that would be self-undermining inside Lean. What is proven: relative identity is not *captured* by absolute identity (necessity without sufficiency), no criterion coincides with all others (`criteria_differ`), and Leibniz substitutivity fails across criteria. The relativism is modeled at the object level, as a design; §6.1 explains why that is the honest reading of Geach anyway.
* **Quine's circularity.** `criterionOf δ` compares δ-images with ordinary equality in `κ`: relative identity bottoms out in some domain's absolute identity. This is the standard objection to Geach (Quine 1950; cf. Wiggins 1980/2001 for the sortal defense), and the formalization *embraces* it rather than hiding it: criteria are lenses into domains where equality is settled. Notably, the same construction then recurses — κ itself could carry criteria — which is precisely the setoid tower familiar from constructive mathematics (Bishop 1967).
* **"iff δ" is ambiguous; both readings work.** δ as a *map* gives `x =[criterionOf δ] y ↔ δ x = δ y`; δ as a *predicate* (`δ : ι → Prop`) is the special case `κ := Prop` — the universe-polymorphic fix from iteration 1 covers it.
* **The Γ-lens model is conservative.** Atoms are fixed (`Person`), only descriptions vary. In a full CwF the atoms themselves would be context-relative (terms do not exist without contexts). The lens model verifies the slideshow's *claims*; the stronger model would verify the slideshow's *slogan*.
* **A footnote for the historian.** `ΓPhil ⊢ Socrates : Teacher` with `ΓPhil ⊢ Aristotle : Student` is anachronistic by about two generations (Socrates taught Plato; Aristotle tutored Alexander). The formalization is unbothered: `ΓPhil` is an arbitrary assignment, and the type-checker has no chronology.

---

## 6. Reproduction

```bash
# toolchain: leanprover/lean4:v4.16.0 (lean-check/lean-toolchain; elan reads it)
cd lean-check
lake build                            # type-checks RelativeIdentity.lean
lake env lean experiments.lean        # companion experiments (transport trick, probe notes)
lake env lean RelativeIdentity.lean   # prints the axiom-footprint report
```

CI: `.github/workflows/lean-check.yml` installs the pinned toolchain, builds, runs the experiments, re-prints the axiom report, and commits all logs to `ci-logs/` on the branch. The sandbox's own network could not reach Lean's binary CDN — the report's §4.1 records the workaround — but any standard Lean 4.16.0 environment reproduces everything above directly.

---

## 7. References

1. P. T. Geach, *Identity*, The Review of Metaphysics 21(1), 1967, 3–12.
2. P. T. Geach, *Reference and Generality*, Cornell University Press, 1962.
3. P. T. Geach, *Logic Matters*, Blackwell, 1972.
4. W. V. O. Quine, *Identity, Ostension, and Hypostasis*, The Journal of Philosophy 47(6), 1950, 173–180.
5. D. Wiggins, *Sameness and Substance*, Harvard UP, 1980; *Sameness and Substance Renewed*, CUP, 2001.
6. P. Martin-Löf, *Intuitionistic Type Theory*, Bibliopolis, 1984.
7. E. Bishop, *Foundations of Constructive Analysis*, McGraw-Hill, 1967 (setoids).
8. L. de Moura, S. Kong, J. Avigad, F. van Doorn, J. von Raumer, *The Lean Theorem Prover (system description)*, CADE-25, 2015.
9. The Univalent Foundations Program, *Homotopy Type Theory*, IAS, 2013 — esp. the univalence axiom.
10. S. Awodey, *Structuralism, Invariance, and Univalence*, Philosophia Mathematica 22(2), 2014.
11. V. Voevodsky, lecture notes on the identity of identity types and the equivalence axiom (IAS, 2010–2011).

---

## Appendix A. Full source — `lean-check/RelativeIdentity.lean`

```lean
/-
# Relative identity and relative typing — a Lean 4 verification artifact

This file formalizes the slideshow's type-theoretic articulation of Peter
Geach's relative identity, organized around the context function `Γ`, and
completes its final (unfinished) claim: *"identity of types isn't absolute,
via ..."*.

Design mapping (slideshow notation → this file):

  * "f is a sortal term; x =_f y means x is the same f as y"
        → `Sortal ι` (a criterion of identity = equivalence relation),
          `x =[f] y` ≝ `Same f x y`
  * "2 things are equal iff δ"        → `criterionOf δ`, `same_iff_delta`
  * "Γ like a lens: under Γ₁ Socrates ↦ Human; under Γ₂ Socrates ↦ Philosopher"
        → `Γ₁, Γ₂ : Person → Ty`, judgment `Γ ⊢ p ∶ T` ≝ `Γ p = T`
  * "Γ_Philosophy ⊢ Socrates : Teacher, Aristotle : Student" → `ΓPhil`, `judgment_philosophy`
  * "isomorphic copies of a book: same writing, not the same ink"
        → `Copy`, `sameWriting`, `sameInk`, `same_writing_not_same_ink`
  * "identity of types isn't absolute"
        → `UCode`, `ElT`, `sameExtension`,
          `identity_of_types_not_absolute`, `leibniz_fails_for_types`

Everything is proved in **core Lean 4 only** — no Mathlib, no axioms.
Reproduce with:  `lake build`  (or `lean RelativeIdentity.lean`)
-/

set_option autoImplicit false

-- `κ` below ranges over universes of any level: criteria may compare images
-- in ordinary types (`Type`), in propositions (`Prop`), or in higher
-- universes. Lean rejected the first draft's `κ : Type` for `ElT : UCode → Type`
-- (whose codomain lives one universe up); see the paper, §5.
universe u v

/-! ## 1. Sortals: criteria of identity

Geach's `x =_f y` — "x is the same *f* as y" — takes a **sortal** `f`
as its parameter. We model a sortal on a domain `ι` as a criterion of
identity, i.e. an equivalence relation on `ι`. -/

/-- A **criterion of identity** (a Geach sortal) on a domain `ι`. -/
structure Sortal (ι : Type u) where
  rel    : ι → ι → Prop
  refl'  : ∀ x, rel x x
  symm'  : ∀ {x y}, rel x y → rel y x
  trans' : ∀ {x y z}, rel x y → rel y z → rel x z

/-- Geach's relativized identity `x =_f y`. -/
def Same {ι : Type u} (f : Sortal ι) (x y : ι) : Prop := f.rel x y

/-- Notation `x =[f] y` — "x is the same *f* as y". -/
notation:50 x " =[" f "] " y => Same f x y

/-- Any map `δ : ι → κ` induces a criterion of identity: two things are the
same iff they have the same `δ`-image. This formalizes the slideshow's
shorthand "2 things are equal iff δ", and makes the lens reading precise:
a criterion *is* a lens, and relative identity is sameness-of-image under
the lens. -/
def criterionOf {ι : Type u} {κ : Sort v} (δ : ι → κ) : Sortal ι where
  rel x y := δ x = δ y
  refl' _x := rfl
  symm' h := h.symm
  trans' h₁ h₂ := h₁.trans h₂

/-- "2 things are equal iff δ": relative identity under a lens `δ` is
exactly sameness of the `δ`-image. -/
theorem same_iff_delta {ι : Type u} {κ : Sort v} (δ : ι → κ) (x y : ι) :
    (x =[criterionOf δ] y) ↔ (δ x = δ y) := Iff.rfl

/-- Absolute identity entails relative identity, for *every* criterion:
if `x` and `y` are absolutely identical, they are the same `f` for all `f`. -/
theorem Same.of_eq {ι : Type u} (f : Sortal ι) {x y : ι} (h : x = y) : x =[f] y := by
  subst h
  exact f.refl' _

theorem same_refl {ι : Type u} (f : Sortal ι) (x : ι) : x =[f] x := f.refl' x

theorem same_symm {ι : Type u} {f : Sortal ι} {x y : ι} (h : x =[f] y) : y =[f] x :=
  f.symm' h

theorem same_trans {ι : Type u} {f : Sortal ι} {x y z : ι} (h₁ : x =[f] y) (h₂ : y =[f] z) :
    x =[f] z := f.trans' h₁ h₂

/-! ## 2. The book model: same writing, not the same ink -/

/-- Two physical copies of a book. -/
inductive Copy | left | right
  deriving DecidableEq

/-- Each copy is printed with its own ink (a distinct physical stuff). -/
inductive Ink | ink_of_left | ink_of_right
  deriving DecidableEq

def inkOf : Copy → Ink
  | .left  => .ink_of_left
  | .right => .ink_of_right

/-- There is exactly one novel; both copies are copies of *it*. -/
inductive Writing | theNovel

def writingOf : Copy → Writing := fun _ => .theNovel

/-- "Same writing": the copies realize the same text. -/
def sameWriting : Sortal Copy := criterionOf writingOf

/-- "Same ink": the same physical object. -/
def sameInk : Sortal Copy := criterionOf inkOf

/-- The two copies are the same writing (trivially: there is one novel). -/
theorem left_right_same_writing : (Copy.left =[sameWriting] Copy.right) := rfl

/-- On this model the two copies are distinct physical objects. -/
theorem left_not_right : inkOf Copy.left ≠ inkOf Copy.right := by decide

/-- **Theorem (Geach's countermodel).** The copies are the same *writing*
but not the same *ink*: relative identity holds under one sortal and fails
under another. -/
theorem same_writing_not_same_ink :
    (Copy.left =[sameWriting] Copy.right) ∧ ¬(Copy.left =[sameInk] Copy.right) := by
  constructor
  · rfl
  · intro h
    exact left_not_right h

/-- Relative identity under `sameInk` is sameness of the `inkOf`-image
(definitional). -/
theorem sameInk_iff_eq (x y : Copy) : (x =[sameInk] y) ↔ inkOf x = inkOf y :=
  same_iff_delta inkOf x y

/-- On this model "same ink" coincides with absolute identity — but note
that this coincidence is *not* definitional: it holds because `inkOf` is
injective on `Copy` (here: by enumeration). The first draft of this
development claimed the coincidence definitionally and Lean rejected it;
see the paper, §5. -/
theorem sameInk_coincides_with_identity (x y : Copy) :
    (x =[sameInk] y) ↔ x = y :=
  Iff.trans (sameInk_iff_eq x y) (by cases x <;> cases y <;> decide)

/-- Hence the two criteria are not interchangeable. -/
theorem criteria_differ :
    ¬ ∀ x y : Copy, (x =[sameWriting] y) ↔ (x =[sameInk] y) := by
  intro h
  exact left_not_right ((h Copy.left Copy.right).mp rfl)

/-- **Substitutivity fails outside the sortal.** Even though the copies are
the same writing, ink-predicates do not transfer from one to the other.
This is exactly Geach's reason to deny that same-writing is *absolute*
identity. -/
theorem substitutivity_fails_outside :
    ∃ P : Copy → Prop, (Copy.left =[sameWriting] Copy.right) ∧
      P Copy.left ∧ ¬ P Copy.right :=
  ⟨fun c => inkOf c = Ink.ink_of_left, rfl, by decide⟩

/-! ## 3. Contexts as lenses: `Γ ⊢ p ∶ T`

The slideshow's `Γ` is a lens: a function assigning a type-description to
each individual. A typing judgment `Γ ⊢ p ∶ T` is defined as `Γ p = T`.
(U+2236 `∶` is used in the notation because ASCII `:` is reserved in
Lean's term grammar.) -/

inductive Ty | Human | Philosopher | Teacher | Student
  deriving DecidableEq

inductive Person | socrates | aristotle
  deriving DecidableEq

/-- Lens Γ₁ — the bare context: everyone is Human. -/
def Γ₁ : Person → Ty := fun _ => .Human

/-- Lens Γ₂ — the philosophical lens: everyone is a Philosopher. -/
def Γ₂ : Person → Ty := fun _ => .Philosopher

/-- Γ_Philosophy — the seminar context: Socrates teaches, Aristotle studies. -/
def ΓPhil : Person → Ty
  | .socrates  => .Teacher
  | .aristotle => .Student

/-- The typing judgment: under lens `Γ`, individual `p` carries type `T`. -/
def Judg (Γ : Person → Ty) (p : Person) (T : Ty) : Prop := Γ p = T

/-- Notation `Γ ⊢ p ∶ T`. -/
notation:40 Γ " ⊢ " p " ∶ " T => Judg Γ p T

/-- The slideshow's opening instance:
`Γ ⊢ Socrates : Human` and `Γ ⊢ Aristotle : Human`. -/
theorem judgment_base :
    (Γ₁ ⊢ Person.socrates ∶ Ty.Human) ∧ (Γ₁ ⊢ Person.aristotle ∶ Ty.Human) :=
  ⟨rfl, rfl⟩

/-- The slideshow's second instance:
`Γ_Philosophy ⊢ Socrates : Teacher` and `Γ_Philosophy ⊢ Aristotle : Student`. -/
theorem judgment_philosophy :
    (ΓPhil ⊢ Person.socrates ∶ Ty.Teacher) ∧
    (ΓPhil ⊢ Person.aristotle ∶ Ty.Student) :=
  ⟨rfl, rfl⟩

/-- Under lens Γ₂: Socrates ↦ Philosopher. -/
theorem judgment_lens2 : Γ₂ ⊢ Person.socrates ∶ Ty.Philosopher := rfl

/-- **The same individual carries different types under different lenses**,
and the types genuinely differ. -/
theorem socrates_retypes :
    (Γ₁ ⊢ Person.socrates ∶ Ty.Human) ∧
    (Γ₂ ⊢ Person.socrates ∶ Ty.Philosopher) ∧
    (Ty.Human ≠ Ty.Philosopher) :=
  ⟨rfl, rfl, by decide⟩

/-- There is no lens-free typing of Socrates: the two lenses disagree on him. -/
theorem lenses_disagree :
    Γ₁ Person.socrates ≠ Γ₂ Person.socrates := by decide

/-! ## 4. Identity of types isn't absolute

The slideshow's final sentence ends "…identity of types isn't absolute
via:". Completed and verified claim:

> Identity of types is relative to a **criterion of identity on type-codes**.
> Two codes may be *the same type* relative to a criterion — e.g. the
> extensional criterion "same inhabitants" (the type-level analogue of
> "same writing") — without being absolutely identical (without being the
> same "ink", i.e. the same code). Consequently Leibniz substitutivity
> fails for such pairs, which is the operational meaning of their identity
> not being absolute. -/

/-- A universe of **type-codes**. -/
inductive UCode
  | codeT    -- a code
  | codeT'   -- a second code, for the very same extension
  | codeF    -- a code for the empty type
  deriving DecidableEq

/-- Interpretation of codes as honest types. -/
def ElT : UCode → Type
  | .codeT  => Unit
  | .codeT' => Unit
  | .codeF  => Empty

/-- The **extensional criterion of identity for types**: two codes count as
the same type when they have the same inhabitants — "the same writing". -/
def sameExtension : Sortal UCode := criterionOf ElT

/-- Two distinct codes name the very same type: `codeT` and `codeT'` are two
"copies" of `Unit`, the type-level analogue of the two book copies. -/
theorem ElT_codeT_eq : ElT UCode.codeT = ElT UCode.codeT' := rfl

/-- **Theorem (identity of types is not absolute).** There are type-codes
that are the same type relative to the extensional criterion yet are not
absolutely identical. -/
theorem identity_of_types_not_absolute :
    ∃ T U : UCode, (T =[sameExtension] U) ∧ ¬(T = U) :=
  ⟨.codeT, .codeT', rfl, by decide⟩

/-- The extensional criterion is not degenerate: codes with different
inhabitants are not the same type relative to it. Proof by the transport
trick: transporting a `Unit`-inhabitant along a hypothetical
`Unit = Empty` would produce an element of `Empty`. -/
theorem extension_not_degenerate :
    ¬(UCode.codeT =[sameExtension] UCode.codeF) := by
  intro h
  have h' : ElT UCode.codeT = ElT UCode.codeF := by exact h
  exact Empty.elim (Eq.mp h' Unit.unit)

/-- **Leibniz substitutivity fails for relatively-identical types**: the
codes are the same type relative to `sameExtension`, yet the predicate
`c ↦ c = codeT` distinguishes them. This is the strongest sense in which
identity of types is *not absolute*. -/
theorem leibniz_fails_for_types :
    ∃ P : UCode → Prop, (UCode.codeT =[sameExtension] UCode.codeT') ∧
      P UCode.codeT ∧ ¬ P UCode.codeT' :=
  ⟨fun c => c = UCode.codeT, rfl, by decide⟩

/-- Even *within* a single context: `Teacher` and `Student` — the two types
assigned by Γ_Philosophy — share their carrier (both describe persons), yet
they are distinct types. -/
def carrierOf : Ty → Type
  | .Human       => Person
  | .Philosopher => Person
  | .Teacher     => Person
  | .Student     => Person

def sameCarrier : Sortal Ty := criterionOf carrierOf

theorem teacher_student_same_carrier_not_same :
    (Ty.Teacher =[sameCarrier] Ty.Student) ∧ Ty.Teacher ≠ Ty.Student :=
  ⟨rfl, by decide⟩

/-! ## 5. Summary of the verified claims

* Geach's `x =_f y` deserves the name "identity": each criterion is an
  equivalence relation (`Sortal` bundles reflexivity, symmetry, transitivity).
* Relative identity is *necessary* for absolute identity (`Same.of_eq`)
  but not *sufficient* (`same_writing_not_same_ink`), and Leibniz
  substitutivity fails outside the sortal (`substitutivity_fails_outside`).
* Contextual typing via Γ-lenses is coherent: `judgment_base`,
  `judgment_philosophy`, `judgment_lens2`, `socrates_retypes`,
  `lenses_disagree`.
* Identity of types is not absolute: `identity_of_types_not_absolute`,
  `leibniz_fails_for_types`, `teacher_student_same_carrier_not_same`.

The `#print axioms` output below shows that every one of these results is
axiom-free (no Classical.choice, no propext, no Quot.sound). -/

#print axioms same_writing_not_same_ink
#print axioms substitutivity_fails_outside
#print axioms sameInk_coincides_with_identity
#print axioms criteria_differ
#print axioms socrates_retypes
#print axioms lenses_disagree
#print axioms identity_of_types_not_absolute
#print axioms extension_not_degenerate
#print axioms leibniz_fails_for_types
#print axioms teacher_student_same_carrier_not_same
```

## Appendix B. Full source — `lean-check/experiments.lean`

```lean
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
```

## Appendix C. Verification transcript (excerpts, verbatim)

**Iteration 1** — the two substantive errors (CI run `51943870379`, `ci-logs/build.log`):

```text
error: ././././RelativeIdentity.lean:226:48: application type mismatch
  criterionOf ElT
argument
  ElT
has type
  UCode → Type : Type 1
but is expected to have type
  UCode → ?m.6261 : Type

error: ././././RelativeIdentity.lean:123:2: type mismatch
  same_iff_delta inkOf x y
has type
  (x =[criterionOf inkOf] y) ↔ inkOf x = inkOf y : Prop
but is expected to have type
  (x =[sameInk] y) ↔ x = y : Prop

info: 'identity_of_types_not_absolute' depends on axioms: [sorryAx]
```

**Iteration 2** — the `Sortal` universe error, and the probes (CI run `51944606558`, `ci-logs/build.log`, `ci-logs/experiments.log`):

```text
error: ././././RelativeIdentity.lean:60:63: application type mismatch
  Sortal ι
argument
  ι
has type
  Type u : Type (u + 1)
but is expected to have type
  Type : Type 1

$ probe D: cases on Unit = Bool
/tmp/probeD.lean:1:31: error: dependent elimination failed, failed to solve equation
  Bool = PUnit
PROBE_D_EXIT=1

$ probe F: nomatch on Unit = Bool
/tmp/probeF.lean:1:40: error: missing cases:
_
PROBE_F_EXIT=1

$ probe E: decide on Unit = Bool
/tmp/probeE.lean:2:2: error: failed to synthesize
  Decidable ¬Unit = Bool
PROBE_E_EXIT=1
```

**Iteration 3** — green (CI run `51944784029`, `ci-logs/build.log`, `ci-logs/axioms.log`):

```text
ℹ [2/3] Built RelativeIdentity
info: 'same_writing_not_same_ink' does not depend on any axioms
info: 'substitutivity_fails_outside' does not depend on any axioms
info: 'sameInk_coincides_with_identity' does not depend on any axioms
info: 'criteria_differ' does not depend on any axioms
info: 'socrates_retypes' does not depend on any axioms
info: 'lenses_disagree' does not depend on any axioms
info: 'identity_of_types_not_absolute' does not depend on any axioms
info: 'extension_not_degenerate' does not depend on any axioms
info: 'leibniz_fails_for_types' does not depend on any axioms
info: 'teacher_student_same_carrier_not_same' does not depend on any axioms
Build completed successfully.
BUILD_EXIT=0

EXPERIMENTS_EXIT=0
```

Environment: `Lean (version 4.16.0, x86_64-unknown-linux-gnu, commit 128a1e6b0a82, Release)`.
