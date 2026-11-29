"""Serviço de usuários: login simulado por perfil (sem senha)."""

from flask import abort, jsonify

from comum import banco, corpo, criar_app, texto_obrigatorio

app = criar_app('usuarios')


@app.post('/login')
def login():
    perfil = texto_obrigatorio(corpo(), 'perfil')

    with banco() as cursor:
        cursor.execute(
            'SELECT nome, email, perfil FROM usuarios '
            'WHERE perfil = %s ORDER BY id LIMIT 1',
            (perfil,))
        usuario = cursor.fetchone()

    if usuario is None:
        abort(404, 'Não existe usuário com esse perfil')
    return jsonify(usuario)
