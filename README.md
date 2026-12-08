# Sistema Integral de Gestión de Biblioteca

Proyecto práctico del Grupo 2 de Programación Multiplataforma. Gestiona el catálogo, los lectores, el inventario y la circulación de ejemplares de una biblioteca.

## Integrantes

- Fabricicio Josue Torrez
- Emerson Castillo
- María José Rivas

## Plataforma y tecnologías

**Plataforma de demostración:** web con Chrome. El repositorio también incluye configuración de Firebase para Android y Windows.

**Tecnologías:** Flutter, Dart, Material 3, Firebase CLI, FlutterFire CLI, `firebase_core` y `cloud_firestore`.

## Módulos

- **Resumen:** pantalla inicial con diez indicadores de Firestore agrupados en catálogo e inventario, autores, géneros y lectores, y circulación. La interfaz usa azul petróleo y turquesa, con barra lateral en escritorio y menú plegable en pantallas pequeñas.
- **Libros:** registro, búsqueda por título, ISBN o autor, filtros por género y disponibilidad, edición e historial. El inventario distingue los ejemplares totales de los disponibles. Un libro inactivo permanece en el catálogo y su préstamo queda bloqueado.
- **Autores:** registro, edición, búsqueda por nombre y consulta de libros asociados.
- **Géneros:** cada fila muestra el nombre, la cantidad de libros asociados y el menú de tres puntitos. Al seleccionar un género se abre su descripción y la lista de títulos asociados. El menú permite editar y eliminar géneros. La eliminación requiere que el género esté libre de libros asociados.
- **Lectores:** registro, búsqueda, activación e historial individual. El código se genera y aparece al abrir el formulario, se verifica al guardar y conserva su valor al editar. El teléfono acepta ocho dígitos y se guarda en formato `8859-5475`.
- **Préstamos:** registro para lectores activos y libros activos con disponibilidad, búsqueda, filtros y detalle. Los préstamos activos permiten modificar la fecha límite y las observaciones. La fecha límite debe ser posterior al día del préstamo.
- **Devoluciones:** el mismo formulario se abre desde Préstamos o Devoluciones. Registra la fecha, la condición y las observaciones, calcula el retraso y permite correcciones controladas.
- **Reportes:** en Circulación se consultan préstamos y devoluciones con un rango de fechas compartido, además de los préstamos vencidos. Catálogo muestra los cinco libros más prestados y la cantidad de títulos por género. En Lectores se consulta el historial individual.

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

Al editar el total de ejemplares de un libro, se conserva la cantidad prestada y se recalcula la disponibilidad. Registrar una devolución y corregir sus datos son operaciones distintas. La corrección deja intacto el inventario.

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

Verifica estos mínimos en Firebase antes de la demostración. Usa datos ficticios y confirma que la disponibilidad coincida con los préstamos pendientes de cada libro.

| Dato | Mínimo |
|---|---:|
| Libros | 15 |
| Autores | 8 |
| Géneros | 5 |
| Lectores | 10 |
| Préstamos | 12 |
| Devoluciones | 5 |
| Préstamos vencidos sin devolución | 2 |
| Libros con disponibilidad cero | 2 |
| Lectores inactivos | 1 |

### Capturas

#### Resumen de la biblioteca

El panel principal reúne los indicadores del catálogo, el inventario y la circulación de ejemplares.

![Resumen de la biblioteca](docs/capturas/resumen.png)

#### Catálogo de libros

El inventario permite buscar por título, ISBN o autor, filtrar por género y disponibilidad y consultar cuántos ejemplares quedan de cada título.

![Inventario de libros](docs/capturas/catalogo.png)

#### Préstamos

El listado muestra el lector, el libro, el estado y la fecha límite de cada préstamo. Incluye búsqueda y filtro por estado.

![Listado de préstamos](docs/capturas/prestamos.png)

#### Historial del lector

El detalle resume los préstamos activos, vencidos y devueltos del lector e incluye las fechas y los días de retraso de la devolución registrada.

![Historial de préstamos de un lector](docs/capturas/historial-lector.png)

#### Reportes

El reporte de circulación muestra los préstamos del rango seleccionado con sus títulos, lectores y fechas.

![Reporte de préstamos por rango de fechas](docs/capturas/reportes.png)
