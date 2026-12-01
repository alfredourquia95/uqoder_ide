import 'package:material_ui/material_ui.dart';

import 'editor_view_model.dart';

class EditorPane extends StatelessWidget {
  const EditorPane({super.key, required this.viewModel});

  final EditorViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: viewModel,
      builder: (context, _) {
        final document = viewModel.document;
        return Column(
          children: [
            SizedBox(
              height: 52,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      document?.path ?? 'Ningún documento',
                      key: const Key('editor-path'),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (document != null)
                    Text(
                      'rev. ${document.revision}',
                      key: const Key('editor-revision'),
                    ),
                  IconButton(
                    key: const Key('editor-save'),
                    tooltip: 'Guardar',
                    onPressed:
                        document == null ||
                            viewModel.isLoading ||
                            viewModel.isSaving
                        ? null
                        : viewModel.save,
                    icon: viewModel.isSaving
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save),
                  ),
                ],
              ),
            ),
            if (viewModel.isLoading)
              const LinearProgressIndicator(
                key: Key('editor-loading'),
                minHeight: 2,
              ),
            if (viewModel.errorMessage != null) _ErrorBanner(viewModel),
            Expanded(
              child: document == null
                  ? _EmptyEditor(viewModel: viewModel)
                  : Padding(
                      padding: const EdgeInsets.all(8),
                      child: TextField(
                        key: const Key('editor-field'),
                        controller: viewModel.controller,
                        expands: true,
                        maxLines: null,
                        minLines: null,
                        keyboardType: TextInputType.multiline,
                        textAlignVertical: TextAlignVertical.top,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 14,
                          height: 1.4,
                        ),
                        decoration: const InputDecoration.collapsed(
                          hintText: 'Escribe aquí…',
                        ),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner(this.viewModel);

  final EditorViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.errorContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: colors.onErrorContainer),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                viewModel.errorMessage!,
                key: const Key('editor-error'),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: colors.onErrorContainer),
              ),
            ),
            if (viewModel.hasConflict)
              TextButton(
                key: const Key('editor-reload'),
                onPressed: viewModel.reload,
                child: const Text('Recargar'),
              ),
          ],
        ),
      ),
    );
  }
}

class _EmptyEditor extends StatelessWidget {
  const _EmptyEditor({required this.viewModel});

  final EditorViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    if (viewModel.isLoading) return const SizedBox.shrink();
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Selecciona un archivo del workspace',
          key: Key('editor-empty'),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
