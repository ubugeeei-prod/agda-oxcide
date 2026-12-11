# Make the native link flow explicit

The executable entry point names each operation in the native link flow.
`link` owns the staging directory and cleanup, writes the entry wrapper and
object, waits for the host linker, and publishes the program only after the
linker succeeds. The linker helper handles process status and the publication
still uses an atomic hard link to the requested path.

The CLI suite covers scalar output, cleanup, and concurrent attempts to publish
to one destination. A before-and-after comparison also matched stdout, stderr,
and exit status for successful linking, host object output, a missing compiler,
and a compiler that exits with status 17. The existing local Agda specification
continues to model the publication decision.
