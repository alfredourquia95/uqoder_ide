use std::fs;

use tempfile::TempDir;
use uqoder_core::{UqoderError, WorkspacePort, WorkspaceService};

use super::*;

#[test]
fn creates_root_and_roundtrips_a_hierarchy() {
    let temporary = TempDir::new().unwrap();
    let root = temporary.path().join("new/workspace");
    let workspace = FsWorkspace::new(&root).unwrap();
    assert!(workspace.root().is_dir());

    workspace.create_dir("src/nested").unwrap();
    workspace
        .write("src/nested/main.rs", b"fn main() {}\n")
        .unwrap();
    assert_eq!(
        workspace.read("src/nested/main.rs").unwrap(),
        b"fn main() {}\n"
    );

    let entries = WorkspaceService::new(workspace).list_dir("src").unwrap();
    assert_eq!(entries.len(), 1);
    assert_eq!(entries[0].path, "src/nested");
    assert_eq!(entries[0].name, "nested");
    assert!(entries[0].is_directory);
}

#[test]
fn rejects_traversal_absolute_paths_and_nul() {
    let root = TempDir::new().unwrap();
    let workspace = FsWorkspace::new(root.path()).unwrap();
    for path in ["../outside", "/absolute", "safe/../../outside", "bad\0name"] {
        assert!(workspace.read(path).is_err(), "read accepted {path:?}");
        assert!(
            workspace.write(path, b"bad").is_err(),
            "write accepted {path:?}"
        );
        assert!(
            workspace.create_dir(path).is_err(),
            "mkdir accepted {path:?}"
        );
        assert!(workspace.list_dir(path).is_err(), "list accepted {path:?}");
    }
}

#[cfg(unix)]
#[test]
fn rejects_symlinks_that_escape_the_workspace() {
    use std::os::unix::fs::symlink;

    let root = TempDir::new().unwrap();
    let outside = TempDir::new().unwrap();
    fs::write(outside.path().join("secret.txt"), "secret").unwrap();
    let workspace = FsWorkspace::new(root.path()).unwrap();
    symlink(
        outside.path().join("secret.txt"),
        root.path().join("escape.txt"),
    )
    .unwrap();
    symlink(outside.path(), root.path().join("escape-dir")).unwrap();

    assert!(matches!(
        workspace.read("escape.txt"),
        Err(UqoderError::AccessDenied(_))
    ));
    assert!(matches!(
        workspace.write("escape.txt", b"changed"),
        Err(UqoderError::AccessDenied(_))
    ));
    assert!(workspace.write("escape-dir/new.txt", b"changed").is_err());
    assert!(workspace.create_dir("escape-dir/new-dir").is_err());
    assert_eq!(
        fs::read_to_string(outside.path().join("secret.txt")).unwrap(),
        "secret"
    );
    assert!(!outside.path().join("new.txt").exists());
}

#[test]
fn atomic_replacement_leaves_complete_content_and_no_temporary_files() {
    let root = TempDir::new().unwrap();
    let workspace = FsWorkspace::new(root.path()).unwrap();
    workspace.write("note.txt", b"old").unwrap();
    workspace.write("note.txt", b"new and complete").unwrap();

    assert_eq!(workspace.read("note.txt").unwrap(), b"new and complete");
    let names: Vec<_> = fs::read_dir(root.path())
        .unwrap()
        .map(|entry| entry.unwrap().file_name())
        .collect();
    assert_eq!(names, [std::ffi::OsString::from("note.txt")]);
}
