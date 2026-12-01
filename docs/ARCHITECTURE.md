# Arquitectura

UQODER IDE es un motor Rust con una vista Flutter. La dependencia es `infra → core ← bridge`; Flutter solo conoce la abstracción `UqoderApi`.

## Crates

| Crate | Responsabilidad | Puede importar | No puede importar |
|---|---|---|---|
| `uqoder-core` | Modelos, casos de uso y puertos | std, `thiserror` | infra, bridge, tokio, SQLite, PTY, FRB |
| `uqoder-infra` | Filesystem, PTY y SQLite | core y dependencias de adaptadores | bridge, FRB |
| `uqoder-bridge` | Composition root y contrato generado | core, infra, FRB | reglas de negocio |
| `app/lib/api` | Adaptador FRB/mock y tipos de presentación | Flutter/Dart y generated en el adaptador real | reglas de negocio |
| `app/lib/features` | Widgets y ViewModels | `api/` | `dart:ffi`, `dart:io`, generated |

## Puertos del MVP

- `WorkspacePort`: listar, leer, escribir y crear directorios dentro de una raíz confinada.
- `TerminalPort`: crear, escribir, redimensionar y cerrar un PTY; devuelve un receptor de eventos.
- `DbPort`: cargar/guardar sesión y settings sin exponer SQL al dominio.

Los puertos y sus adaptadores llegan juntos. `crop`, proot, LSP y `uqtrad` no forman parte del MVP.

## Flujos

- **Workspace:** widget → ViewModel → `UqoderApi` → bridge → caso de uso core → `WorkspacePort` → `FsWorkspace`.
- **Terminal:** bridge crea `PtyTerminalAdapter`; un hilo transforma el receptor en `StreamSink<TerminalEvent>`.
- **Persistencia:** bridge compone `SqliteDatabase`; core decide actividad, recientes y límites.
- **Web/mock:** una factoría condicional evita cargar FFI en web. El mock implementa exactamente la misma API.

## Pruebas

Core usa fakes en memoria, sin IO. Infra prueba filesystem con `tempfile`, SQLite en memoria/archivo y PTY real con timeout. Bridge se compila y se valida regenerando FRB. Flutter prueba ViewModels/widgets contra mocks.
