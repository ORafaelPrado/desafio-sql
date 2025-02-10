-- ============================================================
-- 02. Top 3 produtos por categoria (receita e margem)
-- Técnicas: função de janela RANK com PARTITION BY, CTE
-- ============================================================

WITH vendas_produto AS (
    SELECT
        pr.categoria,
        pr.nome_produto,
        SUM(i.quantidade)                                                    AS unidades,
        SUM(i.quantidade * i.preco_venda * (1 - i.desconto_pct / 100.0))     AS receita,
        SUM(i.quantidade * (i.preco_venda * (1 - i.desconto_pct / 100.0) - pr.custo_unitario)) AS margem_bruta
    FROM itens_pedido i
    JOIN pedidos  p  ON p.id_pedido  = i.id_pedido
    JOIN produtos pr ON pr.id_produto = i.id_produto
    WHERE p.status = 'FATURADO'
    GROUP BY pr.categoria, pr.nome_produto
),
ranqueado AS (
    SELECT
        *,
        RANK() OVER (PARTITION BY categoria ORDER BY receita DESC) AS posicao
    FROM vendas_produto
)
SELECT
    categoria,
    posicao,
    nome_produto,
    unidades,
    ROUND(receita, 2)                          AS receita,
    ROUND(margem_bruta, 2)                     AS margem_bruta,
    ROUND(100.0 * margem_bruta / receita, 1)   AS margem_pct
FROM ranqueado
WHERE posicao <= 3
ORDER BY categoria, posicao;
