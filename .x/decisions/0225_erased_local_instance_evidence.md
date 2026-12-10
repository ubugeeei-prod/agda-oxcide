# 0225 Use checked local evidence for erased instance arguments

An exactly matching local instance is sufficient for an irrelevant instance
argument. The checker establishes that it has the requested type before
erasing the argument. It can finish the search at that point, including
when the same type has a visible global instance.

Relevant goals keep their existing candidate checks. An unrelated local
instance cannot satisfy a goal. Global-only searches keep the current
ambiguity rules.

The tests cover an explicit local proof alongside a polymorphic global
instance. Both Agda 2.8.0 and `agx check` accept the colocated example.

[Corpus and timing results](../bench/history/2026_12_11_erased_local_instances/README.md)
