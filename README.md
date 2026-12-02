# UQODER IDE

IDE local para tablets Android: Rust concentra dominio, filesystem, PTY y SQLite; Flutter es únicamente la vista conectada por `flutter_rust_bridge`.

El MVP permite navegar un workspace, editar y guardar archivos, usar una terminal y restaurar sesión/recientes. La **fase 1 está cerrada** con CI verde y una APK ARM64 instalada y ejecutada en dispositivo. No incluye todavía proot, LSP ni funciones de visión.

## Trabajo iterativo

La evolución se basa en la experiencia real y mantiene una sola iteración activa:

1. [Feedback de uso](docs/FEEDBACK.md): qué ocurrió, qué se esperaba y evidencia.
2. [Backlog](docs/BACKLOG.md): mejoras triadas, priorizadas y delimitadas.
3. [Iteraciones](docs/ITERATIONS.md): objetivo activo, criterios de aceptación y validaciones.
4. [Roadmap](docs/ROADMAP.md): fase actual y límites de alcance.
5. [Reporte de fase 1](docs/PHASE_1_REPORT.md): baseline funcional y técnica verificada.

La guía operativa para agentes está en [AGENTS.md](AGENTS.md).

## Documentación técnica

- [Documento fundacional e histórico](proyecto_uqoder_ide.md)
- [Arquitectura](docs/ARCHITECTURE.md)
- [Contrato Rust ↔ Flutter](docs/UI_CONTRACT.md)
- [Añadir una llamada FRB](docs/BRIDGE.md)
- [Modelo de datos](docs/DATA_MODEL.md)
- [Hardware objetivo](docs/HARDWARE.md)

## Desarrollo y validación automatizada

```sh
just ci                 # fmt, clippy, tests Rust, analyze y tests Flutter
just regen-bridge       # después de cambiar el contrato y la API Rust
```

Validación interactiva humana:

```sh
just ui                 # Chrome con mock
just app                # Android real
```

Si `just` no está instalado, los comandos equivalentes están definidos en el propio `justfile`. El generador debe tener exactamente la versión FRB `2.11.1`; una instalación aislada puede vivir en `.tools/` (ignorada por Git).

GitHub Actions valida Rust y Flutter y genera una APK exclusivamente `arm64-v8a` como artifact. No se editan manualmente `app/lib/src/rust/` ni `rust/uqoder-bridge/src/frb_generated.rs`.
