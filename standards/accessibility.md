# Normas de accesibilidad

> **Aplica a:** toda pantalla y todo componente del frontend. El objetivo es **WCAG 2.2, nivel AA**. Qué pide cada nivel de exigencia: [levels.md §2](levels.md).
> Relacionadas: [frontend.md](frontend.md) · [design-system.md](design-system.md) · [responsive.md](responsive.md) · [testing.md §5](testing.md)

La meta: **cualquier persona puede usar el sistema**, con mouse, solo con teclado, con un lector de pantalla o con la pantalla agrandada.

## 1. Reglas

**Estructura**
- **El elemento que corresponde:** `button` para una acción, `a` para ir a otra página. Nunca un `div` o un `span` con `onClick`.
- **Un `h1` por pantalla** y los encabezados en orden, sin saltar niveles. Las zonas con su elemento: `header`, `nav`, `main`, `footer`.
- **El idioma de la página** en `lang`.
- **Primero lo nativo:** ARIA solo cuando no hay un elemento HTML que haga lo mismo. Un ARIA mal puesto es peor que ninguno.

**Teclado y foco**
- **Todo se puede hacer con teclado:** `Tab` recorre en un orden lógico, `Enter` o `Espacio` activan, `Esc` cierra modales, paneles y menús. El foco nunca queda atrapado fuera de un modal.
- **El foco siempre se ve** (el `ring` del sistema de diseño). Nunca `outline: none` sin reemplazo.
- **Modales:**
  - al abrirse, el foco entra al modal y no sale mientras está abierto;
  - al cerrarse, vuelve al botón que lo abrió;
  - llevan `role="dialog"`, `aria-modal="true"` y un título enlazado con `aria-labelledby`.

**Formularios**
- **Cada campo con su `label`** asociado. El *placeholder* no reemplaza al label.
- **Lo obligatorio se dice con texto** (`*` explicado, o "obligatorio"), no solo con color.
- **Los errores**, con texto, junto al campo y enlazados con `aria-describedby`. Al enviar con errores, el foco va al primero.
- `autocomplete` en los campos de datos de la persona (nombre, correo, teléfono).

**Contenido**
- **Imágenes con `alt`** que diga lo que importa; las decorativas, con `alt=""`.
- **Botones que son solo un ícono**, con `aria-label`.
- **Contraste AA:** 4,5:1 en texto normal; 3:1 en texto grande, en bordes de campos y en el foco ([design-system.md](design-system.md)).
- **El color nunca es la única señal:** un estado lleva texto o ícono además del color.
- **Tablas de datos** con encabezados (`th` con `scope`) y el orden actual en `aria-sort`.

**Lo que cambia en pantalla**
- **Los avisos** ("Guardado", un error, "Carga terminada") se anuncian en una región `aria-live` (`role="status"` o `role="alert"`).
- **Los estados de carga** se anuncian, no solo se dibujan.
- **Si la sesión va a vencer**, se avisa antes y se puede extender.

**Tamaño y movimiento**
- **Objetivos táctiles** de 24 × 24 px como mínimo (WCAG 2.5.8); 44 px recomendado en móvil.
- **Con zoom al 200 %** no se pierde contenido ni funciones ([responsive.md](responsive.md)).
- Se respeta `prefers-reduced-motion`: sin animaciones grandes para quien las desactivó.

## 2. El UI kit resuelve lo repetido

Los componentes de `components/ui/` traen esto hecho: `Button` con foco visible, `Input` con label y error enlazados, `Modal` que maneja el foco, `Select` con teclado, `DataTable` con encabezados y orden. Una pantalla que usa el UI kit lo hereda.

Un componente nuevo del UI kit se prueba con teclado y con un lector de pantalla antes de usarlo en pantallas.

## 3. Cómo se verifica

- **Automático:**
  - el plugin de accesibilidad del linter (`eslint-plugin-jsx-a11y`, `eslint-plugin-vuejs-accessibility` o el del stack);
  - un analizador (axe-core o equivalente) en los tests en el navegador, en cada pantalla que recorren ([testing.md §5](testing.md)). Sin violaciones serias ni críticas.
- **A mano, en cada pantalla nueva:**
  1. recorrerla solo con teclado, de punta a punta;
  2. mirarla con zoom al 200 %.
- **Con lector de pantalla** (NVDA, VoiceOver o TalkBack): el flujo principal, antes del primer uso real y cuando cambia.

Los analizadores encuentran una parte de los problemas, no todos: la revisión a mano no se reemplaza.

## 4. Checklist

- [ ] Elementos nativos y encabezados en orden; `lang` declarado.
- [ ] Todo se puede hacer con teclado, el foco se ve y los modales lo manejan.
- [ ] Cada campo con label; los errores con texto, enlazados al campo.
- [ ] Contraste AA y ninguna señal solo por color.
- [ ] Avisos anunciados en una región `aria-live`.
- [ ] Linter y analizador sin errores serios; pantalla recorrida con teclado y con zoom al 200 %.
