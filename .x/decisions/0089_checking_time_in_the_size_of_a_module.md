# 0089: Checking time grows with the size of a module, not its square

## Decision

Checking a module must not take time quadratic in the number of its
declarations, constructors, operands of an operator chain, or definitions of
a block, where upstream Agda does not. The cases found by generated scaling
inputs were removed one at a time, each with its own measurement:

| Input | Cause | Change |
| --- | --- | --- |
| A where block of chained definitions | Every call of a termination group entered the size-change closure | Close only calls inside one strongly connected component |
| A mutual ring | Composed calls were deduplicated through polymorphic hashing and comparison | A call table specialized to call matrices |
| Any recursive function | Call matrices were composed through a closure per cell | Compose on the cell codes directly |
| Many declarations | Each searched a list of declared spellings | A persistent set of spellings |
| Many constructors | The ordinal measured a list; duplicates searched a list | A counter and a set |
| Long operator chains and list literals | The first token was found by walking to the leftmost operand; every argument was evaluated for a codomain that ignores it | A cache of first tokens; evaluate only for a dependent codomain |
| Signatures before definitions | Pending signatures were searched by polymorphic comparison | Integer comparison |

Each change keeps what is accepted and every diagnostic. Calls between
components cannot be part of a cycle, so dropping them leaves every loop the
closure could find, and the least failing function is the same.

## Evidence

Generated modules, release build, Apple Silicon, `hyperfine -N`. Times are
the whole process; starting it costs about 3.4 ms.

| Input | Before | After |
| --- | ---: | ---: |
| `kernel.agda` checked 300 times in one process | 1.83 s | 0.33 s |
| 8,000 functions on Nat with two clauses each | 427 ms | 98.3 ms |
| A datatype of 3,200 constructors and one function on them | 189.4 ms | 89.5 ms |
| `x = 1 + 1 + …`, 4,000 operands | 262.4 ms | 9.9 ms |
| A list literal of 4,000 elements | 164.3 ms | 9.1 ms |
| 4,000 signatures, then 4,000 definitions | 81.6 ms | 55.6 ms |
| A where block of 180 chained definitions | 138.9 ms | 9.5 ms |
| A where block of 800 chained definitions | refused at the edge limit | 7.8 ms |
| A ring of 100 mutually recursive functions | 140.9 ms | 52.3 ms |

Named cases check composition against its cell definition on generated and
all 2×2 matrices, closure across components with a loop inside and outside a
chain, and the positions of errors in a 300-operand chain. Those positions are
the same with and without the first-token cache.

The search for components is skipped when every call is a self-call. Without
that, the generated 128-definition benchmark (`agda_typing`) became 14%
slower and allocated 18% more, because most groups are one function. The
first-token cache is likewise made only at the first operator.

## Open questions

- The clause compiler filters every clause for every branch of a split, so a
  function matching each of n constructors is still quadratic. Grouping rows
  by constructor at the split would be linear, but it must not change which
  malformed clause is reported first.
- Pending signatures are still a list searched linearly.
- A ring of n mutually recursive functions has n² calls in its closure and
  is refused at 20,000 edges, so a ring of 200 is refused. Upstream bounds
  the same closure differently; neither limit has been compared.
- Every file of a request checks the embedded builtin modules again, about
  0.14 ms for all seven. Sharing them needs checked state that can be copied
  between sessions.
