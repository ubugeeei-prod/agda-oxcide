open Core
open Session

(* Pattern synonyms. [pattern yes a = true because ofʸ a] makes [yes a] stand
   for the pattern on the right, in patterns and in expressions. The right
   side is resolved where the synonym is declared, so it means there what it
   means everywhere, and is kept as a pattern with a variable for each
   parameter. *)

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
let pattern e token (synonym : synonym) (arguments : arg_pattern list) =
  match
    align
      ~visibility:(fun (argument : arg_pattern) -> argument.visibility)
      ~name:(fun (argument : arg_pattern) -> argument.argument)
      synonym arguments
  with
  | Ok (given, []) -> instantiate token given synonym.stands_for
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
    | P_wild | P_absurd _ -> ()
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
