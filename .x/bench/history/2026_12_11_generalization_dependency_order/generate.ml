let generate directory capacity =
  let name = Printf.sprintf "generalization_level%d" capacity in
  let path = Filename.concat directory (name ^ ".agda") in
  Out_channel.with_open_text path @@ fun output ->
  Printf.fprintf output "{-# OPTIONS --safe #-}\nmodule %s where\n\n" name;
  Printf.fprintf output "open import Agda.Primitive using (Level)\n\n";
  Printf.fprintf output "variable level : Level\n";
  for index = 1 to capacity do
    Printf.fprintf output "variable Type%d : Set level\n" index
  done;
  Printf.fprintf output "\nfirst :";
  for index = 1 to capacity do
    Printf.fprintf output " Type%d →" index
  done;
  Printf.fprintf output " Type1\nfirst firstValue";
  for _ = 2 to capacity do
    Printf.fprintf output " _"
  done;
  Printf.fprintf output " = firstValue\n"

let () =
  match Array.to_list Sys.argv with
  | [ _; directory ] -> List.iter (generate directory) [ 8; 64; 256; 512 ]
  | _ -> invalid_arg "generate.ml takes the output directory"
