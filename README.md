# Linus Store — Orçamentos 3D (Supabase + GitHub Pages)

Esta versão preserva a interface e os principais campos da proposta HTML recebida, removendo a persistência local e conectando autenticação, configurações, filamentos e histórico ao Supabase.

## Estrutura

- `index.html`: interface original adaptada com tela de login.
- `js/config.js`: credenciais públicas do Supabase (preencher antes de publicar).
- `js/config.example.js`: modelo de configuração.
- `js/app.js`: autenticação, consultas e gravações no Supabase e cálculos.
- `supabase/schema.sql`: tabelas, índices e políticas RLS.

## 1. Criar Supabase

1. Crie um projeto em https://supabase.com/.
2. No SQL Editor, execute `supabase/schema.sql`.
3. Em Authentication > Users, crie os dois usuários manualmente (cadastro público não é usado).
4. Copie os UUIDs dos usuários.
5. No SQL Editor, crie o workspace e associe os usuários. Primeiro execute:

```sql
insert into public.workspaces(name) values ('Linus Store') returning id;
```

Copie o UUID retornado e execute:

```sql
insert into public.workspace_members(workspace_id,user_id,role)
values
 ('UUID_DO_WORKSPACE','UUID_DO_USUARIO_1','owner'),
 ('UUID_DO_WORKSPACE','UUID_DO_USUARIO_2','member');
insert into public.settings(workspace_id,data)
values ('UUID_DO_WORKSPACE','{"tarifa_energia":0.85,"consumo_medio":0.15,"preco_maquina":2999,"preco_ams":1800,"vida_util":10000,"reserva_manutencao":1200,"valor_hora_mo":35,"tempo_preparacao_padrao":15,"taxas_pagamento":5,"impostos":0,"despesas_indiretas":10,"perdas_material":5,"pedido_minimo":30}'::jsonb);
```

6. Em Authentication > URL Configuration, adicione a URL do GitHub Pages em Site URL e Redirect URLs. Para teste local, adicione também `http://localhost:8000/**`.

## 2. Configurar frontend

Edite `js/config.js` e informe Project URL e a chave pública (anon/publishable) em Project Settings > API. Nunca use `service_role` no navegador.

## 3. Testar localmente

Abra terminal na pasta do projeto e execute um servidor estático, por exemplo:

```bash
python -m http.server 8000
```

Acesse `http://localhost:8000`. Não abra o HTML por `file://` porque o fluxo de autenticação e os módulos externos precisam de origem HTTP.

## 4. Publicar GitHub Pages

1. Envie todos os arquivos para um repositório GitHub.
2. Em Settings > Pages, selecione Deploy from a branch, branch `main`, pasta `/ (root)`.
3. Aguarde a publicação e adicione a URL gerada às Redirect URLs do Supabase.
4. A aplicação é estática; não requer Node.js nem processo de build.

## Observações importantes

- A chave pública do Supabase pode ficar no frontend; a segurança depende das políticas RLS. A chave `service_role` nunca deve ser publicada.
- O site público do GitHub Pages não torna os dados públicos: as tabelas usam RLS e só membros associados ao workspace podem consultar.
- A aplicação atual salva configurações, filamentos e orçamentos. Os cards de consumíveis da versão original continuam sendo apenas informativos; cadastro/estoque de consumíveis, produtos, clientes dedicados e baixa de estoque por produção ainda não foram implementados nesta primeira migração.
- A impressão/PDF usa `window.print()` e a folha de impressão existente. Escolha “Salvar como PDF” no diálogo do navegador.
- Orçamentos antigos guardam snapshots do material, parâmetros e composição calculada para evitar alteração retroativa por mudança do cadastro.
- Os valores de exemplo já presentes na interface/configuração devem ser revisados antes de uso comercial.

## Limitações conhecidas da primeira versão

- O número do orçamento é sequencial estimado pelo histórico carregado no cliente. Para uso simultâneo intenso, recomenda-se mover a geração para uma função SQL com sequence/transação.
- O cálculo mantém o modelo da proposta original. Tempo de impressão e peso são multiplicados pela quantidade; se imprimir várias peças na mesma mesa, ajuste o tempo total informado para representar o lote real. A tela ainda não possui uma grade de múltiplos filamentos por orçamento.
- O AMS é incluído no custo horário da máquina conforme o comportamento original.
- Antes de produção real, valide os resultados dos cálculos e teste as políticas no Supabase com os dois usuários.
