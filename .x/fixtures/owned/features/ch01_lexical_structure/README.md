# Chapter 1: Lexical structure

Cases for the [lexical structure](../../../git/agda/doc/user-manual/language/lexical-structure.lagda.rst)
page of the Agda user manual, in the page's section order. Each case states
its expected Agda 2.8.0 outcome in its header.

| Case | Expect | agx | Shows |
| --- | --- | --- | --- |
| `ex01_byte_order_mark` | accept | accept | A leading UTF-8 byte order mark is ignored. |
| `ex02_keywords_inside_names` | accept | accept | Keywords combine with other characters into names (`data?`, `x=y`, `0b`). |
| `ex03_reject_keyword_name_part` | reject | reject | A keyword cannot be a whole name part (`data_?`). |
| `ex04_reject_adjacent_underscores` | reject | reject | A name cannot contain `__`. |
| `ex05_reject_lone_underscore_name` | reject | reject | A lone `_` cannot name a data type. |
| `ex06_reject_semicolon_name` | reject | reject | `;` is a special symbol, so `a;b` is not one name. |
| `ex07_operator_needs_whitespace` | accept | accept | `1+2` is a name; `1 + 2` is an operator application. |
| `ex08_reject_operator_without_whitespace` | reject | reject | An unbound `1+2` is not read as `1 + 2`. |
| `ex09_qualified_names` | accept | accept | Dot-separated qualified names. |
| `ex10_integer_literals` | accept | accept | Decimal, hexadecimal, binary, and `_`-grouped literals. |
| `ex11_reject_negative_literal_without_overloading` | reject | reject | Negative literals need `FROMNEG`. |
| `ex12_float_literals` | accept | reject: `Agda.Builtin.Float` not found | Float literal forms. |
| `ex13_reject_float_literal_as_nat` | reject | reject, for a different reason (missing `Agda.Builtin.Float`) | Float literals are not overloaded. |
| `ex14_character_literals` | accept | accept | Character escapes: decimal, hexadecimal, letters, ASCII names. |
| `ex15_reject_character_escape_out_of_range` | reject | reject | Escape codes stop at `0x10ffff`. |
| `ex16_string_literals` | accept | accept | String escapes, including `\"`. |
| `ex17_reject_unterminated_string` | reject | reject | A string literal without a closing quote. |
| `ex18_reject_unfilled_holes` | reject | reject | `?` and nested `{! !}` holes leave unsolved goals. |
| `ex19_comments` | accept | accept | Line comments, nested block comments, and `{-` inside strings. |
| `ex20_reject_unterminated_comment` | reject | reject | Nested block comments must all be closed. |
| `ex21_pragmas` | accept | accept | `{-# BUILTIN … #-}` and `{-# INLINE … #-}` pragmas. |
| `ex22_layout_blocks` | accept | accept | Layout block columns and statement continuation. |
| `ex23_passive_layout_blocks` | accept | accept | Blocks opened on one line go passive. |
| `ex24_reject_dedented_statement` | reject | reject | A dedented line closes the block. |
| `ex25_reject_explicit_layout_braces` | reject | reject | Explicit `{ ; }` cannot replace layout. |
| `ex26_top_level_not_indented` | accept | accept | Top-level module contents need no indentation. |

Not covered: literate Agda (`.lagda`, `.lagda.md`, `.lagda.rst`, `.lagda.tex`),
because the case runner reads `.agda` files.
