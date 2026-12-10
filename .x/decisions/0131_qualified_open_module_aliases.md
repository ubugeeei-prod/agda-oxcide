# Preserve qualified access through opened aliases

`open module N = M args directive` names the full application under `N` and
opens the names selected by the directive. Apply the arguments once. Use the
same resulting entities for qualified and unqualified access. A plain
`module N = M args directive` keeps its existing filtered scope.

Apply renaming and selection to the opened names after specialization. A
public opening of an unapplied module still marks its re-exported names as
foreign. Keep that annotation on the names that are opened.

The colocated specification checks a qualified member left out of a public
opening and the equality between an original qualified member and its
renamed unqualified entry. Native cases also cover private aliases and
reject a rename under the qualifier.

Six more standard library modules check after this change, including
`Function.Consequences.Setoid`. The five-fixture comparison retains every
module accepted before this change.
