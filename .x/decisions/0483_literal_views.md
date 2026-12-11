# Literals resolve in the module's own view

A builtin binding such as `NATURAL`, or a literal converter such as
`FROMNAT`, decides what a literal means. Agda lets two modules that do
not import each other bind the same builtin to different definitions, and
agx checks both in one session ([0457](0457_builtin_bindings.md)). At
this commit `Interface.agree` notes that "the kernel folds literals by the
session's bindings", so a literal can be read under a binding that its
module never brought. A lane is changing the kernel to fold literals by
the module's own view. This record states the rule that change must meet.

Module `LiteralViews` of
[`interface.agda`](../../agda-oxcide/semantics/elab/interface.agda) models
a builtin and a definition as numbers, and an interface as the events its
check recorded: a binding, or an imported interface with its own events.
`bring` applies events to a view, newest first, as `Interface.apply` does.
`admit` refuses a binding when the view already binds the builtin, as
`bind_builtin` does, and refuses an import when `conflicts` finds one of
its bindings bound otherwise in the view, as `Interface.conflict` does. It
proves:

- `admit-view`: an admitted module's view is the one its own events bring.
  It does not depend on any other module of the session.
- `admit-agree` and `admitted-agree`: if every imported interface was
  itself admitted, the admitted view binds each builtin to at most one
  definition.
- `imports-agree`: every builtin that an imported module resolved, the
  importing module resolves to the same definition. A value checked under
  one binding is never used under another.
- Evaluated examples: two modules binding builtin 0 to 1 and to 2 are each
  admitted. The view combining both, as a session holds it, answers 2 in
  the module that bound 1. A module importing both is refused.

So resolving a literal through the module's own view is coherent with
everything it imports, and resolving it through the session's view is not.

The model omits the `brought` set that skips an interface met twice, the
reuse flag (covered by the reuse section of the same file), instances, and
the kernel's folding of literals. Builtins and literal converters are both
numbered builtins. This is a specification proof about the model, not a
proof about `interface.ml` or the kernel. No conformance test ties it to
the code yet. One belongs with the kernel change.
