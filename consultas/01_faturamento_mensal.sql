-- ============================================================
-- 01. Faturamento mensal com variação percentual mês a mês
-- Técnicas: CTE, agregação, função de janela LAG
-- ============================================================

WITH faturamento AS (
    SELECT
        STRFTIME('%Y-%m', p.data_pedido)                          AS ano_mes,
        -- PostgreSQL: TO_CHAR(p.data_pedido, 'YYYY-MM')
        SUM(i.quantidade * i.preco_venda * (1 - i.desconto_pct / 100.0)) AS receita_liquida
    FROM pedidos p
    JOIN itens_pedido i ON i.id_pedido = p.id_pedido
    WHERE p.status = 'FATURADO'
    GROUP BY 1
)
SELECT
    ano_mes,
    ROUND(receita_liquida, 2)                                   AS receita_liquida,
    ROUND(LAG(receita_liquida) OVER (ORDER BY ano_mes), 2)      AS receita_mes_anterior,
    ROUND(
        100.0 * (receita_liquida - LAG(receita_liquida) OVER (ORDER BY ano_mes))
        / LAG(receita_liquida) OVER (ORDER BY ano_mes), 1
    )                                                           AS variacao_pct
FROM faturamento
ORDER BY ano_mes;
