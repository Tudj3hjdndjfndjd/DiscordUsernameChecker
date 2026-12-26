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
