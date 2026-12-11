# Honor hidden modules beside a using list

`Data.Rational.Unnormalised.Base` imports
`open import Data.Integer.Base as ℤ using (ℤ; …) hiding (module ℤ)` and
then opens `ℤ`. A used name takes the module of the same name along, here
the datatype module of `ℤ`. agx built a `using` selection without
consulting `hiding`, so the datatype module `ℤ` stayed in scope beside
the alias `ℤ`, and `open ℤ public using (pos)` opened the datatype module
and reported "the module does not export pos". This blocked 10 rational
modules.

A name in `hiding`, written `module x` or not, now also keeps the module
`x` from coming along with a used or renamed name. Pinned Agda 2.8.0
accepts the reduced form and rejects using the record module after it is
hidden; the import tests pin both.

Without `hiding (module ℤ)`, Agda reports the alias and the datatype
module as an ambiguous module name. agx still resolves `ℤ` to the
datatype module there and rejects the opening with a different message.
That divergence remains open.
