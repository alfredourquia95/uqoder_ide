use std::cell::RefCell;
use std::collections::BTreeMap;

use super::*;
use crate::error::UqoderError;

#[derive(Default)]
struct FakeWorkspace {
    files: RefCell<BTreeMap<String, Vec<u8>>>,
    listing: RefCell<Vec<WorkspaceEntry>>,
    directories: RefCell<Vec<String>>,
}

impl FakeWorkspace {
    fn with_file(path: &str, content: impl Into<Vec<u8>>) -> Self {
        let fake = Self::default();
        fake.files
            .borrow_mut()
            .insert(path.to_owned(), content.into());
        fake
    }
}

impl WorkspacePort for FakeWorkspace {
    fn list_dir(&self, _path: &str) -> Result<Vec<WorkspaceEntry>> {
        Ok(self.listing.borrow().clone())
    }

    fn read(&self, path: &str) -> Result<Vec<u8>> {
        self.files
            .borrow()
            .get(path)
            .cloned()
            .ok_or_else(|| UqoderError::NotFound(path.into()))
    }

    fn write(&self, path: &str, content: &[u8]) -> Result<()> {
        self.files
            .borrow_mut()
            .insert(path.to_owned(), content.to_vec());
        Ok(())
    }

    fn create_dir(&self, path: &str) -> Result<()> {
        self.directories.borrow_mut().push(path.to_owned());
        Ok(())
    }
}

fn entry(path: &str, is_directory: bool) -> WorkspaceEntry {
    WorkspaceEntry {
        path: path.into(),
        name: path.rsplit('/').next().unwrap().into(),
        is_directory,
        size: 0,
    }
}

#[test]
fn rejects_paths_that_can_escape_or_are_not_files() {
    for path in [
        "/absolute",
        "../escape",
        "safe/../../escape",
        "bad\0name",
        "C:/outside",
        "C:relative",
        "\\rooted",
    ] {
        let service = WorkspaceService::new(FakeWorkspace::default());
        assert!(service.read_file(path).is_err(), "accepted {path:?}");
        assert!(service.write_file(path, "x", 0).is_err());
        assert!(service.create_dir(path).is_err());
    }

    let service = WorkspaceService::new(FakeWorkspace::default());
    assert!(service.read_file("").is_err());
    assert!(service.read_file(".").is_err());
    assert!(service.list_dir("").is_ok());
    assert!(service.list_dir("nested/./safe.txt").is_ok());
    service.create_dir("nested/new-dir").unwrap();
    assert_eq!(
        service.port().directories.borrow().as_slice(),
        ["nested/new-dir"]
    );
}

#[test]
fn lists_directories_first_then_sorts_by_name() {
    let fake = FakeWorkspace::default();
    *fake.listing.borrow_mut() = vec![
        entry("zeta.txt", false),
        entry("alpha.txt", false),
        entry("z-dir", true),
        entry("a-dir", true),
    ];
    let entries = WorkspaceService::new(fake).list_dir("").unwrap();
    let paths: Vec<_> = entries.into_iter().map(|entry| entry.path).collect();
    assert_eq!(paths, ["a-dir", "z-dir", "alpha.txt", "zeta.txt"]);
}

#[test]
fn detects_conflicts_and_returns_the_new_revision() {
    let fake = FakeWorkspace::with_file("note.txt", "old");
    let service = WorkspaceService::new(fake);
    let before = service.read_file("note.txt").unwrap();

    let saved = service
        .write_file("note.txt", "new", before.revision)
        .unwrap();
    assert_eq!(saved.content, "new");
    assert_eq!(saved.revision, content_revision("new"));
    assert_ne!(saved.revision, before.revision);
    assert_eq!(service.port().files.borrow()["note.txt"], b"new");

    let error = service
        .write_file("note.txt", "stale", before.revision)
        .unwrap_err();
    assert!(matches!(error, UqoderError::Conflict(_)));
    assert_eq!(service.port().files.borrow()["note.txt"], b"new");
}

#[test]
fn rejects_invalid_utf8_and_oversized_documents() {
    let invalid = WorkspaceService::new(FakeWorkspace::with_file("bad.txt", [0xff, 0xfe]));
    assert!(matches!(
        invalid.read_file("bad.txt"),
        Err(UqoderError::InvalidInput(_))
    ));

    let large = WorkspaceService::new(FakeWorkspace::with_file(
        "large.txt",
        vec![b'x'; MAX_DOCUMENT_BYTES + 1],
    ));
    assert!(matches!(
        large.read_file("large.txt"),
        Err(UqoderError::Limit(_))
    ));

    let service = WorkspaceService::new(FakeWorkspace::with_file("note.txt", "old"));
    let too_large = "x".repeat(MAX_DOCUMENT_BYTES + 1);
    assert!(matches!(
        service.write_file("note.txt", &too_large, content_revision("old")),
        Err(UqoderError::Limit(_))
    ));
}
