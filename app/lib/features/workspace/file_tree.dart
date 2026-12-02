import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/uqoder_api.dart';
import '../app/uqoder_theme.dart';

class FileTree extends StatelessWidget {
  const FileTree({
    super.key,
    required this.entries,
    required this.currentPath,
    required this.isLoading,
    required this.errorMessage,
    required this.onEntrySelected,
    required this.onUp,
    required this.onRefresh,
    required this.onCreateDirectory,
  });

  final List<WorkspaceEntry> entries;
  final String currentPath;
  final bool isLoading;
  final String? errorMessage;
  final ValueChanged<WorkspaceEntry> onEntrySelected;
  final VoidCallback onUp;
  final VoidCallback onRefresh;
  final VoidCallback onCreateDirectory;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 8, 6),
          child: Row(
            children: [
              const Icon(
                LucideIcons.layers,
                size: 15,
                color: UqoderColors.lime,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'EXPLORADOR',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.3,
                    color: UqoderColors.textMuted,
                  ),
                ),
              ),
              _ActionIcon(
                key: const Key('workspace-new-directory'),
                icon: LucideIcons.folderPlus,
                tooltip: 'Nueva carpeta',
                onPressed: onCreateDirectory,
              ),
              _ActionIcon(
                key: const Key('workspace-refresh'),
                icon: LucideIcons.refreshCw,
                tooltip: 'Actualizar',
                onPressed: isLoading ? null : onRefresh,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
          child: InkWell(
            key: const Key('workspace-up'),
            onTap: currentPath.isEmpty ? null : onUp,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 9),
              decoration: BoxDecoration(
                color: const Color(0x18C9F35B),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0x18C9F35B)),
              ),
              child: Row(
                children: [
                  Icon(
                    currentPath.isEmpty
                        ? LucideIcons.folderRoot
                        : LucideIcons.cornerLeftUp,
                    size: 14,
                    color: currentPath.isEmpty
                        ? UqoderColors.lime
                        : UqoderColors.textMuted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      currentPath.isEmpty ? 'Workspace' : currentPath,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: UqoderColors.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(child: _buildContent()),
      ],
    );
  }

  Widget _buildContent() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(key: Key('workspace-loading')),
      );
    }
    if (errorMessage != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: UqoderColors.error),
              ),
              TextButton.icon(
                key: const Key('workspace-retry'),
                onPressed: onRefresh,
                icon: const Icon(LucideIcons.refreshCw),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }
    if (entries.isEmpty) {
      return const Center(
        child: Text('Carpeta vacía', key: Key('workspace-empty')),
      );
    }
    return ListView.builder(
      key: const Key('workspace-list'),
      padding: const EdgeInsets.fromLTRB(7, 0, 7, 12),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: ListTile(
            key: Key('workspace-entry-${entry.path}'),
            dense: true,
            minLeadingWidth: 18,
            horizontalTitleGap: 8,
            visualDensity: const VisualDensity(vertical: -3),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(7),
            ),
            leading: Icon(
              entry.isDirectory ? LucideIcons.folder : LucideIcons.fileCode2,
              size: 16,
              color: entry.isDirectory
                  ? UqoderColors.limeMuted
                  : UqoderColors.cyan,
            ),
            title: Text(
              entry.name,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, height: 1.25),
            ),
            trailing: entry.isDirectory
                ? null
                : Text(
                    '${entry.size} B',
                    style: const TextStyle(
                      fontSize: 9,
                      color: UqoderColors.textMuted,
                    ),
                  ),
            onTap: () => onEntrySelected(entry),
          ),
        );
      },
    );
  }
}

class _ActionIcon extends StatelessWidget {
  const _ActionIcon({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 15),
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 30, height: 30),
      padding: EdgeInsets.zero,
    );
  }
}
