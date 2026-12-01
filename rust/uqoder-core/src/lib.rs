pub mod document;
pub mod error;
pub mod ports;
pub mod process;
pub mod session;
pub mod workspace;

pub use document::*;
pub use error::{Result, UqoderError};
pub use ports::*;
pub use process::*;
pub use session::*;
pub use workspace::*;

pub const PROTOCOL_VERSION: u32 = 1;
pub const MAX_DOCUMENT_BYTES: usize = 8 * 1024 * 1024;
pub const MAX_TERMINAL_INPUT_BYTES: usize = 64 * 1024;

pub fn ping() -> &'static str {
    "pong"
}

#[cfg(test)]
mod tests {
    #[test]
    fn bridge_smoke_contract() {
        assert_eq!(super::ping(), "pong");
        assert_eq!(super::PROTOCOL_VERSION, 1);
    }
}
