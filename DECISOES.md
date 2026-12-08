# Decisões

## Casos sem resposta única

### Eventos diferentes no mesmo horário (pedidos 10054, 10105 e 10149)

**Situação:** cada um desses pedidos tem dois eventos com o mesmo `atualizado_em`, mas com status e valor diferentes. Quando esse horário é o mais recente do pedido, o log não permite saber qual é o estado atual.

**Decisão:** tratar como ambíguo. Se o destino bater com um dos dois eventos, o pedido não conta como divergência confirmada e é listado à parte, como "não conclusivo". Se não bater com nenhum, é divergência.

**Alternativas descartadas:**
- Seguir o ciclo do pedido (`NOVO → PAGO → ENVIADO → ENTREGUE`): supõe uma regra de negócio que o enunciado não define.
- Usar a ordem do arquivo: a fila não garante ordem de chegada.

**Consequência:** o faturamento real pode ter mais de um valor possível para esses pedidos.

## Uso de IA

- Claude (Anthropic): exploração inicial dos dados, sugestão da arquitetura (DuckDB + Python) e redação deste documento a partir das decisões que tomei.
