@@ portable

type error = Lower.error =
  | Unsupported_entry of string
  | Limit of string
  | Backend_error of string

val render : max_bytes:int -> Check.t -> entry:int -> (string, error) result
(** Lower one checked Bool or Nat entry and return a complete human-readable
    dump from the official Cranelift writer. [max_bytes] bounds the published
    bytes. The writer also has its own 1 MiB limit. *)
