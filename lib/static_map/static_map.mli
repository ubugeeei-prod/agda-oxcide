@@ portable

type 'a t : immutable_data with 'a
(** An immutable perfect-hash table for a static set of byte strings. *)

type error =
  | Duplicate of string
  | Too_many_keys
  | Key_too_long
  | Too_many_key_bytes
  | Search_exhausted

val build : ?max_probes:int -> (string * 'a) array -> ('a t, error) result
(** Build a table without mutating the supplied array. Up to 32,768 keys, 4,096
    bytes per key, and 1 MiB of total key bytes are accepted.

    [max_probes] optionally lowers the default 1,048,576 placement-probe limit.
    The builder also bounds the number of seeds and displacements it tries.
    Duplicate keys are rejected even if they carry equal values. *)

val build_set : ?max_probes:int -> string array -> (unit t, error) result
val length : 'a t -> int [@@zero_alloc strict]

val find_slice : 'a t -> string @ local -> start:int -> length:int -> 'a option
[@@zero_alloc strict]
(** Look up a borrowed byte range without allocating. Invalid ranges and
    nonmembers return [None]. *)

val find : 'a t -> string @ local -> 'a option [@@zero_alloc strict]

val mem_slice : 'a t -> string @ local -> start:int -> length:int -> bool
[@@zero_alloc strict]

val mem : 'a t -> string @ local -> bool [@@zero_alloc strict]
