@@ portable

(** Apply a function to every item of a list on several domains. *)

exception Worker_failed of string
(** The function raised for some item. The text is that exception, printed. *)

val available : unit -> int
(** How many domains the runtime offers. *)

val map :
  ('a : immutable_data) ('b : immutable_data).
  ?max_workers:int -> ('a -> 'b) @ portable -> 'a list -> 'b list
(** [map f items] is [List.map f items], computed by up to [max_workers]
    domains, the calling one included. [max_workers] defaults to [available ()]
    and is never more than the number of items; with one worker nothing is
    spawned.

    [f] must be portable: the compiler checks that it shares no mutable state
    with the caller, so its applications cannot race. Items and results are
    immutable data and cross domains without being copied.

    Results are in the order of the items whatever order the applications finish
    in. If [f] raises, the remaining items are still processed and then
    [Worker_failed] is raised for the first failing item in list order.

    @raise Invalid_argument if [max_workers] is not positive. *)
