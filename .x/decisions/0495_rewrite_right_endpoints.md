# Preserve the right endpoint of a rewrite

A rewrite by `p : lhs ≡ rhs` checks the generated `refl` pattern against
`w ≡ rhs`, where `w` stands for `lhs` in the goal and in later binder types.
The right endpoint stays in the original context. Previously, rewriting by
`n ≡ pred n` also abstracted `n` inside `pred n`, so the split asked for a
solution to `w ≡ pred w` and got stuck. A definitionally reflexive proof is
instead abstracted and matched directly. This preserves the `--without-K`
check for eliminating `x ≡ x`.
[Pinned Agda elaboration](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/TypeChecking/Abstract.hs#L107)
· [Pinned Agda reflexive rewrite rule](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/TypeChecking/Rules/Def.hs#L1019)

The regression checks reduction of a rewrite by `n ≡ pred n` under
`--without-K`. It also checks that collapsing an arbitrary `p : x ≡ x`
to `refl` works with K and is rejected without K. Agda 2.8.0 agrees with
all three results. The existing wrong-direction feature case still fails
at the right-hand side, which now has a concrete type mismatch.

The pinned standard library at `2a5a0dec0a3cb5c87468ce101388a513d39dbf10`
went from 812 to 824 accepted modules out of 1,187 compared with `551f1433`,
with both runs reporting zero incomplete checks. All 31 modules blocked by
`takeWhile⁻` in `Data.List.Relation.Unary.All.Properties` advanced. Twelve,
including `All.Properties` itself, now check. Five next stop at
`Data.List.Extrema:208:42`, and the other 14 reach later errors in list
relations. Pinned Agda 2.8.0 also accepts all 12 newly accepted modules.

Both development builds checked the same 2,099 definitions in
`Data.Nat.Properties` on Darwin arm64 with OxCaml `5.4.0+ox`. After three
warmup pairs, 21 alternating process pairs had overlapping elapsed ranges:
169–201 ms before and 167–212 ms after, with medians of 172.6 and 174.1 ms.
The median ratio within pairs was 0.994.
[Raw samples](../bench/history/2026_12_11_rewrite_right_endpoints/nat_properties_times.csv)

Abstracting the proof itself in a non-reflexive rewrite remains open.
For example, if `ok : Check zero refl`, Agda accepts `f n p rewrite p = ok`
at `f : (n : ℕ) (p : n ≡ zero) → Check n p`. agx advances the target to
`Check zero p` and rejects the body.
