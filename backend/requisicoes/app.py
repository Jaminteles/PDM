"""Serviço de requisições de material."""

from flask import abort, jsonify

from comum import (agora, banco, corpo, criar_app, filtro_like, inteiro,
                   inteiro_obrigatorio, tamanho_pagina, texto_obrigatorio,
                   usuario_atual)

app = criar_app('requisicoes')

# Status que o almoxarife pode aplicar e o status em que a requisição precisa
# estar para isso.
STATUS_ANTERIOR = {
    'aprovada': 'pendente',
    'recusada': 'pendente',
    'entregue': 'aprovada',
}

CONSULTA = '''
    SELECT r.id, r.numero, r.data, r.status, r.justificativa,
           o.id AS obra_id, o.nome AS obra_nome,
           u.nome AS usuario_nome, u.email AS usuario_email,
           (SELECT COUNT(*) FROM itens_requisicao i
             WHERE i.requisicao_id = r.id) AS total_itens
      FROM requisicoes r
      JOIN obras o ON o.id = r.obra_id
      JOIN usuarios u ON u.id = r.usuario_id
'''


def para_json(linha):
    return {
        '_id': linha['id'],
        'numero': linha['numero'],
        'obra': {'_id': linha['obra_id'], 'nome': linha['obra_nome']},
        'solicitante': {
            'nome': linha['usuario_nome'],
            'email': linha['usuario_email'],
        },
        'data': linha['data'].isoformat(),
        'status': linha['status'],
        'justificativa': linha['justificativa'],
        'totalItens': linha['total_itens'],
    }


def buscar(cursor, id_requisicao):
    """Requisição com os itens, ou erro 404."""
    cursor.execute(CONSULTA + ' WHERE r.id = %s', (id_requisicao,))
    linha = cursor.fetchone()
    if linha is None:
        abort(404, 'Requisição não encontrada')

    cursor.execute(
        'SELECT m.id AS _id, m.nome, m.unidade, i.quantidade '
        'FROM itens_requisicao i JOIN materiais m ON m.id = i.material_id '
        'WHERE i.requisicao_id = %s ORDER BY i.id',
        (id_requisicao,))

    requisicao = para_json(linha)
    requisicao['itens'] = [
        {
            'material': {
                '_id': item['_id'],
                'nome': item['nome'],
                'unidade': item['unidade'],
            },
            'quantidade': item['quantidade'],
        }
        for item in cursor.fetchall()
    ]
    return requisicao


@app.get('/requisicoes')
def listar():
    """Da mais nova para a mais antiga. ultimo_id é o id da última requisição
    que o aplicativo já tem: a página traz as anteriores a ela (lazy-loading).
    O filtro vale para o número e para o nome da obra."""
    ultimo_id = inteiro('ultimo_id')
    filtro = filtro_like()

    with banco() as cursor:
        cursor.execute(
            CONSULTA +
            ' WHERE (%s IS NULL OR r.id < %s)'
            ' AND (r.numero LIKE %s OR o.nome LIKE %s)'
            ' ORDER BY r.id DESC LIMIT %s',
            (ultimo_id, ultimo_id, filtro, filtro, tamanho_pagina()))
        return jsonify(
            {'requisicoes': [para_json(linha) for linha in cursor.fetchall()]})


@app.get('/requisicoes/<int:id_requisicao>')
def detalhar(id_requisicao):
    with banco() as cursor:
        return jsonify(buscar(cursor, id_requisicao))


@app.post('/requisicoes')
def criar():
    dados = corpo()
    obra_id = inteiro_obrigatorio(dados, 'obraId')
    justificativa = texto_obrigatorio(dados, 'justificativa')

    itens = dados.get('itens')
    if not isinstance(itens, list) or not itens:
        abort(400, 'Acrescente pelo menos um material')
    quantidades = {}
    for item in itens:
        if not isinstance(item, dict):
            abort(400, 'Item inválido')
        material_id = inteiro_obrigatorio(item, 'materialId')
        if material_id in quantidades:
            abort(400, 'Há material repetido na requisição')
        quantidades[material_id] = inteiro_obrigatorio(item, 'quantidade')

    with banco() as cursor:
        usuario = usuario_atual(cursor)

        cursor.execute('SELECT id FROM obras WHERE id = %s', (obra_id,))
        if cursor.fetchone() is None:
            abort(400, 'Obra não encontrada')

        for material_id in quantidades:
            cursor.execute(
                'SELECT id FROM materiais WHERE id = %s', (material_id,))
            if cursor.fetchone() is None:
                abort(400, 'Material não encontrado')

        data = agora()
        cursor.execute(
            'INSERT INTO requisicoes '
            '(obra_id, usuario_id, data, status, justificativa) '
            "VALUES (%s, %s, %s, 'pendente', %s)",
            (obra_id, usuario['id'], data, justificativa))
        id_requisicao = cursor.lastrowid

        # O número depende do id gerado pelo banco.
        cursor.execute(
            'UPDATE requisicoes SET numero = %s WHERE id = %s',
            (f'REQ-{data.year}-{id_requisicao:03d}', id_requisicao))

        cursor.executemany(
            'INSERT INTO itens_requisicao '
            '(requisicao_id, material_id, quantidade) VALUES (%s, %s, %s)',
            [(id_requisicao, material_id, quantidade)
             for material_id, quantidade in quantidades.items()])

        return jsonify(buscar(cursor, id_requisicao)), 201


@app.put('/requisicoes/<int:id_requisicao>/status')
def alterar_status(id_requisicao):
    status = texto_obrigatorio(corpo(), 'status')
    if status not in STATUS_ANTERIOR:
        abort(400, 'Status inválido')

    with banco() as cursor:
        if usuario_atual(cursor)['perfil'] != 'almoxarife':
            abort(403, 'Só o almoxarife pode mudar o status')

        # A condição sobre o status atual fica no próprio UPDATE para que dois
        # almoxarifes não decidam a mesma requisição ao mesmo tempo.
        cursor.execute(
            'UPDATE requisicoes SET status = %s WHERE id = %s AND status = %s',
            (status, id_requisicao, STATUS_ANTERIOR[status]))
        alteradas = cursor.rowcount
        requisicao = buscar(cursor, id_requisicao)
        if alteradas == 0:
            abort(409, f'Ação não permitida: a requisição está {requisicao["status"]}')
        return jsonify(requisicao)


@app.delete('/requisicoes/<int:id_requisicao>')
def cancelar(id_requisicao):
    """Apaga a requisição; itens e comentários caem junto (ON DELETE CASCADE)."""
    with banco() as cursor:
        usuario = usuario_atual(cursor)
        requisicao = buscar(cursor, id_requisicao)
        if requisicao['solicitante']['email'] != usuario['email']:
            abort(403, 'Só o solicitante pode cancelar a requisição')

        cursor.execute(
            "DELETE FROM requisicoes WHERE id = %s AND status = 'pendente'",
            (id_requisicao,))
        if cursor.rowcount == 0:
            abort(409, 'Só requisições pendentes podem ser canceladas')
    return '', 204
