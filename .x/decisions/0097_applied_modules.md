# 0097: Applying a module to arguments

[Decision 0203](0203_module_reexport_parameters.md) extends this design to
re-exports from unapplied modules.

## Decision

`open M e₁ … eₙ` and `module N = M e₁ … eₙ` apply a module to arguments. For
every definition of the module that takes the module's parameters, a new
definition is made: the old one applied to the arguments. The arguments are
elaborated once, against the parameters as one of those definitions declares
them, with metavariables for hidden parameters. A directive on the
application is applied first, so that only the names it keeps are copied.
With fewer arguments than parameters the new definitions take the rest.

A record's module takes the record's parameters, hidden, and a value of the
record, so `open R r` names the fields and the later declarations of `r`.

To know which arguments are the module's, a name carries how many arguments
it takes for the modules it is seen through: leaving a module adds the
module's parameters to the count of each name declared in it. Constructors,
pattern synonyms, and names that the module only passes on are not
definitions over its parameters and stay as they are. Names passed on from
a module that was opened without its parameters, inside a module with
parameters, are marked; a module that holds such a name cannot be applied.

Not implemented: applying a module none of whose own definitions takes its
parameters.

`module N Δ = M e` gives the new module parameters of its own. They are
bound first, the arguments may mention them, and the new definitions are
made over them, so what `N` holds takes them as a module's parameters.

A file with parameters can be given them where it is imported:
`open import M e` opens the file applied to `e`, and `import M e as N` names
it. Such an import does not bind the file's own name, and one that neither
opens nor names the result is refused, as upstream has it.

## Rationale

The algebraic hierarchy of the standard library is built from records that
open the module of one of their fields: `open RawSetoid rawSetoid public
using (_≉_)`. After decision 0096 that stood before 493 modules of the
fixture.

Making definitions, not keeping the arguments beside each name, lets an
applied module be exported: inside a record the copies are closed over the
record's value and become declarations of the record like any other, which
is what `public` asks for. The cost is one definition for each name kept,
at each application.

A count alone cannot tell the parameters of the module that is applied from
those of another module whose names it passes on, hence the mark. Refusing
such a module rejects a program that upstream accepts; applying the
arguments to a name they do not belong to would accept or misread one.

## Evidence

Named cases in `applied_modules_test`: a record opened for a value, with a
directive, in `where` and `let`; a module applied to all and to some of its
parameters, too many arguments, and an argument of the wrong type; and an
applied module opened publicly inside a record, including a record built
from the fields of another. Upstream Agda 2.8.0 agrees on seven sources.

`applied_modules.agda` applies modules itself and proves that the new names
are the old definitions at the arguments, for a module with parameters and
for a record's module, and that leaving a module and applying it to all of
its parameters restores the count.

## Open questions

- A module's own parameter count is read from its definitions. A module
  whose direct definitions all come from anonymous modules with further
  parameters would be given more arguments than upstream allows.
- Every application copies. The hierarchy opens modules of hundreds of
  names many levels deep; the cost has not been measured.
