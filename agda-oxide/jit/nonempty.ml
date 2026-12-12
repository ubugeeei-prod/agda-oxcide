(* The retained input is immutable. A validated nonempty Nat vector supplies
   its predecessor index from its length, and its head from element zero. *)
type t = int iarray

let of_naturals xs =
  if Iarray.length xs > 0 && Iarray.for_all (fun n -> n >= 0) xs then Some xs
  else None

let head xs = Iarray.get xs 0

type slot = Length | Flag | Vector | Head | Tail | Literal of int

let refuse () =
  Scalar.unsupported "expected a nonempty indexed Nat vector projection"

(* Check the family structurally, including both constructor result indices.
   This admits local Vec declarations with different names. *)
let layout checked vec nat zero suc =
  let application parameter index = function
    | Core.App (Core.App (Core.Def id, Core.Var p), i) ->
        id = vec && p = parameter && index i
    | _ -> false
  in
  let is_zero = function
    | Core.Lit (Core.Nat 0) -> true
    | Con c -> c = zero
    | _ -> false
  in
  let is_tail = function Core.Var 1 -> true | _ -> false in
  let is_successor = function
    | Core.App (Core.Con c, Core.Var 2) -> c = suc
    | _ -> false
  in
  let constructor id ordinal fields =
    match Scalar.definition checked id with
    | signature, Core.Constructor info
      when info.datatype = vec && info.ordinal = ordinal && info.parameters = 1
           && info.fields = fields ->
        signature
    | _ -> refuse ()
  in
  match Scalar.definition checked vec with
  | ( _,
      Core.Datatype
        {
          defined = true;
          record = false;
          parameters = 1;
          indices = 1;
          constructors = [| nil; cons |];
          _;
        } ) -> (
      match (constructor nil 0 0, constructor cons 1 3) with
      | ( Core.Pi (_, _, nil_result),
          Core.Pi
            ( _,
              _,
              Core.Pi
                ( _,
                  Core.Def n,
                  Core.Pi
                    (element, Core.Var 1, Core.Pi (tail, tail_type, cons_result))
                ) ) )
        when n = nat && (not element.irrelevant) && (not element.erased)
             && (not tail.irrelevant) && (not tail.erased)
             && application 0 is_zero nil_result
             && application 2 is_tail tail_type
             && application 3 is_successor cons_result ->
          ()
      | _ -> refuse ())
  | _ -> refuse ()

let project checked ~entry vector =
  match Scalar.definition checked entry with
  | ( Core.Pi
        ( index,
          Core.Def nat,
          Core.Pi
            ( flag,
              Core.Def bool,
              Core.Pi
                ( xs,
                  Core.App
                    ( Core.App (Core.Def vec, Core.Def element),
                      Core.App (Core.Con succ, Core.Var 1) ),
                  Core.Def result ) ) ),
      Core.Function { tree = Some tree; constant = None; builtin = None } )
    when index.visibility = Core.Implicit
         && flag.visibility = Core.Explicit
         && xs.visibility = Core.Explicit
         && (not flag.irrelevant) && (not xs.irrelevant) && (not flag.erased)
         && (not xs.erased) && nat = result && nat = element ->
      let numbers = Scalar.natural_layout checked nat in
      if numbers.suc <> succ then refuse ();
      ignore (Scalar.boolean_layout checked bool);
      layout checked vec nat numbers.zero succ;
      let remaining = ref 256 in
      let slot env i =
        match List.nth_opt env i with Some s -> s | None -> refuse ()
      in
      let operand env = function
        | Core.Var i when i >= 0 -> slot env i
        | Core.Lit (Core.Nat n) when n >= 0 -> Literal n
        | Core.Con c when c = numbers.zero -> Literal 0
        | _ -> refuse ()
      in
      let rec run input env size args tree =
        if !remaining = 0 then
          raise_notrace (Scalar.Refused Scalar.Resource_limit);
        decr remaining;
        match (tree, args) with
        | Core.Bind next, x :: rest -> run input (x :: env) (size + 1) rest next
        | Core.Bound (term, next), _ ->
            run input (operand env term :: env) (size + 1) args next
        | Core.Split { slot = i; data; branches; _ }, _ when i >= 0 && i < size
          -> (
            match (slot env (size - 1 - i), branches) with
            | Flag, [: Some (0, no); Some (0, yes) :] when data = bool ->
                run input env size args (if input then yes else no)
            | Vector, [: None; Some (3, cons) :] when data = vec ->
                run input (Tail :: Head :: Length :: env) (size + 3) args cons
            | _ -> refuse ())
        | Core.Body body, [] -> (
            match operand env body with
            | Head -> head vector
            | Literal n -> n
            | _ -> refuse ())
        | _ -> refuse ()
      in
      let run input = run input [] 0 [ Length; Flag; Vector ] tree in
      let no = run false in
      (no, run true)
  | _ -> refuse ()
