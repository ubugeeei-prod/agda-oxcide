open Core
open Context
open Session

(* First-order unification of datatype indices over the flexible slots. *)
let rec unify_indices e ctx ~flexible equations =
  match equations with
  | [] -> Unified ctx
  | (left, right) :: rest -> (
      let left = Core.force e.core (refresh e ctx left) in
      let right = Core.force e.core (refresh e ctx right) in
      let solve slot value =
        if mentions e ctx slot value then
          match value with
          | VCon _ -> Impossible
          | _ ->
              Stuck
                (Printf.sprintf "%s occurs in %s"
                   (show e ctx (VRigid (slot, [])))
                   (show e ctx value))
        else unify_indices e (refine e ctx ~flexible slot value) ~flexible rest
      in
      let reflexive () =
        if e.without_k then
          Stuck
            (Printf.sprintf
               "cannot eliminate the reflexive equation %s = %s without K"
               (show e ctx left) (show e ctx right))
        else unify_indices e ctx ~flexible rest
      in
      match (left, right) with
      | VRigid (x, []), VRigid (y, []) when x = y -> reflexive ()
      | VRigid (x, []), VRigid (y, []) when x >= flexible && y >= flexible ->
          if x > y then solve x right else solve y left
      | VRigid (x, []), _ when x >= flexible -> solve x right
      | _, VRigid (y, []) when y >= flexible -> solve y left
      | VCon (left, left_fields), VCon (right, right_fields) ->
          if left <> right then Impossible
          else
            unify_indices e ctx ~flexible
              (List.combine left_fields right_fields @ rest)
      | VLit left, VLit right ->
          if left = right then unify_indices e ctx ~flexible rest
          else Impossible
      | VLit (Nat number), VCon (constructor, fields)
      | VCon (constructor, fields), VLit (Nat number) -> (
          match (builtin e "ZERO", builtin e "SUC", fields) with
          | Some zero, _, [] when constructor = zero ->
              if number = 0 then unify_indices e ctx ~flexible rest
              else Impossible
          | _, Some suc, [ field ] when constructor = suc ->
              if number = 0 then Impossible
              else
                unify_indices e ctx ~flexible
                  ((VLit (Nat (number - 1)), field) :: rest)
          | _ -> Impossible)
      | _ ->
          if Core.convertible e.core ctx.level left right then reflexive ()
          else
            Stuck
              (Printf.sprintf "%s ≟ %s" (show e ctx left) (show e ctx right)))

(* A variable whose datatype has no constructor consistent with its indices. *)
let uninhabited e p variable =
  match Core.force e.core (slot_type p.ctx variable) with
  | VDef (data, spine) -> (
      match datatype_of e data with
      | Some info when info.defined ->
          let arguments = arguments_of_spine spine in
          let parameters = take info.parameters arguments in
          let indices = drop info.parameters arguments in
          Array.for_all
            (fun constructor ->
              let type_ =
                ref
                  (List.fold_left (instantiate_pi e)
                     (Core.global e.core constructor).type_value parameters)
              in
              let ctx = ref p.ctx in
              for _ = 1 to (constructor_of e constructor).fields do
                match Core.force e.core !type_ with
                | VPi (binder, domain, closure) ->
                    let field = VRigid (!ctx.level, []) in
                    ctx := bind e !ctx "" binder domain;
                    type_ := Core.instantiate e.core closure field
                | _ -> raise (Internal "constructor field telescope")
              done;
              match Core.force e.core !type_ with
              | VDef (_, spine) -> (
                  let targets =
                    drop info.parameters (arguments_of_spine spine)
                  in
                  match
                    unify_indices e !ctx ~flexible:p.flexible
                      (List.combine indices targets)
                  with
                  | Impossible -> true
                  | Unified _ | Stuck _ -> false)
              | _ -> false)
            info.constructors
      | _ -> false)
  | _ -> false
