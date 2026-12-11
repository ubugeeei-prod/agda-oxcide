-- feature: core_language/grammar
-- expect: reject
-- agda-error: Set₁ != Set
module ch02_core_language.ex13_reject_set_inside_set where

-- `Set` is not a member of itself: it lives in `Set₁`.

paradox : Set
paradox = Set
