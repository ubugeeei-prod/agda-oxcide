# Preserve relevance in projections and with-functions

Agda 2.8.0 checks --irrelevant-projections at the projection's use
site. A module with the option may use an imported irrelevant field
inside an irrelevant definition or argument. The converse import still
requires the option. A relevant use is always rejected. The option remains
unsafe and does not authorize using irrelevant variables in relevant
positions, even in the body of an irrelevant definition.

Parse the outer dot and braces of a with-expression once per phase using
the same operation. Only visible arguments need a written pattern. Give
the generated auxiliary binder the original visibility and relevance,
check an irrelevant expression in an irrelevant position and pass the
checked evidence under the ordinary erasure marker. This lets instance
search find a hidden instance and prevents splitting on irrelevant data.
Keep annotated inversions and equations unsupported. Also refuse a type
that would acquire a dependency on an irrelevant abstracted value until
the generated type can be checked for relevance.

Both checkers agree on the import directions, the irrelevant variable
probe and nine small with-clauses covering hiding, splitting and use of
irrelevant variables. The hidden-only clause needs an ellipsis even
though it writes no extra pattern. The 30 cases in chapter 23 and the
19 in chapter 34 now agree. Chapter 33 retains the safe option rejection.
