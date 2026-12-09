# Agda source cases

A test helper for the processor: an Agda source either checks or is rejected
for a stated reason. `accepts` fails the test when the source is rejected;
`rejects` fails it when the source checks, and also when it is rejected with a
message that does not contain the expected fragment, so a case cannot pass for
the wrong reason.

Sources run through the real pipeline (`Check.run`). Unless `bare` is given, a
source follows a module header and a small prelude with ℕ, `Bool`, `_≡_`,
`List`, and an empty type. Extra modules can be supplied by name for imports.

This is development support. Production libraries do not depend on it.
