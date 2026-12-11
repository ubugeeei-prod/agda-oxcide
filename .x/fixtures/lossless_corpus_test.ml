let describe, require, equal_int = Test.(describe, require, equal_int)
let equal_string, failf = Test.(equal_string, failf)

(* Every Agda file of the owned and pinned upstream corpora, and malformed
   variants of each, must come back byte for byte from the lossless token
   tree: through the green node's text, its streamed slices, the red views'
   ranges, and the inspection dump. The corpora are bounded below. *)

let max_files = 16_384
let max_file_bytes = 1024 * 1024
let max_corpus_bytes = 64 * 1024 * 1024

let () =
  describe "lossless corpus" @@ fun it ->
  let rec files directory =
    if not (Sys.file_exists directory) then []
    else
      Sys.readdir directory |> Array.to_list |> List.sort String.compare
      |> List.concat_map (fun name ->
             let path = Filename.concat directory name in
             if Sys.is_directory path then files path
             else if Filename.check_suffix name ".agda" then [ path ]
             else [])
  in
  let owned = files "owned" and upstream = files "git" in
  let corpus = owned @ upstream in
  let read path = In_channel.with_open_bin path In_channel.input_all in
  (* The tree section prints every leaf on its own row, four spaces deep,
     with the leaf's bytes escaped between the last pair of quotes. The next
     unindented row starts the following section. *)
  let dump_bytes dump =
    let output = Buffer.create 1024 in
    let rec leaves = function
      | row :: rest when String.starts_with ~prefix:"    " row ->
          let first = String.index row '"' + 1 in
          let payload = String.sub row first (String.length row - first - 1) in
          Buffer.add_string output (Scanf.unescaped payload);
          leaves rest
      | [] -> Buffer.contents output
      | row :: _ when row <> "" && row.[0] <> ' ' -> Buffer.contents output
      | row :: _ -> failf "unexpected dump row %S" row
    in
    match String.split_on_char '\n' dump with
    | "agx-ir lossless v1" :: "tree" :: root :: rest
      when String.starts_with ~prefix:"  root " root ->
        leaves rest
    | _ -> failf "expected a lossless tree"
  in
  let round_trip ~dump name text =
    let source = Source.of_string text in
    let tokens = Lex.scan source in
    let count = Lex.count tokens in
    let next = ref 0 in
    for index = 0 to count - 1 do
      let token = Lex.token tokens index in
      if token.#start <> !next || token.#length <= 0 then
        failf "%s: token %d does not continue the partition" name index;
      next := token.#start + token.#length
    done;
    if !next <> String.length text then
      failf "%s: the tokens cover %d of %d bytes" name !next
        (String.length text);
    let green = Lex.tree (Tree.create_store ~capacity:4096) tokens in
    equal_int ~expected:(String.length text) (Tree.width green);
    equal_string ~expected:text (Tree.to_string green);
    let streamed = Buffer.create (String.length text) in
    Tree.iter_tokens
      (fun source start length ->
        Buffer.add_string streamed
          (String.sub (Source.bytes source) start length))
      green;
    equal_string ~expected:text (Buffer.contents streamed);
    let root = Tree.root green in
    let leaves =
      Tree.Query.fold
        (fun index view ->
          match Tree.kind view with
          | Tree.Root | Tree.Group -> index
          | _ ->
              let token = Lex.token tokens index in
              if
                Tree.offset view <> token.#start
                || Tree.end_offset view <> token.#start + token.#length
              then failf "%s: leaf %d is placed off its token" name index;
              index + 1)
        0 root
    in
    equal_int ~expected:count leaves;
    if dump then
      let max_bytes = (64 * String.length text) + (64 * count) + 4096 in
      equal_string ~expected:text
        (dump_bytes (Lossless_dump.render_tokens ~max_bytes tokens))
  in
  it "should find the owned corpus within its bounds" (fun () ->
      require (List.length owned > 1000) "the owned corpus is missing";
      if Sys.file_exists "git/agda/test" then
        require (List.length upstream > 4000) "the upstream corpus is missing";
      require (List.length corpus <= max_files) "the corpus exceeds its bound");
  it "should round-trip every corpus file through the token tree and its dump"
    (fun () ->
      let total =
        List.fold_left
          (fun total path ->
            let text = read path in
            if String.length text > max_file_bytes then
              failf "%s exceeds the per-file bound" path;
            let total = total + String.length text in
            if total > max_corpus_bytes then
              failf "the corpus exceeds its bound";
            round_trip ~dump:true path text;
            total)
          0 corpus
      in
      require (total > 0) "no corpus bytes were read");
  it "should round-trip malformed variants of every corpus file" (fun () ->
      let random = Random.State.make [| 0x1e55; 11 |] in
      let damage =
        [| "\xff"; "\xc3"; "\xe2\x82"; "\x00"; "\r"; "{-"; "\""; "{!" |]
      in
      List.iter
        (fun path ->
          let text = read path in
          let length = String.length text in
          let at = if length = 0 then 0 else Random.State.int random length in
          (* A cut can split a scalar, a comment, a literal, or a CRLF. *)
          round_trip ~dump:false path (String.sub text 0 at);
          let inserted =
            damage.(Random.State.int random (Array.length damage))
          in
          round_trip ~dump:false path
            (String.sub text 0 at ^ inserted ^ String.sub text at (length - at)))
        corpus);
  it "should round-trip random bytes and the dump of every damaged prefix"
    (fun () ->
      let random = Random.State.make [| 0x1e55; 12 |] in
      for case = 1 to 2000 do
        let length = Random.State.int random 64 in
        let text =
          String.init length (fun _ -> Char.chr (Random.State.int random 256))
        in
        round_trip ~dump:true (Printf.sprintf "random case %d" case) text
      done)
