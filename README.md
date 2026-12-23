# Análise Financeira com SQL — Fluxo de Caixa, DRE e Indicadores

Projeto de portfólio em SQL (nível intermediário) que analisa a saúde
financeira de uma empresa com olhar de analista financeiro: fluxo de
caixa, DRE simplificado e margem, inadimplência e aging da carteira,
prazos médios, crescimento da receita, concentração de clientes e
projeção de caixa de curto prazo. Para reproduzir a análise, siga a seção **Como rodar** neste README: ela mostra como regerar a base fictícia (opcional) e executar as consultas no SQLite.

## Principais achados

Com base nas 17 consultas SQL do projeto (12 originais + aging da inadimplência, DRE simplificado, crescimento/ticket médio, concentração nos top 5 clientes e projeção de caixa):

- **Fluxo de caixa positivo em 11 dos 12 meses** analisados.
- **Inadimplência de 3,51%**, com a maior parte do valor vencido há mais de 90 dias.
- **Prazo médio de recebimento de 39,6 dias contra 24,8 dias** de prazo médio de pagamento — a empresa paga antes de receber.
- **Top 5 clientes concentram 22,45% do faturamento.**

> **Sobre os dados:** a base é **fictícia/simulada**, gerada em Python
> (`gerar_dados.py`, com seed fixa) para representar 12 meses de uma
> empresa fictícia, a "Comercial Horizonte" (jan a dez/2025). Nenhum
> dado real de empresa ou pessoa foi usado. A simulação inclui
> sazonalidade de vendas, perfis de pagamento de clientes (bom, regular
> e mau pagador), juros de mora e despesas recorrentes.

## Resultados visuais

Os cards abaixo resumem os principais resultados das 17 consultas SQL e a estrutura do banco de dados do projeto.

![Card com os principais resultados da análise financeira em SQL](imagens/resultados.jpg)

![Card com a estrutura do banco de dados usado na análise financeira em SQL](imagens/estrutura.jpg)

## Objetivo

Responder, só com SQL, às perguntas que um analista financeiro faz todo mês:

1. Como foi o fluxo de caixa mês a mês? E o saldo acumulado?
2. Qual foi o resultado do mês no DRE simplificado, e a margem?
3. Do que vencia, quanto foi efetivamente recebido?
4. Qual o tamanho da inadimplência, quem são os maiores devedores e
   há quanto tempo os títulos vencidos estão em aberto (aging)?
5. A empresa recebe antes ou depois de pagar (PMR x PMP)?
6. A receita está crescendo? Em quais meses acelerou ou recuou?
7. Quanto os 5 maiores clientes representam do faturamento?
8. O que vence a receber e a pagar nos próximos meses?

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
  apenas 5,18% do faturamento, e os 5 maiores somam 22,45%, sem
  dependência de poucos compradores.
- **Aging da inadimplência:** dos R$ 103.635,26 vencidos, 50,5%
  (R$ 52.348,49, 25 títulos) estão há mais de 90 dias em aberto — a
  cobrança precisa atacar o atraso velho, não só o prazo médio.
- **DRE simplificado:** resultado positivo nos 12 meses, com margem
  entre 30,6% (outubro) e 61,2% (março). Dezembro teve a maior
  receita do ano (R$ 362.626,87) e resultado de R$ 184.917,94.
- **Crescimento:** receita de dezembro 27,1% acima de novembro, com
  ticket médio subindo de R$ 1.986,10 em janeiro para R$ 3.326,85 em
  dezembro.
- **Projeção de caixa:** em janeiro/2026 vencem R$ 273.450,32 a
  receber contra R$ 112.503,84 a pagar — fôlego de curto prazo, desde
  que a inadimplência antiga não cresça.

![Fluxo de caixa mensal](graficos/fluxo_mensal.png)

![Despesas por categoria](graficos/despesas_categoria.png)

![Maiores devedores](graficos/inadimplencia_clientes.png)

## Consultas

O arquivo [`consultas.sql`](consultas.sql) traz 17 consultas comentadas,
uma para cada pergunta de negócio, usando:

- `JOIN` de 2 e 3 tabelas e `LEFT JOIN`
- `GROUP BY` com `HAVING`
- Subqueries e CTEs (`WITH`)
- `CASE WHEN` para faixas de atraso e aging da carteira
- Funções de data (`strftime`, `julianday`)
- Window functions (`SUM() OVER`, `RANK()`, `LAG()` para crescimento
  mês a mês)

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
