type t : value mod contended portable

external compile : if_false:int -> if_true:int -> t option @@ portable
  = "agx_word_select_compile"

external call : t -> bool -> int @@ portable = "agx_word_select_call"
[@@noalloc]
