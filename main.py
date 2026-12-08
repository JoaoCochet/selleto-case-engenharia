from pathlib import Path

import duckdb

con = duckdb.connect()
con.execute("SET TimeZone = 'UTC'")
for arquivo in sorted(Path("sql").glob("*.sql")):
    con.execute(arquivo.read_text(encoding="utf-8"))
