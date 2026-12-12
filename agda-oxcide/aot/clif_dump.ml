type error = Lower.error =
  | Unsupported_entry of string
  | Limit of string
  | Backend_error of string

let render ~max_bytes checked ~entry =
  match Result.bind (Lower.lower checked ~entry) Lower.dump with
  | Ok text when String.length text > max_bytes ->
      Error (Limit "CLIF dump byte budget exhausted")
  | result -> result
