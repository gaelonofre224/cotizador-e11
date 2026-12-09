# Taller 8: Condición de carrera y actualización perdida

**Nombre:** Francisco Bolivar Castaneda Mora  
**Número de control:** 22100173
**Equipo:** E11

## 1. Análisis del problema de concurrencia

El problema ocurre cuando dos procesos intentan incrementar simultáneamente un contador almacenado en una tabla ETS compartida.
Debido a que la lectura y la escritura se realizan por separado, ambos procesos pueden obtener el mismo valor inicial antes de modificarlo. En este escenario, los dos leen el número `0`, calculan que el nuevo valor debe ser `1` y posteriormente escriben ese resultado.
Como consecuencia, una de las modificaciones se sobrescribe y el contador termina mostrando `1`, aunque se hayan solicitado dos incrementos.
El siguiente diagrama representa cómo sucede esta situación:

```mermaid
sequenceDiagram
    participant P1 as Proceso 1
    participant ETS as Tabla ETS
    participant P2 as Proceso 2

    Note over ETS: Valor inicial: 0
    P1->>ETS: Consulta el valor
    ETS-->>P1: 0
    P2->>ETS: Consulta el valor
    ETS-->>P2: 0

    Note over P1,P2: Ambos obtienen 0 y calculan 1

    P1->>ETS: Guarda el valor 1
    P2->>ETS: Guarda el valor 1

    Note over ETS: Valor final: 1
    Note over P1,P2: Se perdió una actualización
```

La secuencia de operaciones puede resumirse de la siguiente manera:

| Etapa | Proceso 1 | Proceso 2 | Contador |
|---|---|---|---|
| Inicialización | Sin operaciones | Sin operaciones | `0` |
| Primera lectura | Obtiene `0` | Sin operaciones | `0` |
| Segunda lectura | Espera en el callback | Obtiene `0` | `0` |
| Primera escritura | Guarda `1` | Permanece esperando | `1` |
| Segunda escritura | Finaliza | Guarda `1` | **`1` en lugar de `2`** |

## 2. Implementación de una prueba determinista

Para comprobar el comportamiento anterior se creó el archivo `motor/test/carrera_test.exs`, utilizando ExUnit y dos tareas concurrentes.

La prueba utiliza un mecanismo de sincronización mediante mensajes, evitando depender de pausas artificiales con `Process.sleep/1`.

El procedimiento implementado es el siguiente:

1. Se crean dos tareas mediante `Task.async`, ambas encargadas de incrementar el mismo contador.
2. Se proporciona un callback que se ejecuta después de que cada tarea obtiene el valor actual.
3. Cada tarea envía un mensaje `{:leyo, self()}` al proceso principal para informar que ya realizó su lectura.
4. Después de enviar el aviso, ambas tareas quedan esperando un mensaje `:continuar`, con un tiempo máximo de espera de 1,000 milisegundos.
5. La prueba espera hasta recibir las notificaciones de los dos procesos, utilizando `assert_receive`.
6. Una vez confirmadas ambas lecturas, se envía la autorización para que los procesos continúen.
7. Finalmente, se espera la terminación de ambas tareas mediante `Task.await/2` y se verifica que el contador tenga un valor de `2`.

Este mecanismo permite controlar el orden de ejecución y reproducir la actualización perdida de manera consistente.

**Historial de cambios:**

- **Commit inicial:** contiene la prueba que evidencia el fallo de concurrencia.  
  [Consultar commit 497ef4c](https://github.com/gaelonofre224/cotizador-e11/commit/497ef4c903bf3e8a925633af3aa9eaf75e79ae70)

- **Commit de solución:** contiene los cambios realizados para corregir el problema.  
  [Consultar commit a785b34](https://github.com/gaelonofre224/cotizador-e11/commit/a785b3435fdefe37f168deb36f2391f7874a1c17)

## 3. Solución mediante un proceso propietario

Para evitar que varios procesos modifiquen directamente el mismo estado, se sustituyó el almacenamiento compartido mediante ETS por un proceso encargado exclusivamente de administrar el contador.

Este proceso se inicia mediante `spawn(fn -> loop(0) end)` y conserva el valor actual en su propio estado, utilizando recursión de cola.

La comunicación se realiza mediante mensajes enviados a su buzón, permitiendo atender las solicitudes de forma secuencial.

El funcionamiento de esta implementación se basa en los siguientes puntos:

- **Control centralizado:** únicamente el proceso propietario puede modificar el valor del contador. Los demás procesos solicitan los incrementos mediante mensajes.
- **Ejecución secuencial:** el propietario procesa una solicitud a la vez. Por ejemplo, recibe el primer incremento y cambia el valor de `0` a `1`; posteriormente recibe el segundo y actualiza el resultado a `2`.
- **Consulta del estado:** las solicitudes para obtener el total también se atienden mediante mensajes, evitando el acceso directo al estado interno.
- **Conservación de la interfaz:** se mantiene la firma pública de `incrementar/2`, permitiendo ejecutar nuevamente la prueba sin modificar su llamada.

### Importancia de ejecutar el callback fuera del proceso propietario

Un aspecto fundamental de la solución es que el callback `despues_de_leer.()` se ejecuta en el proceso que solicita el incremento, antes de enviar el mensaje al propietario.

Esta decisión evita bloquear el proceso encargado de administrar el contador.

Si el callback se ejecutara dentro de `loop/1`, el propietario podría quedarse esperando la autorización de una tarea. Mientras permaneciera bloqueado, no podría atender las solicitudes de los demás procesos, provocando un posible interbloqueo (*deadlock*).

Al ejecutar el callback externamente, el propietario permanece disponible para recibir y procesar las operaciones pendientes.

**Resultado:** el acceso al estado queda centralizado y los incrementos se procesan de manera ordenada, evitando que las actualizaciones se sobrescriban y garantizando que dos solicitudes produzcan un total de `2`.
