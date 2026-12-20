"""
Gera a base de dados sintética do projeto de análise financeira com SQL.

Os dados são FICTÍCIOS, criados apenas para estudo e portfólio:
uma empresa fictícia ("Comercial Horizonte") com 12 meses de contas
a pagar e a receber (jan a dez de 2025).

Uso:
    python gerar_dados.py

Saída: arquivos CSV na pasta dados/ e um banco SQLite
(dados/financeiro.db) pronto para rodar as consultas de consultas.sql.
"""

import random
import sqlite3
from datetime import date, timedelta
from pathlib import Path

import pandas as pd

SEED = 42
random.seed(SEED)

PASTA = Path(__file__).parent
PASTA_DADOS = PASTA / "dados"
PASTA_DADOS.mkdir(exist_ok=True)

ANO = 2025

# ---------------------------------------------------------------- clientes
NOMES_CLIENTES = [
    "Mercado Bom Preço", "Padaria Trigo Real", "Farmácia Vida Mais",
    "Loja Estilo Urbano", "Restaurante Sabor da Casa", "Oficina do Carlos",
    "Papelaria Central", "Academia Corpo Livre", "Hotel Serra Verde",
    "Construtora Alicerce", "Clínica Sorriso", "Pet Shop Amigo Fiel",
    "Supermercado União", "Livraria Saber", "Auto Peças Rodovia",
    "Cafeteria Aroma", "Escola Futuro Vivo", "Imobiliária Lar Certo",
    "Distribuidora Vale do Sol", "Gráfica Impressão Total",
    "Salão Beleza Pura", "Transportadora Rota Sul", "Floricultura Jardim",
    "Eletrônica TechPoint", "Móveis Casa Nova",
]
SEGMENTOS = ["Varejo", "Serviços", "Alimentação", "Saúde", "Construção", "Educação"]

clientes = []
for i, nome in enumerate(NOMES_CLIENTES, start=1):
    clientes.append({
        "id_cliente": i,
        "nome": nome,
        "segmento": random.choice(SEGMENTOS),
        "cidade": random.choice(["Rio Verde", "Jataí", "Goiânia", "Mineiros"]),
        "data_cadastro": date(2023, 1, 1) + timedelta(days=random.randint(0, 700)),
        # perfil de pagamento: bom pagador atrasa pouco; mau pagador, muito
        "perfil_pagamento": random.choices(
            ["bom", "regular", "mau"], weights=[0.55, 0.30, 0.15])[0],
    })
df_clientes = pd.DataFrame(clientes)

# ------------------------------------------------------------ fornecedores
NOMES_FORNECEDORES = [
    "Distribuidora Nacional", "Embalagens Sul", "Energia Elétrica GO",
    "Telecom Brasil", "Transportes Ágil", "Papel e Cia", "Combustíveis BR",
    "Software GestãoPro", "Limpeza Total", "Alimentos do Campo",
    "Ferragens Industrial", "Publicidade Criativa", "Seguros Proteção",
    "Manutenção Predial", "Bebidas Refrescantes",
]
fornecedores = []
for i, nome in enumerate(NOMES_FORNECEDORES, start=1):
    fornecedores.append({
        "id_fornecedor": i,
        "nome": nome,
        "cidade": random.choice(["Rio Verde", "Goiânia", "São Paulo", "Uberlândia"]),
    })
df_fornecedores = pd.DataFrame(fornecedores)

# -------------------------------------------------------------- categorias
categorias = [
    (1, "Mercadorias para revenda", "despesa"),
    (2, "Aluguel", "despesa"),
    (3, "Energia e água", "despesa"),
    (4, "Combustível e transporte", "despesa"),
    (5, "Marketing", "despesa"),
    (6, "Software e telefonia", "despesa"),
    (7, "Manutenção", "despesa"),
    (8, "Impostos e taxas", "despesa"),
    (9, "Folha de pagamento", "despesa"),
    (10, "Vendas de mercadorias", "receita"),
    (11, "Prestação de serviços", "receita"),
]
df_categorias = pd.DataFrame(categorias, columns=["id_categoria", "nome", "tipo"])

# --------------------------------------------------------- contas a receber
# Cada cliente gera de 2 a 6 títulos por mês, com sazonalidade
# (meses de fim de ano vendem mais).
SAZONALIDADE = {1: 0.85, 2: 0.85, 3: 0.95, 4: 1.0, 5: 1.05, 6: 1.0,
                7: 0.95, 8: 1.0, 9: 1.05, 10: 1.1, 11: 1.25, 12: 1.35}

contas_receber = []
id_titulo = 1
for mes in range(1, 13):
    for cliente in clientes:
        for _ in range(random.randint(2, 6)):
            emissao = date(ANO, mes, random.randint(1, 28))
            prazo = random.choice([15, 30, 30, 45, 60])
            vencimento = emissao + timedelta(days=prazo)
            valor = round(random.uniform(300, 4200) * SAZONALIDADE[mes], 2)

            # comportamento de pagamento conforme o perfil do cliente
            perfil = cliente["perfil_pagamento"]
            if perfil == "bom":
                atraso = random.choices([0, 3, 7], weights=[0.8, 0.15, 0.05])[0]
                inadimplente = random.random() < 0.01
            elif perfil == "regular":
                atraso = random.choices([0, 10, 20, 35], weights=[0.5, 0.3, 0.15, 0.05])[0]
                inadimplente = random.random() < 0.05
            else:
                atraso = random.choices([15, 30, 60, 90], weights=[0.3, 0.3, 0.25, 0.15])[0]
                inadimplente = random.random() < 0.18

            pagamento = vencimento + timedelta(days=atraso)
            hoje = date(ANO, 12, 31)
            if inadimplente or pagamento > hoje:
                status = "em aberto" if vencimento > hoje else "vencido"
                data_pagamento = None
                valor_pago = 0.0
            else:
                status = "pago"
                data_pagamento = pagamento
                # juros de mora simples de 1% ao mês sobre o atraso
                valor_pago = round(valor * (1 + 0.01 * atraso / 30), 2)

            contas_receber.append({
                "id_titulo": id_titulo,
                "id_cliente": cliente["id_cliente"],
                "id_categoria": random.choices([10, 11], weights=[0.8, 0.2])[0],
                "data_emissao": emissao,
                "data_vencimento": vencimento,
                "data_pagamento": data_pagamento,
                "valor": valor,
                "valor_pago": valor_pago,
                "status": status,
            })
            id_titulo += 1
df_receber = pd.DataFrame(contas_receber)

# ------------------------------------------------------------ contas a pagar
# Despesas recorrentes mensais + compras variáveis de mercadorias.
contas_pagar = []
id_titulo = 1
for mes in range(1, 13):
    recorrentes = [
        # (id_fornecedor, id_categoria, valor base, dia de vencimento)
        (3, 3, 1850, 10),    # energia e água
        (4, 6, 620, 15),     # software e telefonia
        (8, 6, 890, 5),      # sistema de gestão
        (None, 2, 6500, 5),  # aluguel
        (None, 9, 28400, 5), # folha de pagamento
        (None, 8, 4200, 20), # impostos
    ]
    for id_forn, id_cat, base, dia in recorrentes:
        emissao = date(ANO, mes, 1)
        vencimento = date(ANO, mes, dia)
        valor = round(base * random.uniform(0.92, 1.12), 2)
        atraso = random.choices([0, 2, 5], weights=[0.85, 0.1, 0.05])[0]
        pagamento = vencimento + timedelta(days=atraso)
        contas_pagar.append({
            "id_titulo": id_titulo, "id_fornecedor": id_forn,
            "id_categoria": id_cat, "data_emissao": emissao,
            "data_vencimento": vencimento,
            "data_pagamento": pagamento if pagamento <= date(ANO, 12, 31) else None,
            "valor": valor,
            "valor_pago": valor if pagamento <= date(ANO, 12, 31) else 0.0,
            "status": "pago" if pagamento <= date(ANO, 12, 31) else "em aberto",
        })
        id_titulo += 1

    # compras de mercadorias e despesas variáveis
    for _ in range(random.randint(10, 16)):
        emissao = date(ANO, mes, random.randint(1, 28))
        vencimento = emissao + timedelta(days=random.choice([15, 30, 45]))
        id_cat = random.choices([1, 4, 5, 7], weights=[0.62, 0.14, 0.12, 0.12])[0]
        valor = round(random.uniform(1500, 16000) * SAZONALIDADE[mes], 2) \
            if id_cat == 1 else round(random.uniform(250, 3500), 2)
        atraso = random.choices([0, 3, 8, 15], weights=[0.75, 0.15, 0.07, 0.03])[0]
        pagamento = vencimento + timedelta(days=atraso)
        pago = pagamento <= date(ANO, 12, 31)
        contas_pagar.append({
            "id_titulo": id_titulo,
            "id_fornecedor": random.randint(1, len(NOMES_FORNECEDORES)),
            "id_categoria": id_cat, "data_emissao": emissao,
            "data_vencimento": vencimento,
            "data_pagamento": pagamento if pago else None,
            "valor": valor, "valor_pago": valor if pago else 0.0,
            "status": "pago" if pago else ("vencido" if vencimento <= date(ANO, 12, 31) else "em aberto"),
        })
        id_titulo += 1
df_pagar = pd.DataFrame(contas_pagar)

# ------------------------------------------------------------------- saída
tabelas = {
    "clientes": df_clientes.drop(columns=["perfil_pagamento"]),
    "fornecedores": df_fornecedores,
    "categorias": df_categorias,
    "contas_receber": df_receber,
    "contas_pagar": df_pagar,
}
for nome, df in tabelas.items():
    df.to_csv(PASTA_DADOS / f"{nome}.csv", index=False)
    print(f"{nome}: {len(df)} linhas")

with sqlite3.connect(PASTA_DADOS / "financeiro.db") as con:
    for nome, df in tabelas.items():
        df.to_sql(nome, con, if_exists="replace", index=False)
print("Banco SQLite criado em dados/financeiro.db")
