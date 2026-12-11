-- feature: pattern_synonyms/definition
-- expect: reject
-- agda-error: Not a valid pattern: λ x → x
module ch17_patternsynonyms.ex06_reject_lambda_body where

-- The right-hand side must be a pattern; a lambda is only an expression.

pattern p = λ x → x
