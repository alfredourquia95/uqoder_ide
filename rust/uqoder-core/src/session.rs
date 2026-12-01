use crate::error::Result;
use crate::ports::DbPort;
use crate::workspace::validate_workspace_file_path;

#[cfg(test)]
mod tests;

pub const MAX_RECENT_FILES: usize = 20;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SessionSnapshot {
    pub workspace_root: String,
    pub active_file: Option<String>,
    pub recent_files: Vec<String>,
}

impl SessionSnapshot {
    pub fn new(workspace_root: impl Into<String>) -> Self {
        Self {
            workspace_root: workspace_root.into(),
            active_file: None,
            recent_files: Vec::new(),
        }
    }
}

pub struct SessionService<D> {
    db: D,
}

impl<D: DbPort> SessionService<D> {
    pub fn new(db: D) -> Self {
        Self { db }
    }

    pub fn db(&self) -> &D {
        &self.db
    }

    pub fn into_inner(self) -> D {
        self.db
    }

    /// Loads the stored session, or starts an empty one at `workspace_root`.
    pub fn load(&self, workspace_root: &str) -> Result<SessionSnapshot> {
        match self.db.load_session()? {
            Some(mut session) => {
                let original = session.clone();
                normalize(&mut session);
                if session != original {
                    self.db.save_session(&session)?;
                }
                Ok(session)
            }
            None => Ok(SessionSnapshot::new(workspace_root)),
        }
    }

    pub fn save(&self, session: &SessionSnapshot) -> Result<()> {
        let mut normalized = session.clone();
        normalize(&mut normalized);
        self.db.save_session(&normalized)
    }

    /// Marks a file active, moves it to the front, and persists the session.
    pub fn register_active_file(&self, session: &mut SessionSnapshot, path: &str) -> Result<()> {
        validate_workspace_file_path(path)?;
        normalize(session);
        session.recent_files.retain(|recent| recent != path);
        session.recent_files.insert(0, path.to_owned());
        session.recent_files.truncate(MAX_RECENT_FILES);
        session.active_file = Some(path.to_owned());
        self.db.save_session(session)
    }

    /// Clears the active file only when the closed file is currently active.
    pub fn close_file(&self, session: &mut SessionSnapshot, path: &str) -> Result<()> {
        validate_workspace_file_path(path)?;
        if session.active_file.as_deref() == Some(path) {
            session.active_file = None;
            normalize(session);
            self.db.save_session(session)?;
        }
        Ok(())
    }

    pub fn clear_active_file(&self, session: &mut SessionSnapshot) -> Result<()> {
        if session.active_file.take().is_some() {
            normalize(session);
            self.db.save_session(session)?;
        }
        Ok(())
    }

    pub fn get_setting(&self, key: &str) -> Result<Option<String>> {
        self.db.get_setting(key)
    }

    pub fn set_setting(&self, key: &str, value: &str) -> Result<()> {
        self.db.set_setting(key, value)
    }
}

fn normalize(session: &mut SessionSnapshot) {
    let mut normalized = Vec::new();
    for path in std::mem::take(&mut session.recent_files) {
        if validate_workspace_file_path(&path).is_ok() && !normalized.contains(&path) {
            normalized.push(path);
        }
        if normalized.len() == MAX_RECENT_FILES {
            break;
        }
    }
    session.recent_files = normalized;

    match session.active_file.take() {
        Some(active) if validate_workspace_file_path(&active).is_ok() => {
            session.recent_files.retain(|path| path != &active);
            session.recent_files.insert(0, active.clone());
            session.recent_files.truncate(MAX_RECENT_FILES);
            session.active_file = Some(active);
        }
        _ => session.active_file = None,
    }
}
