# Normas de rendimiento

> **Aplica a:** backend, base de datos y frontend. Las herramientas y los presupuestos de cada proyecto están en [stack.md](stack.md). Qué pide cada nivel de exigencia: [levels.md §2](levels.md).
> Relacionadas: [database.md](database.md) · [backend.md §7](backend.md) · [frontend.md](frontend.md) · [operations.md §4](operations.md)

La meta: **no cometer los errores que siempre salen caros, y para todo lo demás medir antes de optimizar.**

## 1. Desde el primer día

Son baratos al escribir el código y carísimos de corregir con datos reales:

- **Toda colección se pagina en el servidor** con el contrato de listados ([backend.md §7](backend.md), `page_size` máximo 100). Ningún endpoint devuelve una lista sin límite.
- **Sin consultas dentro de un bucle (N+1):** el repository trae lo relacionado en una consulta (join, `where id in (…)` o la carga anticipada del ORM).
- **Índices:** en toda FK, en las columnas por las que se filtra u ordena seguido y, en tablas multi-tenant, con `organization_id` primero en los índices compuestos.
- **Solo las columnas que se usan** en los listados: nada de traer textos largos, JSON o archivos para mostrar una tabla.
- **Lo que tarda más de unos segundos** (exportaciones, procesos masivos, informes pesados) va a una tarea en segundo plano con aviso al terminar, no dentro de la petición ([operations.md §5](operations.md)).
- **Toda llamada externa tiene timeout**, con el valor en la configuración. Se reintenta con espera creciente solo si la operación es idempotente ([architecture.md §4.3](architecture.md)).

## 2. Base de datos

- **Cada consulta nueva de listado, búsqueda o informe** se revisa con su plan (`EXPLAIN ANALYZE` o el equivalente del motor) sobre un volumen realista.
- **Datos de volumen sintéticos:** un seeder aparte (p. ej. 100 000 filas), solo para entornos descartables, nunca con datos reales.
- **Búsqueda de texto:** con el índice que corresponde (trigramas, texto completo). Un `like '%texto%'` sin índice no escala.
- **Conexiones:** un pool con su tamaño en la configuración; toda conexión se devuelve, también cuando hay error.
- **Conteos:** el `total_count` exacto puede ser caro en tablas muy grandes. Si hace falta estimarlo, se decide y se anota en la spec del listado.

## 3. Backend

- **Presupuesto por defecto** (p95, medido en [operations.md §4](operations.md)): lectura ≤ 300 ms, escritura ≤ 800 ms. Cada proyecto lo ajusta en `stack.md`.
- **Nada bloqueante en código asíncrono:** una llamada de red o de disco síncrona dentro de un `async` frena a todas las peticiones del proceso.
- **Caché solo con una medición que la justifique:**
  - la clave incluye la organización, siempre;
  - tiene vencimiento y se invalida al guardar;
  - dónde vive se decide con [architecture.md §7.1](architecture.md).
- **Tamaños máximos** de petición y de archivo en la configuración; respuestas comprimidas.

## 4. Frontend

- **Presupuesto**, en el percentil 75 de las visitas, con los umbrales "bueno" de Core Web Vitals:

  | Métrica | Qué mide | Máximo |
  |---|---|---|
  | LCP | Cuánto tarda en verse el contenido principal | 2,5 s |
  | INP | Cuánto tarda en responder a un clic o una tecla | 200 ms |
  | CLS | Cuánto se mueve la pantalla mientras carga | 0,1 |

  Más un tope de JavaScript inicial por ruta en `stack.md` (propuesta: 200 KB comprimidos).
- **Carga diferida** de las rutas y de los componentes pesados: gráficos, editores, mapas, visores de PDF.
- **Imágenes** con ancho y alto declarados (si no, la pantalla salta), en formato moderno, del tamaño en que se muestran y con `loading="lazy"` fuera de la primera pantalla.
- **Búsquedas al escribir:** espera de 300 ms desde la última tecla y se cancela la petición anterior.
- **Datos del servidor en caché por clave** (con la librería del stack), invalidados al guardar: no se vuelve a pedir lo que ya se tiene.
- **Listas largas:** paginación del servidor; virtualización si se muestran cientos de filas a la vez.
- **Antes de sumar una librería**, se mira cuánto pesa y si lo que ya hay alcanza.

## 5. Cómo se mide

- **Backend:** el p95 por endpoint y las consultas lentas, de [operations.md §4](operations.md).
- **Frontend:** la herramienta de medición del stack (p. ej. Lighthouse) en modo móvil y red lenta, **sobre el build de producción**, y el analizador del bundle (comando en `stack.md §4`).
- **Una optimización se hace con números:** la medición de antes y la de después van al changelog. Sin medición no se agrega complejidad "por las dudas".

## 6. Checklist

- [ ] Listados paginados en el servidor y sin consultas dentro de bucles.
- [ ] Índices en las FKs y en las columnas de filtro u orden; plan revisado en las consultas nuevas.
- [ ] Lo largo va a una tarea en segundo plano; toda llamada externa tiene timeout.
- [ ] Rutas y componentes pesados con carga diferida; imágenes con tamaño declarado.
- [ ] Presupuestos de `stack.md` medidos en el build de producción antes del primer uso real.
