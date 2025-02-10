-- ============================================================
-- 05. Receita acumulada no ano (YTD) e média móvel de 3 meses
-- Técnicas: janelas com frame (ROWS BETWEEN), acumulado particionado por ano
-- ============================================================

WITH mensal AS (
    SELECT
        STRFTIME('%Y', p.data_pedido)     AS ano,
        STRFTIME('%Y-%m', p.data_pedido)  AS ano_mes,
        SUM(i.quantidade * i.preco_venda * (1 - i.desconto_pct / 100.0)) AS receita
    FROM pedidos p
    JOIN itens_pedido i ON i.id_pedido = p.id_pedido
    WHERE p.status = 'FATURADO'
    GROUP BY 1, 2
)
SELECT
    ano_mes,
    ROUND(receita, 2) AS receita,
    ROUND(
        SUM(receita) OVER (
            PARTITION BY ano
            ORDER BY ano_mes
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ), 2
    ) AS receita_acumulada_ano,
    ROUND(
        AVG(receita) OVER (
            ORDER BY ano_mes
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ), 2
    ) AS media_movel_3m
FROM mensal
ORDER BY ano_mes;
