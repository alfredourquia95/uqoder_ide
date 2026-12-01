use std::io::{Read, Write};
use std::panic::{catch_unwind, AssertUnwindSafe};
use std::path::Path;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc::SyncSender;
use std::sync::{Arc, Mutex};
use std::thread;

use portable_pty::{
    native_pty_system, Child, ChildKiller, CommandBuilder, ExitStatus, MasterPty, PtySize,
};
use uqoder_core::{
    validate_terminal_dimensions, validate_terminal_input, Result, TerminalEvent,
    TerminalOutputStream, TerminalPort, UqoderError,
};

#[cfg(test)]
mod tests;

const OUTPUT_CHANNEL_CAPACITY: usize = 64;
const READ_BUFFER_SIZE: usize = 4096;

pub struct PtyTerminalAdapter {
    master: Box<dyn MasterPty + Send>,
    writer: Mutex<Box<dyn Write + Send>>,
    killer: Mutex<Box<dyn ChildKiller + Send + Sync>>,
    kill_requested: AtomicBool,
    finished: Arc<AtomicBool>,
}

impl TerminalPort for PtyTerminalAdapter {
    fn spawn(
        shell: Option<&str>,
        cwd: Option<&Path>,
        cols: u16,
        rows: u16,
    ) -> Result<(Self, TerminalOutputStream)> {
        validate_terminal_dimensions(cols, rows)?;
        let shell = match shell {
            Some(shell) => shell,
            None => default_shell(),
        };
        if shell.is_empty() || shell.contains('\0') {
            return Err(UqoderError::InvalidInput(
                "terminal shell must be non-empty and contain no NUL byte".into(),
            ));
        }

        let pair = native_pty_system()
            .openpty(pty_size(cols, rows))
            .map_err(|error| {
                UqoderError::RuntimeUnavailable(format!("cannot open PTY: {error}"))
            })?;
        let reader = pair
            .master
            .try_clone_reader()
            .map_err(|error| terminal_error("cannot clone PTY reader", error))?;
        let writer = pair
            .master
            .take_writer()
            .map_err(|error| terminal_error("cannot take PTY writer", error))?;
        let mut command = CommandBuilder::new(shell);
        if let Some(cwd) = cwd {
            command.cwd(cwd);
        }
        let child = pair
            .slave
            .spawn_command(command)
            .map_err(|error| terminal_error(format!("cannot spawn shell {shell}"), error))?;
        drop(pair.slave);

        let killer = child.clone_killer();
        let process = ChildProcess::new(child);
        let (sender, receiver) = std::sync::mpsc::sync_channel(OUTPUT_CHANNEL_CAPACITY);
        let finished = Arc::new(AtomicBool::new(false));
        let thread_finished = Arc::clone(&finished);
        thread::Builder::new()
            .name("uqoder-pty-reader".into())
            .spawn(move || {
                pump_output(reader, process, sender, thread_finished);
            })
            .map_err(UqoderError::from)?;

        let terminal = Self {
            master: pair.master,
            writer: Mutex::new(writer),
            killer: Mutex::new(killer),
            kill_requested: AtomicBool::new(false),
            finished,
        };
        Ok((terminal, TerminalOutputStream::from_receiver(receiver)))
    }

    fn write(&self, input: &str) -> Result<()> {
        validate_terminal_input(input)?;
        let mut writer = self
            .writer
            .lock()
            .map_err(|_| UqoderError::Internal("terminal writer mutex is poisoned".into()))?;
        writer.write_all(input.as_bytes())?;
        writer.flush()?;
        Ok(())
    }

    fn resize(&self, cols: u16, rows: u16) -> Result<()> {
        validate_terminal_dimensions(cols, rows)?;
        self.master
            .resize(pty_size(cols, rows))
            .map_err(|error| terminal_error("cannot resize PTY", error))
    }

    fn kill(&self) -> Result<()> {
        if self.finished.load(Ordering::Acquire) || self.kill_requested.load(Ordering::Acquire) {
            return Ok(());
        }
        let mut killer = self
            .killer
            .lock()
            .map_err(|_| UqoderError::Internal("terminal killer mutex is poisoned".into()))?;
        if self.finished.load(Ordering::Acquire) || self.kill_requested.load(Ordering::Acquire) {
            return Ok(());
        }
        match killer.kill() {
            Ok(()) => {}
            Err(error) if process_already_finished(&error) => {}
            Err(error) => return Err(error.into()),
        }
        self.kill_requested.store(true, Ordering::Release);
        Ok(())
    }
}

impl Drop for PtyTerminalAdapter {
    fn drop(&mut self) {
        if !self.finished.load(Ordering::Acquire)
            && !self.kill_requested.swap(true, Ordering::AcqRel)
        {
            if let Ok(mut killer) = self.killer.lock() {
                let _ = killer.kill();
            }
        }
    }
}

fn pump_output(
    mut reader: Box<dyn Read + Send>,
    mut process: ChildProcess,
    sender: SyncSender<TerminalEvent>,
    finished: Arc<AtomicBool>,
) {
    let error_sender = sender.clone();
    let wait_finished = Arc::clone(&finished);
    let outcome = catch_unwind(AssertUnwindSafe(move || {
        let mut buffer = [0_u8; READ_BUFFER_SIZE];
        loop {
            match reader.read(&mut buffer) {
                Ok(0) => break,
                Ok(count) => {
                    let text = String::from_utf8_lossy(&buffer[..count]);
                    if sender.send(TerminalEvent::output(text)).is_err() {
                        // Keep draining so the child cannot block on a full PTY.
                    }
                }
                Err(error) if error.kind() == std::io::ErrorKind::Interrupted => continue,
                Err(error) if is_pty_eof(&error) => break,
                Err(error) => {
                    let _ = sender.send(TerminalEvent::error(format!("PTY read failed: {error}")));
                    break;
                }
            }
        }

        match process.wait() {
            Ok(status) => {
                wait_finished.store(true, Ordering::Release);
                let _ = sender.send(exit_event(status));
            }
            Err(error) => {
                let _ = sender.send(TerminalEvent::error(format!("PTY wait failed: {error}")));
                let _ = sender.send(TerminalEvent::exit(None));
            }
        }
    }));
    if let Err(payload) = outcome {
        let message = payload
            .downcast_ref::<&str>()
            .copied()
            .or_else(|| payload.downcast_ref::<String>().map(String::as_str))
            .unwrap_or("unknown panic");
        let _ = error_sender.send(TerminalEvent::error(format!(
            "PTY reader panicked: {message}"
        )));
        let _ = error_sender.send(TerminalEvent::exit(None));
    }
    finished.store(true, Ordering::Release);
}

struct ChildProcess {
    child: Option<Box<dyn Child + Send + Sync>>,
}

impl ChildProcess {
    fn new(child: Box<dyn Child + Send + Sync>) -> Self {
        Self { child: Some(child) }
    }

    fn wait(&mut self) -> std::io::Result<ExitStatus> {
        let status = self.child.as_mut().expect("child is present").wait()?;
        self.child.take();
        Ok(status)
    }
}

impl Drop for ChildProcess {
    fn drop(&mut self) {
        if let Some(child) = &mut self.child {
            let _ = child.kill();
            let _ = child.wait();
        }
    }
}

fn pty_size(cols: u16, rows: u16) -> PtySize {
    PtySize {
        rows,
        cols,
        pixel_width: 0,
        pixel_height: 0,
    }
}

fn exit_event(status: ExitStatus) -> TerminalEvent {
    let mut event = TerminalEvent::exit(
        status
            .signal()
            .is_none()
            .then(|| i32::try_from(status.exit_code()).unwrap_or(i32::MAX)),
    );
    event.data = status.signal().unwrap_or_default().to_owned();
    event
}

fn terminal_error(context: impl std::fmt::Display, error: impl std::fmt::Display) -> UqoderError {
    UqoderError::Internal(format!("{context}: {error}"))
}

fn process_already_finished(error: &std::io::Error) -> bool {
    if error.kind() == std::io::ErrorKind::NotFound {
        return true;
    }
    #[cfg(unix)]
    if error.raw_os_error() == Some(3) {
        // ESRCH: the child exited between the state check and kill(2).
        return true;
    }
    false
}

#[cfg(unix)]
fn is_pty_eof(error: &std::io::Error) -> bool {
    // Unix PTY masters commonly report EIO when the last slave is closed.
    error.raw_os_error() == Some(5)
}

#[cfg(not(unix))]
fn is_pty_eof(_error: &std::io::Error) -> bool {
    false
}

#[cfg(target_os = "android")]
pub fn default_shell() -> &'static str {
    "/system/bin/sh"
}

#[cfg(all(unix, not(target_os = "android")))]
pub fn default_shell() -> &'static str {
    "/bin/sh"
}

#[cfg(not(unix))]
pub fn default_shell() -> &'static str {
    "sh"
}
