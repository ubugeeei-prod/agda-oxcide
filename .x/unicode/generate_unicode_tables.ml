let unicode_length = 0x110000
let page_width = 256

let initialize table value =
  for scalar = 0 to unicode_length - 1 do
    Bytes.set_int32_le table (4 * scalar) (Int32.of_int (value scalar))
  done

let flags category =
  let printable =
    match category.[0] with
    | 'L' | 'M' | 'N' | 'P' | 'S' -> true
    | _ -> category = "Zs"
  in
  (if category = "Ll" then 1 else 0)
  lor (if category.[0] = 'L' then 2 else 0)
  lor (if printable then 4 else 0)
  lor if category = "Zs" then 8 else 0

let hex raw = int_of_string ("0x" ^ raw)

let flags_and_mappings file =
  let properties = Bytes.make unicode_length '\000' in
  let uppercase = Bytes.create (4 * unicode_length) in
  let lowercase = Bytes.create (4 * unicode_length) in
  initialize uppercase Fun.id;
  initialize lowercase Fun.id;
  let first = ref None in
  let map table scalar raw =
    if raw <> "" then
      Bytes.set_int32_le table (4 * scalar) (Int32.of_int (hex raw))
  in
  In_channel.with_open_text file (fun file ->
      let rec next () =
        match In_channel.input_line file with
        | None -> ()
        | Some line ->
            let fields = Array.of_list (String.split_on_char ';' line) in
            let scalar = hex fields.(0) in
            let bits = flags fields.(2) in
            let name = fields.(1) in
            (if String.ends_with ~suffix:", First>" name then
               first := Some scalar
             else
               let from =
                 if String.ends_with ~suffix:", Last>" name then
                   match !first with
                   | Some scalar ->
                       first := None;
                       scalar
                   | None -> failwith "range end without a beginning"
                 else scalar
               in
               Bytes.fill properties from (scalar - from + 1) (Char.chr bits);
               map uppercase scalar fields.(12);
               map lowercase scalar fields.(13));
            next ()
      in
      next ());
  for scalar = 9 to 13 do
    Bytes.set properties scalar (Char.chr 8)
  done;
  (properties, uppercase, lowercase)

let verify reference properties uppercase lowercase =
  let expected = In_channel.with_open_bin reference In_channel.input_all in
  if String.length expected <> unicode_length * 9 then
    failwith "incorrect Unicode oracle length";
  let changes = ref 0 in
  for scalar = 0 to unicode_length - 1 do
    let position = scalar * 9 in
    let m = position + 1 and n = position + 5 in
    if
      Bytes.get properties scalar <> expected.[position]
      || Bytes.get_int32_le uppercase (4 * scalar)
         <> String.get_int32_le expected m
      || Bytes.get_int32_le lowercase (4 * scalar)
         <> String.get_int32_le expected n
    then (
      incr changes;
      if !changes <= 20 then
        Printf.eprintf
          "mismatch U+%04X properties %02x/%02x upper %lx/%lx lower %lx/%lx\n"
          scalar
          (Char.code (Bytes.get properties scalar))
          (Char.code expected.[position])
          (Bytes.get_int32_le uppercase (4 * scalar))
          (String.get_int32_le expected m)
          (Bytes.get_int32_le lowercase (4 * scalar))
          (String.get_int32_le expected n))
  done;
  if !changes <> 0 then failwith (Printf.sprintf "%d mismatches" !changes)

let emit_string name bytes =
  Printf.printf "let %s =\n  \"" name;
  let length = String.length bytes in
  let rec write start =
    let count = min 18 (length - start) in
    (* OCaml strips horizontal whitespace after a line continuation. *)
    if count > 0 && bytes.[start] = ' ' then (
      print_string "\\032";
      print_string (String.escaped (String.sub bytes (start + 1) (count - 1))))
    else print_string (String.escaped (String.sub bytes start count));
    if start + count < length then (
      print_string "\\\n   ";
      write (start + count))
  in
  write 0;
  print_endline "\"\n"

let emit_pages name width bytes =
  let page_bytes = page_width * width in
  let pages = Bytes.create (unicode_length / page_width) in
  let cache = Hashtbl.create 64 in
  let data = Buffer.create page_bytes in
  for page = 0 to Bytes.length pages - 1 do
    let contents = Bytes.sub_string bytes (page * page_bytes) page_bytes in
    let index =
      match Hashtbl.find_opt cache contents with
      | Some index -> index
      | None ->
          let index = Hashtbl.length cache in
          Hashtbl.add cache contents index;
          Buffer.add_string data contents;
          index
    in
    Bytes.set pages page (Char.chr index)
  done;
  emit_string (name ^ "_pages") (Bytes.unsafe_to_string pages);
  emit_string (name ^ "_data") (Buffer.contents data)

let emit_deltas name values =
  let bytes = Bytes.create unicode_length in
  let dictionary = Hashtbl.create 64 in
  let encoded = Buffer.create 192 in
  for scalar = 0 to unicode_length - 1 do
    let mapped = Int32.to_int (Bytes.get_int32_le values (4 * scalar)) in
    let delta = mapped - scalar + unicode_length in
    let slot =
      match Hashtbl.find_opt dictionary delta with
      | Some slot -> slot
      | None ->
          let slot = Hashtbl.length dictionary in
          Hashtbl.add dictionary delta slot;
          Buffer.add_char encoded (Char.chr (delta land 0xff));
          Buffer.add_char encoded (Char.chr ((delta lsr 8) land 0xff));
          Buffer.add_char encoded (Char.chr (delta lsr 16));
          slot
    in
    Bytes.set_uint8 bytes scalar slot
  done;
  emit_pages name 1 bytes;
  emit_string (name ^ "_deltas") (Buffer.contents encoded)

let () =
  let properties, uppercase, lowercase = flags_and_mappings Sys.argv.(1) in
  if Array.length Sys.argv > 2 then
    verify Sys.argv.(2) properties uppercase lowercase;
  print_endline
    "(* Generated from Unicode 15.1.0 UnicodeData.txt. See the README. *)";
  print_newline ();
  emit_pages "properties" 1 properties;
  emit_deltas "uppercase" uppercase;
  emit_deltas "lowercase" lowercase
