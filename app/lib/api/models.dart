class WorkspaceEntry {
  const WorkspaceEntry({
    required this.path,
    required this.name,
    required this.isDirectory,
    required this.size,
  });

  final String path;
  final String name;
  final bool isDirectory;
  final int size;
}

class DocumentSnapshot {
  const DocumentSnapshot({
    required this.path,
    required this.content,
    required this.revision,
  });

  final String path;
  final String content;
  final int revision;
}

class SessionSnapshot {
  const SessionSnapshot({
    required this.workspaceRoot,
    required this.activeFile,
    required this.recentFiles,
  });

  final String workspaceRoot;
  final String? activeFile;
  final List<String> recentFiles;
}

enum TerminalEventKind { output, exit, error }

class TerminalEvent {
  const TerminalEvent({
    required this.terminalId,
    required this.kind,
    required this.data,
    this.exitCode,
  });

  final int terminalId;
  final TerminalEventKind kind;
  final String data;
  final int? exitCode;
}
