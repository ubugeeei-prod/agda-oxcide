# 0095: Pattern synonyms

## Decision

`pattern name parameters = pattern` declares a synonym. The right side is
resolved to a pattern where the synonym is declared and kept in that form,
with a variable for each parameter; it must be built from constructors,
wildcards, and the parameters, each used once. A parameter in braces is
hidden: where the synonym is used it takes a hidden argument, by position or
by its name, or is left out.

In a pattern the synonym is replaced by its right side with the argument
patterns in place of the parameters; a hidden parameter that was left out
matches anything. In an expression the right side is read as a term:
constructors applied to the arguments, each checked against the type the
constructor gives it, with a hidden parameter that was left out to be
inferred. Checked against a function type, a synonym without all of its
arguments is the function of those that are missing.

## Rationale

`yes` and `no` in `Relation.Nullary.Decidable.Core` and the constructors of
`_<_` in `Data.Nat.Base` are synonyms; together they stood before 366 modules
of the standard library fixture.

Keeping the resolved pattern, not the source text, makes a synonym mean
where it is used what it meant where it was declared: the constructors are
fixed, and a name that is something else at the use changes nothing. It also
keeps the tokens of two files apart. The price is that an argument of an
application may now be something other than syntax of the file being
checked, so an argument can carry the function that checks it.

An argument must be checked inside the right side, not before it: in
`no λ ()` the type of the absurd function is known only from the constructor
it is given to. That rules out reading the synonym as a function applied to
inferred arguments.

## Evidence

Named cases in `synonyms_test`: use as a pattern and as a value, without
parameters, with holes in the name, hidden parameters given and left out,
nested synonyms, too many arguments, a synonym as a function, the errors of
a declaration, and a synonym used in a file where its constructors are not
in scope or mean something else. A case in `parse_test` covers the
parameters. Upstream Agda 2.8.0 agrees on nine sources; it only warns about
a clause that cannot be reached, which is an error here.

`synonyms.agda` proves that a synonym applied to its own parameters is its
right side, that one without parameters is the same everywhere, that
expanding a synonym inside another is one substitution, and, for matching
arguments with parameters, what is missing without arguments, with exactly
the explicit ones, and with one more.

## Open questions

- Without an expected type the type of a synonym is inferred only when the
  constructor at the top of its right side is not overloaded.
- Dot patterns and as-patterns on the right side are refused.
