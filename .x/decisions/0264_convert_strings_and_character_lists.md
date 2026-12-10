# 0264 Convert strings and character lists

Validate the List constructors used by the text primitives. Compare their
full dependent types, including level parameters and field visibility,
before installing the kernel reductions. Carry the checked constructor IDs
in the operation.

Convert UTF-8 strings by walking backward across scalar boundaries and
prepending one checked scalar per list constructor. Charge the reduction
budget for the source bytes and retained list cells. Convert in the other
direction with a bounded UTF-8 buffer. If a list head or tail is unresolved,
keep that blocker so conversion can resume when the metavariable is solved.

[Agda 2.8.0 timing and memory comparison](../bench/history/2026_12_11_string_lists/README.md)
