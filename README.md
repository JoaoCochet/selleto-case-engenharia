# Reconciliação de pedidos — Case AV DATA

Reconstrói o estado atual dos pedidos a partir do log de eventos
(`data/pedidos_origem.csv`), compara com a tabela analítica
(`data/pedidos_destino.csv`) e gera `relatorio_divergencias.csv`.

## Como rodar

```bash
pip install -r requirements.txt
python main.py
```

O `main.py` executa os SQLs em ordem e imprime o resumo:

- `sql/01_staging.sql` — leitura e conversão explícita dos dois CSVs
  (remove reentregas idênticas da origem; destino sem DISTINCT, porque
  linha repetida lá é problema a reportar)
- `sql/02_estado_atual.sql` — estado atual de cada pedido pelo evento
  mais recente, com flags de excluído, ambíguo e valor herdado
- `sql/03_divergencias.sql` — comparação com o destino, classificação
  das divergências e cálculo do faturamento

## Arquivos

- `main.py` — executa o pipeline e gera o relatório
- `relatorio_divergencias.csv` — uma linha por divergência encontrada
- `RESUMO.md` — resumo para o gerente comercial
- `DECISOES.md` — decisões, casos ambíguos, premissas e uso de IA
- `data/` — CSVs recebidos
