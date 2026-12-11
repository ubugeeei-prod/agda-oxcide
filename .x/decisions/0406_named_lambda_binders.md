# Bind hidden lambda arguments by name

agda-categories gives a field by naming the hidden argument it binds:

```agda
{ ! = λ {A = X} → …
eᵢ.unique λ {A = p} → …
```

Upstream Agda checks `λ {A = X} → e` against the hidden argument whose
binder is named `A`. Hidden arguments before it receive implicit lambdas,
and the parameter `X` names the argument in the body. A name that matches
no hidden argument is an error. The binder takes a name or a wildcard;
upstream refuses a pattern after the equals sign.

The lambda grammar now reads `{A = X}` alone in its braces as a binding of
`X` that keeps a `Named` node for the argument name. The checker binds it
only to a hidden domain of that name and otherwise inserts the implicit
lambda it already inserts for a hidden domain that the lambda does not
write. When the type is still a metavariable, the binder is refused
rather than given a guessed name. Typed groups, quantifiers, and
patterns are unchanged.

Parser cases keep the argument and binder names, a wildcard binder, and
refuse a pattern or two names. Expression cases bind the second of two
hidden arguments and two named binders in a row, and reject an unknown
name, which upstream also rejects. The colocated safe Agda example checks
with upstream Agda and agx. Both lifted algebra functors and the Fubini
module of agda-categories now stop at later typing diagnostics or an
unsupported option.
