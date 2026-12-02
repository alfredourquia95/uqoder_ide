# Iteraciones de producto

La unidad de avance es una iteración pequeña con un resultado observable. El objetivo es aprender de la experiencia real sin mezclar varias mejoras ni cambiar capas innecesariamente.

## Iteración activa

**Ninguna.** La próxima será `IT-001` y se preparará a partir de la primera mejora priorizada en `docs/BACKLOG.md`.

## Flujo progresivo

1. **Capturar:** registrar la experiencia en `docs/FEEDBACK.md`, conservando el testimonio y el contexto conocido.
2. **Triar:** aclarar problema, impacto y frecuencia; crear o actualizar una mejora en `docs/BACKLOG.md`.
3. **Seleccionar:** elegir una sola mejora según prioridad y dependencias, no por comodidad técnica.
4. **Preparar:** copiar la plantilla de iteración, completar criterios de aceptación, alcance y validaciones antes de modificar código.
5. **Implementar:** hacer el cambio mínimo en las capas afectadas. Si cambia el contrato FRB, seguir `docs/BRIDGE.md` y actualizar real/mock juntos.
6. **Verificar:** ejecutar pruebas específicas y después `just ci`. Revisar el diff y la documentación.
7. **Publicar para validar:** con autorización Git, integrar el cambio y esperar CI verde y su APK ARM64.
8. **Validar en dispositivo:** el usuario comprueba los criterios que requieren interacción real y registra el resultado.
9. **Cerrar:** marcar cada criterio con evidencia, documentar el resultado y trasladar cualquier hallazgo nuevo al backlog.

Un fallo de compilación o CI pertenece a la iteración que lo introdujo; no se contabiliza como una mejora de producto nueva.

## Límite de trabajo en curso

- Solo una iteración puede estar `en curso` o pendiente de validación en dispositivo.
- Una iteración no absorbe problemas distintos descubiertos durante su desarrollo.
- Si el alcance crece, se detiene y se divide antes de continuar.
- Las correcciones de regresión de la iteración tienen preferencia sobre iniciar otra mejora.

## Definición de lista para empezar

- [ ] Observación o justificación enlazada.
- [ ] Problema y resultado esperado redactados sin ambigüedad.
- [ ] Un único resultado principal.
- [ ] Alcance y exclusiones definidos.
- [ ] Criterios de aceptación comprobables.
- [ ] Capas afectadas identificadas.
- [ ] Pruebas automatizadas y validación humana previstas.
- [ ] No depende de otra mejora sin terminar, o la dependencia está explícita.

## Definición de terminada

- [ ] Código y pruebas implementados sin salirse del alcance.
- [ ] Contrato, mock y documentación actualizados cuando corresponda.
- [ ] `just ci` verde, o excepción documentada con motivo.
- [ ] Diff revisado y sin archivos locales ni cambios ajenos.
- [ ] CI de GitHub verde si el cambio fue publicado.
- [ ] APK ARM64 generada si se requiere validación Android.
- [ ] Criterios manuales confirmados por el usuario cuando sean aplicables.
- [ ] Resultado y seguimiento registrados en el historial.

Una mejora puede quedar `en validación`; no se marca como terminada solo porque compile.

## Historial

| Iteración | Resultado | Estado | Evidencia |
|---|---|---|---|
| Fase 1 | MVP con workspace, editor, PTY, SQLite, FRB, mocks, CI y APK ARM64 | Cerrada | [Reporte de fase 1](PHASE_1_REPORT.md) |

## Plantilla para una iteración

### IT-xxx — Título orientado al resultado

- **Mejora origen:** `MEJ-xxx`.
- **Estado:** borrador.
- **Objetivo:**
- **Problema y evidencia:**
- **Resultado observable:**
- **Fuera de alcance:**
- **Capas afectadas:**

#### Criterios de aceptación

- [ ] Criterio 1.
- [ ] Criterio 2.

#### Plan mínimo

1. Cambio y prueba en la capa correspondiente.
2. Integración real/mock si cambia el contrato.
3. Actualización documental.

#### Validación automatizada

- [ ] Pruebas específicas:
- [ ] `just ci`.
- [ ] CI de GitHub:
- [ ] APK ARM64, si aplica:

#### Validación humana

- **Versión o commit:**
- **Dispositivo:**
- **Pasos a comprobar:**
- **Resultado:** pendiente.
- **Evidencia o comentario del usuario:**

#### Cierre

- **Archivos o componentes modificados:**
- **Resultado:**
- **Limitaciones conocidas:**
- **Nuevas observaciones para el backlog:**
