# Process execution

`Exec.run` starts a program from an argument vector. It accepts optional
standard input and an explicit environment and returns the exit status,
standard output, and standard error. The default deadline is 30 seconds.
The default capture limit is 16 MiB per stream.

Supply `on_output` to receive chunks while the process runs. The result
includes both complete streams within the capture limit. The direct child
is reaped on completion, timeout, capture failure, and callback failure.

`Exec.environment_with` derives a child's environment from the current one,
setting or removing named variables.

`Exec.absolute` fixes a relative path, such as an executable to run from
another directory. `Exec.in_directory` runs a callback in another working directory and restores
the previous one afterwards.

`Exec.with_directory` owns a private scratch directory for the duration of
a callback. Cleanup also runs when the callback raises and removes symbolic
links without following their targets.

The library uses the bundled Unix library. Its [Agda model](exec.agda)
specifies capture and lifecycle properties beside the native
[conformance tests](exec_test.ml).
