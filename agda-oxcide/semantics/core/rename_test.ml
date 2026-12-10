open Test_support
open Term

let variable level = VRigid (level, [])
let set_value = VSort (VUniverse zero_level)

(* A spine is kept with the last argument first. *)
let spine arguments = List.rev_map (fun argument -> EApp argument) arguments

let escapes rename =
  raises ~expected:"Exit"
    ~matches:(function Exit -> true | _ -> false)
    (fun () -> ignore (rename () : term))

let mismatch rename =
  raises ~expected:"Term.Mismatch"
    ~matches:(function Mismatch -> true | _ -> false)
    (fun () -> ignore (rename () : term))

let distinct_variables_take_the_positions_they_are_given_in () =
  let st = create () in
  require
    (Rename.invert st (spine [ variable 3; variable 1 ])
    = Some (2, [ (1, 1); (3, 0) ]))
    "the arguments were not numbered in order";
  require (Rename.invert st [] = Some (0, [])) "an empty spine has no positions";
  require
    (Rename.position 3 [ (1, 1); (3, 0) ] = Some 0)
    "the first argument is at position 0";
  require
    (Rename.position 2 [ (1, 1); (3, 0) ] = None)
    "a variable that is no argument has no position";
  require
    (Rename.mapped 1 [ (1, 1); (3, 0) ] && not (Rename.mapped 2 [ (1, 1) ]))
    "membership in the map is by key"

let only_variables_and_their_projections_are_pattern_arguments () =
  let st = create () in
  require
    (Rename.invert st (spine [ variable 0; set_value ]) = None)
    "a sort was taken for a pattern argument";
  require
    (Rename.invert st [ EProj (0, 100) ] = None)
    "a projected metavariable was taken for a pattern";
  let projected field = VRigid (0, [ EProj (field, 100 + field) ]) in
  require
    (Rename.invert st (spine [ projected 0; projected 1 ])
    = Some (2, [ (Rename.projected_key 0 1, 1); (Rename.projected_key 0 0, 0) ])
    )
    "two projections of one variable are two arguments";
  (* The variable itself next to its projection is not a pattern, in either
     order: the two overlap. *)
  require
    (Rename.invert st (spine [ variable 0; projected 0 ]) = None)
    "a projection after its variable was taken for a pattern argument";
  require
    (Rename.invert st (spine [ projected 0; variable 0 ]) = None)
    "a variable after its projection was taken for a pattern argument";
  (* A variable's key is its number; the key of a projection is negative,
     so the two never meet. *)
  require
    (Rename.projected_key 0 0 < 0
    && Rename.projected_key 0 1 <> Rename.projected_key 1 0
    && Rename.projected_key 0 4095 <> Rename.projected_key 1 0)
    "the keys of projections are negative and distinct"

let a_variable_given_twice_has_no_position () =
  let st = create () in
  require
    (Rename.invert st (spine [ variable 0; variable 1; variable 0 ])
    = Some (3, [ (0, Rename.repeated); (1, 1); (0, 0) ]))
    "the repetition was not marked";
  (* The first entry found for the variable is the mark. *)
  require
    (Rename.position 0 [ (0, Rename.repeated); (1, 1); (0, 0) ]
    = Some Rename.repeated)
    "the repeated variable still has a position"

let a_frozen_metavariable_is_an_argument_like_a_variable () =
  let st = create () in
  let frozen = fresh_meta st in
  let open_ = fresh_meta st in
  freeze_meta st frozen;
  require
    (Rename.invert st (spine [ VFlex (frozen, []); variable 0 ])
    = Some (2, [ (0, 1); (Rename.frozen_key frozen, 0) ]))
    "a frozen metavariable was not taken for an argument";
  require
    (Rename.invert st (spine [ VFlex (open_, []) ]) = None)
    "an open metavariable was taken for an argument";
  require
    (Rename.frozen_key frozen < Rename.projected_key 1000 4095)
    "the key of a frozen metavariable is below every other key"

let a_value_is_renamed_into_the_parameters_of_a_solution () =
  let st = create () in
  let meta = fresh_meta st in
  let map = [ (1, 1); (3, 0) ] in
  (* With two parameters, position 0 is the outer one. *)
  require
    (Rename.rename st meta 2 4 map (variable 3) = Var 1)
    "the first argument is the outer parameter";
  require
    (Rename.rename st meta 2 4 map (variable 1) = Var 0)
    "the last argument is the inner parameter";
  require
    (Rename.rename st meta 2 4 map (VRigid (3, [ EApp (variable 1) ]))
    = App (Var 1, Var 0))
    "an application is renamed part by part";
  (* Under a binder the bound variable is the innermost. *)
  require
    (Rename.rename st meta 2 4 map
       (VLam (explicit "y", { env = []; body = Var 0 }))
    = Lam (explicit "y", Var 0))
    "a bound variable was renamed";
  require
    (Rename.rename st meta 2 4 map set_value = Sort (Universe (Def level_zero)))
    "a closed value changed"

let what_a_solution_cannot_say_is_refused () =
  let st = create () in
  let meta = fresh_meta st in
  let other = fresh_meta st in
  (* A variable that is not an argument escapes the solution's scope, *)
  escapes (fun () -> Rename.rename st meta 1 4 [ (3, 0) ] (variable 2));
  (* a repeated one has no position to stand for, *)
  escapes (fun () ->
      Rename.rename st meta 2 4 [ (3, Rename.repeated); (3, 0) ] (variable 3));
  (* and the metavariable itself would make the solution cyclic. *)
  mismatch (fun () -> Rename.rename st meta 1 4 [ (3, 0) ] (VFlex (meta, [])));
  require
    (Rename.rename st meta 1 4 [ (3, 0) ] (VFlex (other, [ EApp (variable 3) ]))
    = App (Meta other, Var 0))
    "another metavariable is kept, with its arguments renamed";
  (* A projection of a variable that is an argument by that projection only. *)
  let key = Rename.projected_key 2 1 in
  require
    (Rename.rename st meta 1 4 [ (key, 0) ] (VRigid (2, [ EProj (1, 101) ]))
    = Var 0)
    "a projected argument was not found";
  escapes (fun () ->
      Rename.rename st meta 1 4 [ (key, 0) ] (VRigid (2, [ EProj (0, 100) ])))

let free_variables_are_named_by_their_slots () =
  (* In a context of three slots the innermost index 0 is slot 2. *)
  require
    (List.sort Int.compare (Rename.free_variables 3 (App (Var 0, Var 2)))
    = [ 0; 2 ])
    "indices were not turned into slots";
  require
    (Rename.free_variables 3 (Lam (explicit "x", Var 0)) = [])
    "a bound variable was counted";
  require
    (Rename.free_variables 3 (Lam (explicit "x", App (Var 0, Var 1))) = [ 2 ])
    "a variable under a binder was not shifted back";
  require
    (Rename.free_variables 3 (Pi (explicit "x", Var 1, App (Var 2, Var 2)))
    = [ 1 ])
    "a variable was counted twice or missed in a function type";
  require
    (Rename.free_variables 3 (Sort (Universe (Var 2))) = [ 0 ])
    "a level variable was missed"

let complete_contexts_are_recognized_without_forcing_arguments () =
  List.iter
    (fun size ->
      let arguments = List.init size variable in
      require
        (Rename.full_context size (spine arguments))
        "a full context was missed";
      require
        (not (Rename.full_context (size + 1) (spine arguments)))
        "a context with a missing variable was accepted")
    [ 0; 1; 2; 32; 512 ];
  List.iter
    (fun arguments ->
      require
        (not (Rename.full_context 2 (spine arguments)))
        "a nonidentity substitution was accepted")
    [
      [ variable 0; variable 0 ];
      [ variable 1; variable 0 ];
      [ variable 0 ];
      [ variable 0; VRigid (1, [ EProj (0, 100) ]) ];
      [ variable 0; VFlex (0, []) ];
    ]

let full_context_renaming_agrees_with_the_general_algorithm () =
  List.iter
    (fun size ->
      let st = create () in
      let meta = fresh_meta st in
      let arguments = List.init size variable in
      let _, map = Option.get (Rename.invert st (spine arguments)) in
      let values =
        [
          set_value;
          variable 0;
          VRigid (0, [ EApp (variable (size - 1)); EProj (0, 100) ]);
          VLam
            ( explicit "x",
              { env = List.rev arguments; body = App (Var 0, Var 1) } );
          VPi (explicit "x", set_value, { env = []; body = Var 0 });
        ]
      in
      List.iter
        (fun value ->
          require
            (equal_terms
               (Rename.rename st meta size size map value)
               (Rename.rename_full st meta size value))
            "identity renaming changed the term")
        values;
      escapes (fun () -> Rename.rename_full st meta size (variable size));
      mismatch (fun () -> Rename.rename_full st meta size (VFlex (meta, []))))
    [ 1; 2; 16; 128 ]

let () =
  describe "rename"
    [
      it
        "should ensure that distinct variables take the positions they are \
         given in"
        distinct_variables_take_the_positions_they_are_given_in;
      it
        "should ensure that only variables and their projections are pattern \
         arguments"
        only_variables_and_their_projections_are_pattern_arguments;
      it "should ensure that a variable given twice has no position"
        a_variable_given_twice_has_no_position;
      it
        "should ensure that a frozen metavariable is an argument like a \
         variable"
        a_frozen_metavariable_is_an_argument_like_a_variable;
      it
        "should ensure that a value is renamed into the parameters of a \
         solution"
        a_value_is_renamed_into_the_parameters_of_a_solution;
      it "should ensure that what a solution cannot say is refused"
        what_a_solution_cannot_say_is_refused;
      it "should ensure that free variables are named by their slots"
        free_variables_are_named_by_their_slots;
      it "should ensure that full contexts are recognized exactly"
        complete_contexts_are_recognized_without_forcing_arguments;
      it
        "should ensure that full context renaming agrees with the general \
         algorithm"
        full_context_renaming_agrees_with_the_general_algorithm;
    ]
