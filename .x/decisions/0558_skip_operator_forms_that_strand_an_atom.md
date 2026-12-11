# Skip operator forms that leave an atom behind

`Data.List.Kleene` exports a postfix `_+` (`infixl 4`). A module that opens it
together with a semiring's infix `_+_` writes `x + y`. agx tried `_+` first,
built `x +`, and stopped with `y` left over. It then reported "could not
parse this operator application". Pinned Agda 2.8.0 accepts the expression,
because its operator parser keeps every parse, and `(x +) y` is not one:
an operator application cannot be the head of an application without
parentheses.

`Mixfix.resolve_plain` uses ordered choice. When an attempt in `continue`
succeeds, the rest of the attempts are not tried. Only `application`
consumes an atom, and it runs only after an atom or a closed operator.
Every caller of `continue` expects a name part or the end of the input next.
So an attempt that stops in front of an atom can never complete, and no
caller can complete it. `continue` now treats such an attempt as a failure
and tries the next candidate. When every candidate fails, `continue` returns
the operand alone, as it did before. A sequence with only the postfix
operator in scope still fails, and the reported position points past the
stranded atom.

This only removes attempts that could never be completed. Where no attempt
strands an atom, the parser makes the same choices as before. Where an
outer alternative used to recover from a stranded attempt, the inner
alternative is now found first. Both are then complete parses, which
upstream reports as ambiguous. agx's ordered choice did not detect that
ambiguity before this change either, and that remains an open question.

Evidence: `x + y` resolves as `_+_` and `x +` as `_+`, with both operators in
scope. `x + * y` keeps the postfix form under a looser `_*_`. With only `_+`
in scope, `x + y` is an error at the stranded atom. The `mixfix` test covers
these four cases. Agda 2.8.0 accepts a file that uses both `x + y` and `X +`.
`Data.Record`, which needs the postfix constructor `_,` next to `_,_`, now
checks, and so does line 278 of `Tactic.RingSolver.Core.Polynomial.Base`.
