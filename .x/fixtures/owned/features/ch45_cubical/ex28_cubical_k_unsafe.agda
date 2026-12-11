{-# OPTIONS --cubical --with-K --safe #-}
-- feature: cubical/option
-- expect: reject
-- agda-error: The --safe mode does not allow OPTIONS pragmas
module ch45_cubical.ex28_cubical_k_unsafe where

-- K contradicts univalence, so --safe refuses to combine it with
-- --cubical.
