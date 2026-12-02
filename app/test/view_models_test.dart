import 'package:flutter_test/flutter_test.dart';
import 'package:uqoder_ide/api/uqoder_api_mock.dart';
import 'package:uqoder_ide/features/editor/editor_view_model.dart';
import 'package:uqoder_ide/features/home/home_view_model.dart';
import 'package:uqoder_ide/features/home/panels_view_model.dart';
import 'package:uqoder_ide/features/terminal/terminal_view_model.dart';

void main() {
  test('HomeViewModel navega, abre recientes y ejecuta ping', () async {
    final api = MockUqoderApi.normal();
    final home = HomeViewModel(api, await api.bootstrap());
    await home.loadWorkspace();
    expect(home.entries, isNotEmpty);
    await home.loadWorkspace('lib');
    expect(home.currentPath, 'lib');
    await home.goUp();
    expect(home.currentPath, '');
    home.documentOpened('lib/main.dart');
    expect(home.activeFile, 'lib/main.dart');
    expect(home.recentFiles.first, 'lib/main.dart');
    await home.ping();
    expect(home.pingMessage, 'pong (mock)');
    home.dispose();
    await api.dispose();
  });

  test('EditorViewModel guarda revisiones y recupera un conflicto', () async {
    final api = MockUqoderApi.normal();
    final editor = EditorViewModel(api);
    await editor.open('README.md');
    await api.writeFile('README.md', 'cambio externo', 1);
    editor.controller.text = 'cambio local';
    await editor.save();

    expect(editor.hasConflict, isTrue);
    expect(editor.errorMessage, isNotEmpty);
    expect(editor.document?.revision, 1);
    await editor.reload();
    expect(editor.hasConflict, isFalse);
    expect(editor.controller.text, 'cambio externo');
    expect(editor.document?.revision, 2);

    editor.controller.text = 'versión final';
    await editor.save();
    expect(editor.document?.revision, 3);
    editor.dispose();
    await api.dispose();
  });

  test('TerminalViewModel conserva output inicial y envía comandos', () async {
    final api = MockUqoderApi.normal();
    final terminal = TerminalViewModel(api);
    await terminal.start();
    expect(terminal.terminalId, 1);
    expect(terminal.events, isNotEmpty);
    await terminal.resize(100, 30);
    await terminal.submit('echo desde view model');
    expect(
      terminal.events.any((event) => event.data == 'desde view model\n'),
      isTrue,
    );
    await terminal.submit('exit');
    expect(terminal.hasExited, isTrue);
    terminal.dispose();
    await api.dispose();
  });

  test('PanelsViewModel alterna la visibilidad de los paneles', () {
    final panels = PanelsViewModel();

    expect(panels.showFiles, isTrue);
    expect(panels.showTerminal, isTrue);

    panels.toggleTerminal();
    expect(panels.showTerminal, isFalse);
    expect(panels.showFiles, isTrue);

    panels.setTerminal(true);
    expect(panels.showTerminal, isTrue);

    panels.setFiles(false);
    expect(panels.showFiles, isFalse);
    panels.setFiles(true);
    expect(panels.showFiles, isTrue);

    panels.dispose();
  });
}
