import 'models.dart';

export 'models.dart';
export 'uqoder_api_exception.dart';

abstract class UqoderApi {
  Future<SessionSnapshot> bootstrap();

  Future<String> ping();

  Future<List<WorkspaceEntry>> listWorkspace([String path = '']);

  Future<DocumentSnapshot> readFile(String path);

  Future<DocumentSnapshot> writeFile(
    String path,
    String content,
    int expectedRevision,
  );

  Future<void> createDirectory(String path);

  Stream<TerminalEvent> get terminalEvents;

  Future<int> openTerminal({String? shell, int columns = 80, int rows = 24});

  Future<void> writeTerminal(int id, String input);

  Future<void> resizeTerminal(int id, int columns, int rows);

  Future<void> closeTerminal(int id);

  Future<String?> getSetting(String key);

  Future<void> setSetting(String key, String value);

  Future<void> dispose();
}
