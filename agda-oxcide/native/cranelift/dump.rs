// SPDX-License-Identifier: MIT

//! The versioned snapshot format for the verified, pre-codegen function.

use cranelift_codegen::ir::{
    BlockArg, BlockCall, ExternalName, Function, Inst, InstructionData, Value,
};
use cranelift_module::{FuncId, ModuleDeclarations};
use std::fmt::{self, Write};

const MAX_BYTES: usize = 1_048_576;

pub(super) struct Dump(String);

pub(super) enum Error {
    Limit,
    Unsupported(&'static str),
}

impl Error {
    pub(super) fn message(self) -> &'static str {
        match self {
            Self::Limit => "Cranelift dump exceeds the byte limit",
            Self::Unsupported(message) => message,
        }
    }
}

impl From<fmt::Error> for Error {
    fn from(_: fmt::Error) -> Self {
        Self::Limit
    }
}

impl Dump {
    pub(super) fn new() -> Self {
        Self("agx-ir cranelift v1\n".into())
    }

    pub(super) fn function(
        &mut self,
        declarations: &ModuleDeclarations,
        id: FuncId,
        function: &Function,
    ) -> Result<(), Error> {
        let name = symbol(declarations, id)?;
        write!(self, "\nfn @{name}(")?;
        self.list(&function.signature.params, |dump, param| {
            Ok(write!(dump, "{}", param.value_type)?)
        })?;
        self.write_str(") -> (")?;
        self.list(&function.signature.returns, |dump, result| {
            Ok(write!(dump, "{}", result.value_type)?)
        })?;
        self.write_str(") {\n")?;
        for block in function.layout.blocks() {
            write!(self, "  b{}(", block.as_u32())?;
            self.list(function.dfg.block_params(block), |dump, &value| {
                dump.typed_value(function, value)
            })?;
            self.write_str("):\n")?;
            for inst in function.layout.block_insts(block) {
                self.instruction(declarations, function, inst)?;
            }
        }
        self.write_str("}\n")?;
        Ok(())
    }

    pub(super) fn finish(self) -> Vec<u8> {
        self.0.into_bytes()
    }

    fn instruction(
        &mut self,
        declarations: &ModuleDeclarations,
        function: &Function,
        inst: Inst,
    ) -> Result<(), Error> {
        self.write_str("    ")?;
        let results = function.dfg.inst_results(inst);
        if !results.is_empty() {
            self.list(results, |dump, &value| dump.typed_value(function, value))?;
            self.write_str(" = ")?;
        }
        let data = &function.dfg.insts[inst];
        write!(self, "{}", data.opcode())?;
        match data {
            InstructionData::UnaryImm { imm, .. } => write!(self, " {}", imm.bits())?,
            InstructionData::Unary { .. }
            | InstructionData::Binary { .. }
            | InstructionData::MultiAry { .. } => self.operands(function, inst)?,
            InstructionData::IntCompare { cond, .. } => {
                write!(self, " {cond}")?;
                self.operands(function, inst)?;
            }
            InstructionData::Call { func_ref, .. } => {
                let ExternalName::User(reference) = function.dfg.ext_funcs[*func_ref].name else {
                    return Err(Error::Unsupported(
                        "Cranelift dump expects a local function symbol",
                    ));
                };
                let name = &function.params.user_named_funcs()[reference];
                if name.namespace != 0 {
                    return Err(Error::Unsupported(
                        "Cranelift dump expects a function namespace",
                    ));
                }
                let name = symbol(declarations, FuncId::from_u32(name.index))?;
                write!(self, " @{name}(")?;
                self.values(function, function.dfg.inst_args(inst))?;
                self.write_char(')')?;
            }
            InstructionData::Jump { destination, .. } => {
                self.write_char(' ')?;
                self.target(function, destination)?;
            }
            InstructionData::Brif { arg, blocks, .. } => {
                self.write_char(' ')?;
                self.value(function, *arg)?;
                for target in blocks {
                    self.write_str(", ")?;
                    self.target(function, target)?;
                }
            }
            _ => return Err(Error::Unsupported("unsupported Cranelift dump instruction")),
        }
        self.write_char('\n')?;
        Ok(())
    }

    fn target(&mut self, function: &Function, target: &BlockCall) -> Result<(), Error> {
        let pool = &function.dfg.value_lists;
        write!(self, "b{}(", target.block(pool).as_u32())?;
        self.list(target.args(pool), |dump, arg| match arg {
            BlockArg::Value(value) => dump.value(function, value),
            _ => Err(Error::Unsupported(
                "unsupported Cranelift dump block argument",
            )),
        })?;
        self.write_char(')')?;
        Ok(())
    }

    fn operands(&mut self, function: &Function, inst: Inst) -> Result<(), Error> {
        let args = function.dfg.inst_args(inst);
        if !args.is_empty() {
            self.write_char(' ')?;
            self.values(function, args)?;
        }
        Ok(())
    }

    fn values(&mut self, function: &Function, args: &[Value]) -> Result<(), Error> {
        self.list(args, |dump, &value| dump.value(function, value))
    }

    fn value(&mut self, function: &Function, value: Value) -> Result<(), Error> {
        Ok(write!(
            self,
            "%{}",
            function.dfg.resolve_aliases(value).as_u32()
        )?)
    }

    fn typed_value(&mut self, function: &Function, value: Value) -> Result<(), Error> {
        Ok(write!(
            self,
            "%{}: {}",
            value.as_u32(),
            function.dfg.value_type(value)
        )?)
    }

    fn list<T>(
        &mut self,
        items: impl IntoIterator<Item = T>,
        mut item: impl FnMut(&mut Self, T) -> Result<(), Error>,
    ) -> Result<(), Error> {
        for (index, value) in items.into_iter().enumerate() {
            if index != 0 {
                self.write_str(", ")?;
            }
            item(self, value)?;
        }
        Ok(())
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

fn symbol(declarations: &ModuleDeclarations, id: FuncId) -> Result<&str, Error> {
    declarations
        .get_function_decl(id)
        .name
        .as_deref()
        .ok_or(Error::Unsupported(
            "Cranelift dump expects a named function",
        ))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn writer_accepts_exact_limit_and_rejects_the_next_byte() {
        let mut dump = Dump::new();
        dump.write_str(&"x".repeat(MAX_BYTES - dump.0.len()))
            .unwrap();
        assert!(dump.write_char('x').is_err());
        assert_eq!(dump.finish().len(), MAX_BYTES);
    }
}
