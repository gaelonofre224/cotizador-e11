# Taller 8 · Actualización perdida

Nombre: Gael Onofre García
Número de control: 23100190
Equipo: E11

## 1. Diagrama de la carrera (actualización perdida)

Cuando el estado vive en una tabla `:ets` pública y dos procesos ejecutan `incrementar/2` al mismo tiempo, ambos leen `0` antes de que cualquiera escriba su resultado, por lo que el segundo sobrescribe el `1` del primero y se pierde un incremento:

```mermaid
sequenceDiagram
    participant P1 as Proceso 1
    participant ETS as Tabla :ets (:total)
    participant P2 as Proceso 2

    Note over ETS: {:total, 0}
    P1->>ETS: lookup_element(:total) -> lee 0
    P2->>ETS: lookup_element(:total) -> lee 0
    Note over P1,P2: Ambos calculan actual + 1 = 1
    P1->>ETS: insert({:total, 1})
    P2->>ETS: insert({:total, 1})
    Note over ETS: Resultado final: 1 (se perdió un incremento)
```

| Paso | Proceso 1 | Proceso 2 | Valor en `:ets` |
|---|---|---|---|
| Inicio | — | — | `0` |
| 1 | Lee `actual = 0` | — | `0` |
| 2 | Pausa en `despues_de_leer.()` | Lee `actual = 0` | `0` |
| 3 | Calcula `0 + 1` y escribe `1` | Pausa en `despues_de_leer.()` | `1` |
| 4 | Termina | Calcula `0 + 1` y escribe `1` | **`1` (debería ser `2`)** |

## 2. Cómo la prueba reproduce la carrera siempre (sin `Process.sleep/1`)

En `motor/test/carrera_test.exs` se usa una barrera de mensajes coordinada desde el proceso de la prueba:
1. Se lanzan dos tareas concurrentes (`Task.async`) pasando un callback `barrera`.
2. Apenas cada tarea lee el contador, ejecuta `barrera`, envía `{:leyo, self()}` al proceso de la prueba y se bloquea en un `receive` esperando `:continuar` (con límite de `1_000` ms).
3. La prueba espera recibir **ambos** avisos (`assert_receive {:leyo, pid1}, 1_000` y `assert_receive {:leyo, pid2}, 1_000`), garantizando determinísticamente que los dos procesos ya leyeron `0` antes de que ninguno escriba.
4. Recibidos ambos avisos, la prueba envía `:continuar` a los dos procesos, espera su término con `Task.await(..., 1_000)` y comprueba `Cotizador.Contador.total(contador) == 2`.

* **Commit de la prueba que falla (`1 == 2`):** [497ef4c](https://github.com/gaelonofre224/cotizador-e11/commit/497ef4c903bf3e8a925633af3aa9eaf75e79ae70)
* **Commit de la corrección en verde:** [a785b34](https://github.com/gaelonofre224/cotizador-e11/commit/a785b3435fdefe37f168deb36f2391f7874a1c17)

## 3. Diseño de la corrección con procesos y paso de mensajes

Se eliminó la tabla `:ets` compartida y se reemplazó por un proceso propietario creado con `spawn(fn -> loop(0) end)` que mantiene `actual` como estado privado en recursión de cola:
* **Serialización natural:** El buzón del proceso propietario procesa un mensaje a la vez (`{:incrementar, origen, ref}` o `{:total, origen, ref}`). Así, el primer mensaje pasa el estado de `0` a `1` y el segundo lo recibe ya en `1` y lo pasa a `2`.
* **Callback fuera de la sección serializada:** `despues_de_leer.()` se ejecuta en el proceso cliente **antes** de enviar `{:incrementar, self(), ref}` al propietario. Si se ejecutara dentro de `loop/1`, el primer proceso bloquearía al propietario esperando `:continuar`, impidiendo que el segundo proceso avance y causando un interbloqueo (*deadlock*).
