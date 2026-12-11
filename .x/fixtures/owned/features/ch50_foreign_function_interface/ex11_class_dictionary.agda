-- feature: foreign-function-interface/type-classes
-- expect: accept
-- note: adapted from the Agda user manual (foreign-function-interface), MIT license
module ch50_foreign_function_interface.ex11_class_dictionary where

-- A Haskell class constraint becomes an explicit dictionary type, passed
-- in Agda as an instance argument.

open import Agda.Builtin.Bool
open import Agda.Builtin.IO
open import Agda.Builtin.Unit

{-# FOREIGN GHC import GUILib #-}
{-# FOREIGN GHC data WidgetDict w = Widget w => WidgetDict #-}

postulate
  Widget     : Set → Set
  setVisible : {w : Set} {{_ : Widget w}} → w → Bool → IO ⊤
  Window     : Set
  newWindow  : IO Window
  instance widgetWindow : Widget Window
  pure       : {A : Set} → A → IO A
  _>>=_      : {A B : Set} → IO A → (A → IO B) → IO B

{-# COMPILE GHC Widget       = type WidgetDict #-}
{-# COMPILE GHC setVisible   = \ _ WidgetDict -> setVisible #-}
{-# COMPILE GHC Window       = type Window #-}
{-# COMPILE GHC newWindow    = newWindow #-}
{-# COMPILE GHC widgetWindow = WidgetDict #-}
{-# COMPILE GHC pure         = \ _ -> return #-}
{-# COMPILE GHC _>>=_        = \ _ _ -> (>>=) #-}

infixr 1 _>>=_

openWindow : IO Window
openWindow = newWindow         >>= λ w →
             setVisible w true >>= λ _ →
             pure w
