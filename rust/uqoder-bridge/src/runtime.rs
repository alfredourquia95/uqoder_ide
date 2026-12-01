use std::collections::HashMap;
use std::path::Path;
use std::sync::{Mutex, OnceLock};

use anyhow::{anyhow, Result};
use uqoder_core::{SessionService, SessionSnapshot, TerminalPort, WorkspaceService};
use uqoder_infra::{FsWorkspace, PtyTerminalAdapter, SqliteDatabase};

pub(crate) type Workspace = WorkspaceService<FsWorkspace>;
pub(crate) type Sessions = SessionService<SqliteDatabase>;

#[derive(Default)]
pub(crate) struct AppRuntime {
    workspace: Option<Workspace>,
    sessions: Option<Sessions>,
    session: Option<SessionSnapshot>,
    terminals: HashMap<u64, PtyTerminalAdapter>,
    next_terminal_id: u64,
}

impl AppRuntime {
    pub(crate) fn workspace(&self) -> Result<&Workspace> {
        self.workspace
            .as_ref()
            .ok_or_else(|| anyhow!("workspace is not initialized"))
    }

    pub(crate) fn sessions(&self) -> Result<&Sessions> {
        self.sessions
            .as_ref()
            .ok_or_else(|| anyhow!("session storage is not initialized"))
    }

    pub(crate) fn session(&self) -> Result<SessionSnapshot> {
        self.session
            .clone()
            .ok_or_else(|| anyhow!("session is not initialized"))
    }

    pub(crate) fn register_active_file(&mut self, path: &str) -> Result<()> {
        let sessions = self
            .sessions
            .as_ref()
            .ok_or_else(|| anyhow!("session storage is not initialized"))?;
        let session = self
            .session
            .as_mut()
            .ok_or_else(|| anyhow!("session is not initialized"))?;
        sessions.register_active_file(session, path)?;
        Ok(())
    }

    pub(crate) fn insert_terminal(&mut self, terminal: PtyTerminalAdapter) -> u64 {
        self.next_terminal_id = self.next_terminal_id.wrapping_add(1).max(1);
        let id = self.next_terminal_id;
        self.terminals.insert(id, terminal);
        id
    }

    pub(crate) fn with_terminal<R>(
        &self,
        id: u64,
        operation: impl FnOnce(&PtyTerminalAdapter) -> uqoder_core::Result<R>,
    ) -> Result<R> {
        let terminal = self
            .terminals
            .get(&id)
            .ok_or_else(|| anyhow!("terminal {id} is not running"))?;
        operation(terminal).map_err(Into::into)
    }

    pub(crate) fn remove_terminal(&mut self, id: u64) -> Option<PtyTerminalAdapter> {
        self.terminals.remove(&id)
    }

    pub(crate) fn close_terminal(&mut self, id: u64) -> Result<()> {
        if let Some(terminal) = self.remove_terminal(id) {
            terminal.kill()?;
        }
        Ok(())
    }

    pub(crate) fn close_all_terminals(&mut self) {
        let terminals = std::mem::take(&mut self.terminals);
        for (_, terminal) in terminals {
            let _ = terminal.kill();
        }
    }
}

static RUNTIME: OnceLock<Mutex<AppRuntime>> = OnceLock::new();

pub(crate) fn with_runtime<R>(operation: impl FnOnce(&mut AppRuntime) -> Result<R>) -> Result<R> {
    let runtime = RUNTIME.get_or_init(|| Mutex::new(AppRuntime::default()));
    let mut guard = runtime
        .lock()
        .map_err(|_| anyhow!("UQODER runtime lock is poisoned"))?;
    operation(&mut guard)
}

pub(crate) fn bootstrap(
    default_workspace_root: String,
    database_path: String,
) -> Result<SessionSnapshot> {
    let sessions = SessionService::new(SqliteDatabase::open(database_path)?);
    let mut session = sessions.load(&default_workspace_root)?;

    if !Path::new(&session.workspace_root).is_dir() {
        session = SessionSnapshot::new(default_workspace_root);
    }

    let workspace = WorkspaceService::new(FsWorkspace::new(&session.workspace_root)?);
    sessions.save(&session)?;

    with_runtime(|runtime| {
        runtime.close_all_terminals();
        runtime.workspace = Some(workspace);
        runtime.sessions = Some(sessions);
        runtime.session = Some(session.clone());
        Ok(session)
    })
}

pub(crate) fn shutdown() {
    let _ = with_runtime(|runtime| {
        runtime.close_all_terminals();
        Ok(())
    });
}
