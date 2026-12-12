# Restore the playground navigation position

Keep one return selection when a toolbar jump, diagnostic, or Outline entry
moves the editor. Back restores that selection and scrolls it into view.
Source edits clear the selection because its offsets belonged to an earlier
version. The toolbar uses the same declaration lookup as Monaco's definition
provider.

The phone tests check returning from an infix declaration and from the
Outline. The WebKit test also edits the source to verify that Back becomes
unavailable for the earlier revision.
