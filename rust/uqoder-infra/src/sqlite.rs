use std::path::Path;
use std::sync::{Mutex, MutexGuard};
use std::time::{SystemTime, UNIX_EPOCH};

use rusqlite::{params, Connection, OptionalExtension};
use uqoder_core::{DbPort, Result, SessionSnapshot, UqoderError};

#[cfg(test)]
mod tests;

const SCHEMA_VERSION: u32 = 1;
const MIGRATION_001: &str = include_str!("../migrations/001_init.sql");

pub struct SqliteDatabase {
    connection: Mutex<Connection>,
}

impl SqliteDatabase {
    pub fn open(path: impl AsRef<Path>) -> Result<Self> {
        Self::from_connection(Connection::open(path).map_err(database_error)?)
    }

    pub fn open_in_memory() -> Result<Self> {
        Self::from_connection(Connection::open_in_memory().map_err(database_error)?)
    }

    fn from_connection(mut connection: Connection) -> Result<Self> {
        connection
            .execute_batch("PRAGMA foreign_keys = ON; PRAGMA busy_timeout = 5000;")
            .map_err(database_error)?;
        migrate(&mut connection)?;
        Ok(Self {
            connection: Mutex::new(connection),
        })
    }

    fn lock(&self) -> Result<MutexGuard<'_, Connection>> {
        self.connection
            .lock()
            .map_err(|_| UqoderError::Internal("database mutex is poisoned".into()))
    }
}

impl DbPort for SqliteDatabase {
    fn load_session(&self) -> Result<Option<SessionSnapshot>> {
        let connection = self.lock()?;
        let stored = connection
            .query_row(
                "SELECT workspace_root, active_file FROM session WHERE id = 1",
                [],
                |row| Ok((row.get::<_, String>(0)?, row.get::<_, Option<String>>(1)?)),
            )
            .optional()
            .map_err(database_error)?;
        let Some((workspace_root, active_file)) = stored else {
            return Ok(None);
        };

        let mut statement = connection
            .prepare("SELECT path FROM recent_file ORDER BY position ASC, opened_at DESC, path ASC")
            .map_err(database_error)?;
        let rows = statement
            .query_map([], |row| row.get::<_, String>(0))
            .map_err(database_error)?;
        let mut recent_files = Vec::new();
        for path in rows {
            recent_files.push(path.map_err(database_error)?);
        }
        Ok(Some(SessionSnapshot {
            workspace_root,
            active_file,
            recent_files,
        }))
    }

    fn save_session(&self, session: &SessionSnapshot) -> Result<()> {
        let mut connection = self.lock()?;
        let transaction = connection.transaction().map_err(database_error)?;
        let now = unix_timestamp();
        transaction
            .execute(
                "INSERT INTO session (id, workspace_root, active_file, updated_at)
                 VALUES (1, ?1, ?2, ?3)
                 ON CONFLICT(id) DO UPDATE SET
                     workspace_root = excluded.workspace_root,
                     active_file = excluded.active_file,
                     updated_at = excluded.updated_at",
                params![session.workspace_root, session.active_file, now],
            )
            .map_err(database_error)?;
        transaction
            .execute("DELETE FROM recent_file", [])
            .map_err(database_error)?;
        for (position, path) in session.recent_files.iter().enumerate() {
            transaction
                .execute(
                    "INSERT INTO recent_file (path, position, opened_at) VALUES (?1, ?2, ?3)",
                    params![path, position as i64, now.saturating_sub(position as i64)],
                )
                .map_err(database_error)?;
        }
        transaction.commit().map_err(database_error)
    }

    fn get_setting(&self, key: &str) -> Result<Option<String>> {
        self.lock()?
            .query_row("SELECT value FROM setting WHERE key = ?1", [key], |row| {
                row.get(0)
            })
            .optional()
            .map_err(database_error)
    }

    fn set_setting(&self, key: &str, value: &str) -> Result<()> {
        self.lock()?
            .execute(
                "INSERT INTO setting (key, value) VALUES (?1, ?2)
                 ON CONFLICT(key) DO UPDATE SET value = excluded.value",
                params![key, value],
            )
            .map_err(database_error)?;
        Ok(())
    }
}

fn migrate(connection: &mut Connection) -> Result<()> {
    let version = connection
        .query_row("PRAGMA user_version", [], |row| row.get::<_, u32>(0))
        .map_err(database_error)?;
    match version {
        0 => {
            let transaction = connection.transaction().map_err(database_error)?;
            transaction
                .execute_batch(MIGRATION_001)
                .map_err(database_error)?;
            let applied = transaction
                .query_row("PRAGMA user_version", [], |row| row.get::<_, u32>(0))
                .map_err(database_error)?;
            if applied != SCHEMA_VERSION {
                return Err(UqoderError::Internal(format!(
                    "migration set schema version {applied}, expected {SCHEMA_VERSION}"
                )));
            }
            transaction.commit().map_err(database_error)
        }
        SCHEMA_VERSION => Ok(()),
        newer => Err(UqoderError::RuntimeUnavailable(format!(
            "database schema version {newer} is newer than supported version {SCHEMA_VERSION}"
        ))),
    }
}

fn unix_timestamp() -> i64 {
    let seconds = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap_or_default()
        .as_secs();
    i64::try_from(seconds).unwrap_or(i64::MAX)
}

fn database_error(error: rusqlite::Error) -> UqoderError {
    if matches!(
        error.sqlite_error_code(),
        Some(rusqlite::ErrorCode::DatabaseBusy | rusqlite::ErrorCode::DatabaseLocked)
    ) {
        UqoderError::Busy(format!("database is busy: {error}"))
    } else {
        UqoderError::Internal(format!("database error: {error}"))
    }
}
