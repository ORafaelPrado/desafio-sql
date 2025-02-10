"""
Gera o arquivo schema/02_carga_dados.sql com dados sintéticos e reprodutíveis
(seed fixa) para o desafio: ~40 clientes, 12 produtos, ~3.000 pedidos
e ~7.000 itens ao longo de 2024-2025.
"""

import random
from datetime import date, timedelta
from pathlib import Path

random.seed(42)

BASE = Path(__file__).resolve().parents[1]
SAIDA = BASE / "schema" / "02_carga_dados.sql"

SEGMENTOS = ["Construção Civil", "Indústria", "Agronegócio", "Logística", "Mineração", "Energia"]
UFS = ["SP", "MG", "RJ", "RS", "PR", "BA", "GO", "PA", "CE", "MT"]

PRODUTOS = [
    (1, "Capacete de Segurança Classe B", "Proteção da Cabeça", 28.90, 16.50),
    (2, "Luva de Vaqueta Petroleira", "Proteção das Mãos", 15.50, 8.20),
    (3, "Óculos de Proteção Incolor", "Proteção dos Olhos", 9.90, 4.10),
    (4, "Protetor Auricular Plug Silicone", "Proteção Auditiva", 3.20, 1.10),
    (5, "Botina de Segurança Bico PVC", "Proteção dos Pés", 89.90, 52.00),
    (6, "Respirador PFF2 com Válvula", "Proteção Respiratória", 4.75, 1.90),
    (7, "Cinto de Segurança Paraquedista", "Proteção contra Quedas", 189.00, 110.00),
    (8, "Avental de Raspa de Couro", "Proteção do Tronco", 32.40, 18.00),
    (9, "Máscara de Solda Automática", "Proteção Facial", 145.00, 88.00),
    (10, "Creme Protetor para Pele Grupo 2", "Proteção da Pele", 18.60, 9.30),
    (11, "Luva Nitrílica Descartável (cx 100)", "Proteção das Mãos", 42.00, 24.00),
    (12, "Trava-Quedas para Corda 12mm", "Proteção contra Quedas", 98.00, 55.00),
]

# produtos recém-cadastrados, ainda sem nenhuma venda (para a consulta 06b)
PRODUTOS_SEM_VENDA = [
    (13, "Luva Anticorte Nível 5", "Proteção das Mãos", 27.90, 15.00),
    (14, "Capacete com Jugular e Viseira", "Proteção da Cabeça", 74.50, 41.00),
]

NOMES_EMPRESA = [
    "Construtora Horizonte", "Metalúrgica Vale do Aço", "Agropecuária Campo Verde",
    "Transportadora Rota Sul", "Frigorífico Boi Bravo", "Mineradora Serra Alta",
    "Química Industrial NE", "Usina Cana Doce", "Estaleiro Porto Seguro",
    "Energia Eólica dos Ventos", "Pavimentadora Asfalto Bom", "Siderúrgica Ferro Novo",
    "Cooperativa Grão de Ouro", "Logística Entrega Já", "Cimentos Pedra Firme",
    "Torres e Telecom", "Petroquímica Litoral", "Madeireira Ipê Roxo",
    "Fundição Metal Duro", "Granja Ovo de Ouro",
]


def sql_str(valor: str) -> str:
    return "'" + valor.replace("'", "''") + "'"


def main() -> None:
    linhas = [
        "-- ============================================================",
        "-- Carga de dados sintéticos (gerado por scripts/gerar_carga.py)",
        "-- ============================================================",
        "",
    ]

    # ---- clientes ----
    linhas.append("INSERT INTO clientes (id_cliente, razao_social, segmento, uf, data_cadastro) VALUES")
    valores = []
    for i in range(1, 41):
        nome = f"{random.choice(NOMES_EMPRESA)} {random.choice(['Ltda', 'S/A', 'EIRELI'])} {i:02d}"
        segmento = random.choice(SEGMENTOS)
        uf = random.choice(UFS)
        cadastro = date(2023, 1, 1) + timedelta(days=random.randint(0, 700))
        valores.append(f"({i}, {sql_str(nome)}, {sql_str(segmento)}, '{uf}', '{cadastro}')")
    linhas.append(",\n".join(valores) + ";")
    linhas.append("")

    # ---- produtos ----
    linhas.append("INSERT INTO produtos (id_produto, nome_produto, categoria, preco_unitario, custo_unitario) VALUES")
    valores = [
        f"({pid}, {sql_str(nome)}, {sql_str(cat)}, {preco}, {custo})"
        for pid, nome, cat, preco, custo in PRODUTOS + PRODUTOS_SEM_VENDA
    ]
    linhas.append(",\n".join(valores) + ";")
    linhas.append("")

    # ---- pedidos e itens ----
    pedidos = []
    itens = []
    id_pedido = 1
    inicio = date(2024, 1, 1)

    for _ in range(3000):
        id_cliente = random.randint(1, 40)
        # sazonalidade simples: mais pedidos no 2º semestre
        dia = random.randint(0, 729)
        if random.random() < 0.35:
            dia = random.randint(365, 729)
        # clientes 36 a 40 são "churned": só compraram no 1º semestre de 2024
        # (alimenta a consulta 06a - clientes inativos)
        if id_cliente >= 36:
            dia = random.randint(0, 180)
        data_pedido = inicio + timedelta(days=dia)
        status = random.choices(
            ["FATURADO", "CANCELADO", "PENDENTE"], weights=[85, 8, 7]
        )[0]
        pedidos.append(f"({id_pedido}, {id_cliente}, '{data_pedido}', '{status}')")

        for produto in random.sample(PRODUTOS, k=random.randint(1, 4)):
            quantidade = random.randint(1, 150)
            desconto = random.choice([0, 0, 0, 5, 10, 15])
            itens.append(
                f"({id_pedido}, {produto[0]}, {quantidade}, {produto[3]}, {desconto})"
            )
        id_pedido += 1

    linhas.append("INSERT INTO pedidos (id_pedido, id_cliente, data_pedido, status) VALUES")
    linhas.append(",\n".join(pedidos) + ";")
    linhas.append("")
    linhas.append("INSERT INTO itens_pedido (id_pedido, id_produto, quantidade, preco_venda, desconto_pct) VALUES")
    linhas.append(",\n".join(itens) + ";")
    linhas.append("")

    SAIDA.write_text("\n".join(linhas), encoding="utf-8")
    print(f"Gerado: {SAIDA} ({len(pedidos)} pedidos, {len(itens)} itens)")


if __name__ == "__main__":
    main()
