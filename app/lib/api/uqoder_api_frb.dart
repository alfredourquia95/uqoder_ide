import 'dart:async';
import 'dart:io';

import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart'
    show AnyhowException;
import 'package:path_provider/path_provider.dart';

import '../src/rust/api/models.dart' as rust_models;
import '../src/rust/api/session.dart' as rust_session;
import '../src/rust/api/simple.dart' as rust_simple;
import '../src/rust/api/terminal.dart' as rust_terminal;
import '../src/rust/api/workspace.dart' as rust_workspace;
import '../src/rust/frb_generated.dart';
import 'uqoder_api.dart';

class UqoderFrbApi implements UqoderApi {
  UqoderFrbApi._(this._defaultWorkspaceRoot, this._databasePath) {
    _terminalSubscription = rust_terminal.terminalEvents().listen(
      _onTerminalEvent,
      onError: _onTerminalError,
    );
  }

  static Future<UqoderFrbApi> create({
    String? defaultWorkspaceRoot,
    String? databasePath,
  }) async {
    try {
      var workspaceRoot = defaultWorkspaceRoot;
      var sqlitePath = databasePath;
      if (workspaceRoot == null || sqlitePath == null) {
        final supportDirectory = await getApplicationSupportDirectory();
        final appDirectory = _joinPath(supportDirectory.path, 'UQODER');
        workspaceRoot ??= _joinPath(appDirectory, 'workspace');
        sqlitePath ??= _joinPath(appDirectory, 'uqoder.sqlite3');
      }

      await Directory(workspaceRoot).create(recursive: true);
      await File(sqlitePath).parent.create(recursive: true);
      await RustLib.init();
      return UqoderFrbApi._(workspaceRoot, sqlitePath);
    } catch (error) {
      throw _mapError(error);
    }
  }

  final String _defaultWorkspaceRoot;
  final String _databasePath;
  final Set<int> _terminalIds = <int>{};
  final StreamController<TerminalEvent> _events =
      StreamController<TerminalEvent>.broadcast();
  late final StreamSubscription<rust_models.TerminalEvent>
  _terminalSubscription;
  Future<void>? _disposeFuture;

  @override
  Future<SessionSnapshot> bootstrap() => _guard(() async {
    final session = await rust_workspace.bootstrapWorkspace(
      defaultWorkspaceRoot: _defaultWorkspaceRoot,
      databasePath: _databasePath,
    );
    _terminalIds.clear();
    return _mapSession(session);
  });

  @override
  Future<String> ping() => _guard(rust_simple.ping);

  @override
  Future<List<WorkspaceEntry>> listWorkspace([String path = '']) =>
      _guard(() async {
        final entries = await rust_workspace.listWorkspace(path: path);
        return List<WorkspaceEntry>.unmodifiable(entries.map(_mapEntry));
      });

  @override
  Future<DocumentSnapshot> readFile(String path) => _guard(() async {
    final document = await rust_workspace.readFile(path: path);
    return _mapDocument(document);
  });

  @override
  Future<DocumentSnapshot> writeFile(
    String path,
    String content,
    int expectedRevision,
  ) => _guard(() async {
    final document = await rust_workspace.writeFile(
      path: path,
      content: content,
      expectedRevision: expectedRevision,
    );
    return _mapDocument(document);
  });

  @override
  Future<void> createDirectory(String path) =>
      _guard(() => rust_workspace.createDirectory(path: path));

  @override
  Stream<TerminalEvent> get terminalEvents => _events.stream;

  @override
  Future<int> openTerminal({String? shell, int columns = 80, int rows = 24}) =>
      _guard(() async {
        final id = await rust_terminal.openTerminal(
          shell: shell,
          columns: columns,
          rows: rows,
        );
        if (_disposeFuture != null) {
          try {
            await rust_terminal.closeTerminal(terminalId: id);
          } catch (_) {
            // shutdown() también cierra las terminales durante dispose().
          }
          throw const UqoderApiException('API cerrada');
        }
        _terminalIds.add(id);
        return id;
      });

  @override
  Future<void> writeTerminal(int id, String input) =>
      _guard(() => rust_terminal.writeTerminal(terminalId: id, input: input));

  @override
  Future<void> resizeTerminal(int id, int columns, int rows) => _guard(
    () => rust_terminal.resizeTerminal(
      terminalId: id,
      columns: columns,
      rows: rows,
    ),
  );

  @override
  Future<void> closeTerminal(int id) => _guard(() async {
    await rust_terminal.closeTerminal(terminalId: id);
    _terminalIds.remove(id);
  });

  @override
  Future<String?> getSetting(String key) =>
      _guard(() => rust_session.getSetting(key: key));

  @override
  Future<void> setSetting(String key, String value) =>
      _guard(() => rust_session.setSetting(key: key, value: value));

  @override
  Future<void> dispose() => _disposeFuture ??= _dispose();

  Future<T> _guard<T>(FutureOr<T> Function() operation) async {
    _ensureActive();
    try {
      return await operation();
    } catch (error) {
      throw _mapError(error);
    }
  }

  void _ensureActive() {
    if (_disposeFuture != null) {
      throw const UqoderApiException('API cerrada');
    }
  }

  void _onTerminalEvent(rust_models.TerminalEvent event) {
    if (_events.isClosed) return;
    final mapped = _mapTerminalEvent(event);
    if (mapped.kind == TerminalEventKind.exit) {
      _terminalIds.remove(mapped.terminalId);
    }
    _events.add(mapped);
  }

  void _onTerminalError(Object error, StackTrace stackTrace) {
    if (!_events.isClosed) {
      _events.addError(_mapError(error), stackTrace);
    }
  }

  Future<void> _dispose() async {
    Object? firstError;

    Future<void> attempt(FutureOr<void> Function() operation) async {
      try {
        await operation();
      } catch (error) {
        firstError ??= error;
      }
    }

    for (final id in List<int>.of(_terminalIds)) {
      await attempt(() => rust_terminal.closeTerminal(terminalId: id));
    }
    _terminalIds.clear();
    await attempt(rust_session.shutdown);
    await attempt(_terminalSubscription.cancel);
    if (!_events.isClosed) {
      await attempt(_events.close);
    }

    final error = firstError;
    if (error != null) {
      throw _mapError(error);
    }
  }

  static String _joinPath(String parent, String child) {
    final separator = Platform.pathSeparator;
    return parent.endsWith(separator)
        ? '$parent$child'
        : '$parent$separator$child';
  }
}

SessionSnapshot _mapSession(rust_models.SessionSnapshot session) =>
    SessionSnapshot(
      workspaceRoot: session.workspaceRoot,
      activeFile: session.activeFile,
      recentFiles: List<String>.unmodifiable(session.recentFiles),
    );

WorkspaceEntry _mapEntry(rust_models.WorkspaceEntry entry) => WorkspaceEntry(
  path: entry.path,
  name: entry.name,
  isDirectory: entry.isDirectory,
  size: entry.size,
);

DocumentSnapshot _mapDocument(rust_models.DocumentSnapshot document) =>
    DocumentSnapshot(
      path: document.path,
      content: document.content,
      revision: document.revision,
    );

TerminalEvent _mapTerminalEvent(rust_models.TerminalEvent event) =>
    TerminalEvent(
      terminalId: event.terminalId,
      kind: switch (event.kind) {
        rust_models.TerminalEventKind.output => TerminalEventKind.output,
        rust_models.TerminalEventKind.exit => TerminalEventKind.exit,
        rust_models.TerminalEventKind.error => TerminalEventKind.error,
      },
      data: event.data,
      exitCode: event.exitCode,
    );

UqoderApiException _mapError(Object error) {
  if (error is UqoderApiException) return error;
  final message = error is AnyhowException ? error.message : error.toString();
  final isRevisionConflict = message.toLowerCase().contains(
    'revision mismatch',
  );
  return UqoderApiException(
    message,
    category: isRevisionConflict ? UqoderApiException.conflictCategory : null,
  );
}
