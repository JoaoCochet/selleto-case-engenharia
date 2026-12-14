# Resumo — Reconciliação de pedidos

**29 dos 150 pedidos (19%) têm algum problema** na tabela que alimenta o
relatório. Os outros 121 estão corretos. (Dos 150, 17 foram excluídos no
sistema de origem e não deveriam aparecer no relatório; 133 pedidos
existem de fato.)

## Tipos de problema

| Problema | Casos | O que significa |
|---|---:|---|
| Pedido excluído continua no relatório | 5 | O pedido foi apagado na origem, mas segue contando |
| Pedido sumiu do relatório | 5 | Pedido válido que não aparece na tabela |
| Pedido duplicado | 4 | Mesmo pedido em duas linhas (em 3 casos, com status diferentes) |
| Status desatualizado | 4 | Ex.: pedido cancelado que o relatório mostra como enviado |
| Valor desatualizado | 3 | Valor antigo, diferente do atual |
| Cliente trocado | 3 | Pedido atribuído a outro cliente |
| Sem resposta definitiva | 6 | 3 pedidos com dois eventos conflitantes no mesmo instante e 3 cujo último evento veio sem valor (o relatório gravou R$ 0,00) |

## Impacto em dinheiro

Somando os pedidos não cancelados, o faturamento real é de
**R$ 241.340,87** e o do relatório é de **R$ 239.613,06** — o relatório
está **R$ 1.727,81 abaixo** do real (cerca de 0,7%). Esse número líquido
esconde erros nos dois sentidos que se compensam parcialmente: pedidos
excluídos e duplicados inflam o total, enquanto pedidos sumidos e os
três gravados como R$ 0,00 o reduzem. Corrigir só o total sem corrigir
os pedidos individuais não resolve.

## O que eu resolveria primeiro

Os **pedidos excluídos que continuam no relatório e os duplicados**
(9 casos). São os erros que inflam o faturamento, são inequívocos (não
dependem de interpretação) e indicam a causa raiz provável: o processo
que atualiza a tabela não está aplicando exclusões nem garantindo um
registro único por pedido. Corrigir isso na origem do pipeline evita
que o problema volte a cada carga. Em seguida, os 5 pedidos sumidos,
que são receita real invisível para o comercial.
