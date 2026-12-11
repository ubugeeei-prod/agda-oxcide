-- feature: lambda_abstraction/lambda expressions
-- expect: reject
-- agda-error: Unsolved metas at the following locations:
module ch04_lambda_abstraction.ex03_reject_uninferable_binder where

-- With neither a signature nor an annotation, nothing determines the type
-- of the bound variable.

mystery = λ x → x
