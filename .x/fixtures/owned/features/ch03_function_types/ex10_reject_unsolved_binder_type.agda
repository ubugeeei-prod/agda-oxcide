-- feature: function_types/notational conventions
-- expect: reject
-- agda-error: Unsolved metas at the following locations:
module ch03_function_types.ex10_reject_unsolved_binder_type where

-- An omitted binder type must be determined by its uses. Nothing fixes
-- the type of `x` here.

floating : Set₁
floating = ∀ x → Set
