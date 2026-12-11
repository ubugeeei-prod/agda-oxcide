type error = Unsupported of string | Limit of string | Backend_error of string

let bool_error = function
  | Lower_bool.Unsupported reason -> Unsupported reason
  | Lower_bool.Resource_limit -> Limit "native lowering visit budget exhausted"
  | Lower_bool.Backend_error message -> Backend_error message

let nat_error = function
  | Lower_nat.Unsupported reason -> Unsupported reason
  | Lower_nat.Out_of_range ->
      Unsupported "natural intermediate exceeds the native representation"
  | Lower_nat.Resource_limit -> Limit "native lowering visit budget exhausted"
  | Lower_nat.Backend_error message -> Backend_error message

let render ~max_bytes checked ~entry =
  let first = Check.Hir.first_definition in
  let stop = Check.Hir.global_count checked in
  let text =
    if entry < first || entry >= stop then
      Error (Unsupported "entry is outside the checked HIR")
    else
      match Check.Hir.definition checked entry with
      | Core.Def datatype, Core.Function _
        when datatype >= first && datatype < stop -> (
          match Check.Hir.global_name checked datatype with
          | "Agda.Builtin.Bool.Bool" ->
              Result.bind (Lower_bool.lower checked ~entry) Lower_bool.dump
              |> Result.map_error bool_error
          | "Agda.Builtin.Nat.Nat" ->
              Result.bind (Lower_nat.lower checked ~entry) Lower_nat.dump
              |> Result.map_error nat_error
          | _ -> Error (Unsupported "entry must return builtin Bool or Nat"))
      | _ ->
          Error
            (Unsupported "entry must be a zero-argument Bool or Nat definition")
  in
  match text with
  | Ok text when String.length text > max_bytes ->
      Error (Limit "CLIF dump byte budget exhausted")
  | result -> result
