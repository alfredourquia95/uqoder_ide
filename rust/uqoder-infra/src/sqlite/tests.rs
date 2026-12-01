use tempfile::TempDir;
use uqoder_core::{DbPort, SessionService, MAX_RECENT_FILES};

use super::*;

#[test]
fn memory_database_roundtrips_session_recents_and_settings() {
    let service = SessionService::new(SqliteDatabase::open_in_memory().unwrap());
    assert!(service.db().load_session().unwrap().is_none());
    let mut session = service.load("/workspace").unwrap();
    for index in 0..25 {
        service
            .register_active_file(&mut session, &format!("file-{index}.rs"))
            .unwrap();
    }
    service.set_setting("theme", "dark").unwrap();
    service.set_setting("theme", "light").unwrap();

    let loaded = service.load("/ignored").unwrap();
    assert_eq!(loaded, session);
    assert_eq!(loaded.recent_files.len(), MAX_RECENT_FILES);
    assert_eq!(loaded.recent_files[0], "file-24.rs");
    assert_eq!(loaded.active_file.as_deref(), Some("file-24.rs"));
    assert_eq!(
        service.get_setting("theme").unwrap().as_deref(),
        Some("light")
    );
    assert_eq!(service.get_setting("missing").unwrap(), None);

    service.close_file(&mut session, "file-24.rs").unwrap();
    assert_eq!(service.load("/ignored").unwrap().active_file, None);
}

#[test]
fn file_database_reopens_and_migration_is_idempotent() {
    let temporary = TempDir::new().unwrap();
    let path = temporary.path().join("uqoder.sqlite");
    {
        let database = SqliteDatabase::open(&path).unwrap();
        database
            .save_session(&SessionSnapshot {
                workspace_root: "/stored".into(),
                active_file: Some("main.rs".into()),
                recent_files: vec!["main.rs".into(), "lib.rs".into()],
            })
            .unwrap();
        database.set_setting("font", "mono").unwrap();
    }

    for _ in 0..2 {
        let database = SqliteDatabase::open(&path).unwrap();
        let version = database
            .lock()
            .unwrap()
            .query_row("PRAGMA user_version", [], |row| row.get::<_, u32>(0))
            .unwrap();
        assert_eq!(version, SCHEMA_VERSION);
        let loaded = database.load_session().unwrap().unwrap();
        assert_eq!(loaded.workspace_root, "/stored");
        assert_eq!(loaded.active_file.as_deref(), Some("main.rs"));
        assert_eq!(loaded.recent_files, ["main.rs", "lib.rs"]);
        assert_eq!(
            database.get_setting("font").unwrap().as_deref(),
            Some("mono")
        );
    }
}

#[test]
fn refuses_a_newer_schema_without_modifying_it() {
    let database = SqliteDatabase::open_in_memory().unwrap();
    database
        .lock()
        .unwrap()
        .execute_batch("PRAGMA user_version = 2;")
        .unwrap();
    let mut connection = database.connection.into_inner().unwrap();
    let error = migrate(&mut connection).unwrap_err();
    assert!(matches!(error, UqoderError::RuntimeUnavailable(_)));
}
