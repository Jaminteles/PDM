# AlmoxApp

Trabalho da disciplina de Programação para Dispositivos Móveis (IFBA).

## Tema

O AlmoxApp simula o **almoxarifado de uma construtora**. Os funcionários solicitam
materiais para as obras e acompanham o andamento do pedido; o almoxarife aprova,
recusa ou marca a requisição como entregue.

Cada requisição tem um número, a obra de destino, o solicitante, a data, uma
justificativa, a lista de materiais com as quantidades e um dos quatro status:

| Status | Significado |
| --- | --- |
| Pendente | Aguardando a análise do almoxarife |
| Aprovada | Liberada, aguardando a entrega na obra |
| Recusada | Negada pelo almoxarife |
| Entregue | Material já retirado/entregue |

Este é o **front-end**. Na Avaliação I os dados vinham de arquivos JSON dentro do
aplicativo; na Avaliação II esses arquivos foram removidos e tudo vem dos
serviços web em containers Docker da pasta [`backend/`](../backend/README.md).
Novas requisições, comentários e mudanças de status são gravados no banco de
dados e continuam lá depois de fechar o aplicativo.

## Lazy-loading

Nenhuma lista é trazida inteira. O aplicativo pede 10 registros por vez e só
busca os próximos quando a rolagem chega ao fim do que já foi carregado. Isso
vale para as requisições, o estoque, os comentários e as listas de escolha de
obra e de material.

- `lista_paginada.dart` guarda o que já foi carregado e, em `carregarMais()`, pede
  ao serviço os registros depois do último id conhecido (`ultimo_id`).
- `componentes/rodape_lista.dart` é o último elemento de cada lista. Como
  `ListView` e `GridView.builder` só constroem o que está perto de aparecer, a
  construção do rodapé é o sinal para buscar a próxima página. Ele também mostra
  o indicador de progresso, o erro com o botão "Tentar de novo" e o fim da lista.

Os filtros são feitos pelo back-end, portanto alcançam também os registros que
ainda não foram carregados.

## Telas

1. **Requisições** (tela inicial) — lista das requisições com número, obra,
   solicitante, data e status (cada status tem cor e ícone próprios). Tem filtro
   na AppBar por número ou por nome da obra, atalho para o Estoque e o botão de
   entrar/sair. O botão flutuante "Nova requisição" só aparece para quem está
   logado. Puxar a lista para baixo recarrega os dados.
2. **Detalhes** — materiais pedidos, justificativa, status e comentários.
   Traz o botão de compartilhar o resumo (share_plus). Quem está logado pode
   comentar e apagar os próprios comentários (arrastando para a esquerda, com
   confirmação SIM/NÃO); o dono da requisição pode cancelá-la enquanto estiver
   pendente; o almoxarife vê os botões Aprovar, Recusar e Marcar como entregue.
3. **Nova requisição** — só para quem está logado: escolhe a obra, inclui os
   materiais com as quantidades, escreve a justificativa e envia.
4. **Estoque** — materiais do almoxarifado com unidade e saldo, em grade, com
   filtro por nome. Pode ser consultado sem login.

A troca de telas é feita pelo estado global (`enum EmExibicao`), sem
`Navigator.push` e sem rotas nomeadas.

## Usuários de teste

Não existe tela de login: toque no ícone de entrar (canto direito da AppBar da
tela de Requisições) e escolha o perfil. Não há senha.

| Perfil | Nome | E-mail | O que pode fazer |
| --- | --- | --- | --- |
| Funcionário | Ana Ribeiro | ana.ribeiro@construtora.com.br | Criar requisição, comentar, apagar os próprios comentários, cancelar as próprias requisições pendentes |
| Almoxarife | Marcos Andrade | marcos.andrade@construtora.com.br | Tudo o que o funcionário faz, mais aprovar, recusar e marcar como entregue |

Sem login, o visitante ainda consegue consultar a lista de requisições, filtrar
pelo número ou pela obra, abrir os detalhes e ver o estoque.

Dicas para testar:

- **Cancelar a própria requisição**: entre como Ana Ribeiro e abra a
  REQ-2026-003 (pendente e dela).
- **Apagar o próprio comentário**: entre como Ana Ribeiro ou Marcos Andrade e
  abra a REQ-2026-060. Arraste o comentário da direita para a esquerda.
- **Aprovar/recusar**: entre como Marcos Andrade e abra qualquer requisição
  pendente (a REQ-2026-060, por exemplo).
- **Lazy-loading dos comentários**: a REQ-2026-060 tem 25 comentários.

## Como executar

Pré-requisito: Flutter instalado (`flutter doctor` sem erros) e um emulador
Android aberto (ou um aparelho conectado com a depuração USB ligada).

Suba antes o back-end, dentro da pasta `backend/`:

```bash
docker compose up -d --build --wait
```

Depois, dentro da pasta `almoxapp/`:

```bash
flutter pub get
```

```bash
flutter run
```

O endereço padrão do servidor é `10.0.2.2`, que é como o emulador do Android
enxerga o computador. Em um aparelho físico, na mesma rede do computador,
informe o IP dele:

```bash
flutter run --dart-define=SERVIDOR=192.168.0.10
```

Para conferir se não há erros ou avisos de análise:

```bash
flutter analyze
```

```bash
flutter test
```

> **Atenção:** mantenha o projeto em um caminho **sem acentos e sem espaços
> acentuados** (por exemplo `C:\dev\...`). O Android Gradle Plugin recusa
> caminhos com caracteres não-ASCII (`Your project path contains non-ASCII
> characters`) e o analysis server do Flutter também quebra neles.

Se a pasta `android/` for perdida, ela pode ser gerada de novo com
`flutter create . --platforms=android --project-name almoxapp`, que não altera
`lib/`, `recursos/` nem `pubspec.yaml`.

## Estrutura

```
almoxapp/
├── lib/
│   ├── main.dart                  # ChangeNotifierProvider + TelaPrincipal
│   ├── gerenciador_estado.dart    # EmExibicao, GerenciadorEstado, estadoApp
│   ├── servicos.dart              # chamadas HTTP aos serviços web
│   ├── lista_paginada.dart        # lazy-loading
│   ├── autenticador.dart          # login simulado (serviço de usuários)
│   ├── usuario.dart               # dados do usuário logado
│   ├── estilo_status.dart         # rótulo, cor e ícone de cada status
│   ├── telas/
│   │   ├── tela_requisicoes.dart
│   │   ├── tela_detalhes.dart
│   │   ├── tela_nova_requisicao.dart
│   │   └── tela_estoque.dart
│   └── componentes/
│       ├── card_requisicao.dart
│       ├── card_material.dart
│       ├── card_item.dart
│       ├── card_comentario.dart
│       ├── rodape_lista.dart      # pede a próxima página
│       └── seletor_paginado.dart  # escolha de obra e de material
├── recursos/
│   └── imagens/
│       └── logo.png
└── test/
    └── lista_paginada_test.dart
```

## Pacotes usados

`http` (chamadas aos serviços web), `provider` (estado global), `toast` (mensagens rápidas), `share_plus`
(compartilhar o resumo da requisição), `intl` (datas no formato
`dd/MM/yyyy HH:mm`) e `cupertino_icons`.
