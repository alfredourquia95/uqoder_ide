use thiserror::Error;

pub type Result<T> = std::result::Result<T, UqoderError>;

#[derive(Debug, Error, Clone, PartialEq, Eq)]
pub enum UqoderError {
    #[error("invalid input: {0}")]
    InvalidInput(String),
    #[error("not found: {0}")]
    NotFound(String),
    #[error("access denied: {0}")]
    AccessDenied(String),
    #[error("conflict: {0}")]
    Conflict(String),
    #[error("resource limit: {0}")]
    Limit(String),
    #[error("busy: {0}")]
    Busy(String),
    #[error("runtime unavailable: {0}")]
    RuntimeUnavailable(String),
    #[error("internal error: {0}")]
    Internal(String),
}

impl From<std::io::Error> for UqoderError {
    fn from(error: std::io::Error) -> Self {
        match error.kind() {
            std::io::ErrorKind::NotFound => Self::NotFound(error.to_string()),
            std::io::ErrorKind::PermissionDenied => Self::AccessDenied(error.to_string()),
            std::io::ErrorKind::AlreadyExists => Self::Conflict(error.to_string()),
            std::io::ErrorKind::InvalidInput | std::io::ErrorKind::InvalidData => {
                Self::InvalidInput(error.to_string())
            }
            std::io::ErrorKind::WouldBlock | std::io::ErrorKind::TimedOut => {
                Self::Busy(error.to_string())
            }
            std::io::ErrorKind::Unsupported => Self::RuntimeUnavailable(error.to_string()),
            _ => Self::Internal(error.to_string()),
        }
    }
}
