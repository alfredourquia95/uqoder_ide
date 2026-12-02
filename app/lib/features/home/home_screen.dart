import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/uqoder_api.dart';
import '../app/uqoder_theme.dart';
import '../editor/editor_pane.dart';
import '../editor/editor_view_model.dart';
import '../terminal/terminal_view.dart';
import '../terminal/terminal_view_model.dart';
import '../workspace/file_tree.dart';
import '../workspace/glass_surface.dart';
import 'home_view_model.dart';
import 'panels_view_model.dart';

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
  late final PanelsViewModel _panels;

  @override
  void initState() {
    super.initState();
    _home = HomeViewModel(widget.api, widget.initialSession);
    _editor = EditorViewModel(widget.api);
    _terminal = TerminalViewModel(widget.api);
    _panels = PanelsViewModel();
    unawaited(_home.loadWorkspace());
    unawaited(_terminal.start());
    final activeFile = widget.initialSession.activeFile;
    if (activeFile != null) unawaited(_openFile(activeFile));
  }

  @override
  void dispose() {
    _terminal.dispose();
    _editor.dispose();
    _home.dispose();
    _panels.dispose();
    super.dispose();
  }

  Future<void> _openFile(String path) async {
    await _editor.open(path);
    if (!mounted ||
        _editor.document?.path != path ||
        _editor.errorMessage != null) {
      return;
    }
    _home.documentOpened(path);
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
      animation: Listenable.merge([_home, _panels]),
      builder: (context, _) => Scaffold(
        body: SafeArea(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(-0.75, -0.9),
                radius: 1.45,
                colors: [Color(0xFF1A2713), UqoderColors.background],
              ),
            ),
            child: Stack(
              children: [
                const Positioned(
                  right: -80,
                  bottom: 30,
                  child: IgnorePointer(
                    child: SizedBox.square(
                      dimension: 320,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [Color(0x126EADA5), Colors.transparent],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Column(
                  children: [
                    _TopBar(
                      workspaceRoot: _home.session.workspaceRoot,
                      home: _home,
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) =>
                            _buildWorkspace(constraints),
                      ),
                    ),
                    const _StatusBar(),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWorkspace(BoxConstraints constraints) {
    final width = constraints.maxWidth;
    final height = constraints.maxHeight;
    final wide = width >= 760;
    final showDockedFiles = wide && _panels.showFiles;
    final showDockedTerminal = wide && _panels.showTerminal;
    final terminalHeight = (height * 0.34).clamp(145.0, 280.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Stack(
        children: [
          Positioned.fill(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showDockedFiles) ...[
                  SizedBox(
                    width: (width * 0.27).clamp(210.0, 280.0),
                    child: GlassSurface(child: _fileTree()),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    children: [
                      Expanded(
                        child: GlassSurface(
                          key: const Key('editor-panel'),
                          blur: !wide,
                          opacity: 0.90,
                          child: EditorPane(viewModel: _editor),
                        ),
                      ),
                      if (showDockedTerminal) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          height: terminalHeight,
                          child: GlassSurface(
                            key: const Key('terminal-panel'),
                            child: TerminalView(viewModel: _terminal),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (!wide && _panels.showTerminal)
            Positioned(
              left: 12,
              right: 12,
              bottom: 58,
              height: (height * 0.42).clamp(170.0, 310.0),
              child: GlassSurface(
                key: const Key('terminal-panel'),
                blur: true,
                opacity: 0.89,
                borderRadius: 18,
                child: TerminalView(viewModel: _terminal),
              ),
            ),
          if (!wide && _panels.showFiles)
            Positioned(
              left: 0,
              top: 0,
              bottom: 58,
              width: (width * 0.62).clamp(190.0, 280.0),
              child: GlassSurface(
                key: const Key('files-panel'),
                blur: true,
                opacity: 0.92,
                borderRadius: 18,
                child: _fileTree(),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 10,
            child: Center(
              child: GlassSurface(
                borderRadius: 14,
                opacity: 0.96,
                blur: true,
                padding: const EdgeInsets.all(4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _PanelButton(
                      key: const Key('toggle-files'),
                      icon: LucideIcons.panelLeft,
                      label: 'Explorador',
                      selected: _panels.showFiles,
                      onPressed: _panels.toggleFiles,
                    ),
                    const SizedBox(width: 4),
                    _PanelButton(
                      key: const Key('toggle-terminal'),
                      icon: LucideIcons.terminalSquare,
                      label: 'Terminal',
                      selected: _panels.showTerminal,
                      onPressed: _panels.toggleTerminal,
                    ),
                    const SizedBox(width: 4),
                    _RecentFilesButton(home: _home, onOpen: _openFile),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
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

class _TopBar extends StatelessWidget {
  const _TopBar({required this.workspaceRoot, required this.home});

  final String workspaceRoot;
  final HomeViewModel home;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 62,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 10, 8),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: UqoderColors.lime,
                borderRadius: BorderRadius.circular(9),
                boxShadow: const [
                  BoxShadow(color: Color(0x28C9F35B), blurRadius: 16),
                ],
              ),
              child: const Icon(
                LucideIcons.code2,
                color: Color(0xFF111608),
                size: 19,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'UQODER',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      letterSpacing: 2.2,
                      height: 1.2,
                    ),
                  ),
                  Text(
                    workspaceRoot,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: UqoderColors.textMuted,
                      fontFamily: 'monospace',
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ),
            const _ConnectionBadge(),
            if (home.pingMessage != null)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 180),
                  child: Text(
                    home.pingMessage!,
                    key: const Key('ping-result'),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      color: UqoderColors.lime,
                    ),
                  ),
                ),
              ),
            IconButton(
              key: const Key('ping-button'),
              tooltip: 'Comprobar conexión',
              onPressed: home.isPinging ? null : () => unawaited(home.ping()),
              icon: home.isPinging
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(LucideIcons.activity),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConnectionBadge extends StatelessWidget {
  const _ConnectionBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0x12C9F35B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x25C9F35B)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.wifi, size: 11, color: UqoderColors.lime),
          SizedBox(width: 5),
          Text(
            'LOCAL',
            style: TextStyle(
              fontSize: 9,
              letterSpacing: 1,
              color: UqoderColors.lime,
            ),
          ),
        ],
      ),
    );
  }
}

class _PanelButton extends StatelessWidget {
  const _PanelButton({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: label,
      onPressed: onPressed,
      isSelected: selected,
      style: IconButton.styleFrom(
        backgroundColor: selected ? const Color(0x20C9F35B) : null,
        foregroundColor: selected ? UqoderColors.lime : UqoderColors.textMuted,
        minimumSize: const Size(40, 36),
        padding: const EdgeInsets.all(8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: Icon(icon, size: 18),
    );
  }
}

class _RecentFilesButton extends StatelessWidget {
  const _RecentFilesButton({required this.home, required this.onOpen});

  final HomeViewModel home;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      key: const Key('recent-files-menu'),
      tooltip: 'Archivos recientes',
      color: UqoderColors.surfaceRaised,
      onSelected: onOpen,
      itemBuilder: (context) {
        if (home.recentFiles.isEmpty) {
          return const [
            PopupMenuItem(
              enabled: false,
              child: Text('Sin archivos recientes', key: Key('recent-empty')),
            ),
          ];
        }
        return home.recentFiles
            .map(
              (path) => PopupMenuItem(
                key: Key('recent-file-$path'),
                value: path,
                child: Text(path, overflow: TextOverflow.ellipsis),
              ),
            )
            .toList();
      },
      icon: const Icon(LucideIcons.history, size: 18),
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 24,
      color: const Color(0xC0101510),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: const Row(
        children: [
          Icon(LucideIcons.gitBranch, size: 11, color: UqoderColors.lime),
          SizedBox(width: 5),
          Text(
            'main',
            style: TextStyle(fontSize: 9, color: UqoderColors.textMuted),
          ),
          Spacer(),
          Text(
            'UTF-8   ·   Rust + Flutter',
            style: TextStyle(fontSize: 9, color: UqoderColors.textMuted),
          ),
        ],
      ),
    );
  }
}
