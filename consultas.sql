-- =====================================================================
-- Análise financeira com SQL — Comercial Horizonte (empresa fictícia)
-- Banco: SQLite (dados/financeiro.db) | Período: jan a dez/2025
-- Cada consulta responde a uma pergunta de negócio.
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. Fluxo de caixa mensal: quanto entrou, quanto saiu e qual foi o
--    saldo de cada mês (regime de caixa, pela data de pagamento)?
-- ---------------------------------------------------------------------
WITH entradas AS (
    SELECT strftime('%Y-%m', data_pagamento) AS mes,
           SUM(valor_pago) AS total_entradas
    FROM contas_receber
    WHERE status = 'pago'
    GROUP BY mes
),
saidas AS (
    SELECT strftime('%Y-%m', data_pagamento) AS mes,
           SUM(valor_pago) AS total_saidas
    FROM contas_pagar
    WHERE status = 'pago'
    GROUP BY mes
)
SELECT COALESCE(e.mes, s.mes) AS mes,
       ROUND(COALESCE(e.total_entradas, 0), 2) AS entradas,
       ROUND(COALESCE(s.total_saidas, 0), 2)   AS saidas,
       ROUND(COALESCE(e.total_entradas, 0)
             - COALESCE(s.total_saidas, 0), 2) AS saldo_mes
FROM entradas e
LEFT JOIN saidas s ON s.mes = e.mes
UNION
SELECT s.mes,
       0,
       ROUND(s.total_saidas, 2),
       ROUND(-s.total_saidas, 2)
FROM saidas s
LEFT JOIN entradas e ON e.mes = s.mes
WHERE e.mes IS NULL
ORDER BY mes;


-- ---------------------------------------------------------------------
-- 2. Saldo acumulado ao longo do ano (window function):
--    o caixa foi crescendo ou apertando mês a mês?
-- ---------------------------------------------------------------------
WITH fluxo AS (
    SELECT strftime('%Y-%m', data_pagamento) AS mes,
           SUM(valor_pago) AS entradas, 0 AS saidas
    FROM contas_receber WHERE status = 'pago' GROUP BY mes
    UNION ALL
    SELECT strftime('%Y-%m', data_pagamento),
           0, SUM(valor_pago)
    FROM contas_pagar WHERE status = 'pago' GROUP BY 1
),
mensal AS (
    SELECT mes,
           SUM(entradas) AS entradas,
           SUM(saidas)   AS saidas,
           SUM(entradas) - SUM(saidas) AS saldo_mes
    FROM fluxo
    GROUP BY mes
)
SELECT mes,
       ROUND(entradas, 2)  AS entradas,
       ROUND(saidas, 2)    AS saidas,
       ROUND(saldo_mes, 2) AS saldo_mes,
       ROUND(SUM(saldo_mes) OVER (ORDER BY mes), 2) AS saldo_acumulado
FROM mensal
ORDER BY mes;


-- ---------------------------------------------------------------------
-- 3. Previsto x realizado: do que vencia em cada mês, quanto
--    efetivamente foi recebido?
-- ---------------------------------------------------------------------
SELECT strftime('%Y-%m', data_vencimento) AS mes_vencimento,
       ROUND(SUM(valor), 2) AS previsto,
       ROUND(SUM(CASE WHEN status = 'pago' THEN valor ELSE 0 END), 2)
           AS realizado,
       ROUND(100.0 * SUM(CASE WHEN status = 'pago' THEN valor ELSE 0 END)
             / SUM(valor), 1) AS pct_realizado
FROM contas_receber
GROUP BY mes_vencimento
ORDER BY mes_vencimento;


-- ---------------------------------------------------------------------
-- 4. Inadimplência: quanto está vencido e não pago, e qual o
--    percentual sobre tudo que foi faturado?
-- ---------------------------------------------------------------------
SELECT COUNT(*)                                   AS titulos_vencidos,
       ROUND(SUM(valor), 2)                       AS valor_vencido,
       ROUND(100.0 * SUM(valor) /
             (SELECT SUM(valor) FROM contas_receber), 2)
           AS pct_do_faturado
FROM contas_receber
WHERE status = 'vencido';


-- ---------------------------------------------------------------------
-- 5. Quais clientes mais devem (títulos vencidos), e há quantos dias
--    em média estão atrasados?
-- ---------------------------------------------------------------------
SELECT c.nome AS cliente,
       c.segmento,
       COUNT(*) AS titulos_vencidos,
       ROUND(SUM(cr.valor), 2) AS valor_devido,
       ROUND(AVG(julianday('2025-12-31') - julianday(cr.data_vencimento)), 0)
           AS dias_atraso_medio
FROM contas_receber cr
JOIN clientes c ON c.id_cliente = cr.id_cliente
WHERE cr.status = 'vencido'
GROUP BY c.id_cliente, c.nome, c.segmento
ORDER BY valor_devido DESC
LIMIT 10;


-- ---------------------------------------------------------------------
-- 6. Ranking de clientes por faturamento, com participação
--    percentual no total (JOIN + subquery + window function).
-- ---------------------------------------------------------------------
SELECT RANK() OVER (ORDER BY SUM(cr.valor) DESC) AS posicao,
       c.nome AS cliente,
       c.segmento,
       COUNT(*) AS titulos,
       ROUND(SUM(cr.valor), 2) AS faturamento,
       ROUND(100.0 * SUM(cr.valor) /
             (SELECT SUM(valor) FROM contas_receber), 2) AS pct_total
FROM contas_receber cr
JOIN clientes c ON c.id_cliente = cr.id_cliente
GROUP BY c.id_cliente, c.nome, c.segmento
ORDER BY faturamento DESC
LIMIT 10;


-- ---------------------------------------------------------------------
-- 7. Prazo médio de recebimento (PMR) e de pagamento (PMP):
--    a empresa recebe antes ou depois de pagar?
--    Nota: só títulos pagos, média simples. Quem não pagou fica fora,
--    o que tende a deixar o PMR menor que o prazo real da carteira.
-- ---------------------------------------------------------------------
SELECT
    (SELECT ROUND(AVG(julianday(data_pagamento) - julianday(data_emissao)), 1)
     FROM contas_receber WHERE status = 'pago') AS pmr_dias,
    (SELECT ROUND(AVG(julianday(data_pagamento) - julianday(data_emissao)), 1)
     FROM contas_pagar WHERE status = 'pago')   AS pmp_dias;


-- ---------------------------------------------------------------------
-- 8. Atraso médio dos clientes que pagaram: quem paga mais atrasado,
--    mesmo pagando? (só clientes com pelo menos 20 títulos pagos)
-- ---------------------------------------------------------------------
SELECT c.nome AS cliente,
       COUNT(*) AS titulos_pagos,
       ROUND(AVG(julianday(cr.data_pagamento)
                 - julianday(cr.data_vencimento)), 1) AS atraso_medio_dias,
       ROUND(SUM(cr.valor_pago - cr.valor), 2) AS juros_pagos
FROM contas_receber cr
JOIN clientes c ON c.id_cliente = cr.id_cliente
WHERE cr.status = 'pago'
GROUP BY c.id_cliente, c.nome
HAVING COUNT(*) >= 20
ORDER BY atraso_medio_dias DESC
LIMIT 10;


-- ---------------------------------------------------------------------
-- 9. Para onde vai o dinheiro? Maiores categorias de despesa,
--    com participação no total de saídas.
-- ---------------------------------------------------------------------
SELECT cat.nome AS categoria,
       COUNT(*) AS titulos,
       ROUND(SUM(cp.valor), 2) AS total,
       ROUND(100.0 * SUM(cp.valor) /
             (SELECT SUM(valor) FROM contas_pagar), 1) AS pct_total
FROM contas_pagar cp
JOIN categorias cat ON cat.id_categoria = cp.id_categoria
GROUP BY cat.nome
ORDER BY total DESC;


-- ---------------------------------------------------------------------
-- 10. Receita por segmento de cliente e por tipo (vendas x serviços),
--     com ticket médio dos títulos (JOIN de 3 tabelas).
-- ---------------------------------------------------------------------
SELECT c.segmento,
       cat.nome AS tipo_receita,
       COUNT(*) AS titulos,
       ROUND(SUM(cr.valor), 2) AS faturamento,
       ROUND(AVG(cr.valor), 2) AS ticket_medio
FROM contas_receber cr
JOIN clientes c    ON c.id_cliente = cr.id_cliente
JOIN categorias cat ON cat.id_categoria = cr.id_categoria
GROUP BY c.segmento, cat.nome
ORDER BY faturamento DESC;


-- ---------------------------------------------------------------------
-- 11. Faixas de atraso dos títulos recebidos (CASE WHEN):
--     que parte do dinheiro entra no prazo?
-- ---------------------------------------------------------------------
SELECT CASE
           WHEN julianday(data_pagamento) - julianday(data_vencimento) <= 0
               THEN 'No prazo'
           WHEN julianday(data_pagamento) - julianday(data_vencimento) <= 15
               THEN '1 a 15 dias de atraso'
           WHEN julianday(data_pagamento) - julianday(data_vencimento) <= 30
               THEN '16 a 30 dias de atraso'
           ELSE 'Mais de 30 dias de atraso'
       END AS faixa,
       COUNT(*) AS titulos,
       ROUND(SUM(valor_pago), 2) AS valor_recebido,
       ROUND(100.0 * COUNT(*) /
             (SELECT COUNT(*) FROM contas_receber WHERE status = 'pago'), 1)
           AS pct_titulos
FROM contas_receber
WHERE status = 'pago'
GROUP BY faixa
ORDER BY MIN(julianday(data_pagamento) - julianday(data_vencimento));


-- ---------------------------------------------------------------------
-- 12. Contas a pagar em aberto no fim do ano, por fornecedor:
--     o que a empresa ainda deve e para quem?
-- ---------------------------------------------------------------------
SELECT COALESCE(f.nome, 'Sem fornecedor (fixo)') AS fornecedor,
       cat.nome AS categoria,
       COUNT(*) AS titulos,
       ROUND(SUM(cp.valor), 2) AS valor_em_aberto,
       MIN(cp.data_vencimento) AS vencimento_mais_proximo
FROM contas_pagar cp
LEFT JOIN fornecedores f ON f.id_fornecedor = cp.id_fornecedor
JOIN categorias cat ON cat.id_categoria = cp.id_categoria
WHERE cp.status IN ('em aberto', 'vencido')
GROUP BY fornecedor, cat.nome
ORDER BY valor_em_aberto DESC
LIMIT 10;


-- =====================================================================
-- Atualização (dez/2026): da rotina operacional para a análise de
-- analista financeiro — aging da carteira, DRE simplificado, margem,
-- crescimento, concentração e projeção de caixa.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 13. Aging da inadimplência: há quanto tempo os títulos vencidos
--     estão em aberto? (faixas de atraso dos vencidos, não dos pagos)
-- ---------------------------------------------------------------------
SELECT CASE
           WHEN julianday('2025-12-31') - julianday(data_vencimento) <= 30
               THEN '1 a 30 dias'
           WHEN julianday('2025-12-31') - julianday(data_vencimento) <= 60
               THEN '31 a 60 dias'
           WHEN julianday('2025-12-31') - julianday(data_vencimento) <= 90
               THEN '61 a 90 dias'
           ELSE 'Mais de 90 dias'
       END AS faixa_atraso,
       COUNT(*) AS titulos,
       ROUND(SUM(valor), 2) AS valor_vencido,
       ROUND(100.0 * SUM(valor) /
             (SELECT SUM(valor) FROM contas_receber
              WHERE status = 'vencido'), 1) AS pct_do_vencido
FROM contas_receber
WHERE status = 'vencido'
GROUP BY faixa_atraso
ORDER BY MIN(julianday('2025-12-31') - julianday(data_vencimento));


-- ---------------------------------------------------------------------
-- 14. Resultado simplificado mensal (regime de competência, pela emissão):
--     receita, compras de mercadorias, margem bruta simplificada,
--     despesas operacionais, resultado e margem do mês.
--     Limitação: sem dados de estoque, compras do mês não são CMV
--     (custo do que foi vendido). Por isso o nome é compras_mercadorias
--     e o resultado é simplificado, não um DRE completo.
-- ---------------------------------------------------------------------
WITH receita AS (
    SELECT strftime('%Y-%m', data_emissao) AS mes,
           SUM(valor) AS receita_bruta
    FROM contas_receber
    GROUP BY mes
),
compras AS (
    SELECT strftime('%Y-%m', cp.data_emissao) AS mes,
           SUM(cp.valor) AS compras_mercadorias
    FROM contas_pagar cp
    JOIN categorias cat ON cat.id_categoria = cp.id_categoria
    WHERE cat.nome = 'Mercadorias para revenda'
    GROUP BY mes
),
despesas AS (
    SELECT strftime('%Y-%m', cp.data_emissao) AS mes,
           SUM(cp.valor) AS despesas_operacionais
    FROM contas_pagar cp
    JOIN categorias cat ON cat.id_categoria = cp.id_categoria
    WHERE cat.nome <> 'Mercadorias para revenda'
    GROUP BY mes
)
SELECT r.mes,
       ROUND(r.receita_bruta, 2) AS receita_bruta,
       ROUND(COALESCE(c.compras_mercadorias, 0), 2) AS compras_mercadorias,
       ROUND(r.receita_bruta - COALESCE(c.compras_mercadorias, 0), 2)
           AS lucro_bruto,
       ROUND(COALESCE(d.despesas_operacionais, 0), 2)
           AS despesas_operacionais,
       ROUND(r.receita_bruta - COALESCE(c.compras_mercadorias, 0)
             - COALESCE(d.despesas_operacionais, 0), 2) AS resultado_mes,
       ROUND(100.0 * (r.receita_bruta - COALESCE(c.compras_mercadorias, 0)
             - COALESCE(d.despesas_operacionais, 0))
             / r.receita_bruta, 1) AS margem_pct
FROM receita r
LEFT JOIN compras c      ON c.mes = r.mes
LEFT JOIN despesas d ON d.mes = r.mes
ORDER BY r.mes;


-- ---------------------------------------------------------------------
-- 15. Crescimento da receita mês a mês (LAG): a empresa está
--     crescendo, e em quais meses acelerou ou recuou?
-- ---------------------------------------------------------------------
WITH receita AS (
    SELECT strftime('%Y-%m', data_emissao) AS mes,
           SUM(valor) AS receita_bruta,
           COUNT(*) AS titulos,
           AVG(valor) AS ticket_medio
    FROM contas_receber
    GROUP BY mes
)
SELECT mes,
       ROUND(receita_bruta, 2) AS receita_bruta,
       ROUND(100.0 * (receita_bruta - LAG(receita_bruta) OVER (ORDER BY mes))
             / LAG(receita_bruta) OVER (ORDER BY mes), 1)
           AS variacao_mes_pct,
       titulos,
       ROUND(ticket_medio, 2) AS ticket_medio
FROM receita
ORDER BY mes;


-- ---------------------------------------------------------------------
-- 16. Concentração de clientes: quanto os 5 maiores representam do
--     faturamento? (risco de depender de poucos compradores)
-- ---------------------------------------------------------------------
SELECT ROUND(100.0 * SUM(valor) /
             (SELECT SUM(valor) FROM contas_receber), 2)
           AS pct_top5_clientes,
       ROUND(SUM(valor), 2) AS faturamento_top5
FROM (
    SELECT SUM(cr.valor) AS valor
    FROM contas_receber cr
    GROUP BY cr.id_cliente
    ORDER BY valor DESC
    LIMIT 5
);


-- ---------------------------------------------------------------------
-- 17. Projeção de caixa de curto prazo: o que vence a receber e a
--     pagar nos próximos meses, a partir de 31/12/2025?
--     Contas a pagar vencidas entram agrupadas na linha "Vencido",
--     não espalhadas em meses passados. Recebíveis vencidos ficam
--     fora da projeção (são inadimplência, consulta 13), só entram
--     os a receber em aberto.
-- ---------------------------------------------------------------------
SELECT CASE
           WHEN data_vencimento < '2026-01-01' THEN 'Vencido'
           ELSE strftime('%Y-%m', data_vencimento)
       END AS mes_vencimento,
       'A pagar' AS tipo,
       COUNT(*) AS titulos,
       ROUND(SUM(valor), 2) AS valor
FROM contas_pagar
WHERE status IN ('em aberto', 'vencido')
GROUP BY mes_vencimento
UNION ALL
SELECT strftime('%Y-%m', data_vencimento),
       'A receber',
       COUNT(*),
       ROUND(SUM(valor), 2)
FROM contas_receber
WHERE status = 'em aberto'
GROUP BY 1
ORDER BY 1, 2;
