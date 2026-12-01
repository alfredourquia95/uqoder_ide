# Contrato Rust ↔ Flutter

Este documento se actualiza **antes** de modificar una API visible por Flutter. Los tipos bajo `app/lib/src/rust/` y `rust/uqoder-bridge/src/frb_generated.rs` se generan con FRB; no se editan a mano.

## Alcance del MVP

Flutter consume una API abstracta (`UqoderApi`) con implementaciones real (FRB) y mock. Los widgets nunca importan directamente código generado ni contienen reglas de negocio.

| Componente | Lee de Rust | Emite a Rust |
|---|---|---|
| HomeScreen | `SessionSnapshot` | `bootstrap()` |
| Ping | `String` | `ping()` |
| FileTree | `List<WorkspaceEntry>` | `listWorkspace(path)`, `createDirectory(path)` |
| EditorPane | `DocumentSnapshot` | `readFile(path)`, `writeFile(path, content, expectedRevision)` |
| TerminalView | `Stream<TerminalEvent>` | `openTerminal()`, `writeTerminal()`, `resizeTerminal()`, `closeTerminal()` |
| Session/settings | `SessionSnapshot`, `String?` | `getSetting(key)`, `setSetting(key, value)` |

## Tipos del contrato

- `WorkspaceEntry`: `path`, `name`, `isDirectory`, `size`. Las rutas son relativas al workspace y usan `/`.
- `DocumentSnapshot`: `path`, `content`, `revision`. Una escritura con revisión antigua devuelve conflicto.
- `SessionSnapshot`: `workspaceRoot`, `activeFile`, `recentFiles`.
- `TerminalEvent`: `terminalId`, `kind` (`output`, `exit`, `error`), `data`, `exitCode`.
- Errores: FRB transporta fallos como excepciones. La capa `api/` los convierte en `UqoderApiException`; los widgets solo muestran el mensaje.

## Reglas de evolución

1. Cambios aditivos por defecto; cambiar el significado o tipo de un campo exige una versión nueva.
2. Deprecar durante una iteración antes de borrar un campo público.
3. El mock se actualiza en el mismo cambio que la implementación real.
4. Ningún widget importa `app/lib/src/rust/`.
5. Cada pantalla tiene pruebas de humo con estados normal, vacío, error, carga y contenido largo cuando sean aplicables.
6. Toda escritura de documento incluye `expectedRevision` para detectar modificaciones concurrentes.
7. Los eventos de terminal incluyen su ID; la UI no interpreta estados de procesos que no sobreviven a un reinicio.
