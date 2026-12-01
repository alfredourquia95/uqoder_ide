use std::sync::{Mutex, OnceLock};

use crate::frb_generated::StreamSink;
use anyhow::{anyhow, Result};
use uqoder_core::{
    validate_terminal_dimensions, validate_terminal_input, TerminalEventKind, TerminalPort,
};
use uqoder_infra::PtyTerminalAdapter;

use crate::api::models::TerminalEvent;
use crate::runtime::with_runtime;

static EVENT_SINKS: OnceLock<Mutex<Vec<StreamSink<TerminalEvent>>>> = OnceLock::new();

fn sinks() -> &'static Mutex<Vec<StreamSink<TerminalEvent>>> {
    EVENT_SINKS.get_or_init(|| Mutex::new(Vec::new()))
}

pub fn terminal_events(sink: StreamSink<TerminalEvent>) {
    if let Ok(mut sinks) = sinks().lock() {
        sinks.clear();
        sinks.push(sink);
    }
}

pub fn open_terminal(shell: Option<String>, columns: u16, rows: u16) -> Result<i64> {
    validate_terminal_dimensions(columns, rows)?;
    let workspace_root =
        with_runtime(|runtime| Ok(runtime.workspace()?.port().root().to_path_buf()))?;
    let (terminal, events) =
        PtyTerminalAdapter::spawn(shell.as_deref(), Some(&workspace_root), columns, rows)?;
    let terminal_id = with_runtime(|runtime| Ok(runtime.insert_terminal(terminal)))?;

    std::thread::spawn(move || {
        while let Ok(event) = events.recv() {
            let finished = event.kind == TerminalEventKind::Exit;
            emit(TerminalEvent::from_core(terminal_id, event));
            if finished {
                break;
            }
        }
        let _ = with_runtime(|runtime| {
            runtime.remove_terminal(terminal_id);
            Ok(())
        });
    });

    Ok(terminal_id as i64)
}

pub fn write_terminal(terminal_id: i64, input: String) -> Result<()> {
    validate_terminal_input(&input)?;
    let terminal_id = domain_terminal_id(terminal_id)?;
    with_runtime(|runtime| runtime.with_terminal(terminal_id, |terminal| terminal.write(&input)))
}

pub fn resize_terminal(terminal_id: i64, columns: u16, rows: u16) -> Result<()> {
    validate_terminal_dimensions(columns, rows)?;
    let terminal_id = domain_terminal_id(terminal_id)?;
    with_runtime(|runtime| {
        runtime.with_terminal(terminal_id, |terminal| terminal.resize(columns, rows))
    })
}

pub fn close_terminal(terminal_id: i64) -> Result<()> {
    let terminal_id = domain_terminal_id(terminal_id)?;
    with_runtime(|runtime| runtime.close_terminal(terminal_id))
}

fn domain_terminal_id(terminal_id: i64) -> Result<u64> {
    u64::try_from(terminal_id).map_err(|_| anyhow!("invalid terminal ID: {terminal_id}"))
}

fn emit(event: TerminalEvent) {
    if let Ok(mut sinks) = sinks().lock() {
        sinks.retain(|sink| sink.add(event.clone()).is_ok());
    }
}
