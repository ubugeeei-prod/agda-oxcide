# 0203: Preserve the parameters of re-exported module members

Opening an unapplied module publicly exposes its members as functions that
still take the source module's parameters. Applying the re-exporting module
supplies only the member's lexical captures. For example, when two sibling
modules share an enclosing parameter, applying the enclosing module
specializes that parameter for both siblings. Applying the re-exporting sibling
does not specialize the re-export's independent parameters.

Keep the count of lexical parameters and the re-export flag in the global
scope entry. A public opening of an unapplied module clears its members' own
parameter count. Moving an entry out of its lexical scope adds the captures
that have become parameters. Applying a module uses one of its own definitions
as the argument witness, then supplies at most the lexical prefix of each
re-export. Entries with no lexical parameters keep their original definition.

The executable cases cover independent and shared parameters, direct and
staged applications, and rejection when a foreign argument is missing. The
colocated specification checks the shared-parameter example with Agda 2.8.0
and agx. The standard library gains 22 accepted modules without losing any.
[Compatibility and timing results](../bench/history/2026_12_11_module_reexports/README.md)
