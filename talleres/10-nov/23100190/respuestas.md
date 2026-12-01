# Taller 6 · Unificación paso a paso

Nombre: Gael Onofre García
Número de control: 23100190
Equipo: E11

## Paso 2 · Trazar a mano

| # | ¿Unifican? | Ligaduras, o la regla que lo impide |
|---|---|---|
| 1 | Sí | `Id = 'EMB-1'`, `P = 5000`, `T = general` |
| 2 | No | Regla 3: mismo funtor (`cotizacion`), pero distinta aridad (2 argumentos contra 3) |
| 3 | Sí | `X = a`, `R = [b, c]` |
| 4 | No | Regla 3/4: `[X, Y]` exige una lista de exactamente 2 elementos y `[a, b, c]` tiene 3 |
| 5 | Sí | `Colombia = colombia` (`Colombia` con mayúscula es variable y se liga al átomo `colombia`) |
| 6 | No | Regla 1 y 2: en el primer argumento `X` se liga a `a`; en el segundo, `a` no unifica con la constante `b` |
| 7 | Sí | `X = a`, `Y = a` (primero `X` se liga con `Y` y luego `Y` se liga con `a`) |
| 8 | Sí | `Id = 'EMB-2'`, `T = 950150` (`_` unifica con `950150` sin guardar ligadura) |
| 9 | No | Regla 1 y 2: en el primer argumento de `cotizacion`, `T` se liga a `1`; en el segundo, `1` no unifica con `2` |
| 10 | No | Regla 4: `[C \| R]` requiere al menos un elemento (cabeza y cola) y no unifica con la lista vacía `[]` |

## Paso 4 · El trazo

`?- aplica_descuento(8000, descuento(8000, 5, mas_de)).`

Primera cláusula que intenta:
`aplica_descuento(Peso, descuento(Umbral, _, a_partir_de)) :- Peso >= Umbral.`

Qué pasa en su cabeza:
`Peso` se liga a `8000` y `Umbral` a `8000`, pero el tercer argumento de `descuento` falla al intentar unificar el átomo `a_partir_de` con `mas_de` (dos constantes distintas no unifican). Prolog descarta esa cláusula y hace *backtracking*.

Segunda cláusula:
`aplica_descuento(Peso, descuento(Umbral, _, mas_de)) :- Peso > Umbral.`

Qué pasa en su cabeza y en su cuerpo:
En la cabeza todos los argumentos unifican con éxito (`Peso = 8000`, `Umbral = 8000`, `mas_de = mas_de`). Prolog pasa al cuerpo y evalúa la guarda aritmética `8000 > 8000`, la cual resulta falsa y falla.

Respuesta final de Prolog:
`false`.
