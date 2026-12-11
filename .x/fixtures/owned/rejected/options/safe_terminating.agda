-- Pinned Agda 2.8.0 rejects this module with [SafeFlagTerminating].

{-# OPTIONS --safe #-}

module safe_terminating where

data Empty : Set where

{-# TERMINATING #-}
loop : Empty → Empty
loop x = loop x
