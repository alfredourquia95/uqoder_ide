use anyhow::Result;

use crate::api::models::SessionSnapshot;
use crate::runtime::with_runtime;

pub fn current_session() -> Result<SessionSnapshot> {
    with_runtime(|runtime| runtime.session().map(Into::into))
}

pub fn get_setting(key: String) -> Result<Option<String>> {
    with_runtime(|runtime| {
        if key.trim().is_empty() {
            anyhow::bail!("setting key cannot be empty");
        }
        runtime.sessions()?.get_setting(&key).map_err(Into::into)
    })
}

pub fn set_setting(key: String, value: String) -> Result<()> {
    with_runtime(|runtime| {
        if key.trim().is_empty() {
            anyhow::bail!("setting key cannot be empty");
        }
        runtime.sessions()?.set_setting(&key, &value)?;
        Ok(())
    })
}

pub fn shutdown() {
    crate::runtime::shutdown();
}
