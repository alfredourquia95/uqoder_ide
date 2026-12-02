import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uqoder_ide/api/uqoder_api.dart';
import 'package:uqoder_ide/api/uqoder_api_mock.dart';
import 'package:uqoder_ide/features/app/uqoder_app.dart';

Future<MockUqoderApi> pumpApp(
  WidgetTester tester,
  MockUqoderApi api, {
  SessionSnapshot? session,
}) async {
  final initial = session ?? await api.bootstrap();
  await tester.pumpWidget(UqoderApp(api: api, initialSession: initial));
  await tester.pumpAndSettle();
  return api;
}

void main() {
  testWidgets('bootstrap inicial muestra workspace, documento y terminal', (
    tester,
  ) async {
    final api = MockUqoderApi.normal();
    await pumpApp(tester, api);

    expect(find.text('/workspace/demo'), findsOneWidget);
    expect(find.byKey(const Key('workspace-entry-README.md')), findsOneWidget);
    expect(find.text('README.md'), findsWidgets);
    expect(find.byKey(const Key('editor-field')), findsOneWidget);
    expect(find.textContaining('Terminal mock'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('navega directorios y abre un archivo editable', (tester) async {
    final api = MockUqoderApi.normal();
    await pumpApp(tester, api);
    await tester.tap(find.byKey(const Key('workspace-entry-lib')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('workspace-entry-lib/main.dart')));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(
      find.byKey(const Key('editor-field')),
    );
    expect(field.controller!.text, contains('void main()'));
    await tester.tap(find.byKey(const Key('recent-files-menu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('recent-file-lib/main.dart')), findsOneWidget);
    expect(find.text('lib/main.dart'), findsWidgets);
  });

  testWidgets('edita y guarda con una revisión nueva', (tester) async {
    final api = MockUqoderApi.normal();
    await pumpApp(tester, api);
    await tester.enterText(
      find.byKey(const Key('editor-field')),
      'contenido guardado',
    );
    await tester.tap(find.byKey(const Key('editor-save')));
    await tester.pumpAndSettle();

    expect(find.text('rev. 2'), findsOneWidget);
    expect((await api.readFile('README.md')).content, 'contenido guardado');
  });

  testWidgets('muestra conflicto y permite recargar el documento', (
    tester,
  ) async {
    final api = MockUqoderApi.normal();
    api.setError(
      MockOperation.writeFile,
      const UqoderApiException(
        'Conflicto: revisión antigua',
        category: UqoderApiException.conflictCategory,
      ),
    );
    await pumpApp(tester, api);
    await tester.enterText(
      find.byKey(const Key('editor-field')),
      'edición local',
    );
    await tester.tap(find.byKey(const Key('editor-save')));
    await tester.pumpAndSettle();

    expect(find.text('Conflicto: revisión antigua'), findsOneWidget);
    expect(find.byKey(const Key('editor-reload')), findsOneWidget);
    api.setError(MockOperation.writeFile, null);
    await tester.tap(find.byKey(const Key('editor-reload')));
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(
      find.byKey(const Key('editor-field')),
    );
    expect(field.controller!.text, contains('Workspace de demostración'));
  });

  testWidgets('terminal transmite output y acepta input', (tester) async {
    final api = MockUqoderApi.normal();
    await pumpApp(tester, api);
    await tester.enterText(
      find.byKey(const Key('terminal-input')),
      'echo hola terminal',
    );
    await tester.tap(find.byKey(const Key('terminal-send')));
    await tester.pumpAndSettle();

    expect(find.text('hola terminal\n'), findsOneWidget);
    final input = tester.widget<TextField>(
      find.byKey(const Key('terminal-input')),
    );
    expect(input.controller!.text, isEmpty);
  });

  testWidgets('ping muestra la respuesta del API', (tester) async {
    final api = MockUqoderApi.normal();
    await pumpApp(tester, api);
    await tester.tap(find.byKey(const Key('ping-button')));
    await tester.pumpAndSettle();
    expect(find.text('pong (mock)'), findsOneWidget);
  });

  testWidgets('empty ofrece estados vacíos comprensibles', (tester) async {
    final api = MockUqoderApi.empty();
    await pumpApp(tester, api);
    expect(find.byKey(const Key('workspace-empty')), findsOneWidget);
    expect(find.byKey(const Key('editor-empty')), findsOneWidget);
    await tester.tap(find.byKey(const Key('recent-files-menu')));
    await tester.pumpAndSettle();
    expect(find.text('Sin archivos recientes'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('error de workspace tiene reintento', (tester) async {
    final api = MockUqoderApi.normal();
    api.setError(
      MockOperation.listWorkspace,
      const UqoderApiException('Sin acceso'),
    );
    await pumpApp(tester, api);
    expect(find.text('Sin acceso'), findsOneWidget);
    expect(find.byKey(const Key('workspace-retry')), findsOneWidget);
  });

  testWidgets('loading muestra progreso antes de completar', (tester) async {
    final api = MockUqoderApi.normal(delay: const Duration(milliseconds: 150));
    const session = SessionSnapshot(
      workspaceRoot: '/workspace/demo',
      activeFile: 'README.md',
      recentFiles: ['README.md'],
    );
    await tester.pumpWidget(UqoderApp(api: api, initialSession: session));
    await tester.pump();
    expect(find.byKey(const Key('workspace-loading')), findsOneWidget);
    expect(find.byKey(const Key('editor-loading')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('workspace-entry-README.md')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 200));
  });

  testWidgets('longContent usa scroll sin overflow', (tester) async {
    final api = MockUqoderApi.longContent();
    await pumpApp(tester, api);
    final field = tester.widget<TextField>(
      find.byKey(const Key('editor-field')),
    );
    expect(field.controller!.text.length, greaterThan(10000));
    expect(tester.takeException(), isNull);
  });

  testWidgets('crea una carpeta desde FileTree', (tester) async {
    final api = MockUqoderApi.normal();
    await pumpApp(tester, api);
    await tester.tap(find.byKey(const Key('workspace-new-directory')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('new-directory-name')), 'docs');
    await tester.tap(find.byKey(const Key('new-directory-confirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('workspace-entry-docs')), findsOneWidget);
  });

  testWidgets('portrait superpone explorador y terminal sobre el editor', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(500, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = MockUqoderApi.normal();
    await pumpApp(tester, api);
    expect(find.byKey(const Key('toggle-files')), findsOneWidget);
    expect(find.byKey(const Key('toggle-terminal')), findsOneWidget);
    expect(find.byKey(const Key('editor-field')), findsOneWidget);
    expect(find.byKey(const Key('workspace-entry-README.md')), findsOneWidget);
    expect(find.byKey(const Key('terminal-prompt')), findsOneWidget);
    await tester.tap(find.byKey(const Key('workspace-entry-README.md')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('editor-field')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('paneles superpuestos se pueden mostrar y ocultar', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(500, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = MockUqoderApi.normal();
    await pumpApp(tester, api);

    await tester.tap(find.byKey(const Key('toggle-files')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('workspace-entry-README.md')), findsNothing);
    expect(find.byKey(const Key('editor-field')), findsOneWidget);

    await tester.tap(find.byKey(const Key('toggle-files')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('workspace-entry-README.md')), findsOneWidget);

    await tester.tap(find.byKey(const Key('toggle-terminal')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('terminal-input')), findsNothing);
    expect(find.byKey(const Key('editor-field')), findsOneWidget);

    await tester.tap(find.byKey(const Key('toggle-terminal')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('terminal-input')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('error de arranque tiene una pantalla comprensible', (
    tester,
  ) async {
    await tester.pumpWidget(
      const StartupErrorApp(error: 'No se pudo abrir SQLite'),
    );
    expect(find.text('UQODER no pudo iniciarse'), findsOneWidget);
    expect(find.text('No se pudo abrir SQLite'), findsOneWidget);
  });
}
