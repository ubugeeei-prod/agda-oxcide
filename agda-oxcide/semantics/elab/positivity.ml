open Core
open Session

(* Strict positivity, as Agda checks it for a mutual group. Every datatype
   and record completed while some declaration of the group is still open
   joins the group. When nothing is open any more, [close] builds the
   occurrence graph of the group: an edge X → Y says that X occurs in the
   definition of Y, which is a constructor field of a datatype or record, or
   a clause of a function defined in the group. A datatype is rejected when
   a path from it back to itself passes through an edge that is not strictly
   positive. Declarations created by the group are discovered from the
   datatypes, so cycles through functions, such as [F = D] with [F] to the
   left of an arrow in [D], are found as well. *)

(* Where an occurrence stands. [Inside] is strictly positive; every other
   place names the first position that is not. *)
type place =
  | Inside
  | Left_of_arrow
  | Argument_of of int
  | Variable_argument
  | In_sort

let worse place reason = match place with Inside -> reason | _ -> place

(* Parameter positivity. A parameter is strictly positive when it occurs in
   the constructor fields only as the result of a function type, inside
   strictly positive parameters of a defined datatype, or in its own position
   of a recursive occurrence. *)

let rec occurs_in variable depth term =
  let occurs = occurs_in variable in
  match term with
  | Var index -> index = variable + depth
  | Def _ | Con _ | Meta _ | Lit _
  | Sort
      ( Omega _ | Strict_omega _ | Proposition_omega _ | Interval_universe
      | Level_universe | Size_universe ) ->
      false
  | Lam (_, body) -> occurs (depth + 1) body
  | Pi (_, domain, body) -> occurs depth domain || occurs (depth + 1) body
  | App (fn, argument) -> occurs depth fn || occurs depth argument
  | Proj (record, _, _) -> occurs depth record
  | Sort (Universe level | Proposition level | Strict level) ->
      occurs depth level

let rec parameter_positive e ~self variable depth term =
  let occurs = occurs_in variable in
  match term with
  | Pi (_, domain, codomain) ->
      (not (occurs depth domain))
      && parameter_positive e ~self variable (depth + 1) codomain
  | Lam (_, body) -> parameter_positive e ~self variable (depth + 1) body
  | _ -> (
      let head, arguments = Core.spine_view [] term in
      let absent () =
        List.for_all (fun argument -> not (occurs depth argument)) arguments
      in
      match head with
      | Var index when index - depth = variable -> absent ()
      | Def id -> (
          match datatype_of e id with
          (* Like upstream, an abstract datatype publishes no occurrence
             information outside its scope. *)
          | Some info when info.defined && not (Core.global e.core id).sealed ->
              List.for_all Fun.id
                (List.mapi
                   (fun position argument ->
                     if
                       position < Array.length info.positive
                       && info.positive.(position)
                     then parameter_positive e ~self variable depth argument
                     else not (occurs depth argument))
                   arguments)
          | Some info when id = self ->
              (* A recursive occurrence may pass a parameter along unchanged
                 in its own position. *)
              List.for_all Fun.id
                (List.mapi
                   (fun position argument ->
                     position = info.parameters - 1 - variable
                     && argument = Var (variable + depth)
                     || not (occurs depth argument))
                   arguments)
          | _ -> absent ())
      | _ -> not (occurs depth term))

(* The fields of a constructor, after its datatype parameters, as de Bruijn
   domains in order. Like upstream, which instantiates a definition fully
   before computing its occurrences, solved metavariables are replaced by
   their solutions: an implicit level argument elaborated inside a record
   field is a solved metavariable applied to the context. *)
let fields e constructor =
  let info = constructor_of e constructor in
  let rec skip count term =
    if count = 0 then term
    else
      match term with
      | Pi (_, _, body) -> skip (count - 1) body
      | _ -> raise (Internal "constructor parameter telescope")
  in
  let rec each depth remaining term acc =
    if remaining = 0 then List.rev acc
    else
      match term with
      | Pi (_, domain, rest) ->
          each (depth + 1) (remaining - 1) rest ((depth, domain) :: acc)
      | _ -> raise (Internal "constructor field telescope")
  in
  each 0 info.fields
    (skip info.parameters
       (Core.instantiate_solved e.core 0 (Core.global e.core constructor).type_))
    []

(* Which parameters of datatype [id] occur strictly positively in its
   constructor fields, given what [info.positive] of each datatype says. *)
let parameters e id (info : datatype) =
  let positive = Array.make info.parameters true in
  Array.iter
    (fun constructor ->
      List.iter
        (fun (depth, domain) ->
          for parameter = 0 to info.parameters - 1 do
            if
              positive.(parameter)
              && not
                   (parameter_positive e ~self:id
                      (info.parameters - 1 - parameter)
                      depth domain)
            then positive.(parameter) <- false
          done)
        (fields e constructor))
    info.constructors;
  positive

(* Record which parameters of a completed datatype occur strictly
   positively, and enter it in the open mutual group. [token] locates its
   definition and [origins] the type of each constructor for diagnostics.
   A record declared without [inductive] must not be recursive. The
   parameters are settled again with the whole group by [close]. *)
let complete ?(inductive = true) e token origins id =
  let info = Option.get (datatype_of e id) in
  info.positive <- parameters e id info;
  e.positivity_group <- (id, token, origins, inductive) :: e.positivity_group

(* Upstream computes the occurrences of the parameters of a mutual block
   from the occurrence graph of the whole block, so a parameter can pass
   through a datatype of the block that is defined later, as [A] passes
   through [A *] in [record _+ A] of [Data.List.Kleene.Base]. Start from
   every parameter of the group strictly positive and drop each one with
   an occurrence that is not, until nothing changes. This is the greatest
   fixed point; a cycle through strictly positive positions only keeps its
   parameters. Each round drops at least one parameter, so the rounds are
   bounded by the parameters of the group. *)
let settle e group =
  let infos =
    List.map (fun (id, _, _, _) -> (id, Option.get (datatype_of e id))) group
  in
  List.iter
    (fun (_, (info : datatype)) ->
      info.positive <- Array.make info.parameters true)
    infos;
  let rec round () =
    let changed =
      List.fold_left
        (fun changed (id, (info : datatype)) ->
          let positive = parameters e id info in
          if positive = info.positive then changed
          else (
            info.positive <- positive;
            true))
        false infos
    in
    if changed then round ()
  in
  round ()

(* The occurrence graph. Nodes are dense indices of globals of the group;
   [where] is the constructor whose field holds the occurrence, or -1 for a
   clause of a function. *)
type edge = { source : int; target : int; where : int; place : place }

let name e id = Core.short_name (Core.global e.core id).name

let describe_place e = function
  | Inside -> ""
  | Left_of_arrow -> " to the left of an arrow"
  | Argument_of id ->
      " in an argument of " ^ name e id ^ " not known to be strictly positive"
  | Variable_argument -> " in an argument of a bound variable"
  | In_sort -> " in a sort"

let describe_where e where =
  if where < 0 then " in a clause"
  else
    let constructor = constructor_of e where in
    match datatype_of e constructor.datatype with
    | Some { record = true; _ } -> ""
    | _ -> " in the type of the constructor " ^ name e where

(* Strongly connected components by Tarjan's algorithm with an explicit
   stack, so a long chain of definitions cannot exhaust the native stack. *)
let components count (successors : int list array) =
  let index = Array.make count (-1) in
  let low = Array.make count 0 in
  let component = Array.make count (-1) in
  let on_stack = Array.make count false in
  let stack = ref [] in
  let counter = ref 0 in
  let visit node frames =
    index.(node) <- !counter;
    low.(node) <- !counter;
    incr counter;
    stack := node :: !stack;
    on_stack.(node) <- true;
    (node, successors.(node)) :: frames
  in
  let rec run = function
    | [] -> ()
    | (node, next :: rest) :: frames ->
        let frames = (node, rest) :: frames in
        if index.(next) < 0 then run (visit next frames)
        else (
          if on_stack.(next) then low.(node) <- min low.(node) index.(next);
          run frames)
    | (node, []) :: frames ->
        (if low.(node) = index.(node) then
           let rec pop () =
             match !stack with
             | member :: rest ->
                 stack := rest;
                 on_stack.(member) <- false;
                 component.(member) <- node;
                 if member <> node then pop ()
             | [] -> ()
           in
           pop ());
        (match frames with
        | (parent, _) :: _ -> low.(parent) <- min low.(parent) low.(node)
        | [] -> ());
        run frames
  in
  for node = 0 to count - 1 do
    if index.(node) < 0 then run (visit node [])
  done;
  component

let check_group e start group =
  let core = e.core in
  let limit = Core.global_count core in
  let datatypes = Hashtbl.create 16 in
  List.iter
    (fun (id, token, origins, _) ->
      Hashtbl.replace datatypes id (token, origins))
    group;
  (* A global created by the group whose definition can mention the group:
     its datatypes and records, and its functions. *)
  let member id =
    id >= start && id < limit
    && (Hashtbl.mem datatypes id
       ||
       match (Core.global core id).definition with
       | Function _ -> true
       | _ -> false)
  in
  let dense = Hashtbl.create 16 in
  let ids = ref [||] in
  let count = ref 0 in
  let queue = Queue.create () in
  let node id =
    match Hashtbl.find_opt dense id with
    | Some index -> index
    | None ->
        let index = !count in
        if index = Array.length !ids then (
          let grown = Array.make (max 16 (2 * index)) 0 in
          Array.blit !ids 0 grown 0 index;
          ids := grown);
        !ids.(index) <- id;
        incr count;
        Hashtbl.replace dense id index;
        Queue.add id queue;
        index
  in
  let edges = ref [] in
  let known = Hashtbl.create 16 in
  let emit source target where place =
    let source = node source in
    let key = (source, target, place = Inside) in
    if not (Hashtbl.mem known key) then (
      Hashtbl.replace known key ();
      edges := { source; target; where; place } :: !edges)
  in
  (* Collect the occurrences of group members in [term], a part of the
     definition of node [target]. *)
  let rec scan target where place term =
    Core.tick core;
    let scan = scan target where in
    match term with
    | Pi (_, domain, codomain) ->
        scan (worse place Left_of_arrow) domain;
        scan place codomain
    | Lam (_, body) -> scan place body
    | Sort (Universe level | Proposition level | Strict level) ->
        scan (worse place In_sort) level
    | Sort
        ( Omega _ | Strict_omega _ | Proposition_omega _ | Interval_universe
        | Level_universe | Size_universe )
    | Lit _ | Var _ ->
        ()
    (* Upstream reads a projection as an elimination of its record value,
       which keeps the position of the value. *)
    | Proj (record, _, _) -> scan place record
    | Def _ | Con _ | Meta _ | App _ -> (
        let head, arguments = Core.spine_view [] term in
        match head with
        | Def id -> (
            if member id then emit id target where place;
            match datatype_of e id with
            (* An abstract datatype publishes no parameter positivity
               outside its scope. *)
            | Some info when info.defined && not (Core.global core id).sealed ->
                List.iteri
                  (fun position argument ->
                    if
                      position < Array.length info.positive
                      && info.positive.(position)
                    then scan place argument
                    else scan (worse place (Argument_of id)) argument)
                  arguments
            | _ -> (
                match Ids.find_opt e.session.fields id with
                | Some (owner, _) ->
                    (* The record value of a projection keeps its place;
                       the record's parameters do not. *)
                    let parameters =
                      match datatype_of e owner with
                      | Some info -> info.parameters
                      | None -> List.length arguments
                    in
                    List.iteri
                      (fun position argument ->
                        if position = parameters then scan place argument
                        else scan (worse place (Argument_of id)) argument)
                      arguments
                | None ->
                    List.iter (scan (worse place (Argument_of id))) arguments))
        | Con _ -> List.iter (scan place) arguments
        | Meta meta ->
            if Core.meta_solved core meta then
              scan place (Core.quote core 0 (Core.eval core [] (Meta meta)));
            List.iter (scan (worse place Variable_argument)) arguments
        | _ ->
            scan place head;
            List.iter (scan (worse place Variable_argument)) arguments)
  in
  let rec scan_tree target tree =
    Core.tick core;
    match tree with
    | Body term -> scan target (-1) Inside term
    | Bind rest -> scan_tree target rest
    | Bound (term, rest) ->
        scan target (-1) Inside term;
        scan_tree target rest
    | Split { branches; _ } ->
        Iarray.iter
          (function
            | Some (_, subtree) -> scan_tree target subtree | None -> ())
          branches
    | Split_literal { cases; fallback; _ } ->
        Iarray.iter (fun (_, subtree) -> scan_tree target subtree) cases;
        scan_tree target fallback
    | Unreachable -> ()
    (* A definition by copatterns is what the functions of its fields are. *)
    | Copattern { fields; _ } ->
        Iarray.iter
          (fun field ->
            if field <> Core.erased then scan target (-1) Inside (Def field))
          fields
  in
  (* Datatypes in definition order, so the first one is reported first. *)
  let ordered = List.sort compare (List.map (fun (id, _, _, _) -> id) group) in
  List.iter (fun id -> ignore (node id)) ordered;
  while not (Queue.is_empty queue) do
    let id = Queue.pop queue in
    let target = Hashtbl.find dense id in
    match (Core.global core id).definition with
    | Datatype info ->
        Array.iter
          (fun constructor ->
            List.iter
              (fun (_, domain) -> scan target constructor Inside domain)
              (fields e constructor))
          info.constructors
    | Function { tree = Some tree; _ } -> scan_tree target tree
    | Function { tree = None; constant = Some value; _ } ->
        scan target (-1) Inside (Core.quote core 0 value)
    | _ -> ()
  done;
  let count = !count and ids = !ids in
  let outgoing = Array.make count [] in
  List.iter
    (fun edge -> outgoing.(edge.source) <- edge :: outgoing.(edge.source))
    !edges;
  let component =
    components count (Array.map (List.map (fun edge -> edge.target)) outgoing)
  in
  let cyclic edge = component.(edge.source) = component.(edge.target) in
  let bad =
    List.filter (fun edge -> edge.place <> Inside && cyclic edge) !edges
  in
  let rejected id =
    let scc = component.(Hashtbl.find dense id) in
    List.find_opt (fun edge -> component.(edge.source) = scc) bad
  in
  match
    List.find_map
      (fun id -> Option.map (fun edge -> (id, edge)) (rejected id))
      ordered
  with
  | None ->
      (* A record that reaches itself, directly or through other definitions
         of the group, must declare its inductivity, as Agda requires. *)
      let size = Array.make count 0 in
      Array.iter (fun root -> size.(root) <- size.(root) + 1) component;
      let recursive id =
        let index = Hashtbl.find dense id in
        size.(component.(index)) > 1
        || List.exists (fun edge -> edge.target = index) outgoing.(index)
      in
      List.iter
        (fun (id, token, _, inductive) ->
          if (not inductive) && recursive id then
            fail e token
              ("Recursive record " ^ name e id
             ^ " needs to be declared as either inductive or coinductive"))
        (List.sort compare group)
  | Some (id, wrong) ->
      let first = Hashtbl.find dense id in
      let scc = component.(first) in
      (* The shortest path between two nodes of the component. *)
      let path from goal =
        let previous = Array.make count None in
        let seen = Array.make count false in
        let frontier = Queue.create () in
        seen.(from) <- true;
        Queue.add from frontier;
        while (not (Queue.is_empty frontier)) && not seen.(goal) do
          List.iter
            (fun edge ->
              if (not seen.(edge.target)) && component.(edge.target) = scc then (
                seen.(edge.target) <- true;
                previous.(edge.target) <- Some edge;
                Queue.add edge.target frontier))
            outgoing.(Queue.pop frontier)
        done;
        let rec back node acc =
          if node = from then acc
          else
            match previous.(node) with
            | Some edge -> back edge.source (edge :: acc)
            | None -> raise (Internal "positivity path")
        in
        back goal []
      in
      let cycle =
        path first wrong.source @ (wrong :: path wrong.target first)
      in
      let steps =
        List.map
          (fun edge ->
            describe_place e edge.place
            ^ describe_where e edge.where
            ^ " in the definition of "
            ^ name e ids.(edge.target))
          cycle
      in
      (* Point at the constructor type with the occurrence that is not
         strictly positive, or else at the reported definition. *)
      let location =
        let definition = fst (Hashtbl.find datatypes id) in
        if wrong.where < 0 then definition
        else
          let constructor = constructor_of e wrong.where in
          match Hashtbl.find_opt datatypes constructor.datatype with
          | Some (_, origins) when constructor.ordinal < Array.length origins ->
              origins.(constructor.ordinal)
          | _ -> definition
      in
      fail e location
        (name e id ^ " is not strictly positive, because it occurs"
        ^ String.concat ", which occurs" steps)

(* Check the open group when none of its declarations is open any more, or
   unconditionally with [force] at the end of a file. *)
let close ?(force = false) e =
  if
    force
    || e.pending = [] && e.headers = [] && e.nesting = 0
       && e.positivity_hold = 0
  then (
    let group = e.positivity_group and start = e.positivity_start in
    e.positivity_group <- [];
    e.positivity_start <- Core.global_count e.core;
    if group <> [] then (
      settle e group;
      check_group e start group))
