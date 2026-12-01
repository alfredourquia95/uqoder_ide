# Modelo de datos del MVP

SQLite pertenece a `uqoder-infra`; el dominio nunca recibe SQL ni una conexión.

```mermaid
erDiagram
    SESSION {
        INTEGER id PK
        TEXT workspace_root
        TEXT active_file
        INTEGER updated_at
    }
    RECENT_FILE {
        TEXT path PK
        INTEGER position
        INTEGER opened_at
    }
    SETTING {
        TEXT key PK
        TEXT value
    }
```

- Hay una única fila de sesión local (`id = 1`) por base de datos.
- Los recientes son rutas relativas al workspace, ordenados por apertura y limitados por core.
- `active_file` puede ser NULL. Los procesos de terminal no se serializan porque no sobreviven al reinicio.
- La raíz del workspace y la base de datos se almacenan por separado; el contenido del usuario permanece en archivos, no en SQLite.
- Migraciones con `PRAGMA user_version`; la versión inicial es 1 y se aplica dentro de una transacción.
