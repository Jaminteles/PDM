# Receita usada por todos os serviços web. O docker-compose.yml informa em
# SERVICO qual pasta entra na imagem: cada serviço gera a sua própria imagem
# e roda no seu próprio container.
FROM python:3.12-slim

ARG SERVICO

WORKDIR /app

COPY comum/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY comum/ .
COPY ${SERVICO}/ .

EXPOSE 5000

# O log de acesso deixa ver, com docker compose logs -f, cada página pedida.
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--threads", "4", "--access-logfile", "-", "--access-logformat", "%(m)s %(U)s?%(q)s -> %(s)s", "app:app"]
