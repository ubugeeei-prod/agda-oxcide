-- feature: sort_system/sort_metavariables
-- expect: reject
-- agda-error: [UnsolvedMetaVariables]
-- Without an annotation, the sort of `A` in `∀ {A} → A → A` stays an
-- unsolved sort metavariable.
module ch29_sort_system.ex15_unknown_sort where

id : ∀ {A} → A → A
id x = x
