type order = Unknown | Le | Lt

(* Row-major cells, one byte each: 0 unknown, 1 not larger, 2 smaller. A
   string is immutable, compact, and a valid hash-table key. *)
type matrix = { rows : int; columns : int; cells : string }

exception Resource_exhausted

let[@zero_alloc] code = function Unknown -> 0 | Le -> 1 | Lt -> 2
let[@zero_alloc] decode = function 0 -> Unknown | 1 -> Le | _ -> Lt

let[@zero_alloc] compose_order left right =
  match (left, right) with
  | Unknown, _ | _, Unknown -> Unknown
  | Lt, _ | _, Lt -> Lt
  | Le, Le -> Le

let[@zero_alloc] best left right =
  match (left, right) with
  | Lt, _ | _, Lt -> Lt
  | Le, _ | _, Le -> Le
  | Unknown, Unknown -> Unknown

let matrix ~rows ~columns cell =
  if rows < 0 || columns < 0 then
    invalid_arg "Size_change.matrix: negative size";
  let cells = Bytes.create (rows * columns) in
  for row = 0 to rows - 1 do
    for column = 0 to columns - 1 do
      Bytes.unsafe_set cells
        ((row * columns) + column)
        (Char.unsafe_chr (code (cell row column)))
    done
  done;
  { rows; columns; cells = Bytes.unsafe_to_string cells }

let rows matrix = matrix.rows
let columns matrix = matrix.columns

let[@zero_alloc] get matrix row column =
  if row < 0 || row >= matrix.rows || column < 0 || column >= matrix.columns
  then Unknown
  else
    decode
      (Char.code
         (String.unsafe_get matrix.cells ((row * matrix.columns) + column)))

(* [first] relates the middle function's arguments to the caller's parameters;
   [second] relates the callee's arguments to the middle function's
   parameters. The result relates the callee's arguments to the caller's
   parameters through every middle parameter. *)
(* On the cell codes, [compose_order] is 0 when either side is 0 and the
   larger code otherwise, and [best] is the larger code. Unknown cells of
   [second] contribute nothing, so their rows of [first] are skipped. *)
let compose ~first ~second =
  let rows = second.rows and columns = first.columns in
  let middles = min second.columns first.rows in
  let cells = Bytes.make (rows * columns) '\000' in
  for row = 0 to rows - 1 do
    let output = row * columns in
    for middle = 0 to middles - 1 do
      let left =
        Char.code
          (String.unsafe_get second.cells ((row * second.columns) + middle))
      in
      if left <> 0 then
        let input = middle * columns in
        for column = 0 to columns - 1 do
          let right =
            Char.code (String.unsafe_get first.cells (input + column))
          in
          if right <> 0 then
            let composed = if left > right then left else right in
            let cell = output + column in
            if composed > Char.code (Bytes.unsafe_get cells cell) then
              Bytes.unsafe_set cells cell (Char.unsafe_chr composed)
        done
    done
  done;
  { rows; columns; cells = Bytes.unsafe_to_string cells }

let equal left right =
  left.rows = right.rows
  && left.columns = right.columns
  && String.equal left.cells right.cells

let idempotent matrix = equal (compose ~first:matrix ~second:matrix) matrix

let decreases matrix =
  let found = ref false in
  for index = 0 to min matrix.rows matrix.columns - 1 do
    if get matrix index index = Lt then found := true
  done;
  !found

type edge = { caller : int; callee : int; relation : matrix }

(* Calls already recorded, compared without the polymorphic runtime
   comparison: the closure asks about every composed call. *)
module Calls = Hashtbl.MakePortable (struct
  type t = edge

  let equal left right =
    Int.equal left.caller right.caller
    && Int.equal left.callee right.callee
    && Int.equal left.relation.rows right.relation.rows
    && Int.equal left.relation.columns right.relation.columns
    && String.equal left.relation.cells right.relation.cells

  let hash edge =
    let cells = edge.relation.cells in
    let hash =
      ref ((edge.caller * 65599) + (edge.callee * 257) + edge.relation.rows)
    in
    for index = 0 to String.length cells - 1 do
      hash := (!hash * 31) + Char.code (String.unsafe_get cells index)
    done;
    !hash land max_int
end)

type t = {
  max_edges : int;
  known : unit Calls.t;
  outgoing : (int, edge list) Hashtbl.t;
  incoming : (int, edge list) Hashtbl.t;
  pending : edge Queue.t;
  mutable count : int;
}

let create ?(max_edges = 20_000) () =
  if max_edges < 0 then invalid_arg "Size_change.create: negative limit";
  (* Most groups are one function with a few calls; the tables grow. *)
  {
    max_edges;
    known = Calls.create 8;
    outgoing = Hashtbl.create 8;
    incoming = Hashtbl.create 8;
    pending = Queue.create ();
    count = 0;
  }

let edges graph = graph.count

let add graph ~caller ~callee relation =
  let edge = { caller; callee; relation } in
  if not (Calls.mem graph.known edge) then (
    if graph.count = graph.max_edges then raise Resource_exhausted;
    graph.count <- graph.count + 1;
    Calls.replace graph.known edge ();
    let push table key =
      Hashtbl.replace table key
        (edge :: Option.value (Hashtbl.find_opt table key) ~default:[])
    in
    push graph.outgoing caller;
    push graph.incoming callee;
    Queue.add edge graph.pending)

(* The strongly connected component of every function that makes or receives
   a call, named by its root, by Tarjan's algorithm with an explicit stack. *)
let components graph =
  let index = Hashtbl.create 64 in
  let low = Hashtbl.create 64 in
  let component = Hashtbl.create 64 in
  let stack = ref [] in
  let counter = ref 0 in
  let successors node =
    List.map
      (fun edge -> edge.callee)
      (Option.value (Hashtbl.find_opt graph.outgoing node) ~default:[])
  in
  let visit node frames =
    Hashtbl.replace index node !counter;
    Hashtbl.replace low node !counter;
    incr counter;
    stack := node :: !stack;
    (node, successors node) :: frames
  in
  let lower node value =
    if value < Hashtbl.find low node then Hashtbl.replace low node value
  in
  let rec run = function
    | [] -> ()
    | (node, next :: rest) :: frames ->
        let frames = (node, rest) :: frames in
        if not (Hashtbl.mem index next) then run (visit next frames)
        else (
          if not (Hashtbl.mem component next) then
            lower node (Hashtbl.find index next);
          run frames)
    | (node, []) :: frames ->
        (if Hashtbl.find low node = Hashtbl.find index node then
           let rec pop () =
             match !stack with
             | member :: rest ->
                 stack := rest;
                 Hashtbl.replace component member node;
                 if member <> node then pop ()
             | [] -> ()
           in
           pop ());
        (match frames with
        | (parent, _) :: _ -> lower parent (Hashtbl.find low node)
        | [] -> ());
        run frames
  in
  let start node _ = if not (Hashtbl.mem index node) then run (visit node []) in
  Hashtbl.iter start graph.outgoing;
  Hashtbl.iter start graph.incoming;
  component

(* A call between components is never part of a cycle, so it cannot repeat
   and never needs composing. Dropping such calls leaves every loop. *)
let keep_cycles graph =
  (* With only calls of functions to themselves, nothing is dropped. Most
     groups are one function, so they skip the search. *)
  if
    Queue.fold
      (fun found edge -> found || edge.caller <> edge.callee)
      false graph.pending
  then (
    let component = components graph in
    let inside edge =
      Hashtbl.find component edge.caller = Hashtbl.find component edge.callee
    in
    let filter table =
      let kept = Hashtbl.create (Hashtbl.length table) in
      Hashtbl.iter
        (fun key edges ->
          match List.filter inside edges with
          | [] -> ()
          | edges -> Hashtbl.replace kept key edges)
        table;
      Hashtbl.reset table;
      Hashtbl.iter (Hashtbl.replace table) kept
    in
    filter graph.outgoing;
    filter graph.incoming;
    let pending = Queue.create () in
    Queue.iter
      (fun edge -> if inside edge then Queue.add edge pending)
      graph.pending;
    Queue.clear graph.pending;
    Queue.transfer pending graph.pending;
    graph.count <-
      Hashtbl.fold
        (fun _ edges count -> count + List.length edges)
        graph.outgoing 0)

(* Close the graph under composition, then look for an idempotent loop without
   a strictly decreasing argument. Such a loop can repeat forever. *)
let check graph =
  keep_cycles graph;
  while not (Queue.is_empty graph.pending) do
    let edge = Queue.pop graph.pending in
    List.iter
      (fun next ->
        add graph ~caller:edge.caller ~callee:next.callee
          (compose ~first:edge.relation ~second:next.relation))
      (Option.value (Hashtbl.find_opt graph.outgoing edge.callee) ~default:[]);
    List.iter
      (fun previous ->
        add graph ~caller:previous.caller ~callee:edge.callee
          (compose ~first:previous.relation ~second:edge.relation))
      (Option.value (Hashtbl.find_opt graph.incoming edge.caller) ~default:[])
  done;
  let failing = ref None in
  Hashtbl.iter
    (fun _ edges ->
      List.iter
        (fun edge ->
          if
            edge.caller = edge.callee && idempotent edge.relation
            && not (decreases edge.relation)
          then
            match !failing with
            | Some other when other <= edge.caller -> ()
            | _ -> failing := Some edge.caller)
        edges)
    graph.outgoing;
  !failing
