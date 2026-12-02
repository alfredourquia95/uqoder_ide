```markdown
# UQODER IDE — Documento Maestro del Proyecto

> **Estado actual:** documento fundacional e histórico. El MVP descrito como trabajo
> inicial ya está implementado; las referencias a un repo vacío pertenecen al arranque.
> Para el estado y el trabajo diario se consultan `README.md`, `docs/ROADMAP.md`,
> `docs/ITERATIONS.md`, `docs/BACKLOG.md` y `docs/FEEDBACK.md`.
> Las decisiones duraderas se registran en `docs/adr/` y los contratos técnicos en
> `docs/ARCHITECTURE.md` y `docs/UI_CONTRACT.md`.
>
> **Regla de oro:** si una decisión no cabe aquí en 3 líneas, no es una decisión:
> es una discusión pendiente. Se abre un ADR en `docs/adr/` y se decide ahí.

---

## 1. Qué es UQODER IDE

Un IDE para **tablets Android** con **arquitectura hexagonal**, donde:

- **Rust es el motor** (dominio, casos de uso, puertos, adaptadores, persistencia,
  PTY, workspace, Linux embebido).
- **Flutter es solo la vista** que dibuja lo que Rust le manda por un puente generado.
- **SQLite vive dentro de Rust** (`rusqlite` bundled). Flutter no lo toca.
- **Nadie fuera de Rust decide reglas de negocio.**

No es "una app Flutter con backend en Rust". Es un motor en Rust con una cáscara
en Flutter. Si mañana se tira Flutter y se pone un CLI, el motor sobrevive intacto.

**Nombre:** `uqoder-ide`. Crates: `uqoder-core`, `uqoder-infra`, `uqoder-bridge`.

---

## 2. Hardware objetivo

**Dispositivo de referencia: tablet Android con MediaTek Helio G99 + 8GB RAM.**

Realidad del chip:
- 6nm, 2×Cortex-A76 @ 2.2GHz + 6×A55 @ 2.0GHz. Comparable a un Raspberry Pi 4.
- Mali-G57 MC2. Vulkan soportado, pero **no aporta nada útil al IDE**.
- **Sin NPU accesible desde apps de terceros.** El "APU" de MediaTek en marketing
  no es programable. Cualquier idea de "NPU as API" está muerta en este hardware.

Realidad de la RAM (8GB):
- Android consume ~3GB en uso normal.
- Rootfs Alpine cacheado: ~200MB.
- 3–4 sesiones vivas con proot + PTY + editor: ~1.5–2GB.
- Editor + LSP + tree-sitter: ~300MB.
- SQLite + workspace: ~50MB.
- **Sobran ~4–5GB** para `rustc`, `gradle`, etc.

Consecuencias directas:
- **3–4 sesiones vivas simultáneas son viables.** Esto es lo que el hardware regala.
- **Compilación real será lenta.** `cargo build` mediano: 2–5 min. `flutter build apk`: 3–5 min.
- **`uqtrad` + `mold` + `sccache` son obligatorios**, no "nice to have". Sin ellos,
  el proyecto es inviable como experiencia de desarrollo.

Lo que **NO** existe en este hardware (corregido respecto a VISION.md):
- ❌ **NPU as API** — no existe. Fuera del roadmap.
- ❌ **Vulkan Compute** — Mali-G57 MC2 no aporta. Fuera del roadmap.
- ✅ **Cell runtime** — válido, es un modelo, no hardware.
- ✅ **Live Native Loop** — válido vía `subsecond` en ARM64 sin NPU.
- ✅ **Mesh P2P** — válido, no depende de hardware específico.
- ✅ **Intent IDE** — válido, es UX + IA, no hardware.

**Frase de posicionamiento:**
> **"UQODER IDE convierte una tablet de 250€ en un entorno de desarrollo completo,
> sin cloud, sin servidor, sin emulador. Lo que antes requería un MacBook, ahora cabe
> en tu mochila con un dispositivo que ya tienes."**

---

## 3. TL;DR en 10 líneas

1. Rust = motor. Flutter = vista. Nadie más decide.
2. Hexagonal: puertos (traits) en `core`, adaptadores (implementaciones) en `infra`.
3. El agente trabaja en Rust y valida con `cargo test`. Segundos.
4. La vista se itera en **Chrome con mock** (`just ui`). El humano, no el agente.
5. Android real se compila **al cerrar iteración** (`just app`). El humano, no el agente.
6. SQLite vive dentro de Rust (`rusqlite` bundled). Flutter no lo toca.
7. Linux embebido = `proot` + Alpine/Ubuntu. Iteración 4, no antes.
8. `uqtrad` (traducción in-process de syscalls) es la ventaja técnica. Iteración 6.
9. Cero `dart:ffi` manual. Todo por `flutter_rust_bridge`.
10. Una carpeta nueva requiere archivo real. Un crate nuevo requiere ADR.

---

## 4. Arquitectura hexagonal (ports & adapters)

### El diagrama

```

```

### Los 4 principios hexagonales

**P1. El dominio no depende de nada.**
`uqoder-core` no tiene `rusqlite`, ni `portable-pty`, ni `tokio`, ni `flutter_rust_bridge`.
Solo `thiserror` y `serde` si acaso. Se puede testear sin red, sin filesystem, sin PTY.

**P2. Los puertos son traits definidos EN el dominio.**
`TerminalPort` vive en `uqoder-core/src/ports.rs`. La implementación concreta vive en
`uqoder-infra/src/pty.rs`. La dirección es `infra → core`, nunca al revés.

**P3. Los adaptadores se inyectan, no se importan.**
El bridge construye un `PtyTerminalAdapter` y se lo pasa al dominio como
`Box<dyn TerminalPort>`. El dominio nunca hace `use uqoder_infra::PtyTerminalAdapter`.

**P4. Dos familias de adaptadores.**
- **Driving (entrada)**: `uqoder-bridge`. Alguien de fuera llama al dominio.
- **Driven (salida)**: `uqoder-infra`. El dominio llama a algo de fuera.

Ninguna de las dos es "especial". Ambas son reemplazables. Si mañana `uqoder-bridge`
se cambia por `uqoder-cli`, el dominio no se entera.

### Cómo crece hexagonalmente

| Iteración | Port nuevo en `core` | Adapter nuevo en `infra` |
|---|---|---|
| 0 | *(ninguno)* | *(ninguno — solo `ping`)* |
| 1 | `TerminalPort` | `pty.rs` (rescate del proyecto anterior) |
| 2 | `WorkspacePort` | `fs.rs` |
| 3 | `DbPort` | `sqlite.rs` |
| 4 | `LinuxPort` | `linux/rootfs.rs`, `linux/proot.rs` |
| 5 | *(extiende `WorkspacePort`)* | `lsp.rs` |

**Regla:** un puerto nuevo y un adapter nuevo aparecen **en la misma iteración**,
nunca antes. Si no hay implementación, no hay puerto. YAGNI estructural en serio.

### Tests hexagonales

- **`uqoder-core`**: unit tests con **fakes** en memoria de cada port. Rápidos, sin IO,
  sin tokio. Aquí vive el 90% de los tests.
- **`uqoder-infra`**: integration tests con implementaciones reales (SQLite `:memory:`,
  PTY real, tmpdir). Aquí pillas los bugs de verdad.
- **`uqoder-bridge`**: no se testea. Se **compila**. Si cambia el contrato, FRB
  regenera y `flutter analyze` valida.

---

## 5. Los dos mundos

```

┌──────────────────────────────────────────────────────────────┐
│  MUNDO RUST (motor + hexágono)   MUNDO FLUTTER (vista tonta) │
│                                                              │
│  • Dominio y reglas              • Widgets                   │
│  • Casos de uso                  • Layout, color, tipografía │
│  • Puertos (traits)              • ViewModels que SOLO mapean│
│  • Adaptadores (infra)           • Eventos → llamadas a Rust │
│  • SQLite, PTY, fs, proot                                    │
│  • uqtrad (syscalls)                                         │
│                                                              │
│  Test: cargo test (segundos)     Test: flutter analyze (5-10)│
│  Iteración: agente               Iteración: humano + hot rel.│
└──────────────────────────────────────────────────────────────┘
│                                    │
└──────────── FRB (generado) ────────┘
únicos tipos compartidos

```

---

## 6. Las 5 reglas duras

**R1. Dirección de dependencias (hexagonal).**
`infra → core ← bridge`. Nadie depende de Flutter. Nadie depende de SQLite salvo
`infra`. Nadie depende de `infra` salvo `bridge`. El compilador lo garantiza porque
son crates distintas.

**R2. Cero FFI manual.**
Ni `calloc`, ni `free`, ni handles opacos. Todo por `flutter_rust_bridge`.

**R3. Cero lógica en Dart.**
Si un archivo Dart tiene un `if` sobre reglas del IDE, está en el sitio equivocado.
Dart solo traduce estado de Rust a widgets y eventos a llamadas.

**R4. YAGNI estructural.**
Carpeta nueva → archivo real dentro. Crate nuevo → ADR de 5 líneas. Puerto nuevo →
adapter en la misma iteración. Abstracción nueva → dos implementaciones o un test.

**R5. El contrato se respeta.**
Cambiar lo que Flutter ve de Rust exige pasar por `docs/UI_CONTRACT.md` **antes** de
tocar código. Orden: contrato → Rust → regenerar FRB → Flutter → mock → verde.

---

## 7. Estructura del repo (arranque en cero)

**Estado actual: el repo está vacío salvo este `UQODER.md` y `README.md`.**

```

uqoder-ide/
├── UQODER.md                       # este documento
├── README.md                       # 30 líneas, enlaza aquí
├── Cargo.toml                      # workspace raíz (iter 0)
├── justfile                        # contrato de comandos (iter 0)
├── .gitignore                      # rust + flutter + generated (iter 0)
├── .github/
│   └── workflows/ci.yml            # fmt + clippy + test + analyze (iter 0)
│
├── docs/
│   ├── VISION.md                   # visión de 5 años (iter 0, extraído de aquí)
│   ├── ROADMAP.md                  # iteraciones realistas (iter 0, extraído de aquí)
│   ├── ARCHITECTURE.md             # hexagonal + reglas (iter 0, extraído de aquí)
│   ├── BRIDGE.md                   # receta para añadir una llamada (iter 0)
│   ├── UI_CONTRACT.md              # tabla + reglas evolución (iter 0)
│   ├── UI_PATTERNS.md              # patrones de interacción (iter 3)
│   ├── HARDWARE.md                 # tablet + G99 + limitaciones (iter 0)
│   ├── DATA_MODEL.md               # tablas SQLite (iter 3)
│   └── adr/
│       ├── 001-hexagonal-y-stack.md   # por qué hex + Rust/Flutter (iter 0)
│       └── 002-uqtrad.md              # solución syscalls (iter 0, se implementa iter 6)
│
├── rust/
│   ├── Cargo.toml                  # workspace de crates (iter 0)
│   ├── uqoder-core/                # DOMINIO (iter 0: solo ping)
│   │   ├── Cargo.toml
│   │   └── src/
│   │       ├── lib.rs
│   │       └── ports.rs            # traits (iter 1 en adelante)
│   ├── uqoder-infra/               # ADAPTADORES DRIVEN (nace en iter 1)
│   │   ├── Cargo.toml
│   │   └── src/
│   │       ├── lib.rs
│   │       └── pty.rs              # rescate iter 1
│   └── uqoder-bridge/              # ADAPTADOR DRIVING (iter 0: solo ping)
│       ├── Cargo.toml
│       ├── src/lib.rs
│       └── flutter_rust_bridge.yaml
│
└── app/                            # Flutter, solo presentación (iter 0)
├── pubspec.yaml
└── lib/
├── main.dart               # kIsWeb ? mock : frb
├── api/
│   ├── uqoder_api.dart     # abstract class
│   ├── uqoder_api_frb.dart
│   └── uqoder_api_mock.dart
├── generated/              # FRB, no se toca a mano
└── features/
└── home/
├── home_screen.dart
└── home_view_model.dart

```

**Regla de crecimiento:** `uqoder-infra` **no existe** en la iteración 0. Nace en la 1.
`linux/` no existe hasta la 4. `sqlite.rs` hasta la 3. `DATA_MODEL.md` hasta la 3.
`UI_PATTERNS.md` hasta la 3. Cada carpeta y cada `.md` aparece **cuando tiene código
real dentro**, no antes.

---

## 8. Los archivos `.md` (qué contiene cada uno)

**Cada `.md` se extrae de este documento cuando toca, no se escribe desde cero.**
Una sola fuente de verdad (`UQODER.md`), varios fragmentos para el día a día.

### `README.md` (raíz, ~30 líneas)
Qué es UQODER IDE (2 líneas). Enlace a `UQODER.md`. Cómo correr `just ci` (agente) y
`just ui` / `just app` (humano). 3 comandos de arranque. Nada más.

### `docs/VISION.md` (~1–2 páginas, iter 0)
La tesis: "la tablet es la computadora de desarrollo más subutilizada". Los cuatro
inventos de futuro **válidos en G99**: Cell runtime, Live Native Loop, Intent IDE,
Mesh P2P. **La sección de honestidad radical**: costes reales de `libuqc`, limitaciones
de Live Native Loop, mantenimiento eterno. **Eliminados**: NPU as API, Vulkan Compute.
**NO menciona iteraciones ni roadmap. NO se lee durante la iteración.**

### `docs/ROADMAP.md` (~1 página, iter 0)
Las iteraciones de §13 con criterio de done verificable por cada una. Las estimaciones
realistas. **NO menciona la visión de 5 años.**

### `docs/ARCHITECTURE.md` (~2 páginas, iter 0)
El diagrama hexagonal de §4. Las 5 reglas duras de §6. La tabla de crecimiento de
puertos/adaptadores. La tabla "qué crate puede importar qué":

| Crate | Puede importar | NO puede importar |
|---|---|---|
| `uqoder-core` | `thiserror` (y nada más al inicio) | `uqoder-infra`, `uqoder-bridge`, `rusqlite`, `portable-pty`, `tokio`, `flutter_rust_bridge` |
| `uqoder-infra` | `uqoder-core`, `rusqlite`, `portable-pty`, `tokio`, `serde` | `uqoder-bridge`, `flutter_rust_bridge` |
| `uqoder-bridge` | `uqoder-core`, `uqoder-infra`, `flutter_rust_bridge` | (nada de Flutter/Dart directo) |
| `app/` (Dart) | `package:flutter/*`, `package:xterm/*`, `package:flutter_rust_bridge/*`, `generated/*`, `api/*`, `features/*` | `dart:ffi`, `dart:io` en `features/` |

Esta tabla se convierte en CI real con `cargo-deny` o un test de arquitectura.

### `docs/BRIDGE.md` (~1 página, iter 0)
Qué es FRB, por qué y no FFI manual. **Receta de 4 pasos para añadir una llamada**:
(1) fila en `UI_CONTRACT.md`, (2) caso de uso en `uqoder-core`, (3) `#[frb]` en
`uqoder-bridge/src/api/`, (4) `just regen-bridge` → `just analyze` → actualizar mock.
Ejemplo completo con `ping()`. Manejo de errores: enum `UqoderError` en Rust,
excepciones tipadas en Dart. Streams: `StreamSink<T>` para terminal, `Stream` en Dart.

### `docs/UI_CONTRACT.md` (~media página al inicio, iter 0)
La tabla con una sola fila: `HomeScreen | PingResult | ping()`. Las 5 reglas de
evolución de §10. Los 5 estados obligatorios del mock por tipo. **Crece con cada
widget nuevo. Es la fuente de verdad del contrato.**

### `docs/UI_PATTERNS.md` (nace en iter 3)
Los patrones de interacción de §11: Now Surface, Omnibar, Live Strip, Sessions,
Gesture Layers, Live Preview. Cada uno con su iteración asignada y su justificación.
**No es un catálogo de widgets, es un catálogo de patrones.** No se crea hasta iter 3.

### `docs/HARDWARE.md` (iter 0, ~1 página)
La tablet objetivo (Helio G99, 8GB). Lo que el chip puede y no puede (sin NPU, sin
Vulkan útil). La RAM disponible y cómo se reparte. Las consecuencias sobre performance
(`uqtrad`/`mold`/`sccache` obligatorios). **Se actualiza cuando cambie el hardware
objetivo, no antes.**

### `docs/DATA_MODEL.md` (nace en iter 3)
Diagrama Mermaid de las tablas SQLite. Esquema con tipos. Política de migraciones
(`PRAGMA user_version`). Qué vive en SQLite y qué no (workspace del usuario sí; rootfs
desechable, no).

### `docs/adr/` (una decisión por archivo, ~15 líneas)
**`001-hexagonal-y-stack.md`** (iter 0) — Por qué hexagonal, por qué Rust motor +
Flutter vista, por qué no Kotlin/Compose como JCode.

**`002-uqtrad.md`** (iter 0, se implementa iter 6) — Traducción in-process de syscalls:
LD_PRELOAD + ELF rewrite + SIGSYS. Costes, límites, orden de implementación.

**`003-proot-y-rootfs.md`** (iter 4) — Por qué `proot` + Alpine y no `chroot` ni VM.

---

## 9. El contrato de comandos (`justfile`)

El agente **solo** ejecuta "Agente". El humano ejecuta "Humano". Sin excepciones.

```make
default:
    @just --list

# ═══════════════════════════════════════════════════════════
# AGENTE — el agente ejecuta estos. Verdes en segundos.
# ═══════════════════════════════════════════════════════════

check:
    cd rust && cargo check --workspace

test:
    cd rust && cargo test --workspace

clippy:
    cd rust && cargo clippy --workspace --all-targets -- -D warnings

fmt:
    cd rust && cargo fmt --all

fmt-check:
    cd rust && cargo fmt --all -- --check

analyze:
    cd app && flutter analyze

test-ui:
    cd app && flutter test

regen-bridge:
    cd app && flutter_rust_bridge_codegen generate

ci: fmt-check clippy test analyze
    @echo "CI local OK"

# ═══════════════════════════════════════════════════════════
# HUMANO — solo el humano ejecuta estos.
# ═══════════════════════════════════════════════════════════

ui:
    cd app && flutter run -d chrome --dart-define=USE_MOCK=true

app:
    cd app && flutter run -d android

build-apk:
    cd app && flutter build apk --release

fetch-alpine:
    mkdir -p ~/.cache/uqoder
    test -f ~/.cache/uqoder/alpine-x86_64.tar.gz || \
      curl -fL -o ~/.cache/uqoder/alpine-x86_64.tar.gz \
        https://dl-cdn.alpinelinux.org/alpine/v3.20/releases/x86_64/alpine-minirootfs-3.20.3-x86_64.tar.gz
    @echo "Alpine listo en ~/.cache/uqoder/"
```

Los 3 carriles de trabajo

Carril Comando Tiempo Quién Para qué
Rust just test 2–10s Agente Dominio, casos de uso, adaptadores
UI just ui 1–2s (hot reload) Humano Widgets, layout, colores
Android just app 3–5 min (tablet G99) Humano Validación de integración real

Regla mental:

Web = "¿se ve bien?" · Rust tests = "¿funciona bien?" · Android = "¿funciona y se ve bien juntos?"

---

10. docs/UI_CONTRACT.md — el contrato visual

Un solo documento, una tabla. Crece cuando crece la UI, no antes.

Componente Flutter Lee de Rust Emite a Rust
HomeScreen PingResult ping()
(se añade una fila por cada widget nuevo)

Las 5 reglas de evolución

1. Cambios aditivos por defecto. Añadir un campo no rompe. Cambiar un tipo, sí.
2. Deprecación antes de borrado. #[deprecated] durante una iteración, luego se quita.
3. El contrato se versiona por dominio. terminal_api v1 → v2, independiente.
4. El mock nunca queda atrás. Si no compila, flutter analyze falla.
5. Cada widget tiene test de humo con los estados del mock. Nada de golden tests frágiles.

Los 5 estados obligatorios del mock por tipo

normal(), empty(), error(), loading(), longContent().
Si un widget se ve bien con esos 5, se verá bien con datos reales.

---

11. Patrones de interfaz (la capa innovadora)

La innovación no está en widgets exóticos. Está en qué patrones de interacción permite
tu arquitectura y no permite un IDE de escritorio. Tres ventajas técnicas únicas:

1. Rust streamea estado continuamente (FRB StreamSink). No hay request/response
   como VS Code o JetBrains.
2. Hay un daemon persistente (Foreground Service). El IDE "sigue vivo" cuando no
   lo miras.
3. La tablet está siempre contigo. No es un desktop que abres, es un contexto que retomas.

La limitación → ventaja (tablet)

Limitación Ventaja si la diseñas bien
Pantalla 11" (no 27") 2–3 paneles simultáneos en landscape, foco único en portrait
Touch + stylus Gestos en vez de clicks de precisión. Stylus para selección fina
Context switches Sessions vivas (8GB lo permite), no "archivos abiertos"
Daemon siempre vivo Estado en vivo, no "refresh"
Hardware real La app que compilas se ve funcionando, no en emulador

Los 6 patrones

1. The Now Surface (iter 3).
Al abrir la app no ves archivos, ves lo que importa ahora: sesión anterior, tests
fallando, build en progreso, diff pendiente. Es un dashboard de estado en vivo, no un
file tree. Rust streamea NowState cada segundo.

2. The Omnibar (iter 4).
Una sola barra arriba, siempre visible, tipo Raycast. "run tests", "open main.rs",
"git commit". Sugerencias contextuales filtradas por lo que Rust sabe. En landscape
se convierte en command palette flotante (Ctrl+Shift+P).

3. The Live Strip (iter 3).
Franja delgada siempre visible: build progress, test status, git branch, métricas CPU/RAM
del rootfs. Cada elemento tappable. Vibra cuando falla un test, pulsa cuando compila.
Rust streamea LiveState continuamente.

4. Sessions, not files (iter 4).
No "abres archivos", retomas sesiones: tarea + archivos + terminal + branch + tests.
3–4 sesiones vivas simultáneas (8GB lo permite). Session Tabs visibles como pestañas
de navegador con color de estado (🟢 activa, 🟡 build, 🔴 error, ⚪ background).

5. Gesture Layers en el editor (iter 5).
Swipe up: outline. Swipe down: docs. Swipe left: git diff. Swipe right: terminal.
Long-press: peek de definición. Stylus con tres dedos: variantes más precisas.
El mismo espacio se reutiliza sin cambiar de pantalla.

6. Live Preview-in-Place (iter 6+).
Cuando compilas el proyecto del usuario, abres una pestaña de preview que renderiza
la app dentro del propio IDE. Interactúas, ves logs, haces cambios, recompilas.
Es el Live Native Loop empezando por lo alcanzable.

Layout adaptativo (landscape vs portrait)

```
LANDSCAPE (tablet típica)
┌──────────┬─────────────────────┬────────────┐
│ File     │                     │ Terminal   │
│ Tree     │      Editor         │            │
│          │                     │            │
│ Sessions │                     │ Build log  │
│ ──────── │                     │            │
│ ⚡ fix   │                     │            │
│ 🔴 auth  │                     │            │
├──────────┴─────────────────────┴────────────┤
│ 🟢 Rust · ⚡12% · 🧠340MB · ⑂ main · 2 err │
└─────────────────────────────────────────────┘

PORTRAIT (o ventana pequeña)
┌─────────────────────────┐
│  🔍 Omnibar             │
├─────────────────────────┤
│                         │
│    Un solo panel        │
│    (swipe entre capas)  │
│                         │
├─────────────────────────┤
│ 🟢 Status bar compacta  │
└─────────────────────────┘
```

Landscape completo, portrait minimalista. El mismo código Flutter, dos layouts
según MediaQuery.orientation. Esto es lo que un móvil no permite y una tablet sí.

Stylus + teclado físico (iter 5)

Stylus:

1. Selección precisa de código sin zoom (Rust con lifetimes donde cada carácter cuenta).
2. Anotaciones que Rust guarda como metadata del archivo (no modifican el código).
3. Gestos de tres dedos más precisos que con dedo.

Teclado físico: si Configuration.keyboard != KEYBOARD_NOKEYS, activar modo dual:

· Con teclado: atajos VS Code-like (Ctrl+P, Ctrl+Shift+F, F5).
· Sin teclado: Omnibar + gestos.

Layout engine: 3 niveles, no uno

No llegar al nivel 3 desde el principio. Cada nivel verde antes del siguiente.

Nivel Qué hace Iter Esfuerzo
1. Layouts conmutables Botón rota entre 3 layouts predefinidos. Cero drag. 4 2-3 días
2. Splits redimensionables Splitter entre paneles, persiste ratio. Cero drag entre paneles. 5 2-3 días
3. Drag-drop con auto-ajuste Drops en bordes, intercambios, tabs. 6+ 3-4 semanas

Regla dura: Nivel 1 y 2 se entregan antes de tocar Nivel 3. Porque los Niveles
1+2 ya se sienten modernos y flexibles y no cuestan el 80% del tiempo.

Rust aporta solo: PanelId enum + save_layout(json) / load_layout() -> json.
El árbol de splits vive en Flutter. Cero lógica de layout en Rust.

Lo que NO hay que hacer (cementerio de IDEs móviles)

· Sidebar de archivos con scroll → Now Surface + Omnibar.
· Tabs de archivos arriba → Sessions + Session Tabs.
· Paneles múltiples simultáneos en móvil → Gesture Layers en portrait.
· Hover tooltips → long-press peek.
· Fuentes pequeñas densidad desktop → tipografía grande, zoom por gesto.
· Botones de toolbar arriba → Omnibar + Live Strip.
· Menús hamburguesa → Omnibar.
· Animaciones decorativas → solo animaciones que comunican estado.

La regla final

Si un patrón de UI necesita que el usuario "haga refresh", no es innovador, es
un port de escritorio. La innovación es que el estado siempre está vivo porque
Rust nunca deja de emitirlo.

---

12. El ciclo de trabajo

Cambio tipo A: solo UI (80% de las tareas visuales)

```
1. ¿Está en UI_CONTRACT.md?            → sí, el campo ya existe en Rust.
2. Editas app/lib/features/<dominio>/   → widgets, colores, padding.
3. just analyze                          → 5s.
4. just ui (humano)                      → hot reload, 1s.
5. just test-ui                          → verde.
6. Commit. Rust no se ha tocado.
```

Cambio tipo B: toca el contrato (20%)

```
1. ¿Está en UI_CONTRACT.md?            → no.
2. Añades la fila en UI_CONTRACT.md.
3. Rust: campo nuevo + #[test] en uqoder-core.
4. just test                             → 3s.
5. just regen-bridge                     → 10s.
6. just analyze                          → mock deja de compilar (correcto).
7. Añades el campo al mock (5 estados).
8. just ui (humano)                      → ves el resultado.
9. just analyze                          → verde.
10. Commit.
```

Cambio tipo C: solo Rust (backend puro)

```
1. Editas rust/uqoder-core/ o rust/uqoder-infra/.
2. just test                             → segundos.
3. just clippy                           → 3s.
4. Commit. Flutter no se ha tocado.
```

Nunca existe un cambio tipo D ("toqué algo y se rompió sin saber por qué").

---

13. Las iteraciones

Cada iteración tiene un objetivo único, un criterio de done verificable y una
estimación realista. Si tarda el doble, se para y se revisa, no se sigue.

Iteración 0 — Esqueleto hexagonal (medio día)

Objetivo: botón en Flutter que llama a Rust y recibe "pong". En Android real.
En web, "pong (mock)". El repo está vacío al empezar.

Hitos (en orden, cada uno verde antes del siguiente):

1. Rust mínimo. cargo new --lib rust/uqoder-core con pub fn ping() -> String { "pong".into() } + #[test]. cargo test verde. Sin deps externas.
2. Bridge mínimo. cargo new --lib rust/uqoder-bridge con #[frb] pub fn ping() -> String que llama a uqoder_core::ping(). FRB configurado. just regen-bridge produce app/lib/generated/.
3. Flutter con mock. app/ con UqoderApi (abstract), _Frb, _Mock. main.dart con kIsWeb ? mock : frb. HomeScreen con botón y texto. just analyze verde. just ui funciona en Chrome.
4. Modo real en Android. Humano: just app muestra "pong" real (no mock).
5. Infraestructura. justfile, CI, docs/HARDWARE.md, docs/VISION.md (sin NPU/Vulkan), docs/ROADMAP.md, docs/ARCHITECTURE.md, docs/BRIDGE.md, docs/UI_CONTRACT.md, adr/001-hexagonal-y-stack.md, adr/002-uqtrad.md. just ci verde. Tag v0.0.1.

Done: just ci verde en <10s, just ui muestra mock, just app muestra "pong" real.

Fuera: uqoder-infra (no existe aún), PTY, SQLite, workspace, proot.

---

Iteración 1 — Terminal nativo (un fin de semana)

Objetivo: abrir un shell dentro del sandbox de Android y ver la salida en Flutter,
sin polling.

Qué se construye:

· uqoder-core/src/ports.rs — trait TerminalPort { spawn, write, resize, kill, output_stream }.
· uqoder-infra/ nace aquí con pty.rs — rescate del uqoder-runtime anterior
  (cola acotada, backpressure, catch_unwind).
· uqoder-core — caso de uso open_terminal(port) con FakeTerminal para tests.
· uqoder-bridge — StreamSink<TerminalOutput> + send_key() + resize().
· Flutter — TerminalView, TerminalViewModel, TerminalMock con 5 estados.
· docs/UI_CONTRACT.md — fila TerminalView.

Done:

· just test verde: test de pty.rs con PTY real y test del caso de uso con FakeTerminal.
· Humano: just app abre shell, ls responde en <100ms.
· Humano: just ui muestra el mock con los 5 estados sin romperse.

---

Iteración 2 — Workspace (un fin de semana)

Objetivo: navegar y abrir archivos del sandbox de la app en Flutter.

Qué se construye:

· uqoder-core/ports.rs — trait WorkspacePort.
· uqoder-infra/fs.rs — leer, escribir atómico (tmp + rename), listar, crear carpetas.
· uqoder-core/workspace.rs — casos de uso list_dir, read_file, write_file.
· uqoder-bridge — list_workspace(), read_file(), write_file().
· Flutter — FileTree, EditorPane básico (solo lectura).
· docs/UI_CONTRACT.md — 2 filas nuevas.

Done:

· just test verde: fs.rs contra tmpdir, caso de uso con FakeWorkspace.
· Humano: just app navega workspace, abre archivo, lo ve.

---

Iteración 3 — Persistencia SQLite + Now Surface (medio fin de semana)

Objetivo: guardar settings y archivos recientes entre sesiones. Mostrar dashboard
de estado en vivo al abrir la app.

Qué se construye:

· uqoder-core/ports.rs — trait DbPort.
· uqoder-infra/sqlite.rs — rusqlite bundled + migraciones con PRAGMA user_version.
· uqoder-infra/migrations/001_init.sql.
· uqoder-bridge — get_setting, set_setting, recent_files, StreamSink<NowState>.
· Flutter — Now Surface (patrón 1) + Live Strip (patrón 3).
· docs/DATA_MODEL.md nace aquí con diagrama Mermaid.
· docs/UI_PATTERNS.md nace aquí con los 6 patrones documentados.

Done:

· just test verde: SQLite :memory: y tmpfile.
· Humano: Now Surface muestra sesión anterior, archivos recientes, build status.
· Humano: Live Strip visible en landscape y portrait.

---

Iteración 4 — Linux embebido + Sessions (dos fines de semana)

Objetivo: rootfs Alpine corriendo dentro de Android vía proot, con shell propio.
Sessions vivas y Session Tabs.

Qué se construye:

· uqoder-core/ports.rs — trait LinuxPort { install_rootfs, start_shell, stop_shell }.
· uqoder-infra/linux/rootfs.rs — extraer tarball.
· uqoder-infra/linux/proot.rs — invocar proot.
· uqoder-bridge — install_rootfs(), start_shell(), stop_shell(), activate_session(id), StreamSink<SessionList>.
· Foreground Service en Android (lado Flutter/Android).
· Flutter — Sessions (patrón 4) + Omnibar (patrón 2) + Nivel 1 layout conmutable.
· docs/adr/003-proot-y-rootfs.md.

Done:

· just test verde con Alpine real (just fetch-alpine, cargo test -- --ignored).
· Humano: instala Alpine, abre shell, cat /etc/alpine-release funciona.
· Humano: 3 sesiones vivas simultáneas, cambio instantáneo entre ellas.
· Humano: Omnibar sugiere comandos contextuales.

---

Iteración 5 — Editor + LSP + Splits + Stylus (dos-tres semanas)

Objetivo: buffer editable con undo/redo, syntax highlighting, LSP en Rust. Nivel 2
de layout (splits redimensionables). Stylus + teclado físico.

Qué se construye:

· uqoder-core/editor.rs — buffer, cursor, undo/redo.
· uqoder-infra/lsp.rs — cliente LSP mínimo.
· Flutter — EditorPane completo, Gesture Layers (patrón 5), Nivel 2 layout,
  detección de stylus y teclado físico.

Done:

· Humano: editas, undo/redo, autocompletado.
· Humano: splits redimensionables con ratio persistido.
· Humano: stylus selecciona código con precisión.
· Humano: teclado físico activa atajos VS Code-like.

---

Iteración 6 — Package manager + uqtrad + Live Preview (a evaluar tras iter 5)

Tres cosas aquí, y solo una se hace si la anterior está verde:

1. uqoder-infra/linux/pkg.rs — llamar apk dentro del rootfs.
2. uqtrad — traducción in-process de syscalls (ver adr/002-uqtrad.md).
3. Live Preview (patrón 6) + Nivel 3 layout (drag-drop).

Regla: si uqtrad no está verde al cerrar, se queda como experimento y no entra en
main. La iteración 5 no se retrasa por esto. Nivel 3 de layout solo si Niveles 1+2
demuestran que el usuario lo pide.

---

Iteraciones 7+ — Se definen cuando llegue el momento

Aquí viven las cosas de VISION.md: Live Native Loop completo, Cell Artifact, Mesh P2P.
No se planean ahora. Se planean cuando iter 6 esté cerrada y sepas qué es lo
siguiente más barato y valioso.

---

14. Instrucciones para el agente CLI

Esto es lo que le pegas al agente al empezar cada sesión. Cambia solo la línea
"Iteración actual".

```
Contexto: UQODER IDE. Arquitectura hexagonal. Rust motor + Flutter vista.
Hardware objetivo: tablet Android Helio G99 + 8GB RAM (sin NPU).
Lee UQODER.md completo antes de tocar nada.
Lee docs/UI_CONTRACT.md antes de tocar Flutter.
Lee docs/ARCHITECTURE.md para los detalles del hexágono.

Iteración actual: <0/1/2/...>

REGLAS DURAS (violarlas es un bug):
- Solo tocas archivos dentro de rust/ y app/lib/. NUNCA app/android/,
  nunca pubspec.yaml sin ADR.
- Respetas la dirección hexagonal: infra → core ← bridge. Nada más.
  uqoder-core NO importa nada de uqoder-infra ni de uqoder-bridge.
- Ejecutas SOLO: just check, just test, just clippy, just fmt, just analyze,
  just test-ui, just regen-bridge, just ci.
- NUNCA ejecutas: just ui, just app, just build-apk, just fetch-alpine.
- Cero dart:ffi, cero dart:io en app/lib/presentation/ ni app/lib/features/.
- Cero lógica de negocio en app/lib/features/. Solo mapeo de estado a props.
- Si necesitas una carpeta nueva: escribe la fila en UI_CONTRACT.md primero.
- Si necesitas un crate nuevo: ADR de 5 líneas primero, espera aprobación.
- Si necesitas un puerto nuevo: adapter en infra en la misma iteración. YAGNI.
- Si un archivo pasa de ~300 líneas, pártelo. Si no, no.
- Si un test falla por entorno (red, permisos), reescríbelo, no lo skipees.

CICLO POR TAREA:
1. Identifica si es cambio tipo A (solo UI), B (toca contrato) o C (solo Rust).
2. Sigue el ciclo correspondiente de UQODER.md §12.
3. Al terminar, just ci debe estar verde.
4. Reporta: archivos tocados, tests ejecutados, criterio de done cumplido.

NO HAGAS:
- Añadir features de VISION.md sin iteración asignada.
- Implementar NPU o Vulkan Compute (no existen en el hardware objetivo).
- Crear carpetas vacías "por si acaso".
- Refactorizar código que no toca tu tarea.
- Añadir dependencias sin justificar en ADR.
- Implementar un puerto sin su adapter o un adapter sin su puerto.
- Añadir patrones de UI_PATTERNS.md antes de su iteración asignada.
```

---

15. Anti-patrones (lo que rompió el proyecto anterior)

Anti-patrón Por qué rompe Cómo lo evita UQODER IDE
Lógica de negocio en application/ de Dart Acopla Flutter al dominio R1 + R3: la lógica vive en uqoder-core
dart:ffi manual con calloc/free Fugas y crashes nativos R2: FRB generado
Polling cada 16ms para output del PTY Batería, latencia Iter 1: StreamSink
Tests de arquitectura que aprueban flutter/foundation en application/ El test valida lo que hay, no lo que debe haber R1: el compilador garantiza
30 archivos y 15 crates antes de tener código Desmadre R4: YAGNI estructural
VISION.md mezclado con ROADMAP.md El roadmap promete lo que la visión sueña §16: separación dura
Cada cambio requiere recompilar Android Horas perdidas 3 carriles separados (§9)
Agente ejecuta flutter build apk Esperas de 5 min por tontería §14: agente nunca compila Android
Puerto sin adapter o adapter sin puerto Abstracciones vacías §4: aparecen juntos en la misma iteración
uqoder-infra importa uqoder-bridge Rompe hexagonal R1: dirección infra → core ← bridge
Prometer NPU/Vulkan sin hardware Humo §2: fuera del roadmap
Drag-drop antes de layouts conmutables 80% del tiempo, 20% del valor §11: 3 niveles ordenados
Sidebar de archivos en móvil No cabe, hostil §11: Now Surface + Omnibar

---

16. La separación VISION.md ↔ ROADMAP.md

VISION.md contiene lo que el proyecto quiere ser en 5 años: Cell runtime, Live
Native Loop, Intent IDE, Mesh P2P. Eliminados: NPU as API, Vulkan Compute (no
existen en G99). No se lee durante la iteración.

ROADMAP.md contiene las 7 iteraciones de §13. No menciona la visión.

Se juntan solo en las retrospectivas, cuando decides qué trozo de la visión es la
siguiente iteración. Si el ROADMAP deja de servir, se reescribe, no se le mete un
trozo de VISION a la fuerza.

---

17. ADRs registrados

ADR Tema Iteración
001-hexagonal-y-stack.md Por qué hexagonal, Rust motor + Flutter vista 0 (se escribe)
002-uqtrad.md Traducción in-process de syscalls 0 (se escribe), 6 (se implementa)
003-proot-y-rootfs.md Por qué proot + Alpine y no chroot ni VM 4

---

18. Glosario

· ADR: Architecture Decision Record. Un archivo por decisión, ~15 líneas.
· Adapter (driven): implementación concreta de un port. Vive en uqoder-infra.
· Adapter (driving): traductor de "llamadas externas" a "llamadas al dominio".
  Vive en uqoder-bridge.
· Cell (visión): unidad atómica de ejecución en la visión de 5 años. No es código.
· Carril: uno de los 3 flujos de trabajo (Rust / UI / Android).
· Contrato: lo que Flutter ve de Rust. Vive en UI_CONTRACT.md.
· Hexagonal: arquitectura ports & adapters. Dominio en el centro, puertos como
  traits, adaptadores en los bordes. Ver §4.
· Mock: implementación falsa de UqoderApi para web. Devuelve 5 estados por tipo.
· Motor: todo lo que está en rust/.
· Port: trait definido en uqoder-core que describe lo que el dominio necesita.
· Vista: todo lo que está en app/.
· uqtrad: traductor in-process de syscalls para eliminar el coste de ptrace.
  Ver adr/002-uqtrad.md.

---

19. El compromiso

Arquitectura hexagonal: puertos en core, adaptadores en infra, driving en bridge.
La visión es de 5 años. La iteración es de 2 semanas.
El ROADMAP no menciona la visión. La visión no menciona el ROADMAP.
Cada iteración deja el repo más verde, no más grande.
Si el agente tarda más de lo estimado, se para. No se sigue "porque ya casi".
Si una carpeta no tiene código real, no existe.
Si un port no tiene adapter, no es un port todavía: es una idea.
Si un patrón de UI necesita "refresh", no es innovador, es un port de escritorio.
Si el hardware no tiene NPU, no se promete NPU.

---

Última actualización: MVP local en recuperación desde un scaffold FRB incompleto.
Alcance vigente: workspace + editor básico + terminal PTY + SQLite/sesiones, sin proot ni LSP.
Hardware objetivo: tablet Helio G99 + 8GB RAM.
Siguiente hito: base compilable y vertical `ping` real/mock; después cada capacidad del MVP con tests.

```

Ese es el documento completo actualizado. Los cambios respecto a la versión anterior:

**Hardware y visión (corregido):**
- Sección 2 nueva, dedicada al hardware objetivo (G99, 8GB, sin NPU, sin Vulkan útil).
- `VISION.md` corregido: eliminados NPU as API y Vulkan Compute, que no existen en G99.
- Añadido `docs/HARDWARE.md` como documento de iteración 0.
- Frase de posicionamiento nueva centrada en "tablet de 250€".

**Patrones de UI (nuevo):**
- Sección 11 completa con los 6 patrones: Now Surface, Omnibar, Live Strip, Sessions, Gesture Layers, Live Preview.
- Layout adaptativo landscape/portrait con diagrama.
- Stylus + teclado físico documentados.
- Layout engine en 3 niveles con iteraciones asignadas.
- Cementerio de IDEs móviles (lo que NO hacer).
- `docs/UI_PATTERNS.md` como documento nuevo que nace en iter 3.

**Roadmap ajustado:**
- Iter 3 añade Now Surface + Live Strip.
- Iter 4 añade Sessions + Omnibar + Nivel 1 layout.
- Iter 5 añade Gesture Layers + Nivel 2 layout + stylus + teclado.
- Iter 6 añade Live Preview + Nivel 3 layout + uqtrad.
- Estimaciones de Android ajustadas a G99 (3-5 min, no 2-5).

**Reglas ampliadas:**
- Instrucciones al agente añaden: "no implementar NPU/Vulkan", "no añadir patrones de UI antes de su iteración".
- Anti-patrones añaden: "prometer NPU sin hardware", "drag-drop antes de layouts conmutables", "sidebar en móvil".

Guárdalo, haz commit, y arranca el hito 1 de iteración 0: `cargo new --lib rust/uqoder-core` con `ping()` y `#[test]`. `cargo test` verde. Nada más. Cuando esté, pasamos al hito 2.
