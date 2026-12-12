(** Parsed rows from the upstream Agda test inventories. *)

type 'a t = private {
  source : string;
  expected : 'a;
  dependencies : string list;
  flags : string option;
}
(** Paths are relative to Agda's test root. Dependencies are distinct, in
    inventory order, and exclude the source. *)

type warning = private { code : string; point : (int * int) option }

type agda_rejection = private {
  unlocated : string list;
  located : string option;
}

type rejection = private { agda : agda_rejection; agx_reason : string }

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
