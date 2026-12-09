open Core
open Session

(* Strict positivity. A datatype may occur in a constructor field only as the
   result of a function type or inside strictly positive parameters of an
   already defined datatype. *)

let rec occurs_in is_global variable depth term =
  let occurs = occurs_in is_global variable in
  match term with
  | Var index -> (
      match variable with
      | Some target -> index = target + depth
      | None -> false)
  | Def id -> is_global id
  | Con _ | Meta _ | Lit _ | Sort (Omega _) -> false
  | Lam (_, body) -> occurs (depth + 1) body
  | Pi (_, domain, body) -> occurs depth domain || occurs (depth + 1) body
  | App (fn, argument) -> occurs depth fn || occurs depth argument
  | Proj (record, _, _) -> occurs depth record
  | Sort (Universe level | Proposition level) -> occurs depth level

let rec strictly_positive e ~self is_global variable depth term =
  let occurs = occurs_in is_global variable in
  match term with
  | Pi (_, domain, codomain) ->
      (not (occurs depth domain))
      && strictly_positive e ~self is_global variable (depth + 1) codomain
  | Lam (_, body) ->
      strictly_positive e ~self is_global variable (depth + 1) body
  | _ -> (
      let head, arguments = Core.spine_view [] term in
      let absent () =
        List.for_all (fun argument -> not (occurs depth argument)) arguments
      in
      match head with
      | Def id when is_global id -> absent ()
      | Var index when variable = Some (index - depth) -> absent ()
      | Def id -> (
          match datatype_of e id with
          | Some info when info.defined ->
              List.for_all Fun.id
                (List.mapi
                   (fun position argument ->
                     if
                       position < Array.length info.positive
                       && info.positive.(position)
                     then
                       strictly_positive e ~self is_global variable depth
                         argument
                     else not (occurs depth argument))
                   arguments)
          | Some info when id = self ->
              (* A recursive occurrence may pass a parameter along unchanged
                 in its own position. *)
              List.for_all Fun.id
                (List.mapi
                   (fun position argument ->
                     match variable with
                     | Some target
                       when position = info.parameters - 1 - target
                            && argument = Var (target + depth) ->
                         true
                     | _ -> not (occurs depth argument))
                   arguments)
          | _ -> absent ())
      | _ -> not (occurs depth term))

let check e origins id =
      let info = Option.get (datatype_of e id) in
      let pending other =
        other = id
        ||
        match datatype_of e other with
        | Some info -> not info.defined
        | None -> false
      in
      let positive = Array.make info.parameters true in
      Array.iteri
        (fun ordinal constructor ->
          let token = origins.(min ordinal (Array.length origins - 1)) in
          let fields = (constructor_of e constructor).fields in
          let rec skip count term =
            if count = 0 then term
            else
              match term with
              | Pi (_, _, body) -> skip (count - 1) body
              | _ -> raise (Internal "constructor parameter telescope")
          in
          let rec each depth remaining term =
            if remaining > 0 then
              match term with
              | Pi (_, domain, rest) ->
                  if
                    not (strictly_positive e ~self:id pending None depth domain)
                  then
                    fail e token
                      (Printf.sprintf
                         "%s is not strictly positive: it occurs to the left \
                          of an arrow or under an unknown operator in the \
                          constructor %s"
                         (Core.short_name (Core.global e.core id).name)
                         (Core.short_name (Core.global e.core constructor).name));
                  for parameter = 0 to info.parameters - 1 do
                    if
                      not
                        (strictly_positive e ~self:id
                           (fun _ -> false)
                           (Some (info.parameters - 1 - parameter))
                           depth domain)
                    then positive.(parameter) <- false
                  done;
                  each (depth + 1) (remaining - 1) rest
              | _ -> raise (Internal "constructor field telescope")
          in
          each 0 fields
            (skip info.parameters (Core.global e.core constructor).type_))
        info.constructors;
      info.positive <- positive
