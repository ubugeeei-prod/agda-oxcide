-- feature: module_system/splitting_programs_over_files
-- expect: reject
-- agda-error: Failed to find source of module ch13_modulesystem.ex00_absent
module ch13_modulesystem.ex40_reject_missing_source_file where

-- Module `A.B.C` must live in `A/B/C.agda` under an include path; no file
-- provides this one.

import ch13_modulesystem.ex00_absent
