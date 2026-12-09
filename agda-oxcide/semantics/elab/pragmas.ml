open Core
open Session

let pragma_words e token =
  let text = text e token in
  if String.length text < 6 || not (String.ends_with ~suffix:"#-}" text) then
    fail e token "malformed pragma";
  String.sub text 3 (String.length text - 6)
  |> String.map (function '\n' | '\r' | '\t' -> ' ' | c -> c)
  |> String.split_on_char ' '
  |> List.filter (fun word -> word <> "")

let pragma e token =
  match pragma_words e token with
  | "OPTIONS" :: options ->
      List.iter
        (function
          | "--safe" -> e.safe <- true
          | "--without-K" | "--cubical-compatible" -> e.without_k <- true
          | "--with-K" -> e.without_k <- false
          | "--no-sized-types" | "--no-guardedness" | "--level-universe"
          | "--no-universe-polymorphism" | "--exact-split" | "--no-import-sorts"
          (* These enable features. Their constructs are separate errors
             until they are implemented, so the flag itself is harmless. *)
          | "--guardedness" | "--sized-types" | "--erasure" ->
              ()
          | option when String.starts_with ~prefix:"--warning=" option -> ()
          | option when String.starts_with ~prefix:"-W" option -> ()
          | option -> unsupported e token ("option " ^ option))
        options
  | [ "BUILTIN"; builtin; name ] -> (
      let core = e.core in
      let builtins = e.session.builtins in
      let function_ kind =
        match Scope.find e.scope name with
        | Some { entity = Global (id, _); _ } -> (
            match (Core.global core id).definition with
            | Function fn ->
                fn.builtin <- Some kind;
                Hashtbl.replace builtins builtin id
            | _ -> fail e token "this builtin must be a defined function")
        | _ -> fail e token ("not in scope: " ^ name)
      in
      let constructor () =
        match Scope.find e.scope name with
        | Some { entity = Constructors [ id ]; _ } -> id
        | _ -> fail e token ("expected a constructor: " ^ name)
      in
      let datatype () =
        match Scope.find e.scope name with
        | Some { entity = Global (id, _); _ } when datatype_of e id <> None ->
            (id, Option.get (datatype_of e id))
        | _ -> fail e token ("expected a datatype: " ^ name)
      in
      match builtin with
      | "NATURAL" -> (
          let id, info = datatype () in
          match info.constructors with
          | [| first; second |] ->
              let zero, suc =
                if (constructor_of e first).fields = 0 then (first, second)
                else (second, first)
              in
              if
                (constructor_of e zero).fields <> 0
                || (constructor_of e suc).fields <> 1
                || info.parameters <> 0 || info.indices <> 0
              then fail e token "NATURAL needs zero and successor constructors";
              Hashtbl.replace builtins "NATURAL" id;
              Hashtbl.replace builtins "ZERO" zero;
              Hashtbl.replace builtins "SUC" suc;
              Core.bind_naturals core ~zero ~suc
          | _ -> fail e token "NATURAL needs exactly two constructors")
      | "NATPLUS" -> function_ Nat_plus
      | "NATMINUS" -> function_ Nat_minus
      | "NATTIMES" -> function_ Nat_times
      | "NATEQUALS" -> function_ Nat_equal
      | "NATLESS" -> function_ Nat_less
      | "NATDIVSUCAUX" -> function_ Nat_div_helper
      | "NATMODSUCAUX" -> function_ Nat_mod_helper
      | "BOOL" | "LIST" | "MAYBE" | "UNIT" | "SIGMA" | "EQUALITY" ->
          let id, info = datatype () in
          Hashtbl.replace builtins builtin id;
          if builtin = "EQUALITY" then (
            if Array.length info.constructors <> 1 || info.indices <> 1 then
              fail e token "EQUALITY needs one constructor and one index";
            Hashtbl.replace builtins "REFL" info.constructors.(0))
      | "TRUE" ->
          let id = constructor () in
          Hashtbl.replace builtins builtin id;
          Core.bind_boolean core ~value:true id
      | "FALSE" ->
          let id = constructor () in
          Hashtbl.replace builtins builtin id;
          Core.bind_boolean core ~value:false id
      | _ -> unsupported e token ("builtin " ^ builtin))
  | ( "INLINE" | "NOINLINE" | "COMPILE" | "FOREIGN" | "DISPLAY" | "STATIC"
    | "WARNING_ON_USAGE" | "WARNING_ON_IMPORT" )
    :: _ ->
      ()
  | word :: _ -> unsupported e token ("pragma " ^ word)
  | [] -> fail e token "empty pragma"
