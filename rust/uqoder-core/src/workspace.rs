use std::path::{Component, Path};

use crate::document::{content_revision, DocumentSnapshot};
use crate::error::{Result, UqoderError};
use crate::ports::WorkspacePort;
use crate::MAX_DOCUMENT_BYTES;

#[cfg(test)]
mod tests;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct WorkspaceEntry {
    pub path: String,
    pub name: String,
    pub is_directory: bool,
    pub size: u64,
}

/// Validates a workspace-relative path without touching the filesystem.
/// Empty paths and `.` denote the workspace root.
pub fn validate_workspace_path(path: &str) -> Result<()> {
    if path.contains('\0') {
        return Err(UqoderError::InvalidInput(
            "workspace path contains a NUL byte".into(),
        ));
    }
    let bytes = path.as_bytes();
    let has_windows_drive = bytes.len() >= 2 && bytes[0].is_ascii_alphabetic() && bytes[1] == b':';
    if has_windows_drive || path.starts_with('\\') {
        return Err(UqoderError::InvalidInput(format!(
            "workspace path must be relative: {path}"
        )));
    }

    for component in Path::new(path).components() {
        match component {
            Component::Prefix(_) | Component::RootDir => {
                return Err(UqoderError::InvalidInput(format!(
                    "workspace path must be relative: {path}"
                )))
            }
            Component::ParentDir => {
                return Err(UqoderError::InvalidInput(format!(
                    "workspace path cannot contain '..': {path}"
                )))
            }
            Component::CurDir | Component::Normal(_) => {}
        }
    }
    Ok(())
}

pub(crate) fn validate_workspace_file_path(path: &str) -> Result<()> {
    validate_workspace_path(path)?;
    let has_name = Path::new(path)
        .components()
        .any(|component| matches!(component, Component::Normal(_)));
    if !has_name {
        return Err(UqoderError::InvalidInput(
            "a file or directory name is required".into(),
        ));
    }
    Ok(())
}

pub struct WorkspaceService<P> {
    port: P,
}

impl<P: WorkspacePort> WorkspaceService<P> {
    pub fn new(port: P) -> Self {
        Self { port }
    }

    pub fn port(&self) -> &P {
        &self.port
    }

    pub fn into_inner(self) -> P {
        self.port
    }

    pub fn list_dir(&self, path: &str) -> Result<Vec<WorkspaceEntry>> {
        validate_workspace_path(path)?;
        let mut entries = self.port.list_dir(path)?;
        for entry in &entries {
            validate_workspace_file_path(&entry.path)?;
        }
        entries.sort_by(|left, right| {
            right
                .is_directory
                .cmp(&left.is_directory)
                .then_with(|| left.name.cmp(&right.name))
                .then_with(|| left.path.cmp(&right.path))
        });
        Ok(entries)
    }

    pub fn create_dir(&self, path: &str) -> Result<()> {
        validate_workspace_file_path(path)?;
        self.port.create_dir(path)
    }

    pub fn read_file(&self, path: &str) -> Result<DocumentSnapshot> {
        validate_workspace_file_path(path)?;
        let bytes = self.port.read(path)?;
        decode_document(path, bytes)
    }

    /// Saves only if `expected_revision` still matches the current content.
    pub fn write_file(
        &self,
        path: &str,
        content: &str,
        expected_revision: u64,
    ) -> Result<DocumentSnapshot> {
        validate_workspace_file_path(path)?;
        validate_document_size(content.len())?;

        let current = self.read_file(path)?;
        if current.revision != expected_revision {
            return Err(UqoderError::Conflict(format!(
                "revision mismatch for {path}: expected {expected_revision}, current {}",
                current.revision
            )));
        }
        debug_assert_eq!(current.revision, content_revision(&current.content));

        self.port.write(path, content.as_bytes())?;
        Ok(DocumentSnapshot::new(path, content))
    }
}

fn decode_document(path: &str, bytes: Vec<u8>) -> Result<DocumentSnapshot> {
    validate_document_size(bytes.len())?;
    let content = String::from_utf8(bytes).map_err(|error| {
        UqoderError::InvalidInput(format!("document {path} is not valid UTF-8: {error}"))
    })?;
    Ok(DocumentSnapshot::new(path, content))
}

fn validate_document_size(size: usize) -> Result<()> {
    if size > MAX_DOCUMENT_BYTES {
        return Err(UqoderError::Limit(format!(
            "document is {size} bytes; maximum is {MAX_DOCUMENT_BYTES}"
        )));
    }
    Ok(())
}
