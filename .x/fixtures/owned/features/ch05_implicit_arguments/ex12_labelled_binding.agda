-- feature: implicit_arguments/named arguments
-- expect: accept
-- note: adapted from the Agda user manual (implicit-arguments.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch05_implicit_arguments.ex12_labelled_binding where

-- `{A = X : Set}` separates the label `A`, used to give the argument by
-- name, from the variable `X` bound in the rest of the type.

id : {A = X : Set} → X → X
id x = x

use-id : (Y : Set) → Y → Y
use-id Y = id {A = Y}

const : {A = X : Set} {B = Y : Set} → X → Y → X
const x y = x
