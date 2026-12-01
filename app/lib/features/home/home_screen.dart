import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../api/uqoder_api.dart';
import '../editor/editor_pane.dart';
import '../editor/editor_view_model.dart';
import '../terminal/terminal_view.dart';
import '../terminal/terminal_view_model.dart';
import '../workspace/file_tree.dart';
import 'home_view_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.api,
    required this.initialSession,
  });

  final UqoderApi api;
  final SessionSnapshot initialSession;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final HomeViewModel _home;
  late final EditorViewModel _editor;
  late final TerminalViewModel _terminal;
  int _selectedPanel = 0;

  @override
  void initState() {
    super.initState();
    _home = HomeViewModel(widget.api, widget.initialSession);
    _editor = EditorViewModel(widget.api);
    _terminal = TerminalViewModel(widget.api);
    _selectedPanel = widget.initialSession.activeFile == null ? 0 : 1;
    unawaited(_home.loadWorkspace());
    unawaited(_terminal.start());
    final activeFile = widget.initialSession.activeFile;
    if (activeFile != null) unawaited(_openFile(activeFile, reveal: false));
  }

  @override
  void dispose() {
    _terminal.dispose();
    _editor.dispose();
    _home.dispose();
    super.dispose();
  }

  Future<void> _openFile(String path, {bool reveal = true}) async {
    await _editor.open(path);
    if (!mounted ||
        _editor.document?.path != path ||
        _editor.errorMessage != null) {
      return;
    }
    _home.documentOpened(path);
    if (reveal) setState(() => _selectedPanel = 1);
  }

  void _openEntry(WorkspaceEntry entry) {
    if (entry.isDirectory) {
      unawaited(_home.loadWorkspace(entry.path));
    } else {
      unawaited(_openFile(entry.path));
    }
  }

  Future<void> _showCreateDirectoryDialog() async {
    final controller = TextEditingController();
    final focus = FocusNode();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nueva carpeta'),
        content: TextField(
          key: const Key('new-directory-name'),
          controller: controller,
          focusNode: focus,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Nombre o ruta relativa',
          ),
          onSubmitted: (value) => Navigator.pop(dialogContext, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('new-directory-confirm'),
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('Crear'),
          ),
        ],
      ),
    );
    controller.dispose();
    focus.dispose();
    if (name != null) await _home.createDirectory(name);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _home,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('UQODER IDE'),
              Text(
                _home.session.workspaceRoot,
                style: Theme.of(context).textTheme.bodySmall,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          actions: [
            IconButton(
              key: const Key('ping-button'),
              tooltip: 'Ping',
              onPressed: _home.isPinging ? null : () => unawaited(_home.ping()),
              icon: _home.isPinging
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.network_ping),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              _SessionBar(
                home: _home,
                onOpen: (path) => unawaited(_openFile(path)),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final landscape =
                        MediaQuery.orientationOf(context) ==
                            Orientation.landscape &&
                        constraints.maxWidth >= 650;
                    return landscape
                        ? _buildLandscape(constraints)
                        : _buildPortrait();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLandscape(BoxConstraints constraints) {
    final terminalHeight = (constraints.maxHeight * 0.4).clamp(160.0, 280.0);
    return Row(
      children: [
        SizedBox(width: 270, child: _fileTree()),
        const VerticalDivider(width: 1),
        Expanded(
          child: Column(
            children: [
              Expanded(child: EditorPane(viewModel: _editor)),
              const Divider(height: 1),
              SizedBox(
                height: terminalHeight,
                child: TerminalView(viewModel: _terminal),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPortrait() {
    return Column(
      children: [
        Expanded(
          child: IndexedStack(
            index: _selectedPanel,
            children: [
              _fileTree(),
              EditorPane(viewModel: _editor),
              TerminalView(viewModel: _terminal),
            ],
          ),
        ),
        NavigationBar(
          selectedIndex: _selectedPanel,
          onDestinationSelected: (index) =>
              setState(() => _selectedPanel = index),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.folder), label: 'Archivos'),
            NavigationDestination(icon: Icon(Icons.edit), label: 'Editor'),
            NavigationDestination(
              icon: Icon(Icons.terminal),
              label: 'Terminal',
            ),
          ],
        ),
      ],
    );
  }

  FileTree _fileTree() {
    return FileTree(
      entries: _home.entries,
      currentPath: _home.currentPath,
      isLoading: _home.isLoadingWorkspace,
      errorMessage: _home.workspaceError,
      onEntrySelected: _openEntry,
      onUp: () => unawaited(_home.goUp()),
      onRefresh: () => unawaited(_home.loadWorkspace()),
      onCreateDirectory: () => unawaited(_showCreateDirectoryDialog()),
    );
  }
}

class _SessionBar extends StatelessWidget {
  const _SessionBar({required this.home, required this.onOpen});

  final HomeViewModel home;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: SizedBox(
        height: 48,
        child: ListView(
          key: const Key('recent-files'),
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          children: [
            if (home.pingMessage != null)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 220),
                child: Center(
                  child: Text(
                    home.pingMessage!,
                    key: const Key('ping-result'),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            if (home.recentFiles.isEmpty)
              const Center(child: Text('Sin archivos recientes'))
            else
              ...home.recentFiles.map(
                (path) => Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: ActionChip(
                      key: Key('recent-file-$path'),
                      label: Text(path, overflow: TextOverflow.ellipsis),
                      onPressed: () => onOpen(path),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
