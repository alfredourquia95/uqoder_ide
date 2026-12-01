import 'dart:async';

import 'uqoder_api.dart';
import 'uqoder_api_mock_fixtures.dart';

export 'uqoder_api_mock_fixtures.dart' show MockScenario;

enum MockOperation {
  bootstrap,
  ping,
  listWorkspace,
  readFile,
  writeFile,
  createDirectory,
  openTerminal,
  writeTerminal,
  resizeTerminal,
  closeTerminal,
  getSetting,
  setSetting,
}

class MockUqoderApi implements UqoderApi {
  MockUqoderApi({
    MockScenario scenario = MockScenario.normal,
    Duration? delay,
    Object? error,
  }) : delay =
           delay ??
           (scenario == MockScenario.loading
               ? const Duration(days: 1)
               : Duration.zero),
       _defaultError = error {
    if (scenario == MockScenario.error && _defaultError == null) {
      _defaultError = const UqoderApiException('Error simulado');
    }
    final fixture = createMockFixture(scenario);
    _entries.addAll(fixture.entries);
    _documents.addAll(fixture.documents);
    _session = fixture.session;
  }

  factory MockUqoderApi.normal({Duration delay = Duration.zero}) =>
      MockUqoderApi(delay: delay);

  factory MockUqoderApi.empty() => MockUqoderApi(scenario: MockScenario.empty);

  factory MockUqoderApi.error({Object? error}) =>
      MockUqoderApi(scenario: MockScenario.error, error: error);

  factory MockUqoderApi.loading({Duration delay = const Duration(days: 1)}) =>
      MockUqoderApi(scenario: MockScenario.loading, delay: delay);

  factory MockUqoderApi.longContent() =>
      MockUqoderApi(scenario: MockScenario.longContent);

  final Duration delay;
  Object? _defaultError;
  final _errors = <MockOperation, Object>{};
  final _entries = <String, List<WorkspaceEntry>>{};
  final _documents = <String, DocumentSnapshot>{};
  final _settings = <String, String>{};
  final _terminals = <int, _MockTerminal>{};
  final _events = StreamController<TerminalEvent>.broadcast(sync: true);
  late SessionSnapshot _session;
  int _nextTerminalId = 1;
  bool _disposed = false;

  void setError(MockOperation operation, Object? error) {
    if (error == null) {
      _errors.remove(operation);
    } else {
      _errors[operation] = error;
    }
  }

  Future<void> _before(MockOperation operation) async {
    if (_disposed) throw const UqoderApiException('API cerrada');
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    final error = _errors[operation] ?? _defaultError;
    if (error != null) throw error;
  }

  @override
  Future<SessionSnapshot> bootstrap() async {
    await _before(MockOperation.bootstrap);
    return _copySession();
  }

  @override
  Future<String> ping() async {
    await _before(MockOperation.ping);
    return 'pong (mock)';
  }

  @override
  Future<List<WorkspaceEntry>> listWorkspace([String path = '']) async {
    await _before(MockOperation.listWorkspace);
    final entries = _entries[path];
    if (entries == null) {
      throw UqoderApiException('Directorio no encontrado: $path');
    }
    return List.unmodifiable(entries);
  }

  @override
  Future<DocumentSnapshot> readFile(String path) async {
    await _before(MockOperation.readFile);
    final document = _documents[path];
    if (document == null) {
      throw UqoderApiException('Archivo no encontrado: $path');
    }
    _remember(path);
    return document;
  }

  @override
  Future<DocumentSnapshot> writeFile(
    String path,
    String content,
    int expectedRevision,
  ) async {
    await _before(MockOperation.writeFile);
    final document = _documents[path];
    if (document == null) {
      throw UqoderApiException('Archivo no encontrado: $path');
    }
    if (document.revision != expectedRevision) {
      throw const UqoderApiException(
        'El archivo cambió fuera del editor',
        category: UqoderApiException.conflictCategory,
      );
    }
    final updated = DocumentSnapshot(
      path: path,
      content: content,
      revision: document.revision + 1,
    );
    _documents[path] = updated;
    _remember(path);
    return updated;
  }

  @override
  Future<void> createDirectory(String path) async {
    await _before(MockOperation.createDirectory);
    if (path.isEmpty || _entries.containsKey(path)) {
      throw UqoderApiException('Directorio inválido o ya existente: $path');
    }
    final parent = _parent(path);
    final entries = _entries[parent];
    if (entries == null) {
      throw UqoderApiException('Directorio no encontrado: $parent');
    }
    entries.add(
      WorkspaceEntry(path: path, name: _name(path), isDirectory: true, size: 0),
    );
    _entries[path] = <WorkspaceEntry>[];
  }

  @override
  Stream<TerminalEvent> get terminalEvents => _events.stream;

  @override
  Future<int> openTerminal({
    String? shell,
    int columns = 80,
    int rows = 24,
  }) async {
    await _before(MockOperation.openTerminal);
    final id = _nextTerminalId++;
    _terminals[id] = _MockTerminal(columns, rows);
    _emit(id, TerminalEventKind.output, 'Terminal mock. Escribe "help".\n\$ ');
    return id;
  }

  @override
  Future<void> writeTerminal(int id, String input) async {
    await _before(MockOperation.writeTerminal);
    final terminal = _terminal(id);
    if (terminal.exited) throw const UqoderApiException('Terminal finalizada');
    for (final line in input.split(RegExp(r'\r?\n'))) {
      if (line.isNotEmpty) _execute(id, line);
    }
  }

  @override
  Future<void> resizeTerminal(int id, int columns, int rows) async {
    await _before(MockOperation.resizeTerminal);
    final terminal = _terminal(id);
    terminal
      ..columns = columns
      ..rows = rows;
  }

  @override
  Future<void> closeTerminal(int id) async {
    await _before(MockOperation.closeTerminal);
    _terminals.remove(id);
  }

  @override
  Future<String?> getSetting(String key) async {
    await _before(MockOperation.getSetting);
    return _settings[key];
  }

  @override
  Future<void> setSetting(String key, String value) async {
    await _before(MockOperation.setSetting);
    _settings[key] = value;
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _terminals.clear();
    await _events.close();
  }

  _MockTerminal _terminal(int id) {
    final terminal = _terminals[id];
    if (terminal == null) {
      throw UqoderApiException('Terminal no encontrada: $id');
    }
    return terminal;
  }

  void _execute(int id, String line) {
    final command = line.trim();
    _emit(id, TerminalEventKind.output, '$command\n');
    if (command == 'help') {
      _emit(id, TerminalEventKind.output, 'echo · help · ls · pwd · exit\n');
    } else if (command == 'ls') {
      final names = _entries['']!.map((entry) => entry.name).join('  ');
      _emit(id, TerminalEventKind.output, '$names\n');
    } else if (command == 'pwd') {
      _emit(id, TerminalEventKind.output, '${_session.workspaceRoot}\n');
    } else if (command == 'exit') {
      _terminals[id]!.exited = true;
      _emit(id, TerminalEventKind.exit, 'Terminal finalizada', 0);
      return;
    } else if (command == 'echo' || command.startsWith('echo ')) {
      final text = command == 'echo' ? '' : command.substring(5);
      _emit(id, TerminalEventKind.output, '$text\n');
    } else {
      _emit(id, TerminalEventKind.error, 'Comando no encontrado: $command\n');
    }
    _emit(id, TerminalEventKind.output, '\$ ');
  }

  void _emit(int id, TerminalEventKind kind, String data, [int? exitCode]) {
    if (!_events.isClosed) {
      _events.add(
        TerminalEvent(
          terminalId: id,
          kind: kind,
          data: data,
          exitCode: exitCode,
        ),
      );
    }
  }

  void _remember(String path) {
    final recent = [
      path,
      ..._session.recentFiles.where((item) => item != path),
    ];
    _session = SessionSnapshot(
      workspaceRoot: _session.workspaceRoot,
      activeFile: path,
      recentFiles: List.unmodifiable(recent.take(20)),
    );
  }

  SessionSnapshot _copySession() => SessionSnapshot(
    workspaceRoot: _session.workspaceRoot,
    activeFile: _session.activeFile,
    recentFiles: List.unmodifiable(_session.recentFiles),
  );

  static String _parent(String path) {
    final index = path.lastIndexOf('/');
    return index < 0 ? '' : path.substring(0, index);
  }

  static String _name(String path) => path.split('/').last;
}

class _MockTerminal {
  _MockTerminal(this.columns, this.rows);

  int columns;
  int rows;
  bool exited = false;
}
