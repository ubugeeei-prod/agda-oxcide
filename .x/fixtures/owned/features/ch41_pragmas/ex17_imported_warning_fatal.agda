{-# OPTIONS --warning=error #-}
-- feature: pragmas/warning_on
-- expect: reject
-- agda-error: DEPRECATED: Use another module
-- Importing a module with WARNING_ON_IMPORT raises its warning.
module ch41_pragmas.ex17_imported_warning_fatal where

import ch41_pragmas.ex15_warning_on_usage
