# 0088: A hole between two parts may be left open

## Decision

A token `p_q`, where `q` follows `p` among the parts of an operator, is those
two parts written with the hole between them left open: `[ f ,_]` is
`λ x → [ f , x ]`. The mixfix library takes such a token as `Joined` and
answers with a section `Within` the hole's index; the elaborator makes the
function, with the token itself as the name of the missing operand, as it
does for `_∙ e`.

The library reads the token as three: the first part, the token's own atom
standing in the hole, and the second part. It resolves that sequence as
usual, turns the operator that holds a marked atom as an argument into the
section, and reports a failure at the position of the token as it was given.

A token with more than one hole inside, such as `a_b_c`, is not read this
way.

## Rationale

`fromInj₁ = [ id ,_]′` in `Data.Sum.Base` stood before 626 modules of the
standard library fixture. Decision 0076 covers a hole left open at either end
of an operator, where the section is the prefix or postfix operator that
remains and precedence matters. A hole between two parts is enclosed by
them: whatever stands there is read as a whole expression and nothing
outside can reach it. So no rule of the grammar changes, and the open hole
can be filled before resolution and found again after it.

## Evidence

A named case in `mixfix_test`: the hole of a closed operator, of an operator
with outer holes, and of one with three parts; such a section as an operand
and inside another; positions of failures; and parts that follow each other
in no operator. A named case in `operators_test` checks the functions by
`refl`, the type of a section, and a variable that has such a name. Upstream
Agda 2.8.0 agrees on the three sources.

`mixfix.agda` proves that expansion adds two tokens for each joined token,
and that every position the expanded tokens remember is a position of the
sequence as it was given.
