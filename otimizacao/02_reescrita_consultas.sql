-- ============================================================
-- Otimização — Reescrita de consultas (antes / depois)
-- Cada bloco mostra um antipadrão comum e a versão otimizada.
-- ============================================================


-- ------------------------------------------------------------
-- CASO 1: Subconsulta correlacionada -> função de janela
-- ------------------------------------------------------------

-- ANTES (O(n²) lógico: a subconsulta roda para cada pedido)
SELECT p.id_pedido, p.id_cliente, p.data_pedido
FROM pedidos p
WHERE p.data_pedido = (
    SELECT MAX(p2.data_pedido)
    FROM pedidos p2
    WHERE p2.id_cliente = p.id_cliente
);

-- DEPOIS (uma única passada com ROW_NUMBER)
WITH ordenado AS (
    SELECT
        id_pedido, id_cliente, data_pedido,
        ROW_NUMBER() OVER (PARTITION BY id_cliente ORDER BY data_pedido DESC) AS rn
    FROM pedidos
)
SELECT id_pedido, id_cliente, data_pedido
FROM ordenado
WHERE rn = 1;


-- ------------------------------------------------------------
-- CASO 2: Função sobre a coluna no WHERE -> predicado sargável
-- ------------------------------------------------------------

-- ANTES (STRFTIME sobre a coluna impede o uso de índice em data_pedido)
SELECT COUNT(*)
FROM pedidos
WHERE STRFTIME('%Y', data_pedido) = '2025';

-- DEPOIS (intervalo permite range scan no índice)
SELECT COUNT(*)
FROM pedidos
WHERE data_pedido >= '2025-01-01'
  AND data_pedido <  '2026-01-01';


-- ------------------------------------------------------------
-- CASO 3: NOT IN -> NOT EXISTS
-- NOT IN retorna vazio se a sublista tiver NULL e costuma
-- gerar plano pior; NOT EXISTS vira anti-join.
-- ------------------------------------------------------------

-- ANTES
SELECT c.razao_social
FROM clientes c
WHERE c.id_cliente NOT IN (SELECT p.id_cliente FROM pedidos p);

-- DEPOIS
SELECT c.razao_social
FROM clientes c
WHERE NOT EXISTS (
    SELECT 1 FROM pedidos p WHERE p.id_cliente = c.id_cliente
);


-- ------------------------------------------------------------
-- CASO 4: DISTINCT + JOIN desnecessário -> EXISTS (semi-join)
-- ------------------------------------------------------------

-- ANTES (junta tudo para depois deduplicar)
SELECT DISTINCT c.id_cliente, c.razao_social
FROM clientes c
JOIN pedidos p ON p.id_cliente = c.id_cliente
WHERE p.status = 'CANCELADO';

-- DEPOIS (para no primeiro pedido cancelado encontrado)
SELECT c.id_cliente, c.razao_social
FROM clientes c
WHERE EXISTS (
    SELECT 1 FROM pedidos p
    WHERE p.id_cliente = c.id_cliente AND p.status = 'CANCELADO'
);


-- ------------------------------------------------------------
-- CASO 5: agregar cedo, juntar depois
-- Agregar itens_pedido ANTES do join reduz as linhas que
-- participam da junção com pedidos/clientes.
-- ------------------------------------------------------------

-- ANTES (junção linha a linha e agregação no final)
SELECT c.segmento,
       SUM(i.quantidade * i.preco_venda) AS receita
FROM itens_pedido i
JOIN pedidos  p ON p.id_pedido  = i.id_pedido
JOIN clientes c ON c.id_cliente = p.id_cliente
WHERE p.status = 'FATURADO'
GROUP BY c.segmento;

-- DEPOIS (pré-agrega por pedido; o join processa 1 linha por pedido)
WITH total_pedido AS (
    SELECT id_pedido, SUM(quantidade * preco_venda) AS receita
    FROM itens_pedido
    GROUP BY id_pedido
)
SELECT c.segmento, SUM(t.receita) AS receita
FROM total_pedido t
JOIN pedidos  p ON p.id_pedido  = t.id_pedido AND p.status = 'FATURADO'
JOIN clientes c ON c.id_cliente = p.id_cliente
GROUP BY c.segmento;
