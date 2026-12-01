use std::cell::RefCell;
use std::collections::BTreeMap;

use super::*;

#[derive(Default)]
struct FakeDb {
    session: RefCell<Option<SessionSnapshot>>,
    settings: RefCell<BTreeMap<String, String>>,
}

impl DbPort for FakeDb {
    fn load_session(&self) -> Result<Option<SessionSnapshot>> {
        Ok(self.session.borrow().clone())
    }

    fn save_session(&self, session: &SessionSnapshot) -> Result<()> {
        *self.session.borrow_mut() = Some(session.clone());
        Ok(())
    }

    fn get_setting(&self, key: &str) -> Result<Option<String>> {
        Ok(self.settings.borrow().get(key).cloned())
    }

    fn set_setting(&self, key: &str, value: &str) -> Result<()> {
        self.settings.borrow_mut().insert(key.into(), value.into());
        Ok(())
    }
}

#[test]
fn recent_files_are_unique_ordered_and_bounded() {
    let service = SessionService::new(FakeDb::default());
    let mut session = service.load("/workspace").unwrap();
    for index in 0..25 {
        service
            .register_active_file(&mut session, &format!("file-{index}.rs"))
            .unwrap();
    }

    assert_eq!(session.recent_files.len(), MAX_RECENT_FILES);
    assert_eq!(session.active_file.as_deref(), Some("file-24.rs"));
    assert_eq!(session.recent_files[0], "file-24.rs");
    assert_eq!(session.recent_files[19], "file-5.rs");
    assert!(!session.recent_files.contains(&"file-4.rs".into()));

    service
        .register_active_file(&mut session, "file-10.rs")
        .unwrap();
    assert_eq!(session.recent_files.len(), MAX_RECENT_FILES);
    assert_eq!(session.recent_files[0], "file-10.rs");
    assert_eq!(
        session
            .recent_files
            .iter()
            .filter(|path| *path == "file-10.rs")
            .count(),
        1
    );
    assert_eq!(service.db().session.borrow().as_ref(), Some(&session));
}

#[test]
fn closing_only_clears_the_matching_active_file() {
    let service = SessionService::new(FakeDb::default());
    let mut session = SessionSnapshot::new("/workspace");
    service
        .register_active_file(&mut session, "main.rs")
        .unwrap();
    service.close_file(&mut session, "other.rs").unwrap();
    assert_eq!(session.active_file.as_deref(), Some("main.rs"));

    service.close_file(&mut session, "main.rs").unwrap();
    assert_eq!(session.active_file, None);
    assert_eq!(session.recent_files, ["main.rs"]);

    service
        .register_active_file(&mut session, "lib.rs")
        .unwrap();
    service.clear_active_file(&mut session).unwrap();
    assert_eq!(session.active_file, None);
    assert_eq!(session.recent_files[0], "lib.rs");
}

#[test]
fn load_normalizes_untrusted_or_legacy_data() {
    let db = FakeDb::default();
    *db.session.borrow_mut() = Some(SessionSnapshot {
        workspace_root: "/stored".into(),
        active_file: Some("../outside".into()),
        recent_files: vec![
            "a.rs".into(),
            "a.rs".into(),
            "/absolute".into(),
            "b.rs".into(),
        ],
    });
    let service = SessionService::new(db);
    let loaded = service.load("/fallback").unwrap();

    assert_eq!(loaded.workspace_root, "/stored");
    assert_eq!(loaded.active_file, None);
    assert_eq!(loaded.recent_files, ["a.rs", "b.rs"]);
    assert_eq!(service.db().session.borrow().as_ref(), Some(&loaded));
}

#[test]
fn settings_are_delegated_to_the_database() {
    let service = SessionService::new(FakeDb::default());
    assert_eq!(service.get_setting("theme").unwrap(), None);
    service.set_setting("theme", "dark").unwrap();
    assert_eq!(
        service.get_setting("theme").unwrap().as_deref(),
        Some("dark")
    );
}
