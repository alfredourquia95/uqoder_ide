import 'package:flutter/foundation.dart';

/// Estado visual de los paneles. En pantallas anchas se acoplan al editor;
/// en pantallas estrechas flotan sobre él para conservar espacio de trabajo.
class PanelsViewModel extends ChangeNotifier {
  bool _showFiles = true;
  bool _showTerminal = true;

  bool get showFiles => _showFiles;
  bool get showTerminal => _showTerminal;

  void toggleFiles() {
    _showFiles = !_showFiles;
    notifyListeners();
  }

  void toggleTerminal() {
    _showTerminal = !_showTerminal;
    notifyListeners();
  }

  void setFiles(bool value) {
    if (_showFiles == value) return;
    _showFiles = value;
    notifyListeners();
  }

  void setTerminal(bool value) {
    if (_showTerminal == value) return;
    _showTerminal = value;
    notifyListeners();
  }
}
