# 0116: read Cargo metadata from stdout alone

The native license check passed with a warm local registry but failed on both
Linux CI architectures. The general command logger merged stdout and stderr;
Cargo's cold-cache download progress therefore appeared before the JSON.

Use the owned subprocess capture for machine-readable commands. Parse stdout
only, retain stdout and stderr in separate evidence files, and reject failed
commands before parsing. Keep the capture bounded and allow time for a cold
registry download. Do not rely on quiet flags to turn stderr into a data stream.

A subprocess regression test emits valid metadata alongside download progress
and confirms that validation reaches the metadata's semantic checks. Another
case fails the process and verifies that its diagnostic survives. The complete
native checks and both Linux CI architectures remain required after the fix.
