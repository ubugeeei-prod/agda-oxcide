{-# OPTIONS --safe --without-K #-}

module json_rpc where

open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Sigma using (Σ; _,_)

-- A transport is one byte stream carrying message after message. Each
-- message is framed by a header that declares the byte length of its body.
-- The header is modelled as one cell holding that length; bodies are bytes.

infixr 2 _×_

_×_ : Set → Set → Set
A × B = Σ A (λ _ → B)

sym : ∀ {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl

trans : ∀ {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl q = q

cong : ∀ {A B : Set} (f : A → B) {x y} → x ≡ y → f x ≡ f y
cong f refl = refl

cong₂ : ∀ {A B C : Set} (f : A → B → C) {x y u v} →
  x ≡ y → u ≡ v → f x u ≡ f y v
cong₂ f refl refl = refl

infixr 5 _++_

_++_ : ∀ {A : Set} → List A → List A → List A
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

length : List ℕ → ℕ
length [] = zero
length (_ ∷ xs) = suc (length xs)

Bytes : Set
Bytes = List ℕ

------------------------------------------------------------------------
-- Taking a body of a declared length

attach : ℕ → Maybe (Bytes × Bytes) → Maybe (Bytes × Bytes)
attach b nothing = nothing
attach b (just (body , rest)) = just (b ∷ body , rest)

-- split n s takes exactly n bytes from s, or fails if s ends first.
split : ℕ → Bytes → Maybe (Bytes × Bytes)
split zero s = just ([] , s)
split (suc n) [] = nothing
split (suc n) (b ∷ s) = attach b (split n s)

-- A body of the declared length is returned whole, whatever follows it.
split-++ : ∀ body rest → split (length body) (body ++ rest) ≡ just (body , rest)
split-++ [] rest = refl
split-++ (b ∷ body) rest = cong (attach b) (split-++ body rest)

-- What split returns has exactly the declared length, and together with
-- the remainder it is the input: no byte is dropped, added, or reordered.
split-exact : ∀ n s {body rest} → split n s ≡ just (body , rest) →
  (length body ≡ n) × (body ++ rest ≡ s)
split-exact zero s refl = refl , refl
split-exact (suc n) (b ∷ s) p with split n s in q
split-exact (suc n) (b ∷ s) refl | just (body , rest) with split-exact n s q
... | exact , whole = cong suc exact , cong (λ xs → b ∷ xs) whole

-- A stream that ends before the declared length is an error, never a short
-- body.
split-short : ∀ s k → split (length s + suc k) s ≡ nothing
split-short [] k = refl
split-short (b ∷ s) k = cong (attach b) (split-short s k)

------------------------------------------------------------------------
-- Reading one frame

frame : Bytes → Bytes
frame body = length body ∷ body

data Reading : Set where
  end : Reading -- the stream ended at a frame boundary
  broken : Reading -- the stream ended inside a frame
  message : (body rest : Bytes) → Reading

deliver : Maybe (Bytes × Bytes) → Reading
deliver nothing = broken
deliver (just (body , rest)) = message body rest

read : Bytes → Reading
read [] = end
read (n ∷ s) = deliver (split n s)

-- Reading what was written returns the body and leaves the next frame.
read-frame : ∀ body rest → read (frame body ++ rest) ≡ message body rest
read-frame body rest = cong deliver (split-++ body rest)

-- A successful read consumed one frame exactly: the stream was that body
-- under its own length, followed by the untouched rest.
read-exact : ∀ s {body rest} → read s ≡ message body rest →
  s ≡ frame body ++ rest
read-exact (n ∷ s) p with split n s in q
read-exact (n ∷ s) refl | just (body , rest) with split-exact n s q
... | exact , whole = cong₂ _∷_ (sym exact) (sym whole)

-- The end of the transport is reported only between frames.
read-end : ∀ s → read s ≡ end → s ≡ []
read-end [] p = refl
read-end (n ∷ s) p with split n s
read-end (n ∷ s) () | nothing
read-end (n ∷ s) () | just (body , rest)

-- A truncated body is reported as broken.
read-truncated : ∀ body k → read (length body + suc k ∷ body) ≡ broken
read-truncated body k = cong deliver (split-short body k)

------------------------------------------------------------------------
-- A stream of frames splits in one way only

encode : List Bytes → Bytes
encode [] = []
encode (body ∷ bodies) = frame body ++ encode bodies

message-injective : ∀ {b c r s} → message b r ≡ message c s → (b ≡ c) × (r ≡ s)
message-injective refl = refl , refl

-- Two sequences of bodies that produce the same bytes are the same
-- sequence: the reader has no choice about where a message ends.
encode-injective : ∀ bs cs → encode bs ≡ encode cs → bs ≡ cs
encode-injective [] [] p = refl
encode-injective (b ∷ bs) (c ∷ cs) p
  with message-injective
    (trans (sym (read-frame b (encode bs)))
      (trans (cong read p) (read-frame c (encode cs))))
... | same , rest = cong₂ _∷_ same (encode-injective bs cs rest)

------------------------------------------------------------------------
-- Envelopes

-- A request carries an identity; a notification does not.
data Envelope : Set where
  request : ℕ → Envelope
  notification : Envelope

reply-id : Envelope → Maybe ℕ
reply-id (request id) = just id
reply-id notification = nothing

-- Only a notification goes unanswered, and a reply names its request.
no-reply⇒notification : ∀ m → reply-id m ≡ nothing → m ≡ notification
no-reply⇒notification notification p = refl

reply-id-injective : ∀ m n {id} →
  reply-id m ≡ just id → reply-id n ≡ just id → m ≡ n
reply-id-injective (request i) (request .i) refl refl = refl

-- The header here is already a number. Parsing the header text (decimal
-- digits, CRLF, field and byte limits, duplicate or missing lengths, the
-- character encoding parameter), channel input and output, and JSON bodies
-- are not modelled. This is not a refinement proof of the OxCaml transport.
