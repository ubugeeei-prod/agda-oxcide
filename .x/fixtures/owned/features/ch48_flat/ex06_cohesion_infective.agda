-- feature: flat/option
-- expect: reject
-- agda-error: Importing module ch48_flat.ex01_flat_modality using the --cohesion
module ch48_flat.ex06_cohesion_infective where

-- --cohesion is infective: a module that imports a --cohesion module
-- must use the option too.

open import ch48_flat.ex01_flat_modality
