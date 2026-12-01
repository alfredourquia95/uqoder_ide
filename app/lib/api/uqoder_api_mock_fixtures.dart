import 'models.dart';

enum MockScenario { normal, empty, error, loading, longContent }

class MockFixture {
  MockFixture({
    required this.entries,
    required this.documents,
    required this.session,
  });

  final Map<String, List<WorkspaceEntry>> entries;
  final Map<String, DocumentSnapshot> documents;
  SessionSnapshot session;
}

MockFixture createMockFixture(MockScenario scenario) {
  if (scenario == MockScenario.empty) {
    return MockFixture(
      entries: {'': []},
      documents: {},
      session: const SessionSnapshot(
        workspaceRoot: '/empty',
        activeFile: null,
        recentFiles: [],
      ),
    );
  }
  final fixture = _normalFixture();
  if (scenario == MockScenario.longContent) _addLongContent(fixture);
  return fixture;
}

MockFixture _normalFixture() {
  return MockFixture(
    entries: {
      '': [
        const WorkspaceEntry(
          path: 'lib',
          name: 'lib',
          isDirectory: true,
          size: 0,
        ),
        const WorkspaceEntry(
          path: 'test',
          name: 'test',
          isDirectory: true,
          size: 0,
        ),
        const WorkspaceEntry(
          path: 'README.md',
          name: 'README.md',
          isDirectory: false,
          size: 42,
        ),
      ],
      'lib': [
        const WorkspaceEntry(
          path: 'lib/main.dart',
          name: 'main.dart',
          isDirectory: false,
          size: 31,
        ),
      ],
      'test': [],
    },
    documents: {
      'README.md': const DocumentSnapshot(
        path: 'README.md',
        content: '# UQODER IDE\n\nWorkspace de demostración.\n',
        revision: 1,
      ),
      'lib/main.dart': const DocumentSnapshot(
        path: 'lib/main.dart',
        content: 'void main() => print("UQODER");\n',
        revision: 1,
      ),
    },
    session: const SessionSnapshot(
      workspaceRoot: '/workspace/demo',
      activeFile: 'README.md',
      recentFiles: ['README.md'],
    ),
  );
}

void _addLongContent(MockFixture fixture) {
  const path = 'ARCHIVO_CON_UN_NOMBRE_MUY_LARGO_PARA_PROBAR_LA_UI.md';
  final content = List.generate(
    300,
    (index) =>
        'Línea ${index + 1}: contenido extenso para comprobar '
        'que el editor permite desplazarse sin desbordamientos.',
  ).join('\n');
  fixture.documents[path] = DocumentSnapshot(
    path: path,
    content: content,
    revision: 1,
  );
  fixture.entries['']!.add(
    const WorkspaceEntry(
      path: path,
      name: path,
      isDirectory: false,
      size: 24000,
    ),
  );
  fixture.session = const SessionSnapshot(
    workspaceRoot: '/workspace/contenido-largo',
    activeFile: path,
    recentFiles: [path],
  );
}
