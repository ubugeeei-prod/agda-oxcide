let describe, require, equal_int = Test.(describe, require, equal_int)
let equal_string, invalid_argument = Test.(equal_string, invalid_argument)

let () =
  describe "alloc" @@ fun it ->
  it
    "should ensure that exhaustive capacity and alignment agree with arithmetic"
    (fun () ->
      for capacity = 0 to 64 do
        for prefix = 0 to capacity do
          List.iter
            (fun alignment ->
              for size = 0 to capacity + 1 do
                let arena = Alloc.create ~capacity in
                let _ = Alloc.alloc arena ~size:prefix ~alignment:1 in
                let start = (prefix + alignment - 1) / alignment * alignment in
                let expected = start <= capacity && size <= capacity - start in
                let before = Alloc.used arena in
                match Alloc.alloc arena ~size ~alignment with
                | allocation ->
                    require expected "an overflowing allocation succeeded";
                    equal_int ~expected:start allocation.#offset;
                    require
                      (Alloc.valid arena allocation)
                      "a new handle is invalid";
                    for index = 0 to size - 1 do
                      Alloc.set arena allocation index 'x'
                    done;
                    equal_string ~expected:(String.make size 'x')
                      (Alloc.copy arena allocation);
                    Alloc.reset arena;
                    require
                      (not (Alloc.valid arena allocation))
                      "reset revived an old handle";
                    invalid_argument (fun () ->
                        ignore (Alloc.copy arena allocation))
                | exception Alloc.Exhausted ->
                    require (not expected) "a fitting allocation was refused";
                    equal_int ~expected:before (Alloc.used arena)
              done)
            [ 1; 2; 4; 8; 16; 128 ]
        done
      done);
  it "should pad by the remainder that the padding model assumes" (fun () ->
      (* Conformance with `padding-bits` in alloc.agda: for a power-of-two
         alignment, -used land (alignment - 1) is the remainder form. *)
      let alignments = List.init 21 (fun shift -> 1 lsl shift) in
      let used =
        List.init 4097 Fun.id
        @ [ Sys.max_string_length - 1; Sys.max_string_length; max_int / 2 ]
      in
      List.iter
        (fun alignment ->
          List.iter
            (fun used ->
              equal_int
                ~expected:((alignment - (used mod alignment)) mod alignment)
                (-used land (alignment - 1)))
            used)
        alignments);
  it "should ensure that reset returns the whole capacity" (fun () ->
      let arena = Alloc.create ~capacity:8 in
      let _ = Alloc.alloc arena ~size:8 ~alignment:1 in
      Alloc.reset arena;
      equal_int ~expected:0 (Alloc.used arena);
      equal_int ~expected:8 (Alloc.capacity arena);
      let again = Alloc.alloc arena ~size:8 ~alignment:1 in
      equal_int ~expected:0 again.#offset;
      equal_int ~expected:8 (Alloc.used arena));
  (* Every byte of an allocation after the start of the arena is its own. *)
  it "should ensure that bytes are read where they were written" (fun () ->
      let arena = Alloc.create ~capacity:16 in
      let _ = Alloc.alloc arena ~size:3 ~alignment:1 in
      let allocation = Alloc.alloc arena ~size:5 ~alignment:4 in
      equal_int ~expected:4 allocation.#offset;
      for index = 0 to 4 do
        Alloc.set arena allocation index (Char.chr (Char.code 'a' + index))
      done;
      for index = 0 to 4 do
        require
          (Alloc.get arena allocation index = Char.chr (Char.code 'a' + index))
          (Printf.sprintf "byte %d was not read where it was written" index)
      done;
      equal_string ~expected:"abcde" (Alloc.copy arena allocation));
  it "should ensure that handles are scoped to their owner" (fun () ->
      let arena = Alloc.create ~capacity:8 in
      let other = Alloc.create ~capacity:8 in
      let allocation = Alloc.alloc arena ~size:1 ~alignment:1 in
      require (not (Alloc.valid other allocation)) "a foreign handle is valid";
      invalid_argument (fun () -> ignore (Alloc.copy other allocation)));
  it "should ensure that byte access respects allocation bounds" (fun () ->
      let arena = Alloc.create ~capacity:8 in
      let allocation = Alloc.alloc arena ~size:1 ~alignment:1 in
      Alloc.set arena allocation 0 'x';
      require (Alloc.get arena allocation 0 = 'x') "byte write was lost";
      List.iter
        (fun index ->
          invalid_argument (fun () -> Alloc.set arena allocation index 'y');
          invalid_argument (fun () -> ignore (Alloc.get arena allocation index)))
        [ -1; 1; min_int; max_int ];
      equal_string ~expected:"x" (Alloc.copy arena allocation));
  it "should ensure that invalid parameters preserve the cursor" (fun () ->
      let invalid_allocation exercise =
        invalid_argument (fun () ->
            let _ = exercise () in
            ())
      in
      let arena = Alloc.create ~capacity:8 in
      List.iter
        (fun alignment ->
          invalid_allocation (fun () -> Alloc.alloc arena ~size:1 ~alignment);
          equal_int ~expected:0 (Alloc.used arena))
        [ 0; -1; 3; max_int ];
      invalid_allocation (fun () -> Alloc.alloc arena ~size:(-1) ~alignment:1);
      equal_int ~expected:0 (Alloc.used arena);
      invalid_argument (fun () -> ignore (Alloc.create ~capacity:(-1))))
