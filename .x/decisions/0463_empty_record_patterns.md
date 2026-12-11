# Empty record patterns

`prime⇒nonZero record{} = nonTrivial⇒nonZero _` matches a record with
`record{}`. agx chose the candidate records but aligned the empty pattern
list by position and reported too few arguments. A record pattern names
its fields, and every field it does not name is a wildcard, so `record{}`
now aligns by field name with every field left as a wildcard. The type the
pattern is checked against still chooses the record, so it is rejected
against a datatype that is not a record.
