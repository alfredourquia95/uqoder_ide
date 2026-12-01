import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:uqoder_ide/api/uqoder_api.dart';
import 'package:uqoder_ide/api/uqoder_api_frb.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late Directory isolatedDirectory;
  late UqoderFrbApi api;
  late SessionSnapshot session;

  setUpAll(() async {
    isolatedDirectory = await Directory.systemTemp.createTemp(
      'uqoder-frb-integration-',
    );
    api = await UqoderFrbApi.create(
      defaultWorkspaceRoot: '${isolatedDirectory.path}/workspace',
      databasePath: '${isolatedDirectory.path}/uqoder.sqlite3',
    );
    session = await api.bootstrap().timeout(const Duration(seconds: 10));
  });

  tearDownAll(() async {
    await api.dispose();
    await api.dispose();
    if (await isolatedDirectory.exists()) {
      await isolatedDirectory.delete(recursive: true);
    }
  });

  test('el adaptador real ejecuta ping, workspace y un PTY completo', () async {
    expect(await api.ping().timeout(const Duration(seconds: 5)), 'pong');
    expect(session.workspaceRoot, '${isolatedDirectory.path}/workspace');
    expect(await Directory(session.workspaceRoot).exists(), isTrue);

    await api
        .createDirectory('integration')
        .timeout(const Duration(seconds: 5));
    final entries = await api.listWorkspace().timeout(
      const Duration(seconds: 5),
    );
    expect(entries.map((entry) => entry.path), contains('integration'));

    final note = File('${session.workspaceRoot}/integration/note.txt');
    await note.writeAsString('original');
    final original = await api
        .readFile('integration/note.txt')
        .timeout(const Duration(seconds: 5));
    final saved = await api
        .writeFile(original.path, 'actualizado', original.revision)
        .timeout(const Duration(seconds: 5));
    expect(saved.content, 'actualizado');
    await expectLater(
      api
          .writeFile(original.path, 'anticuado', original.revision)
          .timeout(const Duration(seconds: 5)),
      throwsA(
        isA<UqoderApiException>().having(
          (error) => error.category,
          'category',
          UqoderApiException.conflictCategory,
        ),
      ),
    );

    const marker = 'UQODER_FRB_TERMINAL_OK';
    final events = <TerminalEvent>[];
    final exited = Completer<TerminalEvent>();
    int? terminalId;
    final subscription = api.terminalEvents.listen(
      (event) {
        if (event.terminalId != terminalId) return;
        events.add(event);
        if (event.kind == TerminalEventKind.exit && !exited.isCompleted) {
          exited.complete(event);
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!exited.isCompleted) exited.completeError(error, stackTrace);
      },
    );

    try {
      terminalId = await api.openTerminal().timeout(
        const Duration(seconds: 10),
      );
      await api
          .resizeTerminal(terminalId, 100, 30)
          .timeout(const Duration(seconds: 5));
      await api
          .writeTerminal(terminalId, "printf '$marker\\n'; exit 7\n")
          .timeout(const Duration(seconds: 5));

      final exitEvent = await exited.future.timeout(
        const Duration(seconds: 15),
      );
      final output = events
          .where((event) => event.kind == TerminalEventKind.output)
          .map((event) => event.data)
          .join();
      expect(output.split(RegExp(r'\r?\n')), contains(marker));
      expect(exitEvent.exitCode, 7);
    } finally {
      await subscription.cancel();
      if (terminalId != null) {
        await api.closeTerminal(terminalId);
      }
    }
  }, timeout: const Timeout(Duration(seconds: 40)));
}
