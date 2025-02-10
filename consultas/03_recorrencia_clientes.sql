-- ============================================================
-- 03. Recorrência de compra: intervalo médio entre pedidos por cliente
--     e classificação de atividade
-- Técnicas: LAG, JULIANDAY (SQLite) / subtração de datas, CASE
-- ============================================================

WITH pedidos_cliente AS (
    SELECT
        p.id_cliente,
        p.data_pedido,
        LAG(p.data_pedido) OVER (
            PARTITION BY p.id_cliente ORDER BY p.data_pedido
        ) AS pedido_anterior
    FROM pedidos p
    WHERE p.status = 'FATURADO'
),
intervalos AS (
    SELECT
        id_cliente,
        JULIANDAY(data_pedido) - JULIANDAY(pedido_anterior) AS dias_entre_pedidos
        -- PostgreSQL: data_pedido - pedido_anterior
    FROM pedidos_cliente
    WHERE pedido_anterior IS NOT NULL
)
SELECT
    c.razao_social,
    c.segmento,
    COUNT(*) + 1                                  AS total_pedidos,
    ROUND(AVG(i.dias_entre_pedidos), 1)           AS media_dias_entre_pedidos,
    CASE
        WHEN AVG(i.dias_entre_pedidos) <= 10 THEN 'Alta frequência'
        WHEN AVG(i.dias_entre_pedidos) <= 25 THEN 'Frequência média'
        ELSE 'Baixa frequência'
    END                                           AS classificacao
FROM intervalos i
JOIN clientes c ON c.id_cliente = i.id_cliente
GROUP BY c.id_cliente, c.razao_social, c.segmento
ORDER BY media_dias_entre_pedidos
LIMIT 15;
