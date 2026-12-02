# Feedback de uso

Este archivo conserva la experiencia real del usuario. Sirve como evidencia de producto, no como lista de tareas: el triaje y la prioridad se registran en `docs/BACKLOG.md`.

## Reglas

- Añadir una entrada por observación o por un conjunto pequeño de observaciones del mismo flujo.
- Conservar el comentario literal cuando exista; el análisis se escribe aparte.
- Registrar hechos y no suposiciones. Si falta información, marcarla como pendiente.
- No exigir lenguaje técnico, pasos perfectos ni capturas para aceptar una observación.
- Enlazar cada entrada con su mejora `MEJ-xxx` cuando se triaje.

Estados: `nuevo`, `necesita detalle`, `triado` o `cerrado`.

## Entradas

### EXP-001 — Instalación y ejecución inicial de la APK

- **Fecha:** 2026-12-01.
- **Tipo:** validación positiva.
- **Versión:** commit `106f685`, APK ARM64 de la fase 1.
- **Comentario literal:** «instale y funciona».
- **Resultado:** instalación y ejecución inicial confirmadas por el usuario.
- **Alcance:** no constituye una validación exhaustiva de editor, terminal, persistencia ni restauración de sesión.
- **Estado:** cerrado.

### EXP-002 — Interfaz similar a VS Code con paneles dinámicos

- **Fecha:** 2026-12-02.
- **Estado:** triado.
- **Versión o commit:** pendiente.
- **Dispositivo y Android:** pendiente.
- **Flujo o pantalla:** interfaz principal de la IDE.
- **Qué intentaba hacer:** trabajar con una interfaz organizada como VS Code, con paneles dinámicos (explorador de archivos, editor, terminal, barra de estado) que se puedan mostrar, ocultar, acoplar y reorganizar.
- **Qué esperaba:** una disposición flexible de paneles que adapte el espacio de trabajo a cada tarea.
- **Qué ocurrió:** la interfaz actual no ofrece paneles dinámicos tipo VS Code.
- **Frecuencia:** siempre.
- **Impacto percibido:** molesta / idea.
- **Comentarios literales:** «podemos iterar en mejorar la interfaz y hacerla mas similar a vs code con los paneles dinamicos»; «la quiero dinamica con un disena de ide moderno y paquetes de iconos modernos, una terminal estilo transparente y muy moderna con el signo $ y colores elegantes y usa un tema oscuro intenso con un verde limon de detalles. los paneles deben verse superpuestos y un efectos semitransparente, detalles de un ide moderno y futurista».
- **Dirección visual añadida:** tema oscuro intenso con detalles verde limón, iconografía moderna, terminal translúcida con `$` y paneles superpuestos semitransparentes.
- **Evidencia opcional:** ninguna.
- **Preguntas pendientes:** validar legibilidad, interacción táctil y composición en tablet.
- **Triaje:** `MEJ-001`.

## Plantilla para la siguiente entrada

### EXP-xxx — Título breve

- **Fecha:**
- **Estado:** nuevo.
- **Versión o commit:** pendiente.
- **Dispositivo y Android:** pendiente, si es relevante.
- **Flujo o pantalla:**
- **Qué intentaba hacer:**
- **Qué esperaba:**
- **Qué ocurrió:**
- **Frecuencia:** una vez / ocasional / siempre / desconocida.
- **Impacto percibido:** bloquea / dificulta / molesta / idea.
- **Comentario literal:**
- **Evidencia opcional:** captura, error, grabación o registros.
- **Preguntas pendientes:**
- **Triaje:** pendiente de crear o enlazar `MEJ-xxx`.
