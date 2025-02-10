# Boas práticas de performance e organização de consultas

## Organização e legibilidade

1. **CTEs com nomes descritivos** em vez de subconsultas aninhadas — a consulta lê de cima para baixo como um pipeline (`faturamento` → `ranqueado` → resultado).
2. **Uma responsabilidade por CTE**: filtrar, depois agregar, depois ranquear.
3. **Aliases curtos e consistentes** (`p` = pedidos, `i` = itens_pedido, `c` = clientes, `pr` = produtos).
4. **Nunca `SELECT *` em produção** — quebra com mudança de schema, impede index-only scan e trafega colunas inúteis.
5. Comentário de cabeçalho em toda consulta: objetivo, técnicas e observações de dialeto.

## Performance

| Prática | Por quê |
|---|---|
| Predicados **sargáveis** (`data >= X AND data < Y` em vez de `STRFTIME(...) = ...`) | Função sobre a coluna impede o uso de índice |
| `NOT EXISTS` em vez de `NOT IN` | `NOT IN` com `NULL` retorna vazio silenciosamente; `NOT EXISTS` vira anti-join |
| `EXISTS` em vez de `JOIN + DISTINCT` | Semi-join para na primeira ocorrência |
| Janela (`ROW_NUMBER`) em vez de subconsulta correlacionada | Uma passada ordenada em vez de N execuções da subconsulta |
| Pré-agregar antes do `JOIN` | Reduz a cardinalidade que entra na junção |
| Índice composto `(igualdade, intervalo)` | Ex.: `(status, data_pedido)` — busca pontual no status, range na data |
| Índice covering para consultas quentes | Resolve a consulta só no índice, sem acessar a tabela |
| `ANALYZE` após carga/criação de índices | Estatísticas atualizadas = planos melhores |

## Como medir

- **SQLite**: `EXPLAIN QUERY PLAN <consulta>;` — procure `SCAN` (ruim em tabela grande) vs `SEARCH ... USING INDEX` / `USING COVERING INDEX` (bom).
- **PostgreSQL**: `EXPLAIN (ANALYZE, BUFFERS) <consulta>;` — compare custo estimado × tempo real, verifique `Seq Scan` vs `Index Scan`/`Index Only Scan` e derramamentos para disco (`Sort Method: external merge`).

O script [`scripts/executar_desafio.py`](../scripts/executar_desafio.py) roda todas as consultas e imprime o plano de execução antes/depois dos índices — os resultados medidos estão no README.
