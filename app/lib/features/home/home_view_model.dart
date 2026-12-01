import 'package:flutter/foundation.dart';

import '../../api/uqoder_api.dart';

class HomeViewModel extends ChangeNotifier {
  HomeViewModel(this._api, SessionSnapshot initialSession)
    : session = initialSession,
      activeFile = initialSession.activeFile,
      recentFiles = List.unmodifiable(initialSession.recentFiles);

  final UqoderApi _api;

  SessionSnapshot session;
  String currentPath = '';
  List<WorkspaceEntry> entries = const [];
  List<String> recentFiles;
  String? activeFile;
  String? workspaceError;
  String? pingMessage;
  bool isLoadingWorkspace = false;
  bool isPinging = false;
  int _workspaceRequest = 0;
  bool _disposed = false;

  Future<void> loadWorkspace([String? path]) async {
    final target = path ?? currentPath;
    final request = ++_workspaceRequest;
    currentPath = target;
    isLoadingWorkspace = true;
    workspaceError = null;
    _notify();
    try {
      final result = await _api.listWorkspace(target);
      if (_disposed || request != _workspaceRequest) return;
      entries = result;
    } catch (error) {
      if (_disposed || request != _workspaceRequest) return;
      entries = const [];
      workspaceError = uqoderErrorMessage(error);
    } finally {
      if (!_disposed && request == _workspaceRequest) {
        isLoadingWorkspace = false;
        _notify();
      }
    }
  }

  Future<void> goUp() async {
    if (currentPath.isEmpty) return;
    final separator = currentPath.lastIndexOf('/');
    final parent = separator < 0 ? '' : currentPath.substring(0, separator);
    await loadWorkspace(parent);
  }

  Future<void> createDirectory(String name) async {
    final path = currentPath.isEmpty ? name : '$currentPath/$name';
    try {
      await _api.createDirectory(path);
      if (!_disposed) await loadWorkspace(currentPath);
    } catch (error) {
      workspaceError = uqoderErrorMessage(error);
      _notify();
    }
  }

  void documentOpened(String path) {
    activeFile = path;
    recentFiles = List.unmodifiable([
      path,
      ...recentFiles.where((recent) => recent != path),
    ]);
    _notify();
  }

  Future<void> ping() async {
    if (isPinging) return;
    isPinging = true;
    pingMessage = null;
    _notify();
    try {
      pingMessage = await _api.ping();
    } catch (error) {
      pingMessage = uqoderErrorMessage(error);
    } finally {
      if (!_disposed) {
        isPinging = false;
        _notify();
      }
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _workspaceRequest++;
    super.dispose();
  }
}
