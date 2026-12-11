-- feature: postulates/general form
-- expect: accept
module ch12_postulates.ex05_hidden_and_instances_inside_block where

-- Postulate blocks can contain `instance` and `private` declarations.

record Default (A : Set) : Set where
  field value : A
open Default {{...}}

postulate
  Thing : Set
  instance
    default-thing : Default Thing
  private
    secret : Thing

some-thing : Thing
some-thing = value
