type t = Boolean of Lower_bool.t | Natural of Lower_nat.t
type value = Bool of bool | Nat of int
type result_kind = Bool_result | Nat_result
type object_file = { bytes : string; result_kind : result_kind }
type error = Unsupported of string | Limit of string | Backend_error of string

(* Both lowerings report an exhausted visit budget alike. *)
let visit_limit = Limit "native lowering visit budget exhausted"

let bool_error = function
  | Lower_bool.Unsupported reason -> Unsupported reason
  | Lower_bool.Resource_limit -> visit_limit
  | Lower_bool.Backend_error message -> Backend_error message

let nat_error = function
  | Lower_nat.Unsupported reason -> Unsupported reason
  | Lower_nat.Out_of_range ->
      Unsupported "natural intermediate exceeds the native representation"
  | Lower_nat.Resource_limit -> visit_limit
  | Lower_nat.Backend_error message -> Backend_error message

let lower checked ~entry =
  let first = Check.Hir.first_definition in
  let stop = Check.Hir.global_count checked in
  if entry < first || entry >= stop then
    Error (Unsupported "entry is outside the checked HIR")
  else
    match Check.Hir.definition checked entry with
    | Core.Def datatype, Core.Function _
      when datatype >= first && datatype < stop -> (
        match Check.Hir.global_name checked datatype with
        | "Agda.Builtin.Bool.Bool" ->
            Lower_bool.lower checked ~entry
            |> Result.map (fun program -> Boolean program)
            |> Result.map_error bool_error
        | "Agda.Builtin.Nat.Nat" ->
            Lower_nat.lower checked ~entry
            |> Result.map (fun program -> Natural program)
            |> Result.map_error nat_error
        | _ -> Error (Unsupported "entry must return builtin Bool or Nat"))
    | _ ->
        Error
          (Unsupported "entry must be a zero-argument Bool or Nat definition")

(* Apply the matching operation of the lowering that admitted the program. *)
let backend ~bool ~nat = function
  | Boolean program -> bool program |> Result.map_error bool_error
  | Natural program -> nat program |> Result.map_error nat_error

let run =
  backend
    ~bool:(fun program ->
      Lower_bool.run program |> Result.map (fun value -> Bool value))
    ~nat:(fun program ->
      Lower_nat.run program |> Result.map (fun value -> Nat value))

let dump = backend ~bool:Lower_bool.dump ~nat:Lower_nat.dump

let object_code ~max_bytes program =
  match
    backend ~bool:Lower_bool.object_code ~nat:Lower_nat.object_code program
  with
  | Ok bytes when String.length bytes > max_bytes ->
      Error (Limit "native object byte budget exhausted")
  | result -> result

let object_file ~max_bytes program =
  let result_kind =
    match program with Boolean _ -> Bool_result | Natural _ -> Nat_result
  in
  Result.map
    (fun bytes -> { bytes; result_kind })
    (object_code ~max_bytes program)
