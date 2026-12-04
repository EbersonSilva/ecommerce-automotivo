-- ==============================================================================
-- E-COMMERCE AUTOMOTIVO AUTOPARTS — LES 2026
-- SCRIPT 01: CRIAÇÃO COMPLETA DAS TABELAS NO POSTGRESQL
-- Execute este script primeiro em um banco de dados limpo (ex: ecommerce)
-- ==============================================================================

-- 1. TABELA DE CLIENTES E PERFIS (RF0021 a RF0028)
CREATE TABLE IF NOT EXISTS clientes (
    id SERIAL PRIMARY KEY,
    codigo VARCHAR(50) UNIQUE NOT NULL,
    nome VARCHAR(150) NOT NULL,
    cpf VARCHAR(14) UNIQUE NOT NULL,
    email VARCHAR(150) NOT NULL,
    telefone VARCHAR(20) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Ativo' CHECK (status IN ('Ativo', 'Inativo')),
    perfil VARCHAR(20) NOT NULL DEFAULT 'CLIENTE' CHECK (perfil IN ('CLIENTE', 'ADMIN')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 2. TABELA DE ENDEREÇOS DE ENTREGA E COBRANÇA (RF0026, RN0021, RN0022, RN0023)
CREATE TABLE IF NOT EXISTS enderecos (
    id SERIAL PRIMARY KEY,
    cliente_id INTEGER NOT NULL REFERENCES clientes(id) ON DELETE CASCADE,
    tipo_endereco VARCHAR(20) NOT NULL CHECK (tipo_endereco IN ('COBRANCA', 'ENTREGA')),
    tipo_residencia VARCHAR(50) NOT NULL,
    tipo_logradouro VARCHAR(50) NOT NULL,
    logradouro VARCHAR(150) NOT NULL,
    numero VARCHAR(20) NOT NULL,
    bairro VARCHAR(100) NOT NULL,
    cep VARCHAR(8) NOT NULL CHECK (cep ~ '^[0-9]{8}$'),
    cidade VARCHAR(100) NOT NULL,
    estado VARCHAR(2) NOT NULL,
    pais VARCHAR(50) NOT NULL,
    observacoes TEXT
);

-- 3. TABELA DE CARTÕES DE CRÉDITO (RF0027, RN0024, RN0025)
CREATE TABLE IF NOT EXISTS cartoes (
    id SERIAL PRIMARY KEY,
    cliente_id INTEGER NOT NULL REFERENCES clientes(id) ON DELETE CASCADE,
    numero VARCHAR(20) NOT NULL,
    nome_impresso VARCHAR(100) NOT NULL,
    bandeira VARCHAR(50) NOT NULL CHECK (bandeira IN ('Visa', 'Mastercard', 'Elo', 'Hipercard', 'American Express')),
    codigo_seguranca VARCHAR(4) NOT NULL,
    validade VARCHAR(7) NOT NULL,
    preferencial BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 4. TABELA DE PRODUTOS / PEÇAS AUTOMOTIVAS (RF0011 a RF0016, RF0053, RF0054)
CREATE TABLE IF NOT EXISTS produtos (
    id SERIAL PRIMARY KEY,
    codigo VARCHAR(50) UNIQUE NOT NULL,
    nome VARCHAR(255) NOT NULL,
    categoria VARCHAR(100) NOT NULL,
    fabricante VARCHAR(100) NOT NULL,
    preco NUMERIC(10, 2) NOT NULL CHECK (preco > 0),
    preco_custo NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
    estoque INT NOT NULL DEFAULT 0 CHECK (estoque >= 0),
    estoque_minimo INT NOT NULL DEFAULT 5 CHECK (estoque_minimo >= 0),
    status VARCHAR(20) NOT NULL DEFAULT 'Ativo' CHECK (status IN ('Ativo', 'Inativo')),
    descricao TEXT,
    imagem TEXT,
    compatibilidade TEXT[],
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 5. TABELA DE CUPONS PROMOCIONAIS E DE TROCA (RF0036, RF0037, RF0045, RN0033, RN0036)
CREATE TABLE IF NOT EXISTS cupons (
    id SERIAL PRIMARY KEY,
    codigo VARCHAR(50) UNIQUE NOT NULL,
    tipo VARCHAR(20) NOT NULL CHECK (tipo IN ('Promocional', 'Troca')),
    valor NUMERIC(10, 2) NOT NULL CHECK (valor > 0),
    status VARCHAR(20) NOT NULL DEFAULT 'Ativo' CHECK (status IN ('Ativo', 'Utilizado', 'Expirado')),
    descricao TEXT,
    cliente_id INT REFERENCES clientes(id) ON DELETE SET NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 6. TABELA DE PEDIDOS / VENDAS (RF0033 a RF0040, RF0055)
CREATE TABLE IF NOT EXISTS pedidos (
    id SERIAL PRIMARY KEY,
    codigo VARCHAR(50) UNIQUE NOT NULL,
    cliente_id INT NOT NULL REFERENCES clientes(id) ON DELETE CASCADE,
    cliente_nome VARCHAR(255),
    data_pedido DATE DEFAULT CURRENT_DATE,
    valor_subtotal NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
    valor_frete NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
    valor_desconto_cupons NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
    valor_total NUMERIC(10, 2) NOT NULL CHECK (valor_total >= 0),
    forma_pagamento TEXT NOT NULL,
    endereco_entrega TEXT NOT NULL,
    endereco_cobranca TEXT,
    status VARCHAR(50) NOT NULL DEFAULT 'EM PROCESSAMENTO'
        CHECK (status IN ('EM PROCESSAMENTO', 'PAGAMENTO APROVADO', 'PAGAMENTO RECUSADO', 'EM TRANSPORTE', 'ENTREGUE', 'CANCELADO', 'TROCA SOLICITADA')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 7. TABELA DE ITENS DO PEDIDO
CREATE TABLE IF NOT EXISTS itens_pedido (
    id SERIAL PRIMARY KEY,
    pedido_id INT NOT NULL REFERENCES pedidos(id) ON DELETE CASCADE,
    produto_id VARCHAR(50) NOT NULL,
    nome_produto VARCHAR(255) NOT NULL,
    quantidade INT NOT NULL CHECK (quantidade > 0),
    preco_unitario NUMERIC(10, 2) NOT NULL CHECK (preco_unitario >= 0),
    subtotal NUMERIC(10, 2) NOT NULL CHECK (subtotal >= 0),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 8. TABELA DE PAGAMENTOS DO PEDIDO (Múltiplos Cartões + Cupons — RN0034, RN0035)
CREATE TABLE IF NOT EXISTS pagamentos_pedido (
    id SERIAL PRIMARY KEY,
    pedido_id INTEGER NOT NULL REFERENCES pedidos(id) ON DELETE CASCADE,
    tipo_pagamento VARCHAR(50) NOT NULL,
    bandeira VARCHAR(40),
    cartao_final VARCHAR(10),
    titular VARCHAR(150),
    codigo_cupom VARCHAR(60),
    valor NUMERIC(10, 2) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 9. TABELA DE TROCAS / DEVOLUÇÕES (RF0041 a RF0045, RN0041 a RN0043)
CREATE TABLE IF NOT EXISTS trocas (
    id SERIAL PRIMARY KEY,
    codigo VARCHAR(50) UNIQUE NOT NULL,
    pedido_id INT REFERENCES pedidos(id) ON DELETE SET NULL,
    pedido_codigo VARCHAR(50) NOT NULL,
    cliente_id INT REFERENCES clientes(id) ON DELETE CASCADE,
    cliente_nome VARCHAR(255) NOT NULL,
    produto_nome VARCHAR(255) NOT NULL,
    valor_troca NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
    motivo TEXT NOT NULL,
    status VARCHAR(50) NOT NULL DEFAULT 'TROCA SOLICITADA'
        CHECK (status IN ('TROCA SOLICITADA', 'TROCA ACEITA', 'TROCA NEGADA', 'ITEM ENVIADO', 'ITEM RECEBIDO', 'TROCA PROCESSADA')),
    data_solicitacao DATE DEFAULT CURRENT_DATE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 10. TABELAS DO MÓDULO DE CHATBOT COM IA GENERATIVA E TREINAMENTO CONTÍNUO (RNF0044)
CREATE TABLE IF NOT EXISTS chatbot_interacoes (
    id SERIAL PRIMARY KEY,
    cliente_id VARCHAR(50),
    cliente_nome VARCHAR(150),
    mensagem_usuario TEXT NOT NULL,
    resposta_ia TEXT NOT NULL,
    produtos_recomendados TEXT[] DEFAULT '{}',
    categorias_relacionadas TEXT[] DEFAULT '{}',
    feedback VARCHAR(20) DEFAULT NULL,
    modelo_utilizado VARCHAR(80) DEFAULT 'llama-3-ft',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS ia_modelo_pesos (
    id SERIAL PRIMARY KEY,
    cliente_id VARCHAR(50) NOT NULL,
    produto_id VARCHAR(50) NOT NULL,
    produto_codigo VARCHAR(50) NOT NULL,
    produto_nome VARCHAR(200) NOT NULL,
    categoria VARCHAR(100) NOT NULL,
    peso_vendas NUMERIC(10, 2) DEFAULT 0,
    peso_preferencias NUMERIC(10, 2) DEFAULT 0,
    peso_feedback NUMERIC(10, 2) DEFAULT 0,
    score_final NUMERIC(10, 2) DEFAULT 0,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(cliente_id, produto_codigo)
);

CREATE TABLE IF NOT EXISTS ia_treinamentos (
    id SERIAL PRIMARY KEY,
    versao_modelo VARCHAR(50) NOT NULL,
    gatilho VARCHAR(100) NOT NULL,
    total_vendas_processadas INTEGER DEFAULT 0,
    total_feedbacks_positivos INTEGER DEFAULT 0,
    total_feedbacks_negativos INTEGER DEFAULT 0,
    total_exemplos_jsonl INTEGER DEFAULT 0,
    resumo_ajuste TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);