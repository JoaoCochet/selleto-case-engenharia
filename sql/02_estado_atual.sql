-- Estado atual de cada pedido segundo o log. Empates no último horário geram 2 linhas.
CREATE OR REPLACE TABLE estado_atual AS
WITH ultimo AS (
    SELECT *
    FROM stg_origem
    QUALIFY RANK() OVER (PARTITION BY id_pedido ORDER BY atualizado_em DESC) = 1
),
valor_anterior AS (
    -- último valor preenchido de cada pedido
    SELECT id_pedido, valor_total
    FROM stg_origem
    WHERE valor_total IS NOT NULL
    QUALIFY ROW_NUMBER() OVER (PARTITION BY id_pedido ORDER BY atualizado_em DESC) = 1
)
SELECT
    u.id_pedido,
    u.id_cliente,
    u.status,
    COALESCE(u.valor_total, v.valor_total)              AS valor_total,
    u.valor_total IS NULL                               AS valor_herdado,
    u.atualizado_em,
    u.operacao = 'D'                                    AS excluido,  -- vale o evento mais recente
    COUNT(*) OVER (PARTITION BY u.id_pedido) > 1        AS ambiguo
FROM ultimo u
LEFT JOIN valor_anterior v USING (id_pedido);
