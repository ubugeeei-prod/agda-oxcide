-- feature: core_language/parser
-- expect: reject
-- agda-error: <EOF><ERROR>
module ch02_core_language.ex15_reject_parse_error where

-- The parser rejects a type signature with no type after the colon.

broken :
