-- ============================================================
-- 07. Análise de Pareto: quais clientes concentram 80% da receita?
-- Técnicas: acumulado com janela, percentual do total, filtro sobre CTE
-- ============================================================

WITH receita_cliente AS (
    SELECT
        c.id_cliente,
        c.razao_social,
        SUM(i.quantidade * i.preco_venda * (1 - i.desconto_pct / 100.0)) AS receita
    FROM pedidos p
    JOIN clientes c     ON c.id_cliente = p.id_cliente
    JOIN itens_pedido i ON i.id_pedido  = p.id_pedido
    WHERE p.status = 'FATURADO'
    GROUP BY c.id_cliente, c.razao_social
),
acumulado AS (
    SELECT
        razao_social,
        receita,
        SUM(receita) OVER (ORDER BY receita DESC)      AS receita_acumulada,
        SUM(receita) OVER ()                           AS receita_total,
        ROW_NUMBER() OVER (ORDER BY receita DESC)      AS posicao
    FROM receita_cliente
)
SELECT
    posicao,
    razao_social,
    ROUND(receita, 2)                                      AS receita,
    ROUND(100.0 * receita_acumulada / receita_total, 1)    AS acumulado_pct
FROM acumulado
WHERE 100.0 * (receita_acumulada - receita) / receita_total < 80  -- entra quem fecha os 80%
ORDER BY posicao;
