-- Pinned Agda 2.8.0 rejects this module with [SafeFlagPragma].

{-# OPTIONS --safe --sized-types #-}
{-# OPTIONS --no-sized-types #-}

-- Each OPTIONS pragma is checked as it is applied, so a later pragma does
-- not take back an unsafe setting.
module safe_later_pragma where
