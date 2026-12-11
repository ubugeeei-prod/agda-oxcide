type t = { safe : bool; double_check : bool }

let default = { safe = false; double_check = true }

let read file =
  let words =
    In_channel.with_open_bin file In_channel.input_all
    |> String.map (function
         | '\t' | '\n' | '\r' | '\012' | '\011' -> ' '
         | c -> c)
    |> String.split_on_char ' '
    |> List.filter (fun word -> word <> "")
  in
  let rec parse flags = function
    | [] -> Ok flags
    | "--safe" :: rest -> parse { flags with safe = true } rest
    | "--double-check" :: rest -> parse { flags with double_check = true } rest
    | "--no-double-check" :: rest ->
        parse { flags with double_check = false } rest
    | flag :: _ ->
        Error (Printf.sprintf "%s: unsupported upstream flag %S" file flag)
  in
  parse default words

let agx flags = if flags.safe then [ "--safe" ] else []

let agda flags =
  (if flags.double_check then "--double-check" else "--no-double-check")
  :: agx flags
