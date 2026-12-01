use std::cell::{Cell, RefCell};
use std::path::{Path, PathBuf};
use std::sync::mpsc;
use std::time::Duration;

use super::*;
use crate::ports::TerminalPort;

#[derive(Default)]
struct FakeTerminal {
    input: RefCell<Vec<String>>,
    size: Cell<(u16, u16)>,
    cwd: Option<PathBuf>,
    killed: Cell<bool>,
}

impl TerminalPort for FakeTerminal {
    fn spawn(
        _shell: Option<&str>,
        cwd: Option<&Path>,
        cols: u16,
        rows: u16,
    ) -> Result<(Self, TerminalOutputStream)> {
        validate_terminal_dimensions(cols, rows)?;
        let (sender, receiver) = mpsc::channel();
        sender.send(TerminalEvent::output("ready")).unwrap();
        sender.send(TerminalEvent::exit(Some(0))).unwrap();
        drop(sender);
        let terminal = Self {
            size: Cell::new((cols, rows)),
            cwd: cwd.map(Path::to_path_buf),
            ..Self::default()
        };
        Ok((terminal, TerminalOutputStream::from_receiver(receiver)))
    }

    fn write(&self, input: &str) -> Result<()> {
        validate_terminal_input(input)?;
        self.input.borrow_mut().push(input.into());
        Ok(())
    }

    fn resize(&self, cols: u16, rows: u16) -> Result<()> {
        validate_terminal_dimensions(cols, rows)?;
        self.size.set((cols, rows));
        Ok(())
    }

    fn kill(&self) -> Result<()> {
        self.killed.set(true);
        Ok(())
    }
}

#[test]
fn fake_terminal_supports_the_whole_lifecycle() {
    let (terminal, stream) =
        FakeTerminal::spawn(None, Some(Path::new("/workspace")), 80, 24).unwrap();
    terminal.write("printf ok\n").unwrap();
    terminal.resize(120, 40).unwrap();
    terminal.kill().unwrap();

    assert_eq!(terminal.input.borrow().as_slice(), ["printf ok\n"]);
    assert_eq!(terminal.size.get(), (120, 40));
    assert_eq!(terminal.cwd.as_deref(), Some(Path::new("/workspace")));
    assert!(terminal.killed.get());
    assert_eq!(
        stream.recv_timeout(Duration::from_millis(10)).unwrap(),
        TerminalEvent::output("ready")
    );
    assert_eq!(stream.recv().unwrap(), TerminalEvent::exit(Some(0)));
}

#[test]
fn stream_reports_timeout_and_input_limits() {
    let (sender, receiver) = mpsc::channel();
    let stream = TerminalOutputStream::from_receiver(receiver);
    assert_eq!(
        stream.recv_timeout(Duration::from_millis(1)),
        Err(RecvTimeoutError::Timeout)
    );
    drop(sender);

    let (terminal, _) = FakeTerminal::spawn(None, None, 80, 24).unwrap();
    let maximum = "🦀".repeat(MAX_TERMINAL_INPUT_BYTES / 4);
    assert_eq!(maximum.len(), MAX_TERMINAL_INPUT_BYTES);
    terminal.write(&maximum).unwrap();
    assert!(matches!(
        terminal.write(&(maximum + "x")),
        Err(UqoderError::Limit(_))
    ));
    assert!(matches!(
        terminal.resize(0, 24),
        Err(UqoderError::InvalidInput(_))
    ));
}
