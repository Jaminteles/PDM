"""Serviço de materiais: consulta paginada do estoque do almoxarifado."""

from flask import jsonify

from comum import banco, criar_app, filtro_like, inteiro, tamanho_pagina

app = criar_app('materiais')


@app.get('/materiais')
def listar():
    """Página com os materiais que vêm depois de ultimo_id (lazy-loading)."""
    ultimo_id = inteiro('ultimo_id') or 0

    with banco() as cursor:
        cursor.execute(
            'SELECT id AS _id, nome, unidade, saldo FROM materiais '
            'WHERE id > %s AND nome LIKE %s ORDER BY id LIMIT %s',
            (ultimo_id, filtro_like(), tamanho_pagina()))
        return jsonify({'materiais': cursor.fetchall()})
