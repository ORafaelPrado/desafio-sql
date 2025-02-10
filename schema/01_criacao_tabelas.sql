-- =====================================================================
-- Desafio SQL — Schema do banco de dados
-- Cenário: distribuidora de EPIs (vendas B2B)
-- Dialeto: SQL padrão (testado em SQLite; compatível com PostgreSQL)
-- =====================================================================

DROP TABLE IF EXISTS itens_pedido;
DROP TABLE IF EXISTS pedidos;
DROP TABLE IF EXISTS produtos;
DROP TABLE IF EXISTS clientes;

CREATE TABLE clientes (
    id_cliente      INTEGER PRIMARY KEY,
    razao_social    VARCHAR(120) NOT NULL,
    segmento        VARCHAR(60)  NOT NULL,
    uf              CHAR(2)      NOT NULL,
    data_cadastro   DATE         NOT NULL
);

CREATE TABLE produtos (
    id_produto      INTEGER PRIMARY KEY,
    nome_produto    VARCHAR(120) NOT NULL,
    categoria       VARCHAR(60)  NOT NULL,
    preco_unitario  DECIMAL(10,2) NOT NULL CHECK (preco_unitario > 0),
    custo_unitario  DECIMAL(10,2) NOT NULL CHECK (custo_unitario > 0)
);

CREATE TABLE pedidos (
    id_pedido       INTEGER PRIMARY KEY,
    id_cliente      INTEGER NOT NULL REFERENCES clientes (id_cliente),
    data_pedido     DATE    NOT NULL,
    status          VARCHAR(20) NOT NULL
                    CHECK (status IN ('FATURADO', 'CANCELADO', 'PENDENTE'))
);

CREATE TABLE itens_pedido (
    id_pedido       INTEGER NOT NULL REFERENCES pedidos (id_pedido),
    id_produto      INTEGER NOT NULL REFERENCES produtos (id_produto),
    quantidade      INTEGER NOT NULL CHECK (quantidade > 0),
    preco_venda     DECIMAL(10,2) NOT NULL,
    desconto_pct    DECIMAL(5,2)  NOT NULL DEFAULT 0,
    PRIMARY KEY (id_pedido, id_produto)
);
