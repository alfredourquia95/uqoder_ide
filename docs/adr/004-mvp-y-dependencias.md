# ADR 004: MVP local y dependencias de plataforma

- **Estado:** aceptado.
- **Contexto:** el objetivo cambió de una demo `ping` a un MVP con workspace, editor, terminal y persistencia.
- **Decisión:** usar `portable-pty` para PTY, `rusqlite` bundled para persistencia y `path_provider` en la capa API Flutter para localizar directorios privados de la app. `anyhow` se limita al borde FRB para transportar errores.
- **Consecuencias:** core conserva solo `thiserror`; las rutas de plataforma no entran en features. No se añaden `crop`, proot, LSP ni otras dependencias futuras hasta tener un caso de uso y pruebas.
- **Alternativas:** rutas Android hardcodeadas o FFI/SQL manual se rechazan por frágiles y romper la arquitectura.
