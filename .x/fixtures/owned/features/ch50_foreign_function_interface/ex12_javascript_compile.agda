-- feature: foreign-function-interface/javascript
-- expect: accept
-- note: adapted from the Agda user manual (foreign-function-interface), MIT license
module ch50_foreign_function_interface.ex12_javascript_compile where

-- The JavaScript backend reads `COMPILE JS` pragmas for postulates,
-- constructors, and datatypes. A datatype's code dispatches on a table
-- of constructor cases.

open import Agda.Primitive

data List {a : Level} (A : Set a) : Set a where
  []  : List A
  _∷_ : A → List A → List A

{-# COMPILE JS List = function(x, v) {
    if (x.length < 1) { return v["[]"](); }
    else { return v["_∷_"](x[0], x.slice(1)); }
  } #-}
{-# COMPILE JS []  = Array() #-}
{-# COMPILE JS _∷_ = function(x) { return function(y) { return Array(x).concat(y); }; } #-}
