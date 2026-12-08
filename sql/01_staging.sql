-- Lê tudo como texto e converte de forma explícita.
CREATE OR REPLACE TABLE stg_origem AS
SELECT DISTINCT                                   -- remove reentregas idênticas
    CAST(id_pedido AS INTEGER)           AS id_pedido,
    CAST(id_cliente AS INTEGER)          AS id_cliente,
    UPPER(TRIM(status))                  AS status,
    CAST(valor_total AS DECIMAL(12,2))   AS valor_total,
    CAST(atualizado_em AS TIMESTAMPTZ)   AS atualizado_em,
    UPPER(TRIM(operacao))                AS operacao
FROM read_csv('data/pedidos_origem.csv', header = true, all_varchar = true);

-- Sem DISTINCT: linha repetida no destino é um problema a reportar.
CREATE OR REPLACE TABLE stg_destino AS
SELECT
    CAST(id_pedido AS INTEGER)           AS id_pedido,
    CAST(id_cliente AS INTEGER)          AS id_cliente,
    UPPER(TRIM(status))                  AS status,
    CAST(valor_total AS DECIMAL(12,2))   AS valor_total,
    CAST(atualizado_em AS TIMESTAMP) AT TIME ZONE 'UTC' AS atualizado_em  -- destino grava em UTC
FROM read_csv('data/pedidos_destino.csv', header = true, all_varchar = true);
