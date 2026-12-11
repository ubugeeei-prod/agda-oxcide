# Chapter 16: Syntactic sugar

Cases for the [syntactic sugar](../../../git/agda/doc/user-manual/language/syntactic-sugar.lagda.rst)
page of the Agda user manual, in the page's section order: hidden argument
puns, do-notation, and idiom brackets. Each case states its expected Agda
2.8.0 outcome in its header. The cases bind `_>>=_`, `pure`, and friends as
plain definitions, since both notations desugar to whatever is in scope.

| Case | Expect | agx | Shows |
| --- | --- | --- | --- |
| `ex01_hidden_argument_puns` | accept | reject: `--hidden-argument-puns` unsupported | `{n}` means `{n = n}`. |
| `ex02_parenthesised_hidden_is_positional` | accept | reject: option unsupported | `{(n)}` is not a pun. |
| `ex03_reject_pun_on_constructorname` | reject | reject, for a different reason (option unsupported) | A pun cannot name a constructor. |
| `ex04_doblock` | accept | accept | Binds desugar to the `_>>=_` in scope. |
| `ex05_ascii_arrows_and_then` | accept | accept | `<-` binds and non-binding statements via `_>>_`. |
| `ex06_doblock_without_binds` | accept | reject: untyped `let` function | `do` with only `let` needs no monad. |
| `ex07_patternbind_alternatives` | accept | accept | Pattern binds with `where` alternatives. |
| `ex08_reject_partial_patternbind` | reject | reject, for a different reason (pattern binds unsupported) | A non-exhaustive bind without `where`. |
| `ex09_absurd_bind` | accept | reject: absurd bind unsupported | `() ← m` ends a block. |
| `ex10_reject_missing_bind_operator` | reject | reject | A bind needs `_>>=_` in scope. |
| `ex11_reject_trailing_bind` | reject | reject | A block cannot end with a bind. |
| `ex12_idiom_brackets` | accept | accept | `(| f a b c |)` with `pure` and `_<*>_`. |
| `ex13_unicode_idiom_brackets` | accept | accept | `⦇ … ⦈` with operator applications. |
| `ex14_idiom_alternatives` | accept | reject: `|` alternatives unsupported | Alternatives joined by `_<|>_`. |
| `ex15_empty_idiom` | accept | reject: `(|)` unsupported | `(|)` and `⦇⦈` expand to `empty`. |
| `ex16_reject_empty_idiom_without_empty` | reject | reject, for a different reason (`(|)` unsupported) | `(|)` needs `empty`. |
| `ex17_reject_idiom_implicit_application` | reject | reject | No implicit arguments at the top of an idiom. |
| `ex18_idiom_parenthesised_implicit` | accept | accept | A parenthesised head may take implicit arguments. |
| `ex19_reject_idiom_section` | reject | reject, for a different reason (type mismatch) | No naked sections inside idiom brackets. |

Not covered: the manual's full type checker for the simply typed λ-calculus;
`ex07` covers its pattern binds with `where` alternatives.
