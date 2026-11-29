"""Serviço de obras: consulta paginada das obras de destino."""

from flask import jsonify

from comum import banco, criar_app, filtro_like, inteiro, tamanho_pagina

app = criar_app('obras')


@app.get('/obras')
def listar():
    """Página com as obras que vêm depois de ultimo_id (lazy-loading)."""
    ultimo_id = inteiro('ultimo_id') or 0

    with banco() as cursor:
        cursor.execute(
            'SELECT id AS _id, nome, endereco, responsavel FROM obras '
            'WHERE id > %s AND nome LIKE %s ORDER BY id LIMIT %s',
            (ultimo_id, filtro_like(), tamanho_pagina()))
        return jsonify({'obras': cursor.fetchall()})
