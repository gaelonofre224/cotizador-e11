# Taller: Unificación de términos en Prolog

## Resolución de los pares

Francisco Bolivar Castaneda Mora
#22100173

| # | ¿Unifican? | Justificación y ligaduras |
|---|---|---|
| 1 | Sí | Se establecen las siguientes correspondencias: `Id = 'EMB-1'`, `P = 5000` y `T = general`. |
| 2 | No | Los dos términos tienen el mismo nombre de predicado, pero su cantidad de argumentos es diferente: uno tiene dos y el otro tres. No cumplen la regla de aridad. |
| 3 | Sí | La variable `X` toma el valor `a`, mientras que `R` queda asociada con la lista `[b, c]`. |
| 4 | No | El primer término representa una lista con dos posiciones, mientras que el segundo contiene tres elementos. Sus estructuras no coinciden. |
| 5 | Sí | La variable `Colombia` queda vinculada al átomo `colombia`. La diferencia entre mayúsculas y minúsculas es importante en Prolog. |
| 6 | No | En la primera posición, `X` adquiere el valor `a`. Al comparar la segunda posición, se intenta unificar nuevamente con `b`, lo cual genera un conflicto. |
| 7 | Sí | Primero se establece que `X` y `Y` representan el mismo valor. Después ambas variables quedan vinculadas a `a`: `X = a`, `Y = a`. |
| 8 | Sí | Se obtiene `Id = 'EMB-2'` y `T = 950150`. La variable anónima `_` acepta el valor correspondiente, pero no conserva ninguna asignación. |
| 9 | No | La primera comparación asigna `1` a `T`. En la segunda posición se intenta comparar esa misma variable con `2`, por lo que la unificación falla. |
| 10 | No | La estructura `[C | R]` representa una lista que debe contener al menos un elemento. Como `[]` representa una lista vacía, ambas estructuras son incompatibles. |

## Comprobación

Después de realizar el análisis manual, se pueden verificar los resultados en SWISH utilizando consultas de la forma:

```prolog
?- Término1 = Término2.
```

La unificación permite determinar si dos términos poseen una estructura compatible y si sus variables pueden recibir valores sin generar contradicciones.

**Conclusión:** La resolución de estos ejercicios permite comprender cómo Prolog compara estructuras, asigna valores a variables y detecta incompatibilidades relacionadas con la aridad, las constantes y la composición de listas.
