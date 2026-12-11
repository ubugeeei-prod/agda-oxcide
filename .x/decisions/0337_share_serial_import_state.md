# Share checked imports within a serial batch

`agx check --jobs 1` can encounter the same checked import in many roots.
Encoding the whole checker state can overwhelm the cost of checking a small
root. A serial batch can keep the checked graph in memory and share it with
each root while giving that root its own writable state.

The elaborator publishes immutable case tables with OxCaml `iarray`. Terms,
values, case trees, and scope maps can then be shared. Each restoration gets
fresh global and metavariable entries, nested writable definition metadata,
and elaboration indexes. Generalizable telescopes may be shared once every
element has been evaluated. The root's import view starts empty and is rebuilt
through the same import declarations as a fresh check.

A serial batch can remember eight leading imports. A checkpoint can retain
structural state after at most 65,536 charged steps and 4,096 global and meta
entries combined. One of the eight may use the larger limits of 524,288 steps
and 65,536 entries. The import recorder also limits dependency inputs to 256
loads and 1 MiB of source bytes. Checkpoints outside the structural limits can
use the existing 2 MiB encoding. Parallel workers continue to use that
encoding to transfer snapshots across domains.

Every reuse validates import paths and bytes and debits the original checked
work. If validation or restoration fails, or the restored check fails, the
checker rewinds the speculative I/O budget and checks from scratch. The
checkpoint is published only at a completed import boundary with no open
evaluation, deferred conversions, or root declarations.

`term.agda` proves branch lookup after publication and preservation of a
shared payload under a private entry update in the pure model. Executable
cases cover the mutable stores, fuel debit, and dependency changes.
