type ('a : value non_float) t = #{
  first : 'a or_null;
  second : 'a or_null;
  many : 'a iarray or_null;
}

let[@zero_alloc strict] empty () = #{ first = Null; second = Null; many = Null }

let[@zero_alloc strict] singleton value =
  #{ first = This value; second = Null; many = Null }

let[@zero_alloc strict] pair first second =
  #{ first = This first; second = This second; many = Null }

let of_array values =
  match Array.length values with
  | 0 -> empty ()
  | 1 -> singleton values.(0)
  | 2 -> pair values.(0) values.(1)
  | _ -> #{ first = Null; second = Null; many = This (Iarray.of_array values) }

let[@zero_alloc strict] length vector =
  match vector.#many with
  | This values -> Iarray.length values
  | Null -> (
      match vector.#second with
      | This _ -> 2
      | Null -> ( match vector.#first with This _ -> 1 | Null -> 0))

let[@zero_alloc strict] get vector index =
  if index < 0 then Null
  else
    match vector.#many with
    | This values ->
        if index < Iarray.length values then
          This (Iarray.unsafe_get values index)
        else Null
    | Null -> (
        match index with 0 -> vector.#first | 1 -> vector.#second | _ -> Null)
