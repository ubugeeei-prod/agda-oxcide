-- feature: core_language/grammar
-- expect: accept
module ch02_core_language.ex11_grammar_terms where

-- One example of each term former in the core grammar: variables,
-- lambdas, defined functions, function spaces, data types, constructor
-- applications, and sorts.

data Wrap (A : Set) : Set where
  wrap : A → Wrap A

apply : (A : Set) → (B : Set) → (A → B) → A → B
apply A B f x = f x

example : (A : Set) → A → Wrap A
example = λ A x → apply A (Wrap A) wrap x

sort : Set₁
sort = Set
