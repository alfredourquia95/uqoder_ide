default:
    @just --list

# AGENTE: comprobaciones automatizadas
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

ci: fmt-check clippy test analyze test-ui
    @echo "CI local OK"

# HUMANO: validación interactiva
ui:
    cd app && flutter run -d chrome --dart-define=USE_MOCK=true

app:
    cd app && flutter run -d android

build-apk:
    cd app && flutter build apk --release
