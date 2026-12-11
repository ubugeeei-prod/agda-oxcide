open Agx_cli
open Cli_io

let describe, equal_int, equal_string = Test.(describe, equal_int, equal_string)
let fail, require, assert_eq = Test.(fail, require, assert_eq)

let () =
  describe "CLI I/O" @@ fun it ->
  (* A plain, non-terminal console that only writes. *)
  let console write =
    {
      write;
      flush = (fun _ -> ());
      stderr_is_terminal = (fun () -> false);
      use_binary_streams = (fun () -> ());
      serve_lsp = (fun _ -> fail "unexpected LSP session");
      link = (fun ~output:_ _ -> fail "unexpected link");
    }
  in
  it
    "should check an in-memory import with the same limits and order in \
     parallel" (fun () ->
      let root = Filename.concat "virtual" "Root.agda" in
      let other = Filename.concat "virtual" "Other.agda" in
      let dependency = Filename.concat "include" "Dependency.agda" in
      let fallback = Filename.concat "fallback" "Dependency.agda" in
      let imported = "module Dependency where\nU : Set₁\nU = Set\n" in
      let files =
        [
          (root, "module Root where\nimport Dependency\n");
          (other, "module Other where\n");
          (dependency, imported);
          (fallback, "module Dependency where\nbad :\n");
        ]
      in
      let read : type a. a input -> limit:int -> (a, read_error) result =
       fun input ~limit ->
        let source text =
          if String.length text > limit then Error Input_limit
          else Ok (Source.of_string text)
        in
        match input with
        | Stdin -> Error (Io_error "unexpected standard input")
        | File path -> (
            match List.assoc_opt path files with
            | Some text -> source text
            | None -> Error (Io_error "missing in-memory file"))
        | Import path -> (
            match List.assoc_opt path files with
            | Some text -> Result.map Option.some (source text)
            | None -> Ok None)
      in
      let run jobs limit =
        let out = Buffer.create 128 and err = Buffer.create 128 in
        let console =
          console (fun stream text ->
              Buffer.add_string
                (match stream with Stdout -> out | Stderr -> err)
                text)
        in
        let status =
          Cli.run ~reader:{ read } ~console
            [|
              "agx";
              "check";
              "--jobs";
              jobs;
              "--max-bytes";
              string_of_int limit;
              "--include";
              "include";
              "--include";
              "fallback";
              other;
              root;
            |]
        in
        (status, Buffer.contents out, Buffer.contents err)
      in
      let checked path = Printf.sprintf "checked %s (0 definitions)\n" path in
      List.iter
        (fun jobs ->
          let exact = String.length imported in
          let status, out, err = run jobs exact in
          equal_int ~expected:0 status;
          equal_string ~expected:(checked other ^ checked root) out;
          equal_string ~expected:"" err;
          let status, out, err = run jobs (exact - 1) in
          equal_int ~expected:3 status;
          equal_string ~expected:(checked other) out;
          equal_string
            ~expected:(dependency ^ ": resource: source byte budget exhausted\n")
            err)
        [ "1"; "2" ]);
  it "should report an output failure as an I/O error" (fun () ->
      let reader = { read = (fun _ ~limit:_ -> failwith "unexpected read") } in
      let err = Buffer.create 32 in
      let console =
        console (fun stream text ->
            match stream with
            | Stdout -> raise (Sys_error "output closed")
            | Stderr -> Buffer.add_string err text)
      in
      let status = Cli.run ~reader ~console [| "agx"; "--version" |] in
      equal_int ~expected:4 status;
      equal_string ~expected:"agx: io: output closed\n" (Buffer.contents err));
  it "should preserve UTF-8 while bounding an I/O failure to one line"
    (fun () ->
      let visible = "read\n\127" ^ String.make 4089 'x' in
      let reader =
        { read = (fun _ ~limit:_ -> Error (Io_error (visible ^ "猫discarded"))) }
      in
      let err = Buffer.create 128 in
      let console =
        console (fun stream text ->
            match stream with
            | Stdout -> fail "I/O failure produced output"
            | Stderr -> Buffer.add_string err text)
      in
      let status = Cli.run ~reader ~console [| "agx"; "check"; "bad.agda" |] in
      equal_int ~expected:4 status;
      equal_string
        ~expected:("bad.agda: io: read??" ^ String.make 4089 'x' ^ "\n")
        (Buffer.contents err));
  it "should widen the major heap only for one-shot checks without an override"
    (fun () ->
      let overhead ?runtime_parameters words =
        Cli.batch_space_overhead
          (Array.of_list ("agx" :: words))
          ~runtime_parameters
      in
      let widened = overhead [ "check"; "A.agda" ] in
      require (Option.is_some widened) "check kept the runtime default";
      List.iter
        (fun words ->
          assert_eq ~expected:widened (overhead words);
          assert_eq ~expected:widened
            (overhead ~runtime_parameters:"v=0x2000,s=256k" words))
        [
          [ "prove"; "A.agda" ];
          [ "run"; "A.agda" ];
          [ "build"; "-o"; "a"; "A.agda" ];
          [ "build"; "object"; "A.agda" ];
          [ "dump"; "hir"; "A.agda" ];
          [ "dump"; "clif"; "A.agda" ];
        ];
      List.iter
        (fun words -> assert_eq ~expected:None (overhead words))
        [
          [ "lsp" ];
          [ "fmt"; "A.agda" ];
          [ "lint"; "A.agda" ];
          [ "dump"; "lossless"; "A.agda" ];
          [ "--version" ];
          [];
        ];
      List.iter
        (fun runtime_parameters ->
          assert_eq ~expected:None
            (overhead ~runtime_parameters [ "check"; "A.agda" ]))
        [ "o=80"; "s=256k,o=320"; "v=0x2000,o=90,b" ])
