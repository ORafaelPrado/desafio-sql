# Desafio SQL — Consultas e Otimização

Criação e otimização de consultas SQL para análise e extração de dados, com foco em boas práticas de performance e organização.

O modelo simula o faturamento de uma distribuidora de EPIs: `clientes`, `produtos`, `pedidos` e `itens_pedido` (~3.000 pedidos / ~7.500 itens em 2024–2025, gerados com seed fixa).

## Modelo de dados

```
clientes 1───N pedidos 1───N itens_pedido N───1 produtos
```

## Consultas analíticas ([consultas/](consultas/))

| # | Consulta | Técnicas |
|---|---|---|
| 01 | Faturamento mensal com variação % | CTE, `LAG` |
| 02 | Top 3 produtos por categoria (receita e margem) | `RANK` com `PARTITION BY` |
| 03 | Recorrência de compra por cliente | `LAG`, intervalo entre datas, `CASE` |
| 04 | Ticket médio e participação por segmento | Agregação em 2 níveis, `SUM() OVER ()` |
| 05 | Receita acumulada no ano (YTD) + média móvel 3m | Janelas com frame (`ROWS BETWEEN`) |
| 06 | Clientes inativos (90 dias) e produtos sem venda | Anti-join (`NOT EXISTS`), `HAVING` |
| 07 | Pareto: clientes que concentram 80% da receita | Acumulado com janela, % do total |

## Otimização ([otimizacao/](otimizacao/))

- **[01_indices.sql](otimizacao/01_indices.sql)** — estratégia de indexação: FKs de join, índice composto `(status, data_pedido)` na ordem igualdade→intervalo e índice *covering* para consultas de faturamento.
- **[02_reescrita_consultas.sql](otimizacao/02_reescrita_consultas.sql)** — 5 casos antes/depois: subconsulta correlacionada → janela, predicado sargável, `NOT IN` → `NOT EXISTS`, `JOIN+DISTINCT` → `EXISTS`, pré-agregação antes do join.
- **[03_boas_praticas.md](otimizacao/03_boas_praticas.md)** — resumo das práticas de performance e organização adotadas.

### Efeito medido dos índices (plano de execução)

```
SEM índices:  SCAN p                          <- varredura completa de pedidos
COM índices:  SEARCH p USING INDEX idx_pedidos_status_data (status=? AND data_pedido>?...)
              SEARCH i USING COVERING INDEX idx_itens_cobertura   <- não toca a tabela
```

## Como executar

Não precisa instalar nada além do Python (usa SQLite embutido):

```bash
python scripts/gerar_carga.py       # gera schema/02_carga_dados.sql (seed fixa)
python scripts/executar_desafio.py  # cria o banco, roda as 7 consultas e o comparativo de índices
```

Os arquivos `.sql` usam SQL padrão; as poucas funções específicas do SQLite (`STRFTIME`, `JULIANDAY`) têm o equivalente PostgreSQL comentado ao lado.

## Estrutura

```
├── schema/
│   ├── 01_criacao_tabelas.sql   # DDL com PKs, FKs e CHECKs
│   └── 02_carga_dados.sql       # carga sintética reprodutível
├── consultas/                   # 7 consultas analíticas comentadas
├── otimizacao/                  # índices, reescritas e boas práticas
└── scripts/
    ├── gerar_carga.py           # gerador da carga
    └── executar_desafio.py      # runner: consultas + EXPLAIN antes/depois
```
