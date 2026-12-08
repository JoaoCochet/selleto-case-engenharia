# Decisões

## Casos sem resposta única

### Eventos diferentes no mesmo horário (pedidos 10054, 10105 e 10149)

**Situação:** cada um desses pedidos tem dois eventos com o mesmo `atualizado_em`, mas com status e valor diferentes. Quando esse horário é o mais recente do pedido, o log não permite saber qual é o estado atual.

**Decisão:** tratar como ambíguo. Se o destino bater com um dos dois eventos, o pedido não conta como divergência confirmada e é listado à parte, como "não conclusivo". Se não bater com nenhum, é divergência.

**Alternativas descartadas:**
- Seguir o ciclo do pedido (`NOVO → PAGO → ENVIADO → ENTREGUE`): supõe uma regra de negócio que o enunciado não define.
- Usar a ordem do arquivo: a fila não garante ordem de chegada.

**Consequência:** o faturamento real pode ter mais de um valor possível para esses pedidos.

### Eventos depois da exclusão (pedidos 10011, 10029 e 10126)

**Decisão:** vale o evento mais recente, mesmo depois de um `D`.

**Alternativa descartada:** tratar a exclusão como definitiva.

**Pendência:** confirmar com a área de negócio se um pedido excluído pode voltar a existir. Se não puder, o resultado desses três pedidos muda.

## Decisões tomadas

- **Fuso:** o destino é tratado como UTC e convertido antes da comparação. Evidência: em 125 pedidos, o horário do destino está exatamente 3h à frente do último evento da origem (`-03:00`).
- **Último evento sem valor (10064, 10098 e 10119):** herda o último valor preenchido do pedido, com sinalização (`valor_herdado`). Descartado: marcar o valor como desconhecido.

## Uso de IA

- Claude (Anthropic): exploração inicial dos dados, sugestão da arquitetura (DuckDB + Python) e redação deste documento a partir das decisões que tomei e escrita da primeira versão do código.
