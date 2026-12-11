{-# OPTIONS --warning=error #-}
-- feature: pragmas/warning_on
-- expect: reject
-- agda-error: DEPRECATED: Use `id` instead
-- With --warning=error, a use of the deprecated name fails.
module ch41_pragmas.ex16_usage_warning_fatal where

id : {A : Set} → A → A
id x = x

λx→x : {A : Set} → A → A
λx→x = id

{-# WARNING_ON_USAGE λx→x "DEPRECATED: Use `id` instead of `λx→x`" #-}

use : {A : Set} → A → A
use = λx→x
