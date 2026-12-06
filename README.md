# Sistema Integral de Gestión de Biblioteca

Proyecto práctico del Grupo 2 de Programación Multiplataforma. Gestiona el catálogo, los lectores, el inventario y la circulación de ejemplares de una biblioteca.

**Integrantes:** el historial de Git identifica a Maria, Josue y `castilloemerson266-bot`. Faltan los nombres completos confirmados para la entrega.

**Plataforma de demostración:** web con Chrome. El repositorio también incluye configuración de Firebase para Android y Windows.

**Tecnologías:** Flutter, Dart, Material 3, Firebase CLI, FlutterFire CLI, `firebase_core` y `cloud_firestore`.

## Módulos

- **Dashboard:** diez indicadores de catálogo, inventario, lectores, préstamos y devoluciones.
- **Libros:** catálogo, búsqueda, filtros, edición, disponibilidad e historial.
- **Autores y géneros:** administración y consulta de libros asociados.
- **Lectores:** administración, activación e historial individual.
- **Préstamos y devoluciones:** registro, consulta y correcciones controladas.
- **Reportes:** préstamos y devoluciones por fechas, vencidos, cinco libros más prestados, títulos por género e historial por lector.

## Colecciones

| Colección | Campos principales |
|---|---|
| `libros` | `titulo`, `isbn`, `descripcion`, `editorial`, `autorId` y `generoId` (texto), `anio`, `cantidadTotal` y `cantidadDisponible` (entero), `activo` (booleano) |
| `autores` | `nombre`, `nacionalidad`, `biografia` (texto) |
| `generos` | `nombre`, `descripcion` (texto) |
| `lectores` | `nombre`, `codigo`, `correo`, `telefono` (texto), `fechaRegistro` (Timestamp), `activo` (booleano) |
| `prestamos` | `lectorId`, `libroId`, `estado`, `observaciones` (texto), `fechaPrestamo` y `fechaLimite` (Timestamp), `fechaDevolucion` (Timestamp opcional en datos históricos) |
| `devoluciones` | `prestamoId`, `condicion`, `observaciones` (texto), `fechaDevolucion` (Timestamp), `diasRetraso` (entero) |

```mermaid
erDiagram
    AUTORES ||--o{ LIBROS : autorId
    GENEROS ||--o{ LIBROS : generoId
    LIBROS ||--o{ PRESTAMOS : libroId
    LECTORES ||--o{ PRESTAMOS : lectorId
    PRESTAMOS ||--o| DEVOLUCIONES : prestamoId
```

## Transacciones

Al prestar, `runTransaction` comprueba que el libro y el lector estén activos y que haya ejemplares disponibles. La misma transacción crea el préstamo y descuenta un ejemplar.

Al devolver, `runTransaction` verifica el estado del préstamo y el inventario, calcula el retraso, crea la devolución con el ID del préstamo, marca el préstamo como devuelto y repone un ejemplar. El ID determinista y la comprobación del estado evitan duplicados. Las correcciones posteriores solo modifican la condición y las observaciones. El estado vencido se calcula a partir de la fecha límite.

## Configurar y ejecutar

1. Instala Flutter, Chrome, Firebase CLI y FlutterFire CLI. Ejecuta `flutter doctor` para comprobar el entorno.
2. Para usar el proyecto Firebase del grupo, conserva `lib/firebase_options.dart` y solicita acceso al equipo. Para configurar otro proyecto, habilita Cloud Firestore y ejecuta `flutterfire configure --project ID_DEL_PROYECTO`.
3. Si todavía existe la colección `autores ` con espacio final, migra sus documentos antes de probar el catálogo. El script `scripts/migrar_autores.cjs` requiere Node.js, el paquete `firebase-admin` y Application Default Credentials con acceso al proyecto. Ejecuta `node scripts/migrar_autores.cjs ID_DEL_PROYECTO` para ver la vista previa. Agrega `--aplicar` para copiar los documentos con sus IDs originales.
4. Revisa [firestore.rules](firestore.rules) y la fecha de expiración antes de desplegar con `firebase deploy --only firestore:rules --project ID_DEL_PROYECTO`. La ventana temporal permite acceso sin autenticación a las seis colecciones, solo para datos ficticios, hasta el 10 de diciembre de 2026 a las 00:00 UTC. Retira el acceso al terminar la evaluación.
5. Ejecuta los siguientes comandos desde la raíz del repositorio.

```sh
flutter pub get
flutter run -d chrome
flutter analyze
flutter test
```

## Datos de prueba y capturas

Conteos consultados en Firestore el 2 de diciembre de 2026:

| Dato | Mínimo | Encontrados |
|---|---:|---:|
| Libros | 15 | 4 |
| Autores | 8 | 0 en `autores`, 2 en `autores ` |
| Géneros | 5 | 3 |
| Lectores | 10 | 2 |
| Préstamos | 12 | 2 |
| Devoluciones | 5 | 1 |
| Préstamos vencidos sin devolución | 2 | 0 |
| Libros con disponibilidad cero | 2 | 0 |
| Lectores inactivos | 1 | 1 |

### Capturas

Dashboard de la compilación web ejecutada en Chrome, con los indicadores de Firestore.

![Dashboard de la biblioteca](docs/capturas/dashboard.png)

Pendiente incorporar capturas del catálogo, préstamos, devoluciones y reportes para la entrega final.
