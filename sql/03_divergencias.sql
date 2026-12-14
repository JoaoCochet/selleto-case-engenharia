-- Comparação estado atual (origem) x destino.
-- Tolerância de R$ 0,05 no valor: diferenças de 1 a 3 centavos entre os
-- sistemas são arredondamento, não divergência (ver DECISOES.md).
CREATE OR REPLACE TABLE destino_resumo AS
    SELECT id_pedido, COUNT(*) AS linhas
    FROM stg_destino
    GROUP BY id_pedido;

-- Para pedidos duplicados no destino, a comparação usa a linha mais
-- favorável ao destino (a que bate com a origem, se existir): a
-- duplicação já é reportada, sem falso positivo adicional.
CREATE OR REPLACE TABLE melhor_linha AS
    SELECT d.*
    FROM stg_destino d
    JOIN estado_atual e USING (id_pedido)
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY d.id_pedido
        ORDER BY (d.status <> e.status), ABS(d.valor_total - e.valor_total)
    ) = 1;

CREATE OR REPLACE TABLE divergencias AS
-- Pedido excluído na origem que continua no destino
SELECT e.id_pedido, 'excluido_presente_no_destino' AS tipo_divergencia,
       'excluido (operacao D)' AS valor_origem,
       d.status || ' ' || CAST(d.valor_total AS VARCHAR) AS valor_destino,
       'Pedido excluido na origem continua na tabela analitica' AS detalhe
FROM estado_atual e
JOIN melhor_linha d USING (id_pedido)
WHERE e.excluido

UNION ALL
-- Pedido existente que sumiu do destino
SELECT e.id_pedido, 'ausente_no_destino',
       e.status || ' ' || CAST(e.valor_total AS VARCHAR), '',
       'Pedido existe na origem e nao aparece no destino'
FROM estado_atual e
LEFT JOIN destino_resumo r USING (id_pedido)
WHERE NOT e.excluido AND r.id_pedido IS NULL

UNION ALL
-- Mesmo pedido em mais de uma linha do destino
SELECT e.id_pedido, 'duplicado_no_destino',
       e.status || ' ' || CAST(e.valor_total AS VARCHAR),
       CAST(r.linhas AS VARCHAR) || ' linhas',
       'Mesmo id_pedido aparece mais de uma vez no destino'
FROM estado_atual e
JOIN destino_resumo r USING (id_pedido)
WHERE NOT e.excluido AND r.linhas > 1

UNION ALL
-- Empate de timestamp com estados conflitantes: não conclusivo
SELECT e.id_pedido, 'empate_timestamp_ambiguo',
       STRING_AGG(e.status || ' ' || CAST(e.valor_total AS VARCHAR), ' | '),
       MAX(d.status || ' ' || CAST(d.valor_total AS VARCHAR)),
       'Dois eventos conflitantes no mesmo instante na origem; nao e possivel afirmar que o destino esta errado'
FROM estado_atual e
JOIN melhor_linha d USING (id_pedido)
WHERE e.ambiguo
GROUP BY e.id_pedido

UNION ALL
-- Cliente diferente (pedidos não ambíguos e existentes)
SELECT e.id_pedido, 'cliente_divergente',
       CAST(e.id_cliente AS VARCHAR), CAST(d.id_cliente AS VARCHAR),
       'id_cliente diferente entre origem e destino'
FROM estado_atual e
JOIN melhor_linha d USING (id_pedido)
WHERE NOT e.excluido AND NOT e.ambiguo AND d.id_cliente <> e.id_cliente

UNION ALL
-- Status desatualizado no destino
SELECT e.id_pedido, 'status_divergente',
       e.status, d.status,
       'Status do destino nao e o status atual da origem (destino desatualizado ou evento perdido)'
FROM estado_atual e
JOIN melhor_linha d USING (id_pedido)
WHERE NOT e.excluido AND NOT e.ambiguo AND d.status <> e.status

UNION ALL
-- Último evento sem valor: destino gravou 0.00
SELECT e.id_pedido, 'valor_ausente_na_origem',
       'sem valor (ultimo conhecido: ' || CAST(e.valor_total AS VARCHAR) || ')',
       CAST(d.valor_total AS VARCHAR),
       'Evento mais recente da origem veio sem valor_total e o destino gravou 0.00; valor real desconhecido'
FROM estado_atual e
JOIN melhor_linha d USING (id_pedido)
WHERE NOT e.excluido AND NOT e.ambiguo AND e.valor_herdado

UNION ALL
-- Valor divergente além da tolerância de arredondamento
SELECT e.id_pedido, 'valor_divergente',
       CAST(e.valor_total AS VARCHAR), CAST(d.valor_total AS VARCHAR),
       'Valor do destino difere do valor atual da origem alem da tolerancia de arredondamento'
FROM estado_atual e
JOIN melhor_linha d USING (id_pedido)
WHERE NOT e.excluido AND NOT e.ambiguo AND NOT e.valor_herdado
  AND ABS(d.valor_total - e.valor_total) > 0.05

UNION ALL
-- Pedido que só existe no destino (não ocorreu nestes dados)
SELECT d.id_pedido, 'presente_apenas_no_destino',
       '', d.status || ' ' || CAST(d.valor_total AS VARCHAR),
       'Pedido no destino sem nenhum evento na origem'
FROM melhor_linha d
LEFT JOIN estado_atual e USING (id_pedido)
WHERE e.id_pedido IS NULL;

-- Faturamento: pedidos existentes e não cancelados.
-- Real usa um estado por pedido (nos ambíguos, o que o destino mostra);
-- relatório soma o destino como o negócio enxerga (com duplicados e
-- excluídos que vazaram).
CREATE OR REPLACE TABLE faturamento AS
WITH real AS (
    SELECT SUM(valor_total) AS total
    FROM (
        SELECT e.*,
               ROW_NUMBER() OVER (PARTITION BY e.id_pedido
                                  ORDER BY (e.status = d.status) DESC) AS rn
        FROM estado_atual e
        LEFT JOIN melhor_linha d USING (id_pedido)
        WHERE NOT e.excluido AND e.status <> 'CANCELADO'
    )
    WHERE rn = 1
),
relatorio AS (
    SELECT SUM(valor_total) AS total
    FROM stg_destino
    WHERE status <> 'CANCELADO'
)
SELECT real.total AS faturamento_real,
       relatorio.total AS faturamento_relatorio,
       relatorio.total - real.total AS diferenca
FROM real, relatorio;
