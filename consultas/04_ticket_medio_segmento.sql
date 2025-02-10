-- ============================================================
-- 04. Ticket médio e participação de receita por segmento
-- Técnicas: agregação em dois níveis (pedido -> segmento),
--           função de janela para % do total
-- ============================================================

WITH valor_pedido AS (
    SELECT
        p.id_pedido,
        c.segmento,
        SUM(i.quantidade * i.preco_venda * (1 - i.desconto_pct / 100.0)) AS valor
    FROM pedidos p
    JOIN clientes c     ON c.id_cliente = p.id_cliente
    JOIN itens_pedido i ON i.id_pedido  = p.id_pedido
    WHERE p.status = 'FATURADO'
    GROUP BY p.id_pedido, c.segmento
)
SELECT
    segmento,
    COUNT(*)                                              AS pedidos,
    ROUND(SUM(valor), 2)                                  AS receita_total,
    ROUND(AVG(valor), 2)                                  AS ticket_medio,
    ROUND(100.0 * SUM(valor) / SUM(SUM(valor)) OVER (), 1) AS participacao_pct
FROM valor_pedido
GROUP BY segmento
ORDER BY receita_total DESC;
