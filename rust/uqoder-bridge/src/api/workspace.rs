use anyhow::Result;

use crate::api::models::{DocumentSnapshot, SessionSnapshot, WorkspaceEntry};
use crate::runtime::{bootstrap, with_runtime};

pub fn bootstrap_workspace(
    default_workspace_root: String,
    database_path: String,
) -> Result<SessionSnapshot> {
    bootstrap(default_workspace_root, database_path).map(Into::into)
}

pub fn list_workspace(path: String) -> Result<Vec<WorkspaceEntry>> {
    with_runtime(|runtime| {
        let entries = runtime.workspace()?.list_dir(&path)?;
        Ok(entries.into_iter().map(Into::into).collect())
    })
}

pub fn read_file(path: String) -> Result<DocumentSnapshot> {
    with_runtime(|runtime| {
        let document = runtime.workspace()?.read_file(&path)?;
        runtime.register_active_file(&path)?;
        Ok(document.into())
    })
}

pub fn write_file(
    path: String,
    content: String,
    expected_revision: i64,
) -> Result<DocumentSnapshot> {
    with_runtime(|runtime| {
        let document =
            runtime
                .workspace()?
                .write_file(&path, &content, expected_revision as u64)?;
        Ok(document.into())
    })
}

pub fn create_directory(path: String) -> Result<()> {
    with_runtime(|runtime| {
        runtime.workspace()?.create_dir(&path)?;
        Ok(())
    })
}
