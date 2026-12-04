# Taller 9 · Elegir el modelo correcto

Nombre: Gael Onofre García
Número de control: 23100190
Equipo: E11

---

## Comparación general de los tres enfoques

| Enfoque | Fortaleza principal | Costo o restricción principal |
|---|---|---|
| **Funciones puras con datos inmutables** (`motor/lib/cotizador.ex`) | Transformaciones predecibles sin efectos secundarios ni mutación; fácil de probar y componer con `\|>` y `Enum`. | Ejecución secuencial en un solo proceso y necesidad de actualizar listas/cláusulas del módulo cuando cambia el catálogo de tipos. |
| **Reglas declarativas** (`reglas/variante.pl`, `reglas/cotizador.pl`) | Las reglas de negocio viven como hechos puros separados del motor de inferencia; cambiar tarifas o tipos no toca la lógica. | Sin tipos estáticos (errores de escritura en átomos fallan silenciosamente por `\+`) y riesgo de puntos de elección abiertos si falta un corte (`!`). |
| **Procesos concurrentes** (`motor/lib/cotizador/lote.ex`) | Aislamiento total sin memoria compartida; aprovecha múltiples *schedulers* de la BEAM cotizando embarques en paralelo. | Sobrecosto de creación de procesos y paso de mensajes, además de que los resultados pueden terminar en desorden y deben reordenarse en el receptor. |

---

## Escenario 1 · Agregar un recargo (nuevo tipo de carga o regla tarifaria)

### Comparación en este escenario
* **Funciones puras e inmutables:** En `motor/lib/cotizador.ex` el cálculo es limpio, pero el atributo `@tipos [:general, :refrigerada, :peligrosa, :sobredimensionada]` está fijo en el módulo, por lo que agregar un nuevo tipo con su recargo obliga a editar tanto el código del motor como el mapa de reglas de entrada.
* **Procesos concurrentes:** Los procesos distribuyen la ejecución de embarques, pero no expresan reglas tarifarias; delegan la decisión al motor secuencial, así que no reducen el costo de modificar la política de negocio.
* **Reglas declarativas:** En Prolog, tanto la existencia del tipo válido como su porcentaje y cuota fija provienen de un mismo hecho `recargo(Tipo, Porcentaje, CuotaFija)` en `variante.pl`.

### Enfoque elegido y justificación
**Elijo reglas declarativas (Prolog).**
Porque convierte la política tarifaria en datos consultables: `reglas/cotizador.pl` no contiene ningún número ni lista cerrada de tipos. Para incorporar un nuevo recargo (por ejemplo, carga `perecedera` con 15 % y $200 fijos), basta añadir **una sola línea de hechos** en `variante.pl` sin abrir ni modificar `cotizador.pl`, eliminando el riesgo de romper validaciones existentes.

### Limitación del enfoque elegido
No cuenta con verificación estática de tipos en compilación: si alguien escribe mal el átomo en el hecho (por ejemplo `reacargo(perecedera, 15, 20000).` o `perecedra` en una consulta), Prolog no avisa en compilación o rechaza silenciosamente mediante negación por fallo (`\+`). Además, si el nuevo recargo trajera una condición adicional con varias cláusulas y se omitiera un corte (`!`), una consulta podría dejar puntos de elección abiertos y producir respuestas duplicadas al hacer *backtracking*.

### Ejemplo breve de nuestro repositorio
En `reglas/variante.pl` cada recargo es únicamente un hecho:
```prolog
recargo(general, 0, 0).
recargo(refrigerada, 18, 15000).
recargo(peligrosa, 20, 50000).
recargo(sobredimensionada, 40, 120000).
```
Y `reglas/cotizador.pl` valida y calcula cualquier tipo nuevo automáticamente sin tocar el programa:
```prolog
rechazo(embarque(_, _, _, Tipo, _, _, _), tipo_desconocido) :-
    \+ recargo(Tipo, _, _).
```

---

## Escenario 2 · Procesar mil embarques conservando el orden de los rechazos

### Comparación en este escenario
* **Reglas declarativas:** En `reglas/cotizador.pl` (`maplist` + recursión sobre la lista) el orden de `rechazados` se conserva de forma natural, pero todo corre secuencialmente en un solo hilo con el costo extra de unificación y resolución lógica en cada elemento.
* **Funciones puras con datos inmutables:** `Cotizador.resumen/2` recorre los 1,000 embarques en memoria con `Enum.map` y `Enum.reduce` e invierte al final (`Enum.reverse`), siendo muy rápido y determinista en operaciones aritméticas cortas, aunque limitado a un solo núcleo cuando el lote crece o cada cotización se vuelve más pesada.
* **Procesos concurrentes:** Permite evaluar cada uno de los 1,000 embarques en su propio proceso aislado de Elixir sin compartir memoria mutable (evitando actualizaciones perdidas como la vista en `Cotizador.Contador`), repartiendo el trabajo entre todos los núcleos disponibles.

### Enfoque elegido y apoyado en funciones puras
**Elijo procesos concurrentes con paso de mensajes (reutilizando la función pura `Cotizador.cotizar/2` dentro de cada proceso).**
Cada embarque es independiente de los demás, por lo que lanzar un proceso por embarque evita bloqueos y estado compartido (ni `:ets` ni `Agent`). Aunque los procesos terminen en distinto orden según el planificador de la BEAM, el receptor conserva el orden exacto de llegada de los `rechazados` asociando a cada embarque su índice de entrada (o recolectando los mensajes en orden de emisión con `Task.async_stream/3`).

### Limitación del enfoque elegido
El orden de llegada **no es automático**: si el proceso coordinador simplemente acumulara mensajes conforme llegan al `receive`, los rechazos quedarían desordenados; hay que etiquetar cada mensaje con su índice original y ordenar antes de construir el resumen (o dejar que `Task.async_stream` retenga resultados fuera de turno en memoria). Además, para cálculos aritméticos muy ligeros en memoria, el sobrecosto de crear 1,000 procesos y copiar mensajes entre buzones puede tardar más milisegundos que un `Enum.reduce` secuencial.

### Ejemplo breve de nuestro repositorio
En `motor/lib/cotizador.ex`, la función pura individual permite cotizar sin estado compartido y acumular respetando el orden original:
```elixir
resultado =
  lote
  |> Task.async_stream(fn e -> {e, Cotizador.cotizar(e, reglas)} end, ordered: true)
  |> Enum.reduce(inicial, fn {:ok, par}, acc -> acumular(par, acc) end)
```
Al mantener `ordered: true` (o al enviar `{indice, embarque, Cotizador.cotizar(embarque, reglas)}` al proceso receptor y ordenar por `indice`), los `rechazados` salen exactamente en el orden en que entraron los 1,000 embarques, sin usar variables mutables ni tablas compartidas.
