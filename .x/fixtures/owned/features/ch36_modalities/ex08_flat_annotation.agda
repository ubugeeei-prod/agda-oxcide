{-# OPTIONS --cohesion #-}
-- feature: modalities/flat
-- expect: accept
-- The flat modality `@♭` is a pure modality enabled by --cohesion; the
-- type of a flat argument may only mention flat variables.
module ch36_modalities.ex08_flat_annotation where

const : {@♭ A : Set} → @♭ A → A
const x = x
