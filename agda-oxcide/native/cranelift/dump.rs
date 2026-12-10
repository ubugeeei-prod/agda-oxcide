// SPDX-License-Identifier: MIT

//! The bounded sink for Cranelift's text writer.

use std::fmt::{self, Write};

const MAX_BYTES: usize = 1_048_576;

#[derive(Default)]
pub(super) struct Dump(String);

impl Dump {
    pub(super) fn finish(self) -> Vec<u8> {
        self.0.into_bytes()
    }
}

impl Write for Dump {
    fn write_str(&mut self, fragment: &str) -> fmt::Result {
        if fragment.len() > MAX_BYTES - self.0.len() {
            return Err(fmt::Error);
        }
        self.0.push_str(fragment);
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn writer_accepts_exact_limit_and_rejects_the_next_byte() {
        let mut dump = Dump::default();
        dump.write_str(&"x".repeat(MAX_BYTES)).unwrap();
        assert!(dump.write_char('x').is_err());
        assert_eq!(dump.finish().len(), MAX_BYTES);
    }
}
