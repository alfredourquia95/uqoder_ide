use std::sync::mpsc::{Receiver, RecvError, RecvTimeoutError};
use std::time::Duration;

use crate::error::{Result, UqoderError};
use crate::MAX_TERMINAL_INPUT_BYTES;

#[cfg(test)]
mod tests;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum TerminalEventKind {
    Output,
    Exit,
    Error,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TerminalEvent {
    pub kind: TerminalEventKind,
    pub data: String,
    pub exit_code: Option<i32>,
}

impl TerminalEvent {
    pub fn output(data: impl Into<String>) -> Self {
        Self {
            kind: TerminalEventKind::Output,
            data: data.into(),
            exit_code: None,
        }
    }

    pub fn exit(exit_code: Option<i32>) -> Self {
        Self {
            kind: TerminalEventKind::Exit,
            data: String::new(),
            exit_code,
        }
    }

    pub fn error(data: impl Into<String>) -> Self {
        Self {
            kind: TerminalEventKind::Error,
            data: data.into(),
            exit_code: None,
        }
    }
}

/// The receiving end of a terminal's bounded event stream.
pub struct TerminalOutputStream {
    receiver: Receiver<TerminalEvent>,
}

impl TerminalOutputStream {
    pub fn from_receiver(receiver: Receiver<TerminalEvent>) -> Self {
        Self { receiver }
    }

    pub fn recv(&self) -> std::result::Result<TerminalEvent, RecvError> {
        self.receiver.recv()
    }

    pub fn recv_timeout(
        &self,
        timeout: Duration,
    ) -> std::result::Result<TerminalEvent, RecvTimeoutError> {
        self.receiver.recv_timeout(timeout)
    }
}

pub fn validate_terminal_input(input: &str) -> Result<()> {
    if input.len() > MAX_TERMINAL_INPUT_BYTES {
        return Err(UqoderError::Limit(format!(
            "terminal input is {} bytes; maximum is {MAX_TERMINAL_INPUT_BYTES}",
            input.len()
        )));
    }
    Ok(())
}

pub fn validate_terminal_dimensions(cols: u16, rows: u16) -> Result<()> {
    if cols == 0 || rows == 0 {
        return Err(UqoderError::InvalidInput(
            "terminal columns and rows must be greater than zero".into(),
        ));
    }
    Ok(())
}
