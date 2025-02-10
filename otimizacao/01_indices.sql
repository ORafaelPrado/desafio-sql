-- ============================================================
-- Otimização — Índices
--
-- Estratégia: indexar (1) chaves estrangeiras usadas em JOIN,
-- (2) colunas de filtro frequente e (3) criar índices compostos
-- na ordem "coluna de igualdade primeiro, intervalo depois".
-- ============================================================

-- JOINs pedidos -> clientes e itens -> pedidos/produtos
CREATE INDEX IF NOT EXISTS idx_pedidos_cliente      ON pedidos (id_cliente);
CREATE INDEX IF NOT EXISTS idx_itens_produto        ON itens_pedido (id_produto);
-- itens_pedido(id_pedido) já é coberto pelo prefixo da PK composta

-- Filtro mais comum do modelo: status = 'FATURADO' + intervalo de datas.
-- Índice composto (igualdade, intervalo) permite busca por faixa dentro
-- da partição do status.
CREATE INDEX IF NOT EXISTS idx_pedidos_status_data  ON pedidos (status, data_pedido);

-- Índice "covering" para consultas de faturamento que só tocam
-- estas colunas: evita acesso à tabela (index-only scan).
CREATE INDEX IF NOT EXISTS idx_itens_cobertura
    ON itens_pedido (id_pedido, quantidade, preco_venda, desconto_pct);

-- PostgreSQL: índice parcial é ainda melhor quando ~85% é FATURADO
-- e as consultas filtram sempre esse status:
-- CREATE INDEX idx_pedidos_faturados ON pedidos (data_pedido) WHERE status = 'FATURADO';

-- Atualizar estatísticas do otimizador após criar índices
ANALYZE;
