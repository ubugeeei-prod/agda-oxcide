# Infer anonymous top-level module names from file names

Agda 2.8.0 uses the file's basename without its extension when the
top-level module header is omitted or written as `module _ where`. The
basename must parse as one name component. An inferred name is
unqualified, so a file imported as `Nested.Leaf` needs an explicit
`module Nested.Leaf where` header.

Use the same name in elaboration, checked import lookup, and the native
`main` lookup. Validate the inferred name for `.agda` source paths.
The HIR dump's escaping tests use virtual paths to exercise arbitrary
names independently of source file name validation.

The upstream inventory adds 18 accepted and 33 rejected files with
anonymous top-level modules. The accepted cases include parameterized
modules, copy and import scope, pattern synonyms, and fixity. Rejection
assertions cover the inferred filename rule itself and errors reached
after resolving the module name. Each assertion checks the first
diagnostic and its position in agx. The pinned oracle confirms the
upstream error class. The CLI also tests a flat import of an anonymous
module, a qualified import that requires a named header, and execution
of `main` under an inferred name.
