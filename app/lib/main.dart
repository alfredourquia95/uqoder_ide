import 'package:material_ui/material_ui.dart';
import 'package:uqoder_ide/api/uqoder_api.dart';
import 'package:uqoder_ide/api/uqoder_api_factory.dart';
import 'package:uqoder_ide/features/app/uqoder_app.dart';

export 'package:uqoder_ide/features/app/uqoder_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  UqoderApi? api;
  try {
    api = await createUqoderApi();
    final session = await api.bootstrap();
    runApp(UqoderApp(api: api, initialSession: session));
  } catch (error) {
    if (api != null) {
      try {
        await api.dispose();
      } catch (_) {
        // Conserva el error de arranque original.
      }
    }
    runApp(StartupErrorApp(error: uqoderErrorMessage(error)));
  }
}
