type order = Unknown | Le | Lt

(* Dense cells use one byte: 0 unknown, 1 not larger, 2 smaller. Sparse rows
   keep only the known cells, packed as their column and order. *)
type sparse = { offsets : int array; entries : int array }
type cells = Dense of string | Sparse of sparse
type matrix = { rows : int; columns : int; cells : cells }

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

let validate_dimensions rows columns =
  if rows < 0 || columns < 0 then
    invalid_arg "Size_change.matrix: negative size"

let[@inline always] uses_dense_rows ~rows ~columns =
  (rows <= 128 && columns <= 128) || columns = 0 || rows <= 16384 / columns

let matrix_rows ~rows ~columns (row @ local) =
  validate_dimensions rows columns;
  let write index (push @ local) =
    let previous = ref (-1) in
    row index (stack_ fun column order ->
        if column <= !previous || column >= columns then
          invalid_arg
            "Size_change.matrix_rows: unordered or out-of-range column";
        previous := column;
        push column order)
    [@nontail]
  in
  if uses_dense_rows ~rows ~columns then (
    let cells = Bytes.make (rows * columns) '\000' in
    for index = 0 to rows - 1 do
      let start = index * columns in
      write index (fun column order ->
          Bytes.unsafe_set cells (start + column) (Char.unsafe_chr (code order)))
    done;
    { rows; columns; cells = Dense (Bytes.unsafe_to_string cells) })
  else (
    if rows >= Sys.max_array_length || columns > max_int lsr 2 then
      raise Resource_exhausted;
    let offsets = Array.make (rows + 1) 0 in
    let entries = ref (Array.make rows 0) in
    let count = ref 0 in
    let push column order =
      if order <> Unknown then (
        let length = Array.length !entries in
        if !count = length then (
          if length = Sys.max_array_length then raise Resource_exhausted;
          let capacity = length + min length (Sys.max_array_length - length) in
          let grown = Array.make capacity 0 in
          Array.blit !entries 0 grown 0 length;
          entries := grown);
        !entries.(!count) <- (column lsl 2) lor code order;
        incr count)
    in
    for index = 0 to rows - 1 do
      write index push;
      offsets.(index + 1) <- !count
    done;
    {
      rows;
      columns;
      cells = Sparse { offsets; entries = Array.sub !entries 0 !count };
    })

let matrix ~rows ~columns cell =
  validate_dimensions rows columns;
  if not (uses_dense_rows ~rows ~columns) then
    matrix_rows ~rows ~columns (fun row emit ->
        for column = 0 to columns - 1 do
          emit column (cell row column)
        done)
  else
    let cells = Bytes.create (rows * columns) in
    for row = 0 to rows - 1 do
      for column = 0 to columns - 1 do
        Bytes.unsafe_set cells
          ((row * columns) + column)
          (Char.unsafe_chr (code (cell row column)))
      done
    done;
    { rows; columns; cells = Dense (Bytes.unsafe_to_string cells) }

let rows matrix = matrix.rows
let columns matrix = matrix.columns

let[@zero_alloc] get matrix row column =
  if row < 0 || row >= matrix.rows || column < 0 || column >= matrix.columns
  then Unknown
  else
    match matrix.cells with
    | Dense cells ->
        decode
          (Char.code
             (String.unsafe_get cells ((row * matrix.columns) + column)))
    | Sparse { offsets; entries } ->
        let rec search start stop =
          if start >= stop then Unknown
          else
            let middle = start + ((stop - start) lsr 1) in
            let entry = Array.unsafe_get entries middle in
            let index = entry lsr 2 in
            if index = column then decode (entry land 3)
            else if index < column then search (middle + 1) stop
            else search start middle
        in
        search
          (Array.unsafe_get offsets row)
          (Array.unsafe_get offsets (row + 1))

(* [first] relates the middle function's arguments to the caller's parameters;
   [second] relates the callee's arguments to the middle function's
   parameters. The result relates the callee's arguments to the caller's
   parameters through every middle parameter. *)
(* On the cell codes, [compose_order] is 0 when either side is 0 and the
   larger code otherwise, and [best] is the larger code. Unknown cells of
   [second] contribute nothing, so their rows of [first] are skipped. *)
let compose_dense first second first_cells second_cells =
  let rows = second.rows and columns = first.columns in
  let middles = min second.columns first.rows in
  let cells = Bytes.make (rows * columns) '\000' in
  for row = 0 to rows - 1 do
    let output = row * columns in
    for middle = 0 to middles - 1 do
      let left =
        Char.code
          (String.unsafe_get second_cells ((row * second.columns) + middle))
      in
      if left <> 0 then
        let input = middle * columns in
        for column = 0 to columns - 1 do
          let right =
            Char.code (String.unsafe_get first_cells (input + column))
          in
          if right <> 0 then
            let composed = if left > right then left else right in
            let cell = output + column in
            if composed > Char.code (Bytes.unsafe_get cells cell) then
              Bytes.unsafe_set cells cell (Char.unsafe_chr composed)
        done
    done
  done;
  { rows; columns; cells = Dense (Bytes.unsafe_to_string cells) }

let visit_row matrix row visit =
  match matrix.cells with
  | Dense cells ->
      let start = row * matrix.columns in
      for column = 0 to matrix.columns - 1 do
        let code = Char.code (String.unsafe_get cells (start + column)) in
        if code <> 0 then visit column code
      done
  | Sparse { offsets; entries } ->
      for slot = offsets.(row) to offsets.(row + 1) - 1 do
        let entry = entries.(slot) in
        visit (entry lsr 2) (entry land 3)
      done

let compose ~first ~second =
  let rows = second.rows and columns = first.columns in
  match (first.cells, second.cells) with
  | Dense left, Dense right when uses_dense_rows ~rows ~columns ->
      compose_dense first second left right
  | _ ->
      let codes = Bytes.make columns '\000' in
      let touched = Array.make columns 0 in
      matrix_rows ~rows ~columns (fun row emit ->
          let count = ref 0 in
          visit_row second row (fun middle left ->
              if middle < first.rows then
                visit_row first middle (fun column right ->
                    let old = Char.code (Bytes.unsafe_get codes column) in
                    if old = 0 then (
                      touched.(!count) <- column;
                      incr count);
                    let value = max left right in
                    if value > old then
                      Bytes.unsafe_set codes column (Char.unsafe_chr value)));
          let emit_column column =
            emit column (decode (Char.code (Bytes.unsafe_get codes column)));
            Bytes.unsafe_set codes column '\000'
          in
          if !count = 1 then emit_column touched.(0) [@nontail]
          else if !count > 1 then (
            let sorted = Array.sub touched 0 !count in
            Array.sort Int.compare sorted;
            for slot = 0 to !count - 1 do
              emit_column sorted.(slot)
            done))

let equal left right =
  left.rows = right.rows
  && left.columns = right.columns
  &&
  match (left.cells, right.cells) with
  | Dense left, Dense right -> String.equal left right
  | Sparse left, Sparse right ->
      Array.equal Int.equal left.offsets right.offsets
      && Array.equal Int.equal left.entries right.entries
  | _ -> false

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
    && equal left.relation right.relation

  let hash edge =
    let hash =
      ref ((edge.caller * 65599) + (edge.callee * 257) + edge.relation.rows)
    in
    let add value = hash := (!hash * 31) + value in
    (match edge.relation.cells with
    | Dense cells ->
        for index = 0 to String.length cells - 1 do
          add (Char.code (String.unsafe_get cells index))
        done
    | Sparse { offsets; entries } ->
        Array.iter add offsets;
        Array.iter add entries);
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
