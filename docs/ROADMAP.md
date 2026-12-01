# Roadmap del MVP

El objetivo actual es un IDE local usable en Android, no la demo aislada de `ping`.

1. **Base verde:** core/bridge compilables, `ping`, API Flutter real/mock, tests y tooling.
2. **Workspace + editor:** navegación, lectura, edición y guardado atómico con detección de conflicto.
3. **Terminal:** PTY, entrada, resize, cierre y salida en streaming.
4. **Persistencia + sesiones:** SQLite, settings, recientes y restauración del documento activo.
5. **Cierre:** análisis, tests, mocks, documentación y validación humana en Chrome/Android.

Quedan fuera hasta cerrar el MVP: proot/rootfs, LSP, stylus, splits avanzados, `crop`, `uqtrad`, Live Preview y visión a largo plazo.

Cada vertical se entrega con contrato actualizado, pruebas verdes y mock sincronizado. Android real y Chrome se validan manualmente; el agente ejecuta únicamente comprobaciones automatizadas.
