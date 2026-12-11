{-# OPTIONS --sized-types #-}
-- feature: built_ins/sized_types
-- expect: accept
-- note: adapted from the Agda user manual (built-ins), MIT license
module ch19_built_ins.ex35_sized_type_builtins where

-- The size built-ins differ from other built-ins: the pragma itself
-- defines the name, so no declaration precedes it.

{-# BUILTIN SIZEUNIV SizeUniv #-}  --  SizeUniv : SizeUniv
{-# BUILTIN SIZE     Size     #-}  --  Size     : SizeUniv
{-# BUILTIN SIZELT   Size<_   #-}  --  Size<_   : ..Size → SizeUniv
{-# BUILTIN SIZESUC  ↑_       #-}  --  ↑_       : Size → Size
{-# BUILTIN SIZEINF  ∞        #-}  --  ∞        : Size
{-# BUILTIN SIZEMAX  _⊔ˢ_     #-}  --  _⊔ˢ_     : Size → Size → Size

data Nat : Size → Set where
  zero : ∀ {i} → Nat (↑ i)
  suc  : ∀ {i} → Nat i → Nat (↑ i)

shrink : ∀ {i} → Nat i → Nat ∞
shrink zero    = zero
shrink (suc n) = suc (shrink n)

joined : Size → Size → Size
joined i j = i ⊔ˢ j
