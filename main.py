from pathlib import Path

import duckdb

con = duckdb.connect()
con.execute("SET TimeZone = 'UTC'")
for arquivo in sorted(Path("sql").glob("*.sql")):
    con.execute(arquivo.read_text(encoding="utf-8"))

con.execute(
    "COPY (SELECT * FROM divergencias ORDER BY id_pedido, tipo_divergencia) "
    "TO 'relatorio_divergencias.csv' (HEADER, DELIMITER ',')"
)

total_pedidos, existentes, excluidos = con.execute(
    """
    SELECT COUNT(DISTINCT id_pedido),
           COUNT(DISTINCT id_pedido) FILTER (WHERE NOT excluido),
           COUNT(DISTINCT id_pedido) FILTER (WHERE excluido)
    FROM estado_atual
    """
).fetchone()
linhas, afetados = con.execute(
    "SELECT COUNT(*), COUNT(DISTINCT id_pedido) FROM divergencias"
).fetchone()

print(f"Pedidos na origem: {total_pedidos} "
      f"({existentes} existentes, {excluidos} excluidos)")
print(f"Divergencias: {linhas} linhas, {afetados} pedidos afetados")
for tipo, qtd in con.execute(
    "SELECT tipo_divergencia, COUNT(*) FROM divergencias "
    "GROUP BY 1 ORDER BY 2 DESC, 1"
).fetchall():
    print(f"  {tipo}: {qtd}")

real, relatorio, diferenca = con.execute(
    "SELECT * FROM faturamento"
).fetchone()
print(f"Faturamento real (nao cancelados): R$ {real:,.2f}")
print(f"Faturamento do relatorio:         R$ {relatorio:,.2f}")
print(f"Diferenca (relatorio - real):      R$ {diferenca:,.2f}")
print("Relatorio gravado em relatorio_divergencias.csv")
