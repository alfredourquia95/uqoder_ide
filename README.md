# UQODER IDE

IDE local para tablets Android: Rust concentra dominio, filesystem, PTY y SQLite; Flutter es únicamente la vista conectada por `flutter_rust_bridge`.

El MVP permite navegar un workspace, editar y guardar archivos, usar una terminal y restaurar sesión/recientes. No incluye todavía proot, LSP ni funciones de visión.

## Documentación

- [Documento maestro](proyecto_uqoder_ide.md)
- [Roadmap del MVP](docs/ROADMAP.md)
- [Arquitectura](docs/ARCHITECTURE.md)
- [Contrato Rust ↔ Flutter](docs/UI_CONTRACT.md)
- [Añadir una llamada FRB](docs/BRIDGE.md)

## Desarrollo

```sh
just ci                 # fmt, clippy, tests Rust, analyze y tests Flutter
just regen-bridge       # después de cambiar docs/UI_CONTRACT.md y la API Rust
just ui                 # humano: Chrome con mock
just app                # humano: Android real
```

Si `just` no está instalado, los comandos equivalentes están definidos en el propio `justfile`. El generador debe tener exactamente la versión FRB `2.11.1`; una instalación aislada puede vivir en `.tools/` (ignorada por Git).

No se edita manualmente `app/lib/src/rust/` ni `rust/uqoder-bridge/src/frb_generated.rs`.
