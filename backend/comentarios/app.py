"""Serviço de comentários das requisições."""

from flask import abort, jsonify

from comum import (agora, banco, corpo, criar_app, inteiro, inteiro_obrigatorio,
                   tamanho_pagina, texto_obrigatorio, usuario_atual)

app = criar_app('comentarios')

CONSULTA = '''
    SELECT c.id, c.requisicao_id, c.data, c.conteudo, u.nome, u.email
      FROM comentarios c
      JOIN usuarios u ON u.id = c.usuario_id
'''


def para_json(linha):
    return {
        '_id': linha['id'],
        'requisicaoId': linha['requisicao_id'],
        'user': {'email': linha['email'], 'name': linha['nome']},
        'datetime': linha['data'].isoformat(),
        'content': linha['conteudo'],
    }


def buscar(cursor, id_comentario):
    cursor.execute(CONSULTA + ' WHERE c.id = %s', (id_comentario,))
    linha = cursor.fetchone()
    if linha is None:
        abort(404, 'Comentário não encontrado')
    return para_json(linha)


@app.get('/comentarios')
def listar():
    """Do mais novo para o mais antigo. ultimo_id é o id do último comentário
    que o aplicativo já tem: a página traz os anteriores (lazy-loading)."""
    requisicao_id = inteiro('requisicao_id')
    if requisicao_id is None:
        abort(400, 'Informe o requisicao_id')
    ultimo_id = inteiro('ultimo_id')

    with banco() as cursor:
        cursor.execute(
            CONSULTA +
            ' WHERE c.requisicao_id = %s AND (%s IS NULL OR c.id < %s)'
            ' ORDER BY c.id DESC LIMIT %s',
            (requisicao_id, ultimo_id, ultimo_id, tamanho_pagina()))
        return jsonify(
            {'comentarios': [para_json(linha) for linha in cursor.fetchall()]})


@app.post('/comentarios')
def criar():
    dados = corpo()
    requisicao_id = inteiro_obrigatorio(dados, 'requisicaoId')
    conteudo = texto_obrigatorio(dados, 'content')

    with banco() as cursor:
        usuario = usuario_atual(cursor)

        cursor.execute(
            'SELECT id FROM requisicoes WHERE id = %s', (requisicao_id,))
        if cursor.fetchone() is None:
            abort(404, 'Requisição não encontrada')

        cursor.execute(
            'INSERT INTO comentarios '
            '(requisicao_id, usuario_id, data, conteudo) '
            'VALUES (%s, %s, %s, %s)',
            (requisicao_id, usuario['id'], agora(), conteudo))
        return jsonify(buscar(cursor, cursor.lastrowid)), 201


@app.delete('/comentarios/<int:id_comentario>')
def apagar(id_comentario):
    with banco() as cursor:
        usuario = usuario_atual(cursor)
        comentario = buscar(cursor, id_comentario)
        if comentario['user']['email'] != usuario['email']:
            abort(403, 'Só o autor pode apagar o comentário')
        cursor.execute(
            'DELETE FROM comentarios WHERE id = %s', (id_comentario,))
    return '', 204
