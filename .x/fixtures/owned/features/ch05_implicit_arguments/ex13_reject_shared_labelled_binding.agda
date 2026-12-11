-- feature: implicit_arguments/named arguments
-- expect: reject
-- agda-error: [ParseError]
module ch05_implicit_arguments.ex13_reject_shared_labelled_binding where

-- Labelled bindings must appear by themselves: two of them cannot share
-- one type annotation.

const : {A = X B = Y : Set} → X → Y → X
const x y = x
