import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../api/uqoder_api.dart';
import '../home/home_screen.dart';

class UqoderApp extends StatefulWidget {
  const UqoderApp({super.key, required this.api, required this.initialSession});

  final UqoderApi api;
  final SessionSnapshot initialSession;

  @override
  State<UqoderApp> createState() => _UqoderAppState();
}

class _UqoderAppState extends State<UqoderApp> {
  @override
  void dispose() {
    unawaited(widget.api.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UQODER IDE',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: HomeScreen(api: widget.api, initialSession: widget.initialSession),
    );
  }
}

class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key, required this.error});

  final String error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UQODER IDE',
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 56),
                  const SizedBox(height: 16),
                  Text(
                    'UQODER no pudo iniciarse',
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(error, key: const Key('startup-error')),
                  const SizedBox(height: 12),
                  const Text(
                    'Revisa el workspace y vuelve a abrir la aplicación.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
