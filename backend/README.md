# Back-end do AlmoxApp

Serviços web em Python (Flask) e banco de dados MySQL, cada um no seu próprio
container Docker.

| Container | Porta | Responsabilidade |
| --- | --- | --- |
| `almoxapp-usuarios` | 5001 | Login simulado por perfil |
| `almoxapp-obras` | 5002 | Obras de destino |
| `almoxapp-materiais` | 5003 | Estoque do almoxarifado |
| `almoxapp-requisicoes` | 5004 | Consulta, criação, status e cancelamento |
| `almoxapp-comentarios` | 5005 | Comentários das requisições |
| `almoxapp-banco` | (interna) | MySQL 8.4 |

## Como executar

Pré-requisito: Docker em execução. Dentro desta pasta:

```bash
docker compose up -d --build --wait
```

Na primeira vez o banco é criado e carregado com os arquivos de `banco/`. Os
dados ficam no volume `dados-banco` e sobrevivem a `docker compose down`. Para
apagar tudo e voltar à carga inicial:

```bash
docker compose down -v
```

Para acompanhar as páginas que o aplicativo pede enquanto a lista é rolada:

```bash
docker compose logs -f requisicoes materiais comentarios
```

## Rotas

| Método e rota | Descrição |
| --- | --- |
| `POST :5001/login` | `{"perfil": "funcionario"}` ou `{"perfil": "almoxarife"}` |
| `GET :5002/obras` | Lista paginada, com `filtro` por nome |
| `GET :5003/materiais` | Lista paginada, com `filtro` por nome |
| `GET :5004/requisicoes` | Lista paginada, com `filtro` por número ou obra |
| `GET :5004/requisicoes/{id}` | Requisição com os itens |
| `POST :5004/requisicoes` (*) | `{"obraId", "justificativa", "itens": [{"materialId", "quantidade"}]}` |
| `PUT :5004/requisicoes/{id}/status` (*) | `{"status"}`; só o almoxarife |
| `DELETE :5004/requisicoes/{id}` (*) | Só o solicitante, enquanto pendente |
| `GET :5005/comentarios?requisicao_id={id}` | Lista paginada |
| `POST :5005/comentarios` (*) | `{"requisicaoId", "content"}` |
| `DELETE :5005/comentarios/{id}` (*) | Só o autor |

(*) Exige o cabeçalho `X-Usuario` com o e-mail de quem está logado. Como o login
do trabalho é simulado, sem senha, o cabeçalho apenas identifica o usuário.

Todo serviço responde também a `GET /saude`. Os erros voltam como
`{"erro": "mensagem"}`.

## Paginação (lazy-loading)

As listas aceitam `tamanho` (padrão 10, máximo 50) e `ultimo_id`, o id do último
registro que o aplicativo já tem:

```
GET :5004/requisicoes?tamanho=10                -> requisições 60 a 51
GET :5004/requisicoes?tamanho=10&ultimo_id=51   -> requisições 50 a 41
```

Usar o último id, em vez do número da página, evita registros repetidos quando
alguém cria uma requisição enquanto a lista está sendo rolada. Uma página com
menos registros do que `tamanho` é a última.

## Estrutura

```
backend/
├── docker-compose.yml
├── Dockerfile          # receita dos serviços; SERVICO escolhe a pasta
├── comum/              # conexão, paginação e erros, copiados para cada imagem
├── usuarios/app.py
├── obras/app.py
├── materiais/app.py
├── requisicoes/app.py
├── comentarios/app.py
└── banco/              # tabelas e carga inicial do MySQL
```
