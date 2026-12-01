import 'package:material_ui/material_ui.dart';

import '../../api/uqoder_api.dart';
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
                Text(
                  _model.errorMessage!,
                  key: const Key('terminal-error'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              Expanded(
                child: DecoratedBox(
                  decoration: const BoxDecoration(color: Color(0xFF101418)),
                  child: ListView.builder(
                    key: const Key('terminal-output'),
                    controller: _scroll,
                    padding: const EdgeInsets.all(8),
                    itemCount: _model.events.length,
                    itemBuilder: (context, index) {
                      final event = _model.events[index];
                      return SelectableText(
                        event.data,
                        key: Key('terminal-event-$index'),
                        style: TextStyle(
                          color: _eventColor(event.kind),
                          fontFamily: 'monospace',
                          fontSize: 13,
                        ),
                      );
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 4, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('terminal-input'),
                        controller: _input,
                        focusNode: _focus,
                        enabled: _model.terminalId != null && !_model.hasExited,
                        decoration: const InputDecoration(
                          hintText: 'Comando (help, ls, pwd, echo…)',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                        onSubmitted: _submit,
                      ),
                    ),
                    IconButton(
                      key: const Key('terminal-send'),
                      tooltip: 'Ejecutar',
                      onPressed: _model.terminalId != null && !_model.hasExited
                          ? _submit
                          : null,
                      icon: const Icon(Icons.send),
                    ),
                  ],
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
      TerminalEventKind.output => const Color(0xFFE6EDF3),
      TerminalEventKind.error => const Color(0xFFFFB4AB),
      TerminalEventKind.exit => const Color(0xFFA8C7FA),
    };
  }
}

class _TerminalHeader extends StatelessWidget {
  const _TerminalHeader({required this.model});

  final TerminalViewModel model;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          Expanded(
            child: Text(
              model.terminalId == null
                  ? 'Terminal'
                  : 'Terminal #${model.terminalId}',
              overflow: TextOverflow.ellipsis,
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
              icon: const Icon(Icons.play_arrow),
            )
          else
            IconButton(
              key: const Key('terminal-close'),
              tooltip: 'Cerrar terminal',
              onPressed: model.close,
              icon: const Icon(Icons.close),
            ),
        ],
      ),
    );
  }
}
