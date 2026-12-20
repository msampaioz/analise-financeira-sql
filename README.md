# Análise Financeira com SQL — Contas a Pagar e a Receber

Projeto de portfólio em SQL (nível intermediário) que analisa a rotina
financeira de uma empresa: fluxo de caixa, inadimplência, prazos médios
de recebimento e pagamento e principais categorias de despesa.

> **Sobre os dados:** a base é **fictícia/simulada**, gerada em Python
> (`gerar_dados.py`, com seed fixa) para representar 12 meses de uma
> empresa fictícia, a "Comercial Horizonte" (jan a dez/2025). Nenhum
> dado real de empresa ou pessoa foi usado. A simulação inclui
> sazonalidade de vendas, perfis de pagamento de clientes (bom, regular
> e mau pagador), juros de mora e despesas recorrentes.

## Objetivo

Responder, só com SQL, às perguntas que a rotina financeira faz todo mês:

1. Como foi o fluxo de caixa mês a mês? E o saldo acumulado?
2. Do que vencia, quanto foi efetivamente recebido?
3. Qual o tamanho da inadimplência e quem são os maiores devedores?
4. A empresa recebe antes ou depois de pagar (PMR x PMP)?
5. Para onde vai o dinheiro (categorias de despesa)?
6. Que parte dos recebimentos entra no prazo?

## Estrutura dos dados

| Tabela | Linhas | Descrição |
|---|---:|---|
| `clientes` | 25 | Cliente, segmento e cidade |
| `fornecedores` | 15 | Fornecedores da empresa |
| `categorias` | 11 | Categorias de receita e despesa |
| `contas_receber` | 1.257 | Títulos a receber: emissão, vencimento, pagamento, valor, status |
| `contas_pagar` | 244 | Títulos a pagar: emissão, vencimento, pagamento, valor, status |

Status possíveis dos títulos: `pago`, `em aberto` (a vencer) e `vencido`
(venceu e não foi pago até 31/12/2025).

## Principais resultados

- **Faturamento de R$ 2.949.390,13** no ano, com **R$ 2.468.368,23
  efetivamente recebidos** (incluindo juros de mora).
- **Fluxo de caixa positivo em 11 dos 12 meses.** Só janeiro ficou
  negativo (saldo de **−R$ 37.847,99**), porque os recebimentos das
  vendas de janeiro só caíram nos meses seguintes — efeito clássico do
  prazo de recebimento. O melhor mês foi dezembro, com saldo de
  **R$ 161.223,02**, puxado pela sazonalidade de fim de ano.
- **Saldo acumulado de R$ 992.917,84** ao fim de dezembro.
- **Inadimplência de R$ 103.635,26** em 44 títulos vencidos, o
  equivalente a **3,51% do faturado**. O maior devedor concentra
  R$ 22.966,87 (10 títulos, atraso médio de 123 dias) — ou seja, a
  inadimplência está concentrada em poucos clientes.
- **Prazo médio de recebimento (PMR) de 39,6 dias** contra **prazo
  médio de pagamento (PMP) de 24,8 dias**: a empresa paga, em média,
  cerca de 15 dias antes de receber, o que exige capital de giro.
- **66,7% dos títulos recebidos foram pagos no prazo**; 25,1% atrasaram
  até 15 dias e apenas 2,1% atrasaram mais de 30 dias.
- **Maiores despesas:** mercadorias para revenda (60,4% das saídas) e
  folha de pagamento (21,6%). Juntas, respondem por mais de 80% dos
  gastos.
- **Carteira de clientes diversificada:** o maior cliente representa
  apenas 5,18% do faturamento, sem dependência de um único comprador.

![Fluxo de caixa mensal](graficos/fluxo_mensal.png)

![Despesas por categoria](graficos/despesas_categoria.png)

![Maiores devedores](graficos/inadimplencia_clientes.png)

## Consultas

O arquivo [`consultas.sql`](consultas.sql) traz 12 consultas comentadas,
uma para cada pergunta de negócio, usando:

- `JOIN` de 2 e 3 tabelas e `LEFT JOIN`
- `GROUP BY` com `HAVING`
- Subqueries e CTEs (`WITH`)
- `CASE WHEN` para faixas de atraso
- Funções de data (`strftime`, `julianday`)
- Window functions (`SUM() OVER`, `RANK()`)

## Como rodar

```bash
# 1. (Opcional) Regerar a base fictícia
python gerar_dados.py

# 2. Abrir o banco e rodar as consultas
sqlite3 dados/financeiro.db < consultas.sql
```

Os CSVs de cada tabela estão na pasta [`dados/`](dados/), caso prefira
importar para outro banco (MySQL, PostgreSQL etc.) — as consultas usam
funções de data do SQLite, então podem precisar de pequenos ajustes de
sintaxe em outros bancos.

## Ferramentas

- **SQL** (SQLite) — consultas e análise
- **Python** (pandas, matplotlib) — geração da base simulada e gráficos
- **Excel/Power BI** — próximos passos naturais: dashboard a partir
  dessas mesmas consultas

---

Projeto de estudo e portfólio de **Matheus Sampaio** — Ciências
Econômicas | Análise de Dados e Finanças.
[LinkedIn](https://www.linkedin.com/in/matheus-sampaio-ss/) ·
[GitHub](https://github.com/msampaioz)

## English summary

Portfolio project in SQL (intermediate level) analyzing the financial routine of a fictional company over 12 months of simulated data (Jan–Dec 2025): monthly cash flow and running balance, delinquency (BRL 103,635.26 overdue, 3.51% of revenue, concentrated in a few clients), average collection period of 39.6 days vs. average payment period of 24.8 days, and the main expense categories.

The file `consultas.sql` contains 12 commented queries using JOINs, GROUP BY/HAVING, CTEs, subqueries, CASE WHEN and window functions. Python (pandas, matplotlib) was used only to generate the simulated dataset and the charts; the analysis itself is SQL/SQLite.
