SET NAMES utf8mb4;

CREATE TABLE usuarios (
    id     INT AUTO_INCREMENT PRIMARY KEY,
    nome   VARCHAR(100) NOT NULL,
    email  VARCHAR(150) NOT NULL UNIQUE,
    perfil ENUM('funcionario', 'almoxarife') NOT NULL
);

CREATE TABLE obras (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    nome        VARCHAR(100) NOT NULL,
    endereco    VARCHAR(200) NOT NULL,
    responsavel VARCHAR(100) NOT NULL
);

CREATE TABLE materiais (
    id      INT AUTO_INCREMENT PRIMARY KEY,
    nome    VARCHAR(100) NOT NULL,
    unidade VARCHAR(20)  NOT NULL,
    saldo   INT          NOT NULL
);

-- O número (REQ-ano-id) é preenchido logo depois do INSERT, com o id gerado.
CREATE TABLE requisicoes (
    id            INT AUTO_INCREMENT PRIMARY KEY,
    numero        VARCHAR(20) UNIQUE,
    obra_id       INT           NOT NULL,
    usuario_id    INT           NOT NULL,
    data          DATETIME      NOT NULL,
    status        ENUM('pendente', 'aprovada', 'recusada', 'entregue') NOT NULL,
    justificativa VARCHAR(1000) NOT NULL,
    FOREIGN KEY (obra_id) REFERENCES obras (id),
    FOREIGN KEY (usuario_id) REFERENCES usuarios (id)
);

CREATE TABLE itens_requisicao (
    id            INT AUTO_INCREMENT PRIMARY KEY,
    requisicao_id INT NOT NULL,
    material_id   INT NOT NULL,
    quantidade    INT NOT NULL,
    UNIQUE (requisicao_id, material_id),
    FOREIGN KEY (requisicao_id) REFERENCES requisicoes (id) ON DELETE CASCADE,
    FOREIGN KEY (material_id) REFERENCES materiais (id)
);

CREATE TABLE comentarios (
    id            INT AUTO_INCREMENT PRIMARY KEY,
    requisicao_id INT           NOT NULL,
    usuario_id    INT           NOT NULL,
    data          DATETIME      NOT NULL,
    conteudo      VARCHAR(1000) NOT NULL,
    FOREIGN KEY (requisicao_id) REFERENCES requisicoes (id) ON DELETE CASCADE,
    FOREIGN KEY (usuario_id) REFERENCES usuarios (id)
);
