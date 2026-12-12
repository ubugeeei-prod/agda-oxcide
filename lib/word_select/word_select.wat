;; The browser checker uses the reference evaluator. Wasm has no host
;; executable mappings. Returning None also selects the cached fallback.
(module
  (func (export "agx_word_select_compile")
    (param (ref eq) (ref eq)) (result (ref eq))
    (ref.i31 (i32.const 0)))
  (func (export "agx_word_select_call")
    (param (ref eq) (ref eq)) (result (ref eq))
    unreachable))
