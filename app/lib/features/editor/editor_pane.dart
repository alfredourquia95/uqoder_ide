import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../app/uqoder_theme.dart';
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
            Container(
              height: 48,
              padding: const EdgeInsets.only(left: 16, right: 8),
              decoration: const BoxDecoration(
                color: Color(0x65101610),
                border: Border(bottom: BorderSide(color: UqoderColors.border)),
              ),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.fileCode2,
                    size: 16,
                    color: UqoderColors.lime,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          document?.path.split('/').last ?? 'Editor',
                          key: const Key('editor-path'),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, height: 1.2),
                        ),
                        if (document != null)
                          Text(
                            document.path,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 9,
                              color: UqoderColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (document != null)
                    Text(
                      'rev. ${document.revision}',
                      key: const Key('editor-revision'),
                      style: const TextStyle(
                        fontSize: 10,
                        color: UqoderColors.textMuted,
                      ),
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
                        : const Icon(
                            LucideIcons.save,
                            color: UqoderColors.lime,
                          ),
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
                  : Container(
                      color: const Color(0x42090D09),
                      padding: const EdgeInsets.all(16),
                      child: TextField(
                        key: const Key('editor-field'),
                        controller: viewModel.controller,
                        expands: true,
                        maxLines: null,
                        minLines: null,
                        keyboardType: TextInputType.multiline,
                        textAlignVertical: TextAlignVertical.top,
                        cursorColor: UqoderColors.lime,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 14,
                          height: 1.6,
                          color: UqoderColors.text,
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
            Icon(LucideIcons.alertCircle, color: colors.onErrorContainer),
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.code2, size: 40, color: UqoderColors.limeMuted),
            SizedBox(height: 14),
            Text(
              'Selecciona un archivo del workspace',
              key: Key('editor-empty'),
              textAlign: TextAlign.center,
              style: TextStyle(color: UqoderColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
