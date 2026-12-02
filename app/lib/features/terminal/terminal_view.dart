import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/uqoder_api.dart';
import '../app/uqoder_theme.dart';
import 'terminal_view_model.dart';

class TerminalView extends StatefulWidget {
  const TerminalView({super.key, required this.viewModel});

  final TerminalViewModel viewModel;

  @override
  State<TerminalView> createState() => _TerminalViewState();
}

class _TerminalViewState extends State<TerminalView> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();

  TerminalViewModel get _model => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _model.addListener(_scrollToEnd);
  }

  @override
  void dispose() {
    _model.removeListener(_scrollToEnd);
    _input.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  void _submit([String? value]) {
    final text = value ?? _input.text;
    if (text.isEmpty) return;
    _input.clear();
    _model.submit(text);
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _model,
      builder: (context, _) => LayoutBuilder(
        builder: (context, constraints) {
          final columns = (constraints.maxWidth / 8).floor().clamp(20, 240);
          final rows = (constraints.maxHeight / 18).floor().clamp(4, 80);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _model.resize(columns, rows);
          });
          return Column(
            children: [
              _TerminalHeader(model: _model),
              if (_model.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _model.errorMessage!,
                      key: const Key('terminal-error'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: UqoderColors.error),
                    ),
                  ),
                ),
              Expanded(
                child: ListView.builder(
                  key: const Key('terminal-output'),
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                  itemCount: _model.events.length,
                  itemBuilder: (context, index) {
                    final event = _model.events[index];
                    return SelectableText(
                      event.data,
                      key: Key('terminal-event-$index'),
                      style: TextStyle(
                        color: _eventColor(event.kind),
                        fontFamily: 'monospace',
                        fontSize: 12,
                        height: 1.45,
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 8, 10),
                child: Container(
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0x9A080D09),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0x45C9F35B)),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 12),
                      const Text(
                        '\$',
                        key: Key('terminal-prompt'),
                        style: TextStyle(
                          color: UqoderColors.lime,
                          fontFamily: 'monospace',
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          key: const Key('terminal-input'),
                          controller: _input,
                          focusNode: _focus,
                          enabled:
                              _model.terminalId != null && !_model.hasExited,
                          cursorColor: UqoderColors.lime,
                          style: const TextStyle(
                            color: UqoderColors.text,
                            fontFamily: 'monospace',
                            fontSize: 12,
                          ),
                          decoration: const InputDecoration(
                            hintText: 'Escribe un comando…',
                            isDense: true,
                            border: InputBorder.none,
                          ),
                          onSubmitted: _submit,
                        ),
                      ),
                      IconButton(
                        key: const Key('terminal-send'),
                        tooltip: 'Ejecutar',
                        onPressed:
                            _model.terminalId != null && !_model.hasExited
                            ? _submit
                            : null,
                        icon: const Icon(
                          LucideIcons.cornerDownLeft,
                          size: 17,
                          color: UqoderColors.lime,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Color _eventColor(TerminalEventKind kind) {
    return switch (kind) {
      TerminalEventKind.output => UqoderColors.text,
      TerminalEventKind.error => UqoderColors.error,
      TerminalEventKind.exit => UqoderColors.cyan,
    };
  }
}

class _TerminalHeader extends StatelessWidget {
  const _TerminalHeader({required this.model});

  final TerminalViewModel model;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.only(left: 14, right: 6),
      decoration: const BoxDecoration(
        color: Color(0x59161D16),
        border: Border(bottom: BorderSide(color: UqoderColors.border)),
      ),
      child: Row(
        children: [
          const Icon(
            LucideIcons.terminalSquare,
            size: 16,
            color: UqoderColors.lime,
          ),
          const SizedBox(width: 9),
          const Text(
            'TERMINAL',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: UqoderColors.textMuted,
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: model.hasExited || model.terminalId == null
                  ? UqoderColors.textMuted
                  : UqoderColors.lime,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              model.terminalId == null
                  ? 'desconectada'
                  : 'zsh · #${model.terminalId}',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10,
                color: UqoderColors.textMuted,
              ),
            ),
          ),
          if (model.isOpening)
            const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          if (model.hasExited || model.terminalId == null)
            IconButton(
              key: const Key('terminal-start'),
              tooltip: 'Abrir terminal',
              onPressed: model.isOpening ? null : model.start,
              icon: const Icon(LucideIcons.play, size: 16),
            )
          else
            IconButton(
              key: const Key('terminal-close'),
              tooltip: 'Cerrar terminal',
              onPressed: model.close,
              icon: const Icon(LucideIcons.square, size: 15),
            ),
        ],
      ),
    );
  }
}
