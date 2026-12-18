## Por qué

<!-- El problema o el objetivo en 1–3 frases. Enlaza el ticket de Jira y la discusión. -->

## Qué cambia

<!-- 2–5 viñetas con lo que un revisor debe saber. No pegues la lista de commits. Si cambia un contrato (API, schema, evento, firma pública), va en la primera viñeta. -->

-

## Evidencia

<!--
Muestra el cambio que describe "Por qué", no un efecto secundario. En un fix, el "antes" con la falla es lo más importante.
Empieza con una línea que diga de dónde sale cada lado (commit base, rama, entorno, input compartido). Luego el cambio principal y después escenarios y variantes. Cada bloque: un encabezado ### y una frase que diga qué mirar.
Sin datos personales: anonimiza nombres, teléfonos, correos, direcciones, IDs, tracking, apikeys y tokens.
- Backend (la mayoría de los PRs): el mismo input antes y después y la salida de cada lado (request y response, mensaje y efecto, comando y output) en bloques de código, recortados a los campos relevantes.
- Cambio visual (front en TypeScript): capturas de escritorio (1440 px) y móvil (390 px), antes y después, con el mismo viewport y recorte.
- Flujos en la UI: un video corto o GIF con cursor y clics visibles, ~1 s de pausa después de cada acción, y una frase con sus pasos y duración.
- Cambio de arquitectura: un diagrama Mermaid Antes y uno Después, uno arriba del otro (flowchart TD para decisiones, sequenceDiagram para el orden de llamadas, flowchart LR para dependencias). Verde agregado, rojo punteado eliminado, ámbar cambiado.
Borra esta sección si nadie puede observar el cambio fuera de los tests y la arquitectura no cambia (YAML, config, CI, docs, tests…).
-->

Antes es `<rama-destino>` en `<commit>` y después es esta rama, ambos en `<entorno>` con el mismo input.

### <Qué probar>

<Una frase: qué debe mirar el revisor.>

**Antes**

```text

```

**Después**

```text

```

## Cómo lo verifiqué

<!-- Solo comandos que ejecutaste, con su resultado real (exit code y la línea que lo prueba). Luego lo que NO verificaste. -->

- `make verify` → exit 0
- No verificado:

## Complejidad

<!-- Qué tan difícil es revisar el cambio y qué lo hace así: "medio · endpoint nuevo, caso de uso y colección". -->

**Nivel:** bajo / medio / alto · 

## Pasos de deploy

<!--
Solo si alguien debe hacer algo a mano para que el cambio llegue a producción, o si el merge dispara algo que el revisor debe saber. Si no, borra esta sección.
- Sin pasos manuales: deja solo "Al mezclar: …" (tag de release automático, deploy a qué entorno), citando el workflow o el cloudbuild.
- Con pasos manuales: un checkbox numerado por paso, en orden. Cada paso dice cuándo, dónde y el comando, query o flag exacto. Quien corre un paso marca su casilla. Mezcla solo cuando todas las casillas "Antes de mezclar" estén marcadas.
- Cloud Run con tráfico fijado: la revisión nueva entra al 0%; anota la revisión que sirve hoy y sube el tráfico por etapas. Nunca --to-latest.
-->

Al mezclar:

1. [ ] **Después del deploy:** confirmar la revisión nueva al 0% y anotar la que sirve hoy:
   ```bash
   gcloud run revisions list --service <servicio> --region <región> --limit 3
   ```
2. [ ] **Después del deploy:** subir el tráfico por etapas (10 → 50 → 100), revisando <métrica o log> entre etapas:
   ```bash
   gcloud run services update-traffic <servicio> --region <región> --to-revisions <revisión-nueva>=10
   ```

## Rollback

<!--
Cómo deshacer este PR en producción, como pasos en orden.
- Servicio en Cloud Run: mover el tráfico a la revisión anterior por nombre y después revertir el PR.
- Sin servicio desplegado (librería, CI, docs): "Revertir este PR." Si publica tags de release, el tag publicado no se borra; la corrección sale en un tag nuevo.
- Migración, backfill, flag, Pub/Sub, cron, variable de entorno, secret o config externa: cada paso con el comando exacto o el nombre de la migración, y qué datos se pierden o se conservan.
- Si no se puede deshacer (datos borrados, correos o webhooks enviados, eventos consumidos por otros servicios), dilo y escribe qué hacer en su lugar.
-->

1. Mover el tráfico a la revisión anterior:
   ```bash
   gcloud run services update-traffic <servicio> --region <región> --to-revisions <revisión-anterior>=100
   ```
2. Revertir este PR.
