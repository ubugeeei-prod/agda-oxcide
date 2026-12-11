open Core
open Session

(* Pattern synonyms. [pattern yes a = true because ofʸ a] makes [yes a] stand
   for the pattern on the right, in patterns and in expressions. The right
   side is resolved where the synonym is declared, so it means there what it
   means everywhere, and is kept as a pattern with a variable for each
   parameter. *)

(* The shape ignores constructor names and compares parameters by position.
   Merge constructor candidates at each corresponding position. *)
let resolve e token = function
  | [] -> raise (Internal "empty pattern synonym overload")
  | first :: alternatives ->
      let different () =
        fail e token
          ("overloaded pattern synonym " ^ first.synonym_name
         ^ " has candidates with different shapes")
      in
      let merge synonym candidate =
        if List.length synonym.parameters <> List.length candidate.parameters
        then different ();
        let renames =
          List.map2
            (fun (name, visibility) (other, other_visibility) ->
              Core.tick e.core;
              if visibility <> other_visibility then different ();
              (other, name))
            synonym.parameters candidate.parameters
        in
        let rec patterns left right =
          Core.tick e.core;
          match (left, right) with
          | P_var (name, _), P_var (other, _)
            when List.assoc_opt other renames = Some name ->
              left
          | P_wild, P_wild | P_absurd _, P_absurd _ -> left
          | P_literal (left_atom, _), P_literal (right_atom, _)
            when Core.equal_literals left_atom right_atom ->
              left
          | P_con (ids, arguments, origin), P_con (others, rest, _)
            when List.length arguments = List.length rest ->
              let depth = Core.depth e.core in
              Core.enter e.core;
              let arguments =
                List.map2
                  (fun (left : arg_pattern) (right : arg_pattern) ->
                    if
                      left.visibility <> right.visibility
                      || left.argument <> right.argument
                    then different ();
                    { left with pattern = patterns left.pattern right.pattern })
                  arguments rest
              in
              Core.restore_depth e.core depth;
              let constructors = ids @ others in
              List.iter (fun _ -> Core.tick e.core) constructors;
              P_con (List.sort_uniq Int.compare constructors, arguments, origin)
          | _ -> different ()
        in
        {
          synonym with
          stands_for = patterns synonym.stands_for candidate.stands_for;
        }
      in
      List.fold_left merge first alternatives

(* Match the arguments a synonym is used with against its parameters. A
   hidden parameter takes a hidden argument, given by position or by the
   parameter's name, and is left out otherwise. The answer says what stands
   for each parameter and which explicit parameters have no argument. *)
let align ~visibility ~name (synonym : synonym) arguments =
  let rec go parameters arguments =
    match (parameters, arguments) with
    | [], [] -> Ok ([], [])
    | [], _ :: _ -> Error "is given too many arguments"
    | (parameter, wanted) :: parameters, argument :: rest
      when visibility argument = wanted
           &&
           match name argument with
           | None -> true
           | Some given -> String.equal given parameter ->
        Result.map
          (fun (given, missing) ->
            ((parameter, Some argument) :: given, missing))
          (go parameters rest)
    | (parameter, wanted) :: parameters, _ when wanted <> Explicit ->
        Result.map
          (fun (given, missing) -> ((parameter, None) :: given, missing))
          (go parameters arguments)
    | (parameter, _) :: parameters, [] ->
        Result.map
          (fun (given, missing) -> (given, parameter :: missing))
          (go parameters [])
    | _ :: _, _ :: _ -> Error "is given a hidden argument it does not take"
  in
  go synonym.parameters arguments

(* The pattern a synonym stands for, with the patterns it is used with in
   place of its parameters. A hidden parameter that was left out matches
   anything. Every position is that of the use: the synonym may have been
   declared in another source. *)
let rec instantiate token given = function
  | P_var (name, _) -> (
      match List.assoc_opt name given with
      | Some (Some (argument : arg_pattern)) -> argument.pattern
      | Some None | None -> P_wild)
  | P_wild -> P_wild
  | P_absurd _ -> P_absurd token
  | P_literal (literal, _) -> P_literal (literal, token)
  | P_con (ids, arguments, _) ->
      P_con
        ( ids,
          List.map
            (fun (argument : arg_pattern) ->
              {
                argument with
                pattern = instantiate token given argument.pattern;
                origin = token;
              })
            arguments,
          token )
  | (P_dot _ | P_as _) as pattern -> pattern

(* A synonym used as a pattern. *)
let pattern e token candidates (arguments : arg_pattern list) =
  let synonym = resolve e token candidates in
  match
    align
      ~visibility:(fun (argument : arg_pattern) -> argument.visibility)
      ~name:(fun (argument : arg_pattern) -> argument.argument)
      synonym arguments
  with
  | Ok (given, []) ->
      List.iter
        (fun synonym -> warn_named_use e token synonym.synonym_warning_id)
        candidates;
      instantiate token given synonym.stands_for
  | Ok (_, missing) ->
      fail e token
        (Printf.sprintf "the pattern synonym %s needs %d more argument%s"
           synonym.synonym_name (List.length missing)
           (if List.length missing = 1 then "" else "s"))
  | Error reason ->
      fail e token
        (Printf.sprintf "the pattern synonym %s %s" synonym.synonym_name reason)

(* What a declaration must satisfy: the right side is built from
   constructors, wildcards, and the parameters, each parameter once. *)
let validate e token (synonym : synonym) =
  let seen = ref [] in
  let rec walk = function
    | P_var (name, origin) ->
        if not (List.mem_assoc name synonym.parameters) then
          fail e origin
            (Printf.sprintf
               "%s is neither a constructor nor a parameter of the pattern \
                synonym %s"
               name synonym.synonym_name);
        if List.mem name !seen then
          fail e origin (Printf.sprintf "the parameter %s is used twice" name);
        seen := name :: !seen
    | P_wild | P_literal _ | P_absurd _ -> ()
    | P_con (_, arguments, _) ->
        List.iter
          (fun (argument : arg_pattern) -> walk argument.pattern)
          arguments
    | P_dot expr ->
        unsupported e expr.first "a dot pattern in a pattern synonym"
    | P_as (_, origin, _) ->
        unsupported e origin "an as-pattern in a pattern synonym"
  in
  walk synonym.stands_for;
  List.iter
    (fun (name, _) ->
      if not (List.mem name !seen) then
        fail e token
          (Printf.sprintf
             "the parameter %s of the pattern synonym %s is not used" name
             synonym.synonym_name))
    synonym.parameters
