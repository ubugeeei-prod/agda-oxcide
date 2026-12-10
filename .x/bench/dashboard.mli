val render :
  verification:Json.t ->
  compatibility:Json.t ->
  before:string ->
  after:string ->
  string
(** Render a reproducible README snapshot from verification metadata, a pinned
    compatibility report, and complete before/after benchmark CSVs. *)
