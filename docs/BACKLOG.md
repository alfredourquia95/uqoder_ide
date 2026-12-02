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

_No hay elementos pendientes._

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
