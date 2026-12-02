# Backlog de mejoras

Este backlog recoge mejoras derivadas de evidencia de uso. No es una lista de deseos ni implica que todo vaya a implementarse.

## Estado actual

No hay mejoras registradas todavía. La primera crítica de uso se documentará en `docs/FEEDBACK.md` y, después del triaje, se creará aquí como `MEJ-001`.

## Prioridades

| Prioridad | Significado | Actuación |
|---|---|---|
| `P0` | Pérdida de datos, seguridad, cierre o bloqueo del flujo principal | Interrumpe el trabajo no esencial |
| `P1` | Un flujo principal es difícil, confuso o falla con frecuencia | Primera candidata para la siguiente iteración |
| `P2` | Fricción de UX, eficiencia, accesibilidad o acabado | Planificar según impacto |
| `P3` | Idea o conveniencia sin evidencia suficiente | Mantener en espera y revisar después |

La frecuencia, la gravedad y el esfuerzo se valoran por separado. Una mejora visual no desplaza automáticamente a un problema de datos o terminal.

## Reglas de triaje

1. Enlazar la observación `EXP-xxx` que origina la mejora.
2. Describir primero el problema; no partir de una solución elegida sin evidencia.
3. Definir un resultado observable y criterios de aceptación comprobables.
4. Delimitar explícitamente lo que queda fuera.
5. Identificar capas afectadas y pruebas necesarias.
6. Dividir la propuesta si contiene más de un resultado independiente.
7. Mantener como máximo una mejora `en iteración`, sincronizada con `docs/ITERATIONS.md`.

Estados: `propuesta`, `lista`, `en iteración`, `bloqueada`, `hecha` o `descartada`. Una propuesta descartada conserva el motivo.

## Mejoras ordenadas

### MEJ-001 — Interfaz con paneles dinámicos tipo VS Code

- **Origen:** `EXP-002`.
- **Estado:** en iteración.
- **Prioridad propuesta:** `P2`.
- **Problema observado:** la interfaz no ofrece paneles dinámicos que permitan mostrar, ocultar y reorganizar áreas de trabajo como en VS Code.
- **Evidencia y frecuencia:** `EXP-002`, impacto percibido como idea/fricción de UX.
- **Resultado esperado:** una distribución principal con explorador y terminal alternables: acoplados en pantallas anchas y superpuestos en estrechas; tema oscuro lima y terminal translúcida.
- **Alcance incluido:** capa Flutter (`app/lib/features`), distribución, visibilidad de paneles, iconografía Lucide y tema visual.
- **Fuera de alcance:** cambios en el contrato FRB, proot, LSP, visión o cualquier capa de Rust/infra.
- **Capas previsibles:** Flutter.
- **Criterios de aceptación:**
  - [x] Existe un diseño de explorador y terminal con visibilidad alternable y superposición en pantallas estrechas.
  - [x] El resultado es observable y verificable en pruebas Flutter.
  - [ ] La legibilidad e interacción táctil se validan en tablet.
- **Validación automatizada prevista:** pruebas específicas del módulo de UI afectado.
- **Validación humana prevista:** usuario en tablet (`just app`).
- **Riesgos o preguntas abiertas:** definir el comportamiento de acople y redimensionado sin exceder el alcance de la iteración.
- **Iteración asignada:** `IT-001`.
- **Resultado al cerrar:** pendiente.

## Plantilla de mejora

### MEJ-xxx — Resultado esperado

- **Origen:** `EXP-xxx`.
- **Estado:** propuesta.
- **Prioridad propuesta:** `P?`.
- **Problema observado:**
- **Evidencia y frecuencia:**
- **Resultado esperado:**
- **Alcance incluido:**
- **Fuera de alcance:**
- **Capas previsibles:** Flutter / core / infra / bridge / Android.
- **Criterios de aceptación:**
  - [ ] Criterio observable y verificable.
- **Validación automatizada prevista:**
- **Validación humana prevista:**
- **Riesgos o preguntas abiertas:**
- **Iteración asignada:** pendiente.
- **Resultado al cerrar:** pendiente.
