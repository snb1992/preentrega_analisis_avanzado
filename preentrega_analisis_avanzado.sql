
/*
Pre-entrega: Script de análisis avanzado con Window Functions

Sobre la base de datos tienda cree 3 cte para desarrollar la consulta
*/

/*
CTE 1: ventas_mensuales: Agrupe las tablas pedidos y detalle_pedidos mediante 
un join por medio de la columna pedido_id, luego use otro join para agrupar 
la tabla productos mediante la columna producto_id, luego agrupe la tabla categoria 
con otro join mediante la columna categoria_id. Uso date trunc para normalizar las 
fechas al primer dia del mes y ver las ventas del mismo mes juntas
*/

WITH ventas_mensuales AS (
    SELECT
        DATE_TRUNC('month', pe.fecha_pedido) AS mes,
        cat.nombre_categoria	AS categoria,
        SUM(dp.subtotal)	AS total_ventas
    FROM pedidos pe
    JOIN detalle_pedidos dp ON pe.pedido_id   = dp.pedido_id
    JOIN productos p        ON dp.producto_id = p.producto_id
    JOIN categorias cat     ON p.categoria_id = cat.categoria_id
    GROUP BY DATE_TRUNC('month', pe.fecha_pedido), cat.nombre_categoria
),

/*
CTE 2: metricas_ventana: con la cte anterior, aplico rank para tener cada
categoria del mes rankeada segun el total_ventas, con partition_by que reinicia 
el rank por cada mes y sumo el total_ventas en una columna llamada
acumulado_categoria, esto suma el total mes a mes de cada categoria.
*/

metricas_ventana AS (
    SELECT
        mes,
        categoria,
        total_ventas,
        RANK() OVER (
            PARTITION BY mes
            ORDER BY total_ventas DESC)	AS ranking_mes,
        SUM(total_ventas) OVER (
            PARTITION BY categoria ORDER BY mes)	AS acumulado_categoria
    FROM ventas_mensuales
),

/*
CTE 3: promedio_categoria: Esto calcula el promedio historico de ventas mensuales 
en cada categoria, luego se usa para expresar la comparativa_promedio
*/

promedio_categoria AS (
    SELECT
        categoria,
        AVG(total_ventas) AS promedio_historico
    FROM ventas_mensuales
    GROUP BY categoria
)
/*El cuerpo de la consulta es este SELECT, que realiza un join entre dos 
tablas generadas por cte, metricas_ventana y promedio_categoria por medio de 
la columna categoria y usa el case when para darle una etiqueta al mes segun 
el promedio historico de cada categoria comparado contra las ventas mensuales
*/

SELECT
    mv.mes,
    mv.categoria,
    mv.total_ventas,
    mv.ranking_mes,
    mv.acumulado_categoria,
    pc.promedio_historico,
    CASE
        WHEN mv.total_ventas >= pc.promedio_historico THEN 'Exitoso'
        ELSE 'Bajo el promedio'
    END AS comparativa_promedio
FROM metricas_ventana mv
JOIN promedio_categoria pc ON mv.categoria = pc.categoria
ORDER BY mv.mes, mv.ranking_mes;