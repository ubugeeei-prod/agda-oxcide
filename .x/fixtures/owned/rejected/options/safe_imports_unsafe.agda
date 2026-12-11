-- Pinned Agda 2.8.0 rejects this module with [CoInfectiveImport].

{-# OPTIONS --safe #-}

-- The imported module postulates an inhabitant of the empty type. A --safe
-- module may import only modules that are --safe themselves.
module safe_imports_unsafe where

open import imported.postulated_absurdity

data Empty : Set where

laundered : Empty
laundered = absurd Empty
