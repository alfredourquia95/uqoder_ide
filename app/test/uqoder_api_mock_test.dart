import 'package:flutter_test/flutter_test.dart';
import 'package:uqoder_ide/api/uqoder_api.dart';
import 'package:uqoder_ide/api/uqoder_api_mock.dart';

void main() {
  test(
    'workspace, revisiones, recientes y settings viven en memoria',
    () async {
      final api = MockUqoderApi.normal();
      final session = await api.bootstrap();
      expect(session.workspaceRoot, '/workspace/demo');
      expect(session.activeFile, 'README.md');

      final root = await api.listWorkspace();
      expect(
        root.map((entry) => entry.path),
        containsAll(['lib', 'README.md']),
      );
      final original = await api.readFile('README.md');
      final saved = await api.writeFile(
        original.path,
        'nuevo',
        original.revision,
      );
      expect(saved.revision, original.revision + 1);
      expect((await api.readFile(original.path)).content, 'nuevo');
      expect((await api.bootstrap()).recentFiles.first, original.path);
      expect(
        () => api.writeFile(original.path, 'anticuado', original.revision),
        throwsA(
          isA<UqoderApiException>().having(
            (error) => error.category,
            'category',
            UqoderApiException.conflictCategory,
          ),
        ),
      );

      await api.createDirectory('docs');
      expect((await api.listWorkspace('docs')), isEmpty);
      await api.setSetting('theme', 'dark');
      expect(await api.getSetting('theme'), 'dark');
      await api.dispose();
    },
  );

  test('dos mocks no comparten documentos ni settings', () async {
    final first = MockUqoderApi.normal();
    final second = MockUqoderApi.normal();
    await first.writeFile('README.md', 'solo primera instancia', 1);
    await first.setSetting('key', 'first');

    expect((await second.readFile('README.md')).revision, 1);
    expect(
      (await second.readFile('README.md')).content,
      isNot('solo primera instancia'),
    );
    expect(await second.getSetting('key'), isNull);
    await first.dispose();
    await second.dispose();
  });

  test(
    'escenarios empty, longContent, error, loading y error configurable',
    () async {
      final empty = MockUqoderApi.empty();
      expect((await empty.bootstrap()).activeFile, isNull);
      expect(await empty.listWorkspace(), isEmpty);

      final long = MockUqoderApi.longContent();
      final longSession = await long.bootstrap();
      final document = await long.readFile(longSession.activeFile!);
      expect(document.content.length, greaterThan(10000));

      final failing = MockUqoderApi.error();
      await expectLater(
        failing.bootstrap(),
        throwsA(isA<UqoderApiException>()),
      );
      final loading = MockUqoderApi.loading();
      expect(loading.delay, const Duration(days: 1));

      final configurable = MockUqoderApi.normal(
        delay: const Duration(milliseconds: 10),
      );
      var completed = false;
      final pending = configurable.ping().whenComplete(() => completed = true);
      expect(completed, isFalse);
      await pending;
      configurable.setError(MockOperation.ping, StateError('fallo puntual'));
      await expectLater(configurable.ping(), throwsStateError);
      configurable.setError(MockOperation.ping, null);
      expect(await configurable.ping(), 'pong (mock)');

      await empty.dispose();
      await long.dispose();
      await failing.dispose();
      await loading.dispose();
      await configurable.dispose();
    },
  );

  test('terminal broadcast emite IDs, comandos, resize y exit', () async {
    final api = MockUqoderApi.normal();
    final events = <TerminalEvent>[];
    final subscription = api.terminalEvents.listen(events.add);
    final first = await api.openTerminal(columns: 100, rows: 30);
    final second = await api.openTerminal();
    expect(second, greaterThan(first));

    await api.resizeTerminal(first, 120, 40);
    await api.writeTerminal(first, 'echo hola\n');
    await api.writeTerminal(first, 'help\n');
    await api.writeTerminal(first, 'ls\n');
    await api.writeTerminal(first, 'pwd\n');
    await api.writeTerminal(first, 'exit\n');

    final firstEvents = events
        .where((event) => event.terminalId == first)
        .toList();
    expect(
      firstEvents
          .where((event) => event.kind == TerminalEventKind.output)
          .map((e) => e.data),
      containsAll(['hola\n', '/workspace/demo\n']),
    );
    expect(
      firstEvents.any(
        (event) => event.kind == TerminalEventKind.exit && event.exitCode == 0,
      ),
      isTrue,
    );
    await expectLater(
      api.writeTerminal(first, 'pwd'),
      throwsA(isA<UqoderApiException>()),
    );
    await api.closeTerminal(second);
    await subscription.cancel();
    await api.dispose();
  });
}
