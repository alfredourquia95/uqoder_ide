# Aplicación Flutter de UQODER IDE

Esta carpeta contiene únicamente la presentación y los adaptadores de API. El dominio, filesystem, PTY y SQLite viven en `../rust/`.

## Estructura

- `lib/api/`: abstracción `UqoderApi`, implementación FRB y mock.
- `lib/features/`: widgets y ViewModels, sin reglas de negocio ni IO directa.
- `lib/src/rust/`: código generado por FRB; no editar manualmente.
- `rust_builder/`: integración Android/Cargokit del bridge.
- `test/`: pruebas con mocks.
- `integration_test/`: integración real que requiere dispositivo y validación humana.

Las fronteras completas están en `../docs/ARCHITECTURE.md`. Para modificar una llamada compartida, seguir primero `../docs/UI_CONTRACT.md` y `../docs/BRIDGE.md`.

## Comprobaciones automatizadas

```sh
flutter pub get
flutter analyze
flutter test
```

Desde la raíz del repositorio también están disponibles `just analyze`, `just test-ui`, `just regen-bridge` y `just ci`.

## Validación interactiva humana

```sh
flutter run -d chrome --dart-define=USE_MOCK=true
flutter run -d android
```

El agente no ejecuta estas validaciones interactivas. La APK de las iteraciones publicadas se genera en GitHub Actions exclusivamente para ARM64.
