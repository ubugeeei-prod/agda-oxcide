# Keep qualified imports separate from a module's exports

Importing `Ns.Parent.Child` and then opening `Ns.Parent` used to discard
the earlier import. This blocked `Codata.Musical.Colist` at the alias
`All-injective`. The opposite order also hid an ambiguity when the parent
defined its own module named `Child`.

Keep the module at each import prefix alongside its independently imported
branches. Qualified lookup sees both. Opening and copying see the original
module, including real nested modules. A prefix with no module cannot be
opened or copied. Binding a shorter path rebuilds its immediate children
from the retained imports. Lexical scope restoration now restores this
information as well, without a separate list of paths for the whole file.

Agda 2.8.0 and the new checker agree on qualified use after opening the
parent, rejection of an unqualified or copied imported child, rejection of
a bare prefix, and ambiguity of the module alias in both import orders.
A real nested module remains accessible in a copy of the parent. The
source tests in `imports_test.ml` exercise these distinctions.
