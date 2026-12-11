type _ input =
  | Stdin : Source.t input
  | File : string -> Source.t input
  | Import : string -> Source.t option input

type read_error = Input_limit | Io_error of string

type reader = {
  read : 'a. 'a input -> limit:int -> ('a, read_error) result @@ portable;
}

val read : 'a input -> limit:int -> ('a, read_error) result

type stream = Stdout | Stderr

type console = {
  write : stream -> string -> unit;
  flush : stream -> unit;
  stderr_is_terminal : unit -> bool;
  use_binary_streams : unit -> unit;
  serve_lsp : string list -> int;
  link : output:string -> Lower.object_file -> (unit, string) result;
}

val write : stream -> string -> unit
val flush : stream -> unit
val stderr_is_terminal : unit -> bool
val use_binary_streams : unit -> unit
val serve_lsp : string list -> int
val link : output:string -> Lower.object_file -> (unit, string) result

val handle : reader:reader -> console:console -> (unit -> 'a) -> 'a
(** Handle native CLI I/O on the calling domain. Parallel checks receive the
    portable reader directly. *)
