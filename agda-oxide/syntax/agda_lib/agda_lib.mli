@@ portable

(** Agda library files ([.agda-lib]).

    A library file names a library, the directories its modules live in, the
    libraries it depends on, and the pragma options that apply to every module
    it owns. The format and the rules for which file owns a module follow
    [Agda/Interaction/Library.hs] and [Agda/Interaction/Library/Parse.hs] of
    pinned Agda 2.8.0. The operations here take file contents and directory
    listings as values: the caller performs the reads. *)

type t = {
  name : string option;  (** The [name] field, when present. *)
  includes : string list;
      (** The [include] directories, relative to the library file's directory,
          in order. *)
  depends : string list;  (** The [depend] library names, in order. *)
  flags : string list;
      (** The words of the [flags] field, applied to every module the library
          owns before the module's own [OPTIONS] pragmas. *)
  unknown_fields : string list;
      (** Fields that Agda does not know, which it reports as warnings. *)
}

type error =
  | Bad_library_name of string
  | Duplicate_fields of string list
  | Missing_field_name of int
  | Bad_field_name of int * string
  | Missing_colon_for_field of int * string
  | Content_without_field of int  (** Line numbers start at 1. *)

val parse : string -> (t, error) result
(** Parse the contents of a library file. *)

val error_message : file:string -> error -> string
(** Agda's text for a parse error in the named file, with its position prefix. *)

(** {1 Owners} *)

type directory = {
  path : string;  (** The canonical absolute path of the directory. *)
  parent : string option;  (** Its parent, or [None] at the file system root. *)
  library_files : string list;
      (** The names of the regular files in the directory whose extension is
          [.agda-lib]. *)
}

type owner = {
  file : string;  (** The library file's path. *)
  above : int;
      (** How many directories above the starting directory the file is. *)
}

type locate_error =
  | Several_library_files of string * string list
      (** A directory holds more than one library file. *)
  | Unreadable of string  (** The listing callback's own error. *)

val locate :
  list:(string -> (directory option, string) result) @ local ->
  string ->
  (owner option, locate_error) result
(** The library file that owns the modules in the starting directory: the one in
    that directory or the nearest ancestor that has one. [list] returns [None]
    for a directory that cannot be listed for lack of permission, which ends the
    search without a library, as in Agda. *)

val locate_error_message : locate_error -> string

val too_far_down : owner -> module_name:string -> string option
(** Agda's [LibTooFarDown] error: the library file of the module [A.B.C] in
    [dir/A/B] must be at least two directories above that directory. *)
