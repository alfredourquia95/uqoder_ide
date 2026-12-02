# Roadmap

## Estado actual

La **fase 1 está cerrada**: el MVP incluye workspace, editor, terminal PTY, persistencia SQLite/sesiones, FRB, mocks, pruebas, CI y APK Android ARM64. Su evidencia está en `docs/PHASE_1_REPORT.md`.

La siguiente fase no parte de una lista de funciones prefijada: se construirá a partir de la experiencia real de uso.

## Fases

### Fase 1 — MVP local instalable ✅

- Arquitectura Rust/Flutter separada por puertos y adaptadores.
- Navegación, edición y escritura segura de archivos.
- Terminal PTY con entrada, salida en streaming, resize y cierre.
- SQLite, settings, recientes y restauración de sesión.
- API real/mock, pruebas automatizadas y documentación técnica.
- CI verde y APK `arm64-v8a` instalada y ejecutada por el usuario.

### Fase 2 — Estabilización y experiencia de uso 🔄

Objetivo: resolver de forma progresiva los problemas y fricciones que aparezcan al usar el MVP en la tablet.

- Capturar observaciones sin exigir lenguaje técnico.
- Priorizar por gravedad, frecuencia e impacto en el flujo principal.
- Entregar una mejora observable por iteración.
- Validar cada incremento con pruebas, CI y uso real antes de abrir el siguiente.
- Evitar nuevas funciones grandes mientras existan problemas importantes en los flujos existentes.

El trabajo diario se controla en:

- `docs/FEEDBACK.md`: evidencia y testimonios.
- `docs/BACKLOG.md`: propuestas triadas y priorizadas.
- `docs/ITERATIONS.md`: iteración activa, criterios e historial.

### Fases posteriores — Sin compromiso de alcance

Las funciones mayores se evaluarán solo después de estabilizar la experiencia básica y contar con un caso de uso claro. Proot/rootfs, LSP, stylus, splits avanzados, Live Preview y visión a largo plazo no forman parte del alcance actual.

## Regla de avance

No se avanza acumulando cambios sin validar. El ciclo es:

`observación → mejora priorizada → iteración acotada → pruebas/CI → validación en tablet → cierre`.

Cada vertical que cambie el contrato debe mantener actualizados `docs/UI_CONTRACT.md`, el adaptador real y el mock. Android real y Chrome se validan manualmente; el agente ejecuta únicamente comprobaciones automatizadas.
