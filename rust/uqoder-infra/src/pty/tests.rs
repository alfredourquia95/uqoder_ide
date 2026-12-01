use std::sync::mpsc::RecvTimeoutError;
use std::time::{Duration, Instant};

use tempfile::TempDir;
use uqoder_core::{TerminalEventKind, TerminalPort};

use super::*;

#[cfg(unix)]
#[test]
fn real_shell_uses_workspace_cwd_and_streams_marker_then_exit_status() {
    let workspace = TempDir::new().unwrap();
    let workspace_path = workspace.path().canonicalize().unwrap();
    let (terminal, stream) =
        PtyTerminalAdapter::spawn(None, Some(&workspace_path), 80, 24).unwrap();
    terminal
        .write("printf 'UQODER_PTY_%s:%s\\n' OK \"$PWD\"; exit 7\n")
        .unwrap();
    terminal.resize(100, 30).unwrap();

    let deadline = Instant::now() + Duration::from_secs(10);
    let mut output = String::new();
    let exit_code = loop {
        let remaining = deadline
            .checked_duration_since(Instant::now())
            .expect("timed out waiting for PTY output and exit");
        match stream.recv_timeout(remaining) {
            Ok(event) => match event.kind {
                TerminalEventKind::Output => output.push_str(&event.data),
                TerminalEventKind::Error => panic!("unexpected PTY error: {}", event.data),
                TerminalEventKind::Exit => break event.exit_code,
            },
            Err(RecvTimeoutError::Timeout) => panic!("PTY event timeout; output: {output}"),
            Err(RecvTimeoutError::Disconnected) => {
                panic!("PTY disconnected before exit; output: {output}")
            }
        }
    };

    let expected = format!("UQODER_PTY_OK:{}", workspace_path.display());
    assert!(output.contains(&expected), "output was {output:?}");
    assert_eq!(exit_code, Some(7));
    terminal.kill().unwrap();
}

#[test]
fn validates_spawn_and_resize_dimensions() {
    assert!(PtyTerminalAdapter::spawn(None, None, 0, 24).is_err());
    assert!(PtyTerminalAdapter::spawn(Some(""), None, 80, 24).is_err());
    assert!(!default_shell().is_empty());
}

#[cfg(all(unix, not(target_os = "android")))]
#[test]
fn default_shell_is_unix_shell() {
    assert_eq!(default_shell(), "/bin/sh");
}
