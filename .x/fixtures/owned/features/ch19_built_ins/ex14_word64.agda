-- feature: built_ins/machine_words
-- expect: accept
-- note: adapted from the Agda user manual (built-ins), MIT license
module ch19_built_ins.ex14_word64 where

-- `WORD64` binds a postulated type of 64-bit words. Conversion to `Nat` is
-- the embedding; conversion from `Nat` reduces modulo 2^64.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality
open import Agda.Builtin.Word
open import Agda.Builtin.Word.Properties

addWord : Word64 → Word64 → Word64
addWord a b = primWord64FromNat (primWord64ToNat a + primWord64ToNat b)

subWord : Word64 → Word64 → Word64
subWord a b = primWord64FromNat ((primWord64ToNat a + 18446744073709551616) - primWord64ToNat b)

wraps : primWord64ToNat (addWord (primWord64FromNat 18446744073709551615) (primWord64FromNat 2)) ≡ 1
wraps = refl

borrows : primWord64ToNat (subWord (primWord64FromNat 0) (primWord64FromNat 1)) ≡ 18446744073709551615
borrows = refl

injective : ∀ a b → primWord64ToNat a ≡ primWord64ToNat b → a ≡ b
injective = primWord64ToNatInjective
