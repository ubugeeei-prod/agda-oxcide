@@ portable

type error = Output_limit | Node_limit | Depth_limit

val error_message : error -> string

val render :
  ?max_bytes:int ->
  ?max_nodes:int ->
  ?max_depth:int ->
  Check.t ->
  (string, error) result
(** Render a successfully checked environment deterministically. Limits default
    to 1 MiB, 200,000 nodes, and depth 256. Optional limits can lower these
    bounds. A limit error has no partial output. A negative limit or a limit
    above its default raises [Invalid_argument]. *)
