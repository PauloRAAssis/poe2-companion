# Arquitetura

Flutter -> API -> poe.ninja; Worker -> poe.ninja -> PostgreSQL.
Camadas: Domain <- Application <- Infrastructure <- Api/Worker.

## Decisões
- O app nunca chama o poe.ninja direto: a documentação pede um backend com cache.
- Cache de 5 min com ETag; coleta horária; User-Agent identificado.
- Só endpoints de economia documentados (https://poe.ninja/docs/api). Sem garantia de estabilidade.
- API oficial Currency Exchange da GGG: alternativa a avaliar para histórico.
- Conversão: quantidade * valor(origem) / valor(destino), ambos na moeda primária.
- API e Worker têm caches separados.
- API sem autenticação: usar apenas em localhost até a Fase 8.

## A validar contra a resposta real
`core.items`/`items` (nomes) e `sparkline.totalChange` (variação) não têm o formato
detalhado na documentação.
