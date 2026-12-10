# 0268 Recover indexed constructor arguments

An equation of the form `f ?x = c (f y)` can contain enough information to
rebuild `?x` using one of its datatype's constructors. Consider this after
ordinary equations settle, when the recursive call on the right is rigid
and the call on the left is blocked on a final typed argument.

Reuse known arguments of the recursive call as constructor fields. Compare
each field's type against the specialized telescope and check the resulting
indexed type against the original obligation. Re-evaluate the left call with
the candidate and require conversion to the right. Assign through the
scoped solver only if exactly one constructor passes all these checks.

Borrow the recovery function in the existing postponed equation traversal.
The function captures the elaboration state in stack storage and does not
survive the check. The colocated Agda proof exercises `rank` over `Index`, and
an executable case checks an ambiguous pair of constructors.

[Corpus and timing results](../bench/history/2026_12_11_recursive_constructor/README.md)
