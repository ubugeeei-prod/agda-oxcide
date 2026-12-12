(** Parsed rows from the upstream Agda test inventories. *)

type 'a t = private {
  source : string;
  expected : 'a;
  dependencies : string list;
  flags : string option;
}
(** Paths are relative to Agda's test root. Dependencies are distinct, in
    inventory order, and exclude the source. *)

type warning
type rejection

val acceptances :
  inventory:string ->
  has_flags:(string -> bool) ->
  string ->
  (warning list t list, string) result
(** Parse the Succeed inventory bytes. [has_flags] checks the relative path of
    each optional flags file. Errors name [inventory] and the first bad row. An
    inventory without cases is an error. *)

val rejections :
  inventory:string ->
  has_flags:(string -> bool) ->
  string ->
  (rejection t list, string) result
(** Parse the Fail inventory with the same path checks as {!acceptances}. *)

val show_warning : warning -> string
(** Render a warning as [Code] or [Code@line:column]. *)

val missing_warning :
  source:string -> output:string -> warning list -> warning option
(** The first expectation absent from [source]. Imported warnings never count. *)

val matches_rejection : source:string -> output:string -> rejection -> bool
(** Unlocated errors must occur first in order. A located group must then name
    [source]. An unlocated-only group must exhaust the error headers. *)

val first_error : source:string -> output:string -> string -> bool
(** The first Agda error must name [source] and have the given error code. *)

val show_rejection : rejection -> string
(** Describe the required sequence of Agda error headers. *)

val agx_reason : rejection -> string
(** The diagnostic fragment expected from agx. *)
