-- Pinned Agda 2.8.0 rejects this module with [SafeFlagPragma].

{-# OPTIONS --safe --sized-types #-}

-- --sized-types is unsafe even when nothing uses sizes.
module safe_sized_types where
