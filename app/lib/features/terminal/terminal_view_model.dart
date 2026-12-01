import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../api/uqoder_api.dart';

class TerminalViewModel extends ChangeNotifier {
  TerminalViewModel(this._api) {
    _subscription = _api.terminalEvents.listen(
      _onEvent,
      onError: (Object error) {
        errorMessage = uqoderErrorMessage(error);
        _notify();
      },
    );
  }

  final UqoderApi _api;
  late final StreamSubscription<TerminalEvent> _subscription;
  final List<TerminalEvent> _events = [];

  List<TerminalEvent> get events => List.unmodifiable(_events);
  int? terminalId;
  bool isOpening = false;
  bool hasExited = false;
  String? errorMessage;
  int? _columns;
  int? _rows;
  bool _disposed = false;

  Future<void> start() async {
    if (isOpening || (terminalId != null && !hasExited)) return;
    final previousId = terminalId;
    terminalId = null;
    _events.clear();
    errorMessage = null;
    hasExited = false;
    isOpening = true;
    _notify();
    if (previousId != null) {
      unawaited(_api.closeTerminal(previousId).catchError((Object _) {}));
    }
    try {
      terminalId = await _api.openTerminal();
      if (_disposed) return;
      if (_columns != null && _rows != null) {
        await _api.resizeTerminal(terminalId!, _columns!, _rows!);
      }
    } catch (error) {
      if (!_disposed) {
        terminalId = null;
        errorMessage = uqoderErrorMessage(error);
      }
    } finally {
      if (!_disposed) {
        isOpening = false;
        _notify();
      }
    }
  }

  Future<void> submit(String input) async {
    final id = terminalId;
    if (id == null || hasExited || input.isEmpty) return;
    errorMessage = null;
    try {
      await _api.writeTerminal(id, '$input\n');
    } catch (error) {
      errorMessage = uqoderErrorMessage(error);
      _notify();
    }
  }

  Future<void> resize(int columns, int rows) async {
    if (_columns == columns && _rows == rows) return;
    _columns = columns;
    _rows = rows;
    final id = terminalId;
    if (id == null || hasExited) return;
    try {
      await _api.resizeTerminal(id, columns, rows);
    } catch (error) {
      errorMessage = uqoderErrorMessage(error);
      _notify();
    }
  }

  Future<void> close() async {
    final id = terminalId;
    terminalId = null;
    _notify();
    if (id == null) return;
    try {
      await _api.closeTerminal(id);
    } catch (error) {
      errorMessage = uqoderErrorMessage(error);
      _notify();
    }
  }

  void _onEvent(TerminalEvent event) {
    if (terminalId != null && event.terminalId != terminalId) return;
    _events.add(event);
    if (event.kind == TerminalEventKind.exit) hasExited = true;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription.cancel());
    final id = terminalId;
    if (id != null) {
      unawaited(_api.closeTerminal(id).catchError((Object _) {}));
    }
    super.dispose();
  }
}
