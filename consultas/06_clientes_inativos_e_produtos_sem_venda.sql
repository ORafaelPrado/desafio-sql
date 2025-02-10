-- ============================================================
-- 06. Clientes sem compra nos últimos 90 dias e produtos sem venda
-- Técnicas: anti-join (NOT EXISTS), agregação com HAVING
-- Obs.: NOT EXISTS é preferível a NOT IN por segurança com NULLs
--       e por permitir ao otimizador usar semi-join.
-- ============================================================

-- 6a. Clientes inativos: última compra há mais de 90 dias da data de referência
WITH referencia AS (
    SELECT MAX(data_pedido) AS data_ref FROM pedidos
)
SELECT
    c.razao_social,
    c.uf,
    MAX(p.data_pedido)                                        AS ultima_compra,
    CAST(JULIANDAY((SELECT data_ref FROM referencia))
       - JULIANDAY(MAX(p.data_pedido)) AS INTEGER)            AS dias_sem_comprar
FROM clientes c
JOIN pedidos p ON p.id_cliente = c.id_cliente AND p.status = 'FATURADO'
GROUP BY c.id_cliente, c.razao_social, c.uf
HAVING JULIANDAY((SELECT data_ref FROM referencia)) - JULIANDAY(MAX(p.data_pedido)) > 90
ORDER BY dias_sem_comprar DESC;

-- 6b. Produtos nunca vendidos em pedidos faturados
SELECT pr.id_produto, pr.nome_produto, pr.categoria
FROM produtos pr
WHERE NOT EXISTS (
    SELECT 1
    FROM itens_pedido i
    JOIN pedidos p ON p.id_pedido = i.id_pedido
    WHERE i.id_produto = pr.id_produto
      AND p.status = 'FATURADO'
);
