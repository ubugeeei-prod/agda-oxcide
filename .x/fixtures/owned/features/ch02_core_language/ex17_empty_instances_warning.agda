-- feature: core_language/nice concrete syntax
-- expect: accept
-- note: Agda reports a warning for the empty block but still accepts the module.
module ch02_core_language.ex17_empty_instances_warning where

-- The nicifier only warns about possibly unintended but valid declarations
-- such as an empty `instance` block.

instance
