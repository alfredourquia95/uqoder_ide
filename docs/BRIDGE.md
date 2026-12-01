# Añadir una llamada Rust ↔ Flutter

1. Añadir primero la fila y los tipos a `docs/UI_CONTRACT.md`.
2. Implementar el caso de uso y sus tests en `uqoder-core`; si necesita IO, definir el puerto y su adaptador real en `uqoder-infra` durante el mismo cambio.
3. Añadir la función de borde bajo `rust/uqoder-bridge/src/api/`. El bridge compone adaptadores y traduce errores, pero no contiene reglas de negocio.
4. Ejecutar `flutter_rust_bridge_codegen generate` desde `app/` con codegen **2.11.1**.
5. Actualizar `UqoderApi`, el adaptador FRB y el mock en el mismo cambio.
6. Ejecutar tests Rust, `flutter analyze` y `flutter test`.

## Instalación aislada del generador

```sh
mkdir -p .tools/cargo-home .tools/frb
CARGO_HOME="$PWD/.tools/cargo-home" cargo install \
  --root "$PWD/.tools/frb" --version 2.11.1 --locked \
  flutter_rust_bridge_codegen
export PATH="$PWD/.tools/frb/bin:$PATH"
```

No se escribe FFI manual ni se editan los archivos generados. Los streams usan `StreamSink<T>` en Rust y `Stream<T>` en Dart. Los fallos se traducen en `app/lib/api/` a `UqoderApiException` para que los widgets no dependan de tipos FRB.
