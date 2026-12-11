-- Pinned Agda 2.8.0 rejects this module with [InfectiveImport].

-- A module that imports a --sized-types module must use --sized-types.
module imports_sized_types where

open import imported.sized_helper
