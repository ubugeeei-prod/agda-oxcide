# Bypass stale task executables

The platform entrypoints prefer the native task executable from a local
Dune build. After an update to `.x/x.ml`, the cached executable can predate
new task commands. Compare the task source timestamp with the executable
before reusing it. Keep the existing bootstrap search order for a stale
or missing executable.

The POSIX integration case uses a deliberately old task binary and
observes argument forwarding to the fallback. Updating that binary's
timestamp restores the native path.
