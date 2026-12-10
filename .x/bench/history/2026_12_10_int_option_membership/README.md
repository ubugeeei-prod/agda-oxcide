# Integer options in incremental membership

Compare revision `77c32eb` with the reserved-value implementation using the
pinned OxCaml release compiler on Apple M5 Pro. One derived query performs
1, 8, or 64 reads of the same dependency. Each batch sets the input to the
integers 1 through 100,000 and checks the derived query after every update.
The checksum is the sum of all reads. Both builds use the same public
incremental interface and benchmark implementation.

Each length has two discarded warmup pairs and nine measured alternating
pairs. Median CPU time per reevaluation stayed within 1%, and each batch
allocated the same number of bytes and produced the same checksum.
[Raw samples](samples.csv)
