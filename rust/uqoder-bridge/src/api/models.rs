#[derive(Debug, Clone)]
pub struct WorkspaceEntry {
    pub path: String,
    pub name: String,
    pub is_directory: bool,
    pub size: i64,
}

impl From<uqoder_core::WorkspaceEntry> for WorkspaceEntry {
    fn from(entry: uqoder_core::WorkspaceEntry) -> Self {
        Self {
            path: entry.path,
            name: entry.name,
            is_directory: entry.is_directory,
            size: i64::try_from(entry.size).unwrap_or(i64::MAX),
        }
    }
}

#[derive(Debug, Clone)]
pub struct DocumentSnapshot {
    pub path: String,
    pub content: String,
    pub revision: i64,
}

impl From<uqoder_core::DocumentSnapshot> for DocumentSnapshot {
    fn from(document: uqoder_core::DocumentSnapshot) -> Self {
        Self {
            path: document.path,
            content: document.content,
            revision: document.revision as i64,
        }
    }
}

#[derive(Debug, Clone)]
pub struct SessionSnapshot {
    pub workspace_root: String,
    pub active_file: Option<String>,
    pub recent_files: Vec<String>,
}

impl From<uqoder_core::SessionSnapshot> for SessionSnapshot {
    fn from(session: uqoder_core::SessionSnapshot) -> Self {
        Self {
            workspace_root: session.workspace_root,
            active_file: session.active_file,
            recent_files: session.recent_files,
        }
    }
}

#[derive(Debug, Clone, Copy)]
pub enum TerminalEventKind {
    Output,
    Exit,
    Error,
}

impl From<uqoder_core::TerminalEventKind> for TerminalEventKind {
    fn from(kind: uqoder_core::TerminalEventKind) -> Self {
        match kind {
            uqoder_core::TerminalEventKind::Output => Self::Output,
            uqoder_core::TerminalEventKind::Exit => Self::Exit,
            uqoder_core::TerminalEventKind::Error => Self::Error,
        }
    }
}

#[derive(Debug, Clone)]
pub struct TerminalEvent {
    pub terminal_id: i64,
    pub kind: TerminalEventKind,
    pub data: String,
    pub exit_code: Option<i32>,
}

impl TerminalEvent {
    pub(crate) fn from_core(terminal_id: u64, event: uqoder_core::TerminalEvent) -> Self {
        Self {
            terminal_id: terminal_id as i64,
            kind: event.kind.into(),
            data: event.data,
            exit_code: event.exit_code,
        }
    }
}
