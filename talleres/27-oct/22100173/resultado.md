# Taller 5: Herencia y composición

**Nombre:** Francisco Bolivar Castaneda Mora
**Número de control:** 22100173
**Equipo:** E11

**Entrega:** martes 27 de octubre, 23:59.

Archivo solicitado: `talleres/27-oct/<tu número de control>/respuestas.md`, junto con `composicion.ts`.

## Paso 1. Análisis de la herencia

**a) ¿En qué dos clases se encuentra implementado el cálculo del seguro? ¿Por qué no fue posible reutilizarlo mediante una sola clase?**

El cálculo del seguro está implementado en las clases `ConSeguro` y `RefrigeradaConSeguro`. Fue necesario repetirlo porque TypeScript no permite heredar de dos clases al mismo tiempo, ya que únicamente admite herencia simple.

**b) Si se incorpora un tercer servicio adicional llamado express, ¿cuántas clases se necesitan para representar todas las combinaciones? ¿Cuántas clases adicionales deben crearse?**

Cada servicio adicional puede activarse o desactivarse de manera independiente, lo que genera dos alternativas por cada uno. Al contar con tres extras, el número de combinaciones se obtiene de la siguiente manera:

\[
2^3 = 2 \times 2 \times 2 = 8
\]

Por lo tanto, se requieren ocho clases para cubrir todos los escenarios. Como inicialmente ya se contaba con cuatro, se deben desarrollar otras cuatro:

\[
8 - 4 = 4
\]

## Paso 2. Implementación mediante composición

**c) ¿Qué modificación fue necesaria para incorporar express en `composicion.ts`? ¿Fue necesario modificar la función `cotizar`?**

Para incorporar el nuevo servicio únicamente se definió una función que representa el ajuste express:

```typescript
export const express: Ajuste = (monto) => monto + 50000;
```

No fue necesario realizar cambios en `cotizar`, debido a que esta función utiliza `reduce` para recorrer y aplicar los ajustes recibidos. De esta forma, puede trabajar con diferentes cantidades y tipos de ajustes sin necesitar modificaciones en su implementación.

## Paso 3. Influencia del orden de ejecución

| Operación | Resultado esperado | Resultado obtenido |
|---|---:|---:|
| `cotizar(100, 1000, [express, seguro])` | 153000 | 153000 |
| `cotizar(100, 1000, [seguro, express])` | 152000 | 152000 |

**d) ¿Cuál es la razón de que ambas llamadas produzcan resultados diferentes?**

La diferencia se debe al orden en que se ejecutan las operaciones. Cuando se aplica primero `express`, se agregan $50,000 al monto y después se calcula el seguro del 2%, obteniendo $153,000. En cambio, cuando se ejecuta primero `seguro`, este porcentaje se calcula sobre los $100,000 iniciales y posteriormente se incorpora el cargo express de $50,000, dando un resultado de $152,000.

## Paso 4. Justificación de la decisión de diseño

**e) En el modelo utilizado en su proyecto, ¿los procedimientos de cálculo están implementados mediante herencia o composición? Indica el archivo y la función correspondientes.**

El proyecto utiliza composición para organizar las operaciones del cálculo. En Elixir, esta lógica se encuentra en `motor/lib/cotizador.ex`, específicamente en la función `calcular/2`. Por otro lado, en TypeScript se implementa en `src/modelo.ts`, mediante `cotizar(borrador, reglas)`.

Ambas implementaciones permiten aplicar distintas transformaciones de manera independiente, utilizando datos inmutables y funciones que procesan el flete base, los descuentos, las cuotas y los recargos, sin depender de una estructura jerárquica de clases.

**f) Menciona una situación en la que considerarías apropiado utilizar herencia y explica por qué no produciría una cantidad excesiva de combinaciones.**

Un ejemplo adecuado sería crear diferentes tipos de errores personalizados que hereden de la clase nativa `Error`. En este caso, la herencia permite representar categorías específicas de errores que comparten una estructura y comportamiento común. No se genera una explosión de combinaciones porque cada tipo representa una categoría particular de fallo, en lugar de acumular diferentes características independientes.
