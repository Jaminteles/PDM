"""Funções usadas por todos os serviços: conexão com o banco, paginação,
identificação do usuário e respostas de erro em JSON."""

import os
from contextlib import contextmanager
from datetime import datetime
from zoneinfo import ZoneInfo

import mysql.connector
from flask import Flask, abort, jsonify, request
from werkzeug.exceptions import HTTPException

TAMANHO_PADRAO = 10
TAMANHO_MAXIMO = 50


def criar_app(nome):
    app = Flask(nome)
    app.json.ensure_ascii = False
    app.json.sort_keys = False

    @app.errorhandler(HTTPException)
    def erro_http(erro):
        return jsonify({'erro': erro.description}), erro.code

    @app.errorhandler(mysql.connector.Error)
    def erro_banco(erro):
        app.logger.error('Falha no banco de dados: %s', erro)
        return jsonify({'erro': 'Banco de dados indisponível'}), 503

    @app.get('/saude')
    def saude():
        return jsonify({'servico': nome, 'situacao': 'ok'})

    return app


@contextmanager
def banco():
    """Abre a conexão, confirma no final e desfaz tudo se houver erro."""
    conexao = mysql.connector.connect(
        host=os.environ['BANCO_HOST'],
        database=os.environ['BANCO_NOME'],
        user=os.environ['BANCO_USUARIO'],
        password=os.environ['BANCO_SENHA'],
        charset='utf8mb4',
        connection_timeout=5,
    )
    try:
        cursor = conexao.cursor(dictionary=True)
        yield cursor
        conexao.commit()
    except Exception:
        conexao.rollback()
        raise
    finally:
        conexao.close()


def inteiro(nome):
    """Lê um inteiro positivo da query string; devolve None se não veio."""
    texto = request.args.get(nome)
    if texto is None or texto == '':
        return None
    if not texto.isdecimal() or len(texto) > 9:
        abort(400, f'O parâmetro {nome} deve ser um número inteiro')
    return int(texto)


def tamanho_pagina():
    tamanho = inteiro('tamanho') or TAMANHO_PADRAO
    return min(tamanho, TAMANHO_MAXIMO)


def filtro_like():
    """Texto do filtro pronto para o LIKE, com os curingas neutralizados."""
    texto = request.args.get('filtro', '').strip()
    for caractere in ('\\', '%', '_'):
        texto = texto.replace(caractere, '\\' + caractere)
    return f'%{texto}%'


def corpo():
    dados = request.get_json(silent=True)
    if not isinstance(dados, dict):
        abort(400, 'Envie os dados em JSON')
    return dados


def texto_obrigatorio(dados, campo, limite=1000):
    valor = dados.get(campo)
    if not isinstance(valor, str) or not valor.strip():
        abort(400, f'O campo {campo} é obrigatório')
    if len(valor.strip()) > limite:
        abort(400, f'O campo {campo} passa de {limite} caracteres')
    return valor.strip()


def inteiro_obrigatorio(dados, campo):
    valor = dados.get(campo)
    # bool é subclasse de int em Python, por isso a comparação exata do tipo.
    if type(valor) is not int or not 0 < valor < 10 ** 9:
        abort(400, f'O campo {campo} deve ser um número maior que zero')
    return valor


def usuario_atual(cursor):
    """Usuário que o aplicativo informou no cabeçalho X-Usuario (e-mail)."""
    email = request.headers.get('X-Usuario', '')
    cursor.execute('SELECT * FROM usuarios WHERE email = %s', (email,))
    usuario = cursor.fetchone()
    if usuario is None:
        abort(401, 'Entre no aplicativo para continuar')
    return usuario


def agora():
    return datetime.now(ZoneInfo('America/Bahia')).replace(
        microsecond=0, tzinfo=None)
