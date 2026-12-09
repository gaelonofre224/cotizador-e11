--Francisco Bolivar Castaneda Mora
--#22100173

-- Ejercicio 1: Resumen de embarques agrupados por puente
SELECT 
    puente,
    COUNT(*) AS cantidad_embarques,
    SUM(total_centavos) AS suma_total_centavos
FROM embarques
WHERE total_centavos IS NOT NULL
GROUP BY puente
ORDER BY puente ASC;


-- Ejercicio 2: Identificación de embarques con motivo registrado
SELECT 
    id,
    motivo
FROM embarques
WHERE motivo IS NOT NULL
ORDER BY orden ASC;


-- Ejercicio 3: Embarques peligrosos sin número UN asignado
SELECT 
    id
FROM embarques
WHERE tipo = 'peligrosa'
  AND numero_un IS NULL
ORDER BY orden ASC;
