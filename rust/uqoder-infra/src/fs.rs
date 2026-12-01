use std::fs::{self, File, OpenOptions};
use std::io::{ErrorKind, Write};
use std::path::{Component, Path, PathBuf};
use std::sync::atomic::{AtomicU64, Ordering};

use uqoder_core::{
    validate_workspace_path, Result, UqoderError, WorkspaceEntry, WorkspacePort, MAX_DOCUMENT_BYTES,
};

#[cfg(test)]
mod tests;

static TEMP_FILE_COUNTER: AtomicU64 = AtomicU64::new(0);

#[derive(Debug, Clone)]
pub struct FsWorkspace {
    root: PathBuf,
}

impl FsWorkspace {
    pub fn new(root: impl AsRef<Path>) -> Result<Self> {
        fs::create_dir_all(root.as_ref())?;
        let root = root.as_ref().canonicalize()?;
        if !root.is_dir() {
            return Err(UqoderError::InvalidInput(format!(
                "workspace root is not a directory: {}",
                root.display()
            )));
        }
        Ok(Self { root })
    }

    pub fn root(&self) -> &Path {
        &self.root
    }

    fn resolve_existing(&self, path: &str, allow_root: bool) -> Result<PathBuf> {
        validate(path, allow_root)?;
        let resolved = self.root.join(path).canonicalize()?;
        self.ensure_confined(&resolved)?;
        Ok(resolved)
    }

    fn resolve_for_creation(&self, path: &str) -> Result<PathBuf> {
        validate(path, false)?;
        let candidate = self.root.join(path);
        let mut ancestor = candidate.as_path();
        while !ancestor.exists() {
            ancestor = ancestor
                .parent()
                .ok_or_else(|| UqoderError::AccessDenied("no confined existing ancestor".into()))?;
        }
        self.ensure_confined(&ancestor.canonicalize()?)?;
        Ok(candidate)
    }

    fn ensure_confined(&self, path: &Path) -> Result<()> {
        if !path.starts_with(&self.root) {
            return Err(UqoderError::AccessDenied(format!(
                "path escapes the workspace: {}",
                path.display()
            )));
        }
        Ok(())
    }

    fn atomic_write(&self, target: &Path, content: &[u8]) -> Result<()> {
        let parent = target.parent().ok_or_else(|| {
            UqoderError::InvalidInput("workspace file has no parent directory".into())
        })?;
        let parent = parent.canonicalize()?;
        self.ensure_confined(&parent)?;
        if !parent.is_dir() {
            return Err(UqoderError::InvalidInput(
                "workspace file parent is not a directory".into(),
            ));
        }
        let file_name = target
            .file_name()
            .ok_or_else(|| UqoderError::InvalidInput("workspace file has no file name".into()))?;
        let target = parent.join(file_name);
        let (mut file, temporary_path) = create_temporary_file(&parent)?;
        let mut temporary = TemporaryPath::new(temporary_path);

        let result = (|| -> Result<()> {
            file.write_all(content)?;
            file.flush()?;
            drop(file);
            fs::rename(temporary.path(), &target)?;
            Ok(())
        })();
        if result.is_ok() {
            temporary.disarm();
        }
        result
    }
}

impl WorkspacePort for FsWorkspace {
    fn list_dir(&self, path: &str) -> Result<Vec<WorkspaceEntry>> {
        let directory = self.resolve_existing(path, true)?;
        if !directory.is_dir() {
            return Err(UqoderError::InvalidInput(format!(
                "not a directory: {path}"
            )));
        }

        let mut entries = Vec::new();
        for item in fs::read_dir(directory)? {
            let item = item?;
            let name = item.file_name().into_string().map_err(|_| {
                UqoderError::InvalidInput("workspace entry name is not valid UTF-8".into())
            })?;
            let metadata = item.metadata()?;
            if item.file_type()?.is_symlink() {
                self.ensure_confined(&item.path().canonicalize()?)?;
            }
            let relative = normalized_relative(path).join(&name);
            let entry_path = relative.to_str().ok_or_else(|| {
                UqoderError::InvalidInput("workspace entry path is not valid UTF-8".into())
            })?;
            let is_directory = metadata.is_dir();
            entries.push(WorkspaceEntry {
                path: entry_path.replace('\\', "/"),
                name,
                is_directory,
                size: if is_directory { 0 } else { metadata.len() },
            });
        }
        Ok(entries)
    }

    fn read(&self, path: &str) -> Result<Vec<u8>> {
        let path_on_disk = self.resolve_existing(path, false)?;
        let metadata = fs::metadata(&path_on_disk)?;
        if metadata.len() > MAX_DOCUMENT_BYTES as u64 {
            return Err(UqoderError::Limit(format!(
                "document exceeds {MAX_DOCUMENT_BYTES} bytes"
            )));
        }
        Ok(fs::read(path_on_disk)?)
    }

    fn write(&self, path: &str, content: &[u8]) -> Result<()> {
        if content.len() > MAX_DOCUMENT_BYTES {
            return Err(UqoderError::Limit(format!(
                "document exceeds {MAX_DOCUMENT_BYTES} bytes"
            )));
        }
        let target = self.resolve_for_creation(path)?;
        self.atomic_write(&target, content)
    }

    fn create_dir(&self, path: &str) -> Result<()> {
        let target = self.resolve_for_creation(path)?;
        fs::create_dir_all(target)?;
        Ok(())
    }
}

fn validate(path: &str, allow_root: bool) -> Result<()> {
    validate_workspace_path(path)?;
    if !allow_root
        && !Path::new(path)
            .components()
            .any(|component| matches!(component, Component::Normal(_)))
    {
        return Err(UqoderError::InvalidInput(
            "a file or directory name is required".into(),
        ));
    }
    Ok(())
}

fn normalized_relative(path: &str) -> PathBuf {
    Path::new(path)
        .components()
        .filter_map(|component| match component {
            Component::Normal(name) => Some(name),
            _ => None,
        })
        .collect()
}

fn create_temporary_file(parent: &Path) -> Result<(File, PathBuf)> {
    for _ in 0..64 {
        let id = TEMP_FILE_COUNTER.fetch_add(1, Ordering::Relaxed);
        let path = parent.join(format!(".uqoder-{}-{id}.tmp", std::process::id()));
        match OpenOptions::new().write(true).create_new(true).open(&path) {
            Ok(file) => return Ok((file, path)),
            Err(error) if error.kind() == ErrorKind::AlreadyExists => continue,
            Err(error) => return Err(error.into()),
        }
    }
    Err(UqoderError::Conflict(
        "could not allocate a unique temporary file".into(),
    ))
}

struct TemporaryPath {
    path: PathBuf,
    armed: bool,
}

impl TemporaryPath {
    fn new(path: PathBuf) -> Self {
        Self { path, armed: true }
    }

    fn path(&self) -> &Path {
        &self.path
    }

    fn disarm(&mut self) {
        self.armed = false;
    }
}

impl Drop for TemporaryPath {
    fn drop(&mut self) {
        if self.armed {
            let _ = fs::remove_file(&self.path);
        }
    }
}
