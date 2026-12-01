use std::path::Path;

use crate::process::TerminalOutputStream;
use crate::session::SessionSnapshot;
use crate::workspace::WorkspaceEntry;
use crate::Result;

/// Filesystem operations required by the workspace use cases.
pub trait WorkspacePort {
    fn list_dir(&self, path: &str) -> Result<Vec<WorkspaceEntry>>;
    fn read(&self, path: &str) -> Result<Vec<u8>>;
    fn write(&self, path: &str, content: &[u8]) -> Result<()>;
    fn create_dir(&self, path: &str) -> Result<()>;
}

/// A running terminal. Construction also returns its single event receiver.
pub trait TerminalPort: Sized {
    fn spawn(
        shell: Option<&str>,
        cwd: Option<&Path>,
        cols: u16,
        rows: u16,
    ) -> Result<(Self, TerminalOutputStream)>;
    fn write(&self, input: &str) -> Result<()>;
    fn resize(&self, cols: u16, rows: u16) -> Result<()>;
    fn kill(&self) -> Result<()>;
}

/// Persistence operations required by session use cases.
pub trait DbPort {
    fn load_session(&self) -> Result<Option<SessionSnapshot>>;
    fn save_session(&self, session: &SessionSnapshot) -> Result<()>;
    fn get_setting(&self, key: &str) -> Result<Option<String>>;
    fn set_setting(&self, key: &str, value: &str) -> Result<()>;
}
