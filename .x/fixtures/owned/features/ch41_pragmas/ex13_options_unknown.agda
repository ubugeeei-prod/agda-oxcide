{-# OPTIONS --no-such-option #-}
-- feature: pragmas/options
-- expect: reject
-- agda-error: [OptionError]
-- An unrecognised option is an error.
module ch41_pragmas.ex13_options_unknown where
