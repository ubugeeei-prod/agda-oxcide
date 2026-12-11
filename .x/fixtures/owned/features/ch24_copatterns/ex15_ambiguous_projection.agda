-- feature: copatterns/scope
-- expect: reject
-- agda-error: [AmbiguousOverloadedProjection]
-- Opening a record value next to the opened record module overloads each
-- field name; an application to a non-record argument is then ambiguous.
module ch24_copatterns.ex15_ambiguous_projection where

record Enumeration (A : Set) : Set where
  field
    start    : A
    backward : A → A

open Enumeration

backward-2 : {A : Set} → Enumeration A → A → A
backward-2 e a = backward (backward a)
  where open Enumeration e
