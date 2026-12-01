import 'package:material_ui/material_ui.dart';

import '../../api/uqoder_api.dart';

class EditorViewModel extends ChangeNotifier {
  EditorViewModel(this._api);

  final UqoderApi _api;
  final TextEditingController controller = TextEditingController();

  DocumentSnapshot? _document;
  DocumentSnapshot? get document => _document;

  bool isLoading = false;
  bool isSaving = false;
  bool hasConflict = false;
  String? errorMessage;
  int _openRequest = 0;
  bool _disposed = false;

  Future<void> open(String path) async {
    final request = ++_openRequest;
    isLoading = true;
    errorMessage = null;
    hasConflict = false;
    _notify();
    try {
      final result = await _api.readFile(path);
      if (_disposed || request != _openRequest) return;
      _document = result;
      controller.value = TextEditingValue(
        text: result.content,
        selection: const TextSelection.collapsed(offset: 0),
      );
    } catch (error) {
      if (_disposed || request != _openRequest) return;
      errorMessage = uqoderErrorMessage(error);
    } finally {
      if (!_disposed && request == _openRequest) {
        isLoading = false;
        _notify();
      }
    }
  }

  Future<void> save() async {
    final current = _document;
    if (current == null || isSaving || isLoading) return;
    isSaving = true;
    errorMessage = null;
    hasConflict = false;
    _notify();
    try {
      final result = await _api.writeFile(
        current.path,
        controller.text,
        current.revision,
      );
      if (_disposed || _document?.path != current.path) return;
      _document = result;
      if (controller.text != result.content) {
        controller.value = TextEditingValue(text: result.content);
      }
    } catch (error) {
      if (_disposed) return;
      errorMessage = uqoderErrorMessage(error);
      hasConflict =
          error is UqoderApiException &&
          error.category == UqoderApiException.conflictCategory;
    } finally {
      if (!_disposed) {
        isSaving = false;
        _notify();
      }
    }
  }

  Future<void> reload() async {
    final path = _document?.path;
    if (path != null) await open(path);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _openRequest++;
    controller.dispose();
    super.dispose();
  }
}
