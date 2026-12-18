# Grabación de video

Solo para cambios visuales con un flujo en la UI (por ejemplo, un front en TypeScript). Los PRs de backend no llevan video: su evidencia es el mismo input antes y después con su salida.

Un revisor debe seguir el video sin el código: qué hay en pantalla, dónde ocurre cada clic y qué cambia cada acción.

## Antes de grabar

- Escribe primero los pasos. Cada paso es una acción y un resultado visible.
- Encuadra toda la parte relevante de la pantalla: el lugar de la acción y su resultado. Si el resultado aparece lejos del clic (un toast, un panel lateral, una pestaña nueva), mantén ambos en el cuadro. No recortes al elemento clicado.
- Usa los mismos viewports que las capturas: 1440 × 900 en escritorio y 390 × 844 en móvil.
- Mantén cada video por debajo de 60 s y 10 MB. Divide un flujo largo en varios videos.
- Usa datos de prueba: ningún cuadro debe mostrar datos reales de clientes (nombres, teléfonos, correos, direcciones, tracking).

## Mostrar el cursor, los clics y las teclas

Los navegadores headless no dibujan el cursor. Con Playwright, agrega este script al contexto antes de abrir la página. Dibuja un cursor que sigue al mouse, un anillo en cada clic y una etiqueta con cada atajo de teclado:

```ts
import type { BrowserContext } from "@playwright/test";

export async function showPointerAndKeys(context: BrowserContext): Promise<void> {
	await context.addInitScript(() => {
		const style = document.createElement("style");
		style.textContent = `
			#pr-cursor { position: fixed; z-index: 2147483647; width: 18px; height: 18px; margin: -9px 0 0 -9px; border-radius: 50%; background: rgba(239, 68, 68, .85); border: 2px solid #fff; box-shadow: 0 0 0 1px rgba(0,0,0,.4); pointer-events: none; transition: transform .1s; }
			#pr-cursor.pressed { transform: scale(.7); }
			.pr-click { position: fixed; z-index: 2147483646; width: 44px; height: 44px; margin: -22px 0 0 -22px; border-radius: 50%; border: 3px solid rgba(239, 68, 68, .9); pointer-events: none; animation: pr-click .6s ease-out forwards; }
			@keyframes pr-click { from { transform: scale(.3); opacity: 1; } to { transform: scale(1.4); opacity: 0; } }
			#pr-keys { position: fixed; z-index: 2147483647; left: 50%; bottom: 24px; transform: translateX(-50%); padding: 6px 14px; border-radius: 8px; background: rgba(17, 24, 39, .9); color: #fff; font: 600 16px system-ui, sans-serif; pointer-events: none; opacity: 0; transition: opacity .2s; }
		`;
		const cursor = document.createElement("div");
		cursor.id = "pr-cursor";
		const keys = document.createElement("div");
		keys.id = "pr-keys";
		let hideKeys: number | undefined;

		window.addEventListener("DOMContentLoaded", () => document.body.append(style, cursor, keys));
		window.addEventListener("mousemove", (event) => {
			cursor.style.left = `${event.clientX}px`;
			cursor.style.top = `${event.clientY}px`;
		}, true);
		window.addEventListener("mousedown", (event) => {
			cursor.classList.add("pressed");
			const ring = document.createElement("div");
			ring.className = "pr-click";
			ring.style.left = `${event.clientX}px`;
			ring.style.top = `${event.clientY}px`;
			document.body.append(ring);
			setTimeout(() => ring.remove(), 600);
		}, true);
		window.addEventListener("mouseup", () => cursor.classList.remove("pressed"), true);
		window.addEventListener("keydown", (event) => {
			const modifiers = [event.metaKey && "⌘", event.ctrlKey && "Ctrl", event.altKey && "Alt", event.shiftKey && "Shift"].filter(Boolean);
			const isShortcut = modifiers.length > 0 || event.key.length > 1;
			if (!isShortcut) {
				return;
			}
			keys.textContent = [...modifiers, event.key === " " ? "Space" : event.key].join(" + ");
			keys.style.opacity = "1";
			clearTimeout(hideKeys);
			hideKeys = window.setTimeout(() => (keys.style.opacity = "0"), 1200);
		}, true);
	});
}
```

## Mover, hacer clic y escribir a ritmo humano

Playwright mueve el mouse de un salto. Muévelo en pasos para que el revisor vea a dónde va, y espera después de cada acción:

```ts
import type { Locator, Page } from "@playwright/test";

const pauseAfterAction = 1000;

export async function clickVisibly(page: Page, target: Locator): Promise<void> {
	await target.scrollIntoViewIfNeeded();
	const box = await target.boundingBox();
	if (!box) {
		throw new Error("The target is not visible");
	}
	await page.mouse.move(box.x + box.width / 2, box.y + box.height / 2, { steps: 25 });
	await page.waitForTimeout(300);
	await target.click();
	await page.waitForTimeout(pauseAfterAction);
}

export async function typeVisibly(page: Page, field: Locator, text: string): Promise<void> {
	await clickVisibly(page, field);
	await field.pressSequentially(text, { delay: 80 });
	await page.waitForTimeout(pauseAfterAction);
}
```

## Grabar

```ts
const context = await browser.newContext({
	viewport: { width: 1440, height: 900 },
	recordVideo: { dir: `${process.env.TMPDIR ?? "/tmp"}/pr-evidence/video`, size: { width: 1440, height: 900 } },
});
await showPointerAndKeys(context);
const page = await context.newPage();
await page.goto("http://localhost:3000/shipments");
await page.waitForTimeout(1000);
await clickVisibly(page, page.getByRole("tab", { name: "Delivered" }));
await context.close();
```

- Espera 1 s en la primera pantalla, para que el revisor vea el estado inicial.
- Cierra el contexto para que se escriba el archivo de video.
- Para móvil, usa `viewport: { width: 390, height: 844 }`, `isMobile: true` y `hasTouch: true`, y el mismo tamaño en `recordVideo`.
- Graba contra el servidor local o el preview con datos de prueba, nunca contra producción.

## Convertir

Playwright escribe WebM. Conviértelo a MP4 para que lo reproduzca cualquier navegador:

```bash
ffmpeg -i "${TMPDIR:-/tmp}/pr-evidence/video/<archivo>.webm" -c:v libx264 -pix_fmt yuv420p -movflags +faststart "${TMPDIR:-/tmp}/pr-evidence/after-flow.mp4"
```

Para un flujo corto dentro del texto, haz un GIF:

```bash
ffmpeg -i "${TMPDIR:-/tmp}/pr-evidence/after-flow.mp4" -vf "fps=12,scale=900:-1:flags=lanczos,split[a][b];[a]palettegen[p];[b][p]paletteuse" "${TMPDIR:-/tmp}/pr-evidence/after-flow.gif"
```

`ffmpeg` no viene instalado por defecto: si falta, pregunta antes de instalarlo.

## Antes y después

- Si el flujo cambia, graba cada lado con el mismo script, en la rama destino y en la rama.
- Para poner ambos lados uno junto al otro en un solo video:

```bash
ffmpeg -i before-flow.mp4 -i after-flow.mp4 -filter_complex "[0:v][1:v]hstack=inputs=2" -c:v libx264 -pix_fmt yuv420p before-after-flow.mp4
```

## En el cuerpo

Escribe una frase arriba de cada video con los pasos que muestra y su duración. Un video no tiene alt text, así que la frase es su única descripción:

```markdown
Abre la lista de envíos, filtra por Entregados y abre el detalle del primero (24 s):

VIDEO_AFTER_FLOW
```

GitHub muestra un video como reproductor solo cuando su URL está sola en una línea. gh agrega al final del cuerpo un video que el cuerpo no referencia. Para ponerlo bajo su frase:

1. Escribe una línea marcador, por ejemplo `VIDEO_AFTER_FLOW`, donde va el video.
2. Corre `gh pr create` o `gh pr edit` con `--attach` para el video.
3. Lee el cuerpo con `gh pr view --json body --jq .body`. Mueve cada línea `https://github.com/user-attachments/assets/…` agregada al final a la línea de su marcador.
4. Aplícalo con `gh pr edit --body-file`.
