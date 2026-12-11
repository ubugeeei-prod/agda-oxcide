-- feature: irrelevance/irrelevant_declarations
-- expect: reject
-- agda-error: [DefinitionIsIrrelevant]
-- note: An irrelevant postulate can assume anything, so it must never be
-- note: used relevantly; otherwise it would prove ⊥.
module ch34_irrelevance.ex11_irrelevant_definition_used where

data ⊥ : Set where

postulate
  .assume-false : (A : Set) → A

absurd : ⊥
absurd = assume-false ⊥
