import 'package:material_ui/material_ui.dart';

import '../../api/uqoder_api.dart';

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
      children: [
        SizedBox(
          height: 48,
          child: Row(
            children: [
              IconButton(
                key: const Key('workspace-up'),
                onPressed: currentPath.isEmpty ? null : onUp,
                icon: const Icon(Icons.arrow_upward),
                tooltip: 'Directorio superior',
              ),
              Expanded(
                child: Text(
                  currentPath.isEmpty ? 'Workspace' : currentPath,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                key: const Key('workspace-new-directory'),
                onPressed: onCreateDirectory,
                icon: const Icon(Icons.create_new_folder),
                tooltip: 'Nueva carpeta',
              ),
              IconButton(
                key: const Key('workspace-refresh'),
                onPressed: isLoading ? null : onRefresh,
                icon: const Icon(Icons.refresh),
                tooltip: 'Actualizar',
              ),
            ],
          ),
        ),
        const Divider(height: 1),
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
              Text(errorMessage!, textAlign: TextAlign.center),
              TextButton.icon(
                key: const Key('workspace-retry'),
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh),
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
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        return ListTile(
          key: Key('workspace-entry-${entry.path}'),
          dense: true,
          leading: Icon(entry.isDirectory ? Icons.folder : Icons.description),
          title: Text(entry.name, overflow: TextOverflow.ellipsis),
          trailing: entry.isDirectory ? null : Text('${entry.size} B'),
          onTap: () => onEntrySelected(entry),
        );
      },
    );
  }
}
