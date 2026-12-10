# Schedule builds and tests together

Submit `@all` and forced `@runtest` to one Dune build. Each suite can start
when its own executable and inputs are ready. Dune owns the worker budget
and native build dependencies, including the shared Cranelift build.

Put verifier behavior in the same graph. Its discovery test uses two
colocated specification stubs in an isolated directory. This exercises
the processor and development roots without launching a mock oracle for
every specification in the checkout. Dependency tests use isolated stubs
for owned libraries as well. Preserve the OxCaml check, Rust formatting,
license audit, full build, forced tests, and complete raw logs.

Three warm runs of `./x --system --output compact --color never test` on the
same Apple M5 Pro checkout used the pinned compiler and a populated build
cache. Both variants reported 680 named cases. The process wall times in
seconds were 4.86, 5.43, and 4.35 before, and 3.01, 3.00, and 3.10 after.
The median fell from 4.86 to 3.01 seconds. The runs do not measure toolchain
installation or a cold build.
