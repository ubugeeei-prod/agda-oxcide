# Keep the first development entrypoint in Git

A generated, ignored native symlink did not satisfy the owner's expectation of
finding `./x` on GitHub and invoking it from a fresh checkout. Track a small POSIX
bootstrap file alongside the requested PowerShell entrypoint. Prefer the compiled
native task executable; otherwise bootstrap with Nix, OCaml, or an available opam
environment. Forward argument arrays directly and preserve the child's exit code.

This narrows the earlier preference to avoid shell: platform startup selection
is the exception, matching `x.ps1`. Build, test, verification, setup, and benchmark
task logic remain in OxCaml. No task-runner dependency is introduced. Remove native
symlink installation from setup so it never overwrites the tracked entrypoint.
