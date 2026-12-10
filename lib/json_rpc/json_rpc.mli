exception Framing_error of string
exception Invalid_request

val read_length : ?max_bytes:int -> (unit -> char) -> int option
(** Read only the header through the supplied byte reader, which raises
    [End_of_file] at EOF. Bound headers to 8 KiB / 32 fields and the advertised
    body to 16 MiB by default. Return [None] only at a clean frame boundary. *)

val frame_header : ?max_bytes:int -> int -> string
(** Format a CRLF header for a body length in bytes, subject to the body limit. *)

type request = { id : Json.t option; method_ : string; params : Json.t option }

val request : Json.t -> request
(** Decode one request object, retaining IDs exactly. This does not implement
    batch dispatch or interpret responses. Duplicate envelope fields fail. *)

val response : id:Json.t -> Json.t -> Json.t
val error : id:Json.t -> code:int -> string -> Json.t
val notification : method_:string -> Json.t -> Json.t
