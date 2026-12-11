# Read ASCII idiom brackets

`Data.Nat.Bounded.Base` writes idiom brackets in ASCII:

```agda
view {suc n} (suc k , prf) = suc (k , (| s<s⁻¹ prf |))
```

Upstream Agda lexes `(|` and `|)` as the same brackets as `⦇` and `⦈`.
The agx lexer keeps `(`, `|`, and `)` as separate tokens, so the grammar
now reads an opening parenthesis immediately followed by a bar as an idiom
bracket and requires a bar immediately followed by a closing parenthesis to
close it. The tree is the existing `Idiom` node, so checking through
`pure` and `_<*>_` is unchanged. A spaced `( |` is not an idiom bracket,
as upstream. Alternatives separated by `|` and the empty `(|)` remain
syntax errors, and a bar inside a name such as `|x|` stays a name.

Parser cases cover nested brackets and both unclosed forms. The colocated
safe Agda example compares nested ASCII and Unicode brackets with upstream
Agda and agx. The standard-library module now stops at a typing diagnostic
in `Data.Refinement.Properties`.
