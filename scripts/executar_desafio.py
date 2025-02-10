"""
Executa o desafio de ponta a ponta em SQLite (sem dependências externas):

1. Cria o schema (schema/01_criacao_tabelas.sql)
2. Carrega os dados (schema/02_carga_dados.sql)
3. Roda todas as consultas de consultas/ e mostra as primeiras linhas
4. Demonstra o efeito dos índices com EXPLAIN QUERY PLAN e tempo de execução

Uso:
    python scripts/executar_desafio.py
"""

import sqlite3
import time
from pathlib import Path

BASE = Path(__file__).resolve().parents[1]

CONSULTA_BENCHMARK = """
SELECT c.segmento,
       COUNT(DISTINCT p.id_pedido) AS pedidos,
       ROUND(SUM(i.quantidade * i.preco_venda * (1 - i.desconto_pct / 100.0)), 2) AS receita
FROM pedidos p
JOIN clientes c     ON c.id_cliente = p.id_cliente
JOIN itens_pedido i ON i.id_pedido  = p.id_pedido
WHERE p.status = 'FATURADO'
  AND p.data_pedido >= '2025-01-01' AND p.data_pedido < '2026-01-01'
GROUP BY c.segmento
ORDER BY receita DESC;
"""


def executar_sql_arquivo(conn: sqlite3.Connection, caminho: Path) -> None:
    conn.executescript(caminho.read_text(encoding="utf-8"))


def rodar_consultas(conn: sqlite3.Connection) -> None:
    for arquivo in sorted((BASE / "consultas").glob("*.sql")):
        print(f"\n{'=' * 70}\n>>> {arquivo.name}\n{'=' * 70}")
        sql = arquivo.read_text(encoding="utf-8")
        # arquivos podem conter mais de uma consulta (ex.: 06a e 06b)
        blocos = []
        for bruto in sql.split(";"):
            # remove linhas que são apenas comentário para detectar SQL real
            linhas_sql = [l for l in bruto.splitlines() if l.strip() and not l.strip().startswith("--")]
            if linhas_sql:
                blocos.append(bruto.strip())
        for bloco in blocos:
            try:
                cursor = conn.execute(bloco)
            except sqlite3.OperationalError as exc:
                print(f"ERRO: {exc}")
                continue
            colunas = [d[0] for d in cursor.description or []]
            linhas = cursor.fetchmany(8)
            if colunas:
                print(" | ".join(colunas))
                for linha in linhas:
                    print(" | ".join(str(v) for v in linha))
                restante = cursor.fetchall()
                if restante:
                    print(f"... (+{len(restante)} linhas)")


def medir(conn: sqlite3.Connection, sql: str, repeticoes: int = 20) -> float:
    inicio = time.perf_counter()
    for _ in range(repeticoes):
        conn.execute(sql).fetchall()
    return (time.perf_counter() - inicio) / repeticoes * 1000


def demonstrar_otimizacao(conn: sqlite3.Connection) -> None:
    print(f"\n{'=' * 70}\n>>> OTIMIZAÇÃO: efeito dos índices\n{'=' * 70}")

    print("\n-- Plano SEM índices:")
    for linha in conn.execute("EXPLAIN QUERY PLAN " + CONSULTA_BENCHMARK):
        print("  ", linha[3])
    tempo_antes = medir(conn, CONSULTA_BENCHMARK)

    executar_sql_arquivo(conn, BASE / "otimizacao" / "01_indices.sql")

    print("\n-- Plano COM índices:")
    for linha in conn.execute("EXPLAIN QUERY PLAN " + CONSULTA_BENCHMARK):
        print("  ", linha[3])
    tempo_depois = medir(conn, CONSULTA_BENCHMARK)

    print(f"\nTempo médio sem índices: {tempo_antes:.2f} ms")
    print(f"Tempo médio com índices: {tempo_depois:.2f} ms")
    if tempo_depois < tempo_antes:
        print(f"Ganho: {tempo_antes / tempo_depois:.1f}x mais rápido")


def main() -> None:
    conn = sqlite3.connect(":memory:")
    executar_sql_arquivo(conn, BASE / "schema" / "01_criacao_tabelas.sql")
    executar_sql_arquivo(conn, BASE / "schema" / "02_carga_dados.sql")

    total = conn.execute("SELECT COUNT(*) FROM pedidos").fetchone()[0]
    print(f"Banco criado em memória: {total} pedidos carregados.")

    rodar_consultas(conn)
    demonstrar_otimizacao(conn)
    conn.close()


if __name__ == "__main__":
    main()
