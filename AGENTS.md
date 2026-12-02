# Guía de trabajo para agentes

## Lectura al comenzar

1. `README.md`: estado general y comandos.
2. `docs/ROADMAP.md`: fase actual y límites del producto.
3. `docs/ITERATIONS.md`: iteración activa, criterios y validaciones pendientes.
4. `docs/BACKLOG.md`: mejoras priorizadas.
5. Si la tarea procede de una crítica de uso, leer su entrada en `docs/FEEDBACK.md`.

`proyecto_uqoder_ide.md` es el documento fundacional e histórico; no representa por sí solo el estado actual.

## Forma de trabajar

- Mantener **una sola iteración activa** y un resultado observable por iteración.
- Seguir el flujo `feedback → triaje → backlog → iteración → validación → cierre`.
- No convertir automáticamente cada idea en una tarea aprobada. Registrar primero el problema, la evidencia y el resultado esperado.
- Hacer cambios mínimos y acotados. Las mejoras nuevas que aparezcan durante una iteración se registran en el backlog, no se incorporan para ampliar su alcance.
- Conservar lo que ya funciona salvo que la iteración indique expresamente que debe cambiar.
- No afirmar que una validación humana se realizó si solo pasaron comprobaciones automatizadas.

## Fronteras de arquitectura

- `uqoder-core`: modelos, casos de uso y puertos; sin IO ni dependencias de infraestructura.
- `uqoder-infra`: filesystem, PTY y SQLite; implementa los puertos de core.
- `uqoder-bridge`: composición y traducción FRB; sin reglas de negocio.
- `app/lib/api`: contrato `UqoderApi`, adaptador real y mock.
- `app/lib/features`: widgets y ViewModels; sin `dart:ffi`, `dart:io` ni imports de código FRB generado.

Las reglas completas están en `docs/ARCHITECTURE.md`.

## Cambios en el contrato Rust ↔ Flutter

Actualizar `docs/UI_CONTRACT.md` antes del código y seguir `docs/BRIDGE.md`. El orden es:

1. Contrato.
2. Caso de uso, puerto y adaptador necesarios en Rust.
3. Borde FRB.
4. Regeneración con FRB `2.11.1`.
5. Adaptador real y mock en el mismo cambio.
6. Pruebas Rust y Flutter.

No editar manualmente `app/lib/src/rust/` ni `rust/uqoder-bridge/src/frb_generated.rs`.

## Validación

- Cambio acotado: ejecutar primero las pruebas específicas del módulo afectado.
- Antes de cerrar: ejecutar `just ci` cuando estén disponibles Rust y Flutter.
- Si cambia FRB, ejecutar también `just regen-bridge` y revisar el diff generado.
- El agente no ejecuta validación interactiva en Chrome o Android. `just ui` y `just app` son comandos para validación humana.
- GitHub Actions valida Rust y Flutter y genera una APK exclusivamente ARM64.
- La validación visual, táctil y de integración en tablet la realiza el usuario; registrar su resultado en la iteración.

## Documentación obligatoria

- Registrar las críticas del usuario en `docs/FEEDBACK.md` sin reescribir su testimonio.
- Mantener prioridad y estado en `docs/BACKLOG.md`.
- Mantener una única iteración activa y su checklist en `docs/ITERATIONS.md`.
- Actualizar contratos, arquitectura o modelo de datos cuando cambie su comportamiento.
- Actualizar esta guía y el README si cambian la estructura, los comandos o el flujo de trabajo.
- Al cerrar una iteración, documentar resultado, validaciones, limitaciones y seguimiento; no borrar los pendientes.

## Git y archivos locales

- No hacer commits, push ni otras mutaciones Git sin autorización explícita del usuario para esa operación.
- `.tools/` contiene herramientas locales y `.jcode/` contiene configuración local; no incorporarlos a los cambios del proyecto.
- Revisar `git diff --check` y el diff antes de considerar terminado un cambio.
