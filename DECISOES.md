# Decisões

## Casos sem resposta única

### Eventos diferentes no mesmo horário (pedidos 10054, 10105 e 10149)

**Situação:** cada um desses pedidos tem dois eventos com o mesmo `atualizado_em`, mas com status e valor diferentes. Quando esse horário é o mais recente do pedido, o log não permite saber qual é o estado atual.

**Decisão:** tratar como ambíguo. Se o destino bater com um dos dois eventos, o pedido não conta como divergência confirmada e é listado à parte, como "não conclusivo" (`empate_timestamp_ambiguo`). Se não bater com nenhum, é divergência.

**Alternativas descartadas:**
- Seguir o ciclo do pedido (`NOVO → PAGO → ENVIADO → ENTREGUE`): supõe uma regra de negócio que o enunciado não define.
- Usar a ordem do arquivo: a fila não garante ordem de chegada.

**Consequência:** o faturamento real pode ter mais de um valor possível para esses pedidos. No total apresentado, cada ambíguo entra pelo estado que o destino mostra — é a escolha mais conservadora, porque não inventa um estado que nenhum dos lados afirma. A correção definitiva é na origem: número de sequência monotônico ou timestamp com maior precisão.

### Eventos depois da exclusão (pedidos 10011, 10029 e 10126)

**Decisão:** vale o evento mais recente, mesmo depois de um `D`. Um `I` posterior é tratado como recriação do mesmo id, com os dados do novo ciclo.

**Alternativa descartada:** tratar a exclusão como definitiva — descartaria pedidos que o sistema recriou com outro valor.

**Pendência:** confirmar com a área de negócio se um pedido excluído pode voltar a existir. Se não puder, o resultado desses três pedidos muda.

### Último evento sem valor (10064, 10098 e 10119)

**Situação:** o evento mais recente veio com `valor_total` vazio e o destino gravou `0.00`.

**Decisão:** herda o último valor preenchido do pedido, com sinalização (`valor_herdado`), e o caso é reportado como `valor_ausente_na_origem` — o erro comprovado é a ausência do dado e a conversão silenciosa para zero, que subestima o faturamento sem deixar rastro. O valor real pode ser o herdado ou um valor novo que se perdeu; o total real usa o herdado como referência, explicitamente uma estimativa.

**Descartado:** marcar o valor como desconhecido e fora do total — esconderia receita provável e tornaria o faturamento incomparável.

## Decisões tomadas

- **Fuso:** o destino é tratado como UTC e convertido antes da comparação. Evidência: nos pedidos que batem nos dois lados, o horário do destino é exatamente o instante UTC do evento correspondente (3h à frente do `-03:00` da origem). Sem isso, toda comparação de atualidade erraria por 3 horas.
- **Status com caixa/espaço diferente não é divergência.** O destino tem `pago`, ` PAGO`, `ENVIADO ` etc. Normalizei com `UPPER(TRIM(...))` no staging: é o mesmo status gravado por outro sistema. Reportar isso poluiria o relatório com falsos positivos.
- **Tolerância de valor de R$ 0,05.** Quatro pedidos diferem por R$ 0,01–0,03 (10020, 10031, 10045, 10141), padrão de arredondamento entre sistemas. As divergências reais de valor são de R$ 54 a R$ 110 — a tolerância não esconde nenhum caso real nestes dados.
- **Duplicados no destino:** reportados uma vez por pedido (`duplicado_no_destino`); a comparação de status/valor usa a linha mais favorável ao destino. Em 3 dos 4 casos uma linha bate com a origem e a outra tem status antigo — somar um `status_divergente` por cima contaria o mesmo problema duas vezes.
- **Pedidos sem evento `I`** (10013, 10059, 10081, 10103): a captura começou com o sistema em operação. O estado é reconstruído pelo `U` mais recente e bate com o destino — não é divergência. A ausência do `I` limita o passado conhecido, não o estado atual.
- **Cliente que muda no histórico da origem** (4 pedidos): o destino acompanha o valor mais recente, então não é divergência. Já os 3 `cliente_divergente` (10001, 10003, 10140) têm cliente constante na origem e diferente no destino — e nos três o cliente do destino é exatamente o da origem **+ 23**, o que sugere deslocamento sistemático (join/mapeamento) e não erro aleatório. Vale investigar no pipeline.
- **Status que "volta atrás"** (ex.: `CANCELADO` depois `PAGO`): não tratei `CANCELADO` como terminal; vale o evento mais recente. O enunciado não define a máquina de estados, e inventar essa regra geraria divergências que talvez não existam.
- **Faturamento** soma pedidos existentes e **não cancelados** — pedido cancelado não é receita. O total do relatório é somado "como o negócio enxerga" (inclui duplicados e excluídos que vazaram), porque é esse número que está errado na prática.
- **Dados no repositório:** os CSVs de entrada ficam em `data/` para o script rodar do início ao fim sem intervenção, como pede o enunciado.

## Premissas assumidas

- `atualizado_em` da origem é confiável como ordem dos eventos (é a única ordenação disponível).
- O destino deveria ter exatamente uma linha por pedido existente — duplicado é sempre erro, mesmo quando uma das linhas está certa.

## Limitações

- Não há como detectar evento **perdido** que nunca chegou ao log: se a fila perdeu um `U` e o destino também não o tem, os dois lados concordam num estado errado e a reconciliação não vê. Reconciliação compara duas visões; não prova que a origem está completa.
- Empates de timestamp e valores ausentes são reportados, não resolvidos — dependem de correção na origem.
- Com volume 1000x maior, a abordagem em SQL continua válida (é o motivo de usar DuckDB), mas o log inteiro relido a cada execução deveria virar processamento incremental por partição de data.

## Uso de IA

- Claude (Anthropic): exploração inicial dos dados, sugestão da arquitetura (DuckDB + Python) e redação deste documento a partir das decisões que tomei e escrita da primeira versão do código.
- Muse (Meta): conclusão da etapa de comparação (`sql/03_divergencias.sql`), geração do relatório e do `RESUMO.md`, e revisão das decisões acima. As decisões de critério foram revisadas e assumidas por mim, e consigo explicar cada trecho do código e cada classificação do relatório.
