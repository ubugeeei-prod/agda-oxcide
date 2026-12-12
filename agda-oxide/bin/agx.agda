{-# OPTIONS --safe --without-K #-}

module agx where

open import Agda.Builtin.Nat using (zero; suc; _==_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Sigma using (Σ; _,_)

-- The command line turns its arguments into a request, processes the named
-- files in order, and reports one of six outcomes through the exit status.

sym : ∀ {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl

trans : ∀ {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl q = q

cong : ∀ {A B : Set} (f : A → B) {x y : A} → x ≡ y → f x ≡ f y
cong f refl = refl

------------------------------------------------------------------------
-- An exit status identifies its outcome

data Outcome : Set where
  success rejected usage resource io internal : Outcome

exit-status : Outcome → ℕ
exit-status success = 0
exit-status rejected = 1
exit-status usage = 2
exit-status resource = 3
exit-status io = 4
exit-status internal = 70

-- What a caller reads back from a status.
outcome : ℕ → Maybe Outcome
outcome 0 = just success
outcome 1 = just rejected
outcome 2 = just usage
outcome 3 = just resource
outcome 4 = just io
outcome (suc (suc (suc (suc (suc n))))) with n == 65
... | true = just internal
... | false = nothing

outcome-exit-status : ∀ o → outcome (exit-status o) ≡ just o
outcome-exit-status success = refl
outcome-exit-status rejected = refl
outcome-exit-status usage = refl
outcome-exit-status resource = refl
outcome-exit-status io = refl
outcome-exit-status internal = refl

just-injective : ∀ {A : Set} {x y : A} → just x ≡ just y → x ≡ y
just-injective refl = refl

-- No two outcomes share a status: a rejected source, an exhausted budget, and
-- every other failure can be told apart by the caller.
exit-status-injective : ∀ a b → exit-status a ≡ exit-status b → a ≡ b
exit-status-injective a b p = just-injective
  (trans (sym (outcome-exit-status a))
    (trans (cong outcome p) (outcome-exit-status b)))

-- Status zero is success and nothing else.
zero⇒success : ∀ o → exit-status o ≡ 0 → o ≡ success
zero⇒success o = exit-status-injective o success

-- A diagnostic is reported by its kind. Exhausting a budget is not a verdict
-- about the source, so it never shares a status with a semantic error.
data Kind : Set where
  lexical syntactic typing budget : Kind

report : Kind → Outcome
report lexical = rejected
report syntactic = rejected
report typing = rejected
report budget = resource

report-resource : ∀ k → exit-status (report k) ≡ 3 → k ≡ budget
report-resource lexical ()
report-resource syntactic ()
report-resource typing ()
report-resource budget p = refl

-- The dump entrypoint admits exactly one input. A rejected lossless parse may
-- expose its retained bytes; checked HIR is published only after acceptance.
one-input : List ℕ → Maybe ℕ
one-input (p ∷ []) = just p
one-input _ = nothing

dump-input : ∀ ps p → one-input ps ≡ just p → ps ≡ p ∷ []
dump-input [] p ()
dump-input (p ∷ []) .p refl = refl
dump-input (q ∷ r ∷ ps) p ()

data Stage : Set where
  lossless hir : Stage

published : Stage → Outcome → Bool
published lossless rejected = true
published _ success = true
published _ _ = false

hir-published : ∀ o → published hir o ≡ true → o ≡ success
hir-published success _ = refl
hir-published rejected ()
hir-published usage ()
hir-published resource ()
hir-published io ()
hir-published internal ()

resource-unpublished : ∀ stage → published stage resource ≡ false
resource-unpublished lossless = refl
resource-unpublished hir = refl

------------------------------------------------------------------------
-- Every argument vector is a usage error or a request for at least one file

data Arg : Set where
  file : ℕ → Arg  -- a path, or `-` for standard input
  option : Arg    -- a recognised option with a well-formed value
  junk : Arg      -- an unknown option, or a missing or negative value

data Parsed : Set where
  refused : Parsed
  request : (first : ℕ) (rest : List ℕ) → Parsed

infixl 5 _⟫_

-- xs ⟫ ys puts xs, reversed, in front of ys.
_⟫_ : List ℕ → List ℕ → List ℕ
[] ⟫ ys = ys
(x ∷ xs) ⟫ ys = xs ⟫ (x ∷ ys)

admit : List ℕ → Parsed
admit [] = refused  -- expected at least one file
admit (p ∷ ps) = request p ps

-- Files are pushed newest first while the arguments are read, and reversed at
-- the end. Being a function, the parser answers every argument vector.
parse : List Arg → (seen : List ℕ) → Parsed
parse [] seen = admit (seen ⟫ [])
parse (file p ∷ as) seen = parse as (p ∷ seen)
parse (option ∷ as) seen = parse as seen
parse (junk ∷ as) seen = refused

-- The files named on the command line, in the order they were named.
files : List Arg → List ℕ
files [] = []
files (file p ∷ as) = p ∷ files as
files (option ∷ as) = files as
files (junk ∷ as) = files as

admit-request : ∀ ps f fs → admit ps ≡ request f fs → ps ≡ f ∷ fs
admit-request [] f fs ()
admit-request (p ∷ ps) .p .ps refl = refl

parse-order : ∀ as seen f fs → parse as seen ≡ request f fs →
  seen ⟫ files as ≡ f ∷ fs
parse-order [] seen f fs p = admit-request (seen ⟫ []) f fs p
parse-order (file q ∷ as) seen f fs p = parse-order as (q ∷ seen) f fs p
parse-order (option ∷ as) seen f fs p = parse-order as seen f fs p
parse-order (junk ∷ as) seen f fs ()

-- A request holds exactly the named files, in command-line order, and there
-- is at least one of them.
parse-files : ∀ as f fs → parse as [] ≡ request f fs → files as ≡ f ∷ fs
parse-files as f fs p = parse-order as [] f fs p

------------------------------------------------------------------------
-- Success means that every named file succeeded

infixr 5 _▷_

-- Files are processed in order and the first failure ends the run.
_▷_ : Outcome → Outcome → Outcome
success ▷ o = o
rejected ▷ o = rejected
usage ▷ o = usage
resource ▷ o = resource
io ▷ o = io
internal ▷ o = internal

-- `w` is the outcome of processing one file.
process : (ℕ → Outcome) → List ℕ → Outcome
process w [] = success
process w (p ∷ ps) = w p ▷ process w ps

main : (ℕ → Outcome) → List Arg → Outcome
main w as with parse as []
... | refused = usage
... | request f fs = process w (f ∷ fs)

infixr 2 _×_
infixr 5 _∷_

_×_ : Set → Set → Set
A × B = Σ A (λ _ → B)

data All (P : ℕ → Set) : List ℕ → Set where
  [] : All P []
  _∷_ : ∀ {x xs} → P x → All P xs → All P (x ∷ xs)

▷-success : ∀ a b → a ▷ b ≡ success → (a ≡ success) × (b ≡ success)
▷-success success b p = refl , p
▷-success rejected b ()
▷-success usage b ()
▷-success resource b ()
▷-success io b ()
▷-success internal b ()

process-success : ∀ w ps → process w ps ≡ success → All (λ p → w p ≡ success) ps
process-success w [] q = []
process-success w (p ∷ ps) q with ▷-success (w p) (process w ps) q
... | a , b = a ∷ process-success w ps b

-- Exit status zero means that every named file was accepted …
main-success : ∀ w as → exit-status (main w as) ≡ 0 →
  All (λ p → w p ≡ success) (files as)
main-success w as z with parse as [] in eq
main-success w as () | refused
main-success w as z | request f fs rewrite parse-files as f fs eq =
  process-success w (f ∷ fs) (zero⇒success (process w (f ∷ fs)) z)

-- … and naming no file is a usage error: nothing succeeds vacuously.
main-nothing : ∀ w as → files as ≡ [] → main w as ≡ usage
main-nothing w as none with parse as [] in eq
... | refused = refl
... | request f fs with trans (sym none) (parse-files as f fs eq)
... | ()

------------------------------------------------------------------------
-- Serial checks carry the remaining allowance from one file to the next.

record Resources : Set where
  constructor resources
  field
    bytes steps : ℕ

spend : (available needed : ℕ) → Maybe ℕ
spend available zero = just available
spend zero (suc needed) = nothing
spend (suc available) (suc needed) = spend available needed

charge : (available needed : Resources) → Maybe Resources
charge (resources bytes steps) (resources used work) with spend bytes used | spend steps work
... | just remainingBytes | just remainingSteps = just (resources remainingBytes remainingSteps)
... | _ | _ = nothing

charge-files : (ℕ → Resources) → Resources → List ℕ → Maybe Resources
charge-files cost available [] = just available
charge-files cost available (input ∷ inputs) with charge available (cost input)
... | nothing = nothing
... | just remaining = charge-files cost remaining inputs

-- Replaying exact charges preserves both exhaustion and the remaining allowance.
same-batch-charge : ∀ fresh cached available inputs →
  (∀ input → fresh input ≡ cached input) →
  charge-files fresh available inputs ≡ charge-files cached available inputs
same-batch-charge fresh cached available [] same = refl
same-batch-charge fresh cached available (input ∷ inputs) same
  rewrite same input with charge available (cached input)
... | nothing = refl
... | just remaining = same-batch-charge fresh cached remaining inputs same

-- Arguments are modelled as classified words and each file by its outcome
-- and resource charge. The executable cases check option parsing and compare
-- the actual verdicts and charges of cold and cached checks.

------------------------------------------------------------------------
-- A completed executable is published into an empty destination.

record Destination : Set where
  constructor destination
  field
    executable : Maybe ℕ
    result : Outcome

-- The destination is observed by the atomic link operation. A candidate
-- represents an executable ready for publication on the destination volume.
publish : (current candidate : Maybe ℕ) → Destination
publish (just current) _ = destination (just current) io
publish nothing nothing = destination nothing io
publish nothing (just artifact) = destination (just artifact) success

failed-link-leaves-empty : publish nothing nothing ≡ destination nothing io
failed-link-leaves-empty = refl

completed-link-publishes : ∀ artifact →
  publish nothing (just artifact) ≡ destination (just artifact) success
completed-link-publishes artifact = refl

preserves-existing : ∀ current candidate →
  publish (just current) candidate ≡ destination (just current) io
preserves-existing current candidate = refl

first-publication-wins : ∀ first later →
  publish (Destination.executable (publish nothing (just first))) (just later)
    ≡ destination (just first) io
first-publication-wins first later = refl
