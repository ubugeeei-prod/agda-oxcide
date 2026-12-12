type value = Bool of bool | Nat of int

module Constants = Scalar.Make (struct
  type t = unit
  type value = int

  let literal () n = n
  let binary () _ ~magnitude _ _ = magnitude

  let branch () input ~yes ~no =
    (* Validate in source lowering order, including the discarded arm. Only
       the selected constant reaches the machine-code emitter. *)
    let yes = yes () in
    let no = no () in
    if input = 0 then no else yes
end)

(* The stub accepts only a nonnegative OCaml integer. Negative return values
   indicate a host failure. No executable address enters the OCaml heap. *)
external execute_constant : int -> int @@ portable = "agx_jit_execute_constant"

let run checked ~entry =
  match Scalar.kind checked ~entry with
  | Error _ as failure -> failure
  | Ok kind -> (
      try
        let reduce =
          match kind with
          | Scalar.Bool_result -> Constants.boolean
          | Nat_result -> Constants.natural
        in
        let expected = reduce () checked ~entry in
        let result = execute_constant expected in
        if result = -1 then
          Error (Scalar.Backend_error "cannot execute JIT code on this host")
        else if result <> expected then
          Error
            (Scalar.Backend_error "JIT result disagrees with the checked scalar")
        else
          Ok
            (match kind with
            | Bool_result -> Bool (result = 1)
            | Nat_result -> Nat result)
      with
      | Scalar.Refused (Scalar.Unsupported reason) ->
          Error (Scalar.Unsupported_entry reason)
      | Scalar.Refused Scalar.Resource_limit -> Error Scalar.visit_limit
      | Core.Resource_exhausted Core.Literal -> Error Scalar.out_of_range)
