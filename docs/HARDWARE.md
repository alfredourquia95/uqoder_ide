# Hardware objetivo

Tablet Android con MediaTek Helio G99 y 8 GB RAM. El MVP está limitado a capacidades disponibles sin root ni servicios externos: filesystem privado, PTY del sistema, SQLite y Flutter/Rust ARM64.

- No se presupone NPU accesible ni Vulkan Compute.
- La salida del terminal usa streaming y cola acotada para no consumir batería con polling.
- Los documentos están limitados a 8 MiB y la entrada de terminal a 64 KiB por operación.
- Las pruebas de integración y el rendimiento final deben comprobarse en la tablet; un test verde en desktop no sustituye esa validación.
- GitHub Actions compila la APK ARM64; la validación visual, táctil y de integración en la tablet sigue siendo una tarea humana.
