val render :
  verification:Json.t -> compatibility:Json.t -> serial:string -> string
(** Render the README snapshot from verification metadata, a complete pinned
    compatibility report, and paired serial-check samples in CSV format. *)
