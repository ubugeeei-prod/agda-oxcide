open Workloads
open Core

(* A fresh ?m applied to every variable in its context is equated with an
   opaque type over those variables. The type and argument snapshots are built
   before timing; every operation validates the complete installed solution. *)
let pattern ?(permuted = false) width =
  let binder = explicit "A" in
  let set = Sort (Universe (Def level_zero)) in
  let rec telescope count body =
    if count = 0 then body else telescope (count - 1) (Pi (binder, set, body))
  in
  let rec lambdas count body =
    if count = 0 then body else lambdas (count - 1) (Lam (binder, body))
  in
  let type_ = telescope width set in
  let arguments = List.init width (fun variable -> VRigid (variable, [])) in
  let arguments = if permuted then List.rev arguments else arguments in
  let spine = List.rev_map (fun argument -> EApp argument) arguments in
  let body =
    List.init width Fun.id
    |> List.fold_left
         (fun head variable -> App (head, Var (width - variable - 1)))
         (Def 5)
  in
  let expected =
    match lambdas width body with Lam (_, body) -> body | _ -> body
  in
  let operation () =
    let core = create ~max_metas:1 () in
    let opaque =
      add_global core ~name:"opaque" ~type_ ~type_value:(eval core [] type_)
        Axiom
    in
    if opaque <> 5 then failwith "solver benchmark global identities changed";
    let meta = fresh_meta core in
    equate core width (VFlex (meta, spine)) (VDef (opaque, spine));
    match core.metas.(meta).solution with
    | Some (VLam (_, closure)) when equal_terms closure.body expected -> 1
    | _ -> failwith "the pattern solver installed an incorrect solution"
  in
  workload
    (Printf.sprintf
       (if permuted then "agda_solve_reverse_%d" else "agda_solve_%d")
       width)
    (fun iterations -> Stages.sum_operations (fun _ -> operation ()) iterations)
    (Array.make variants 1)

let source () =
  let width = 32 in
  let output = Buffer.create 4096 in
  Buffer.add_string output
    "{-# OPTIONS --safe --without-K #-}\n\
     module implicit32 where\n\
     id : {A : Set} → A → A\n\
     id x = x\n\n\
     wide : ";
  for index = 0 to width - 1 do
    Printf.bprintf output "(A%d : Set) → " index
  done;
  Buffer.add_string output "A0 → A0\nwide ";
  for index = 0 to width - 1 do
    Printf.bprintf output "A%d " index
  done;
  Buffer.add_string output "x = id x\n";
  Buffer.contents output

let workloads () =
  let source = Source.of_string (source ()) in
  List.map (fun width -> pattern width) [ 8; 32; 128; 512 ]
  @ List.map (fun width -> pattern ~permuted:true width) [ 8; 32; 128; 512 ]
  @ [
      workload "agda_implicit_32"
        (fun iterations ->
          Stages.sum_operations
            (fun _ -> checked_declarations (Check.run source))
            iterations)
        (Array.make variants 2);
    ]
