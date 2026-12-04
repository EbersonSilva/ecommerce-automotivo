-- ==============================================================================
-- E-COMMERCE AUTOMOTIVO AUTOPARTS — LES 2026
-- SCRIPT 02: CARGA INICIAL DE DADOS PARA DEMONSTRAÇÃO E TESTES
-- Inclui: Clientes (Admin + 2 perfis distintos), Endereços, 3 Cartões, Produtos,
-- Cupons, Trocas, Feedbacks de IA e Vendas de 10/11/2025 a 15/03/2026 (e 04-10/2026)
-- ==============================================================================

-- 1. CLIENTES BASE E ADMINISTRADOR
INSERT INTO clientes (codigo, nome, cpf, email, telefone, status, perfil)
VALUES
    ('CLI-0001', 'Carlos Henrique Silva', '12345678900', 'carlos.silva@exemplo.com', '11988887777', 'Ativo', 'CLIENTE'),
    ('CLI-0002', 'Mariana Costa Oliveira', '22233344455', 'mariana.costa@exemplo.com', '11977776666', 'Ativo', 'CLIENTE'),
    ('ADM-0001', 'Eduardo Silva (Administrador)', '99999999999', 'admin@autoparts.com.br', '11999999999', 'Ativo', 'ADMIN')
ON CONFLICT (cpf) DO NOTHING;

-- 2. ENDEREÇOS DO CLIENTE 1 (Entrega e Cobrança)
INSERT INTO enderecos (cliente_id, tipo_endereco, tipo_residencia, tipo_logradouro, logradouro, numero, bairro, cep, cidade, estado, pais, observacoes)
SELECT id, 'ENTREGA', 'APARTAMENTO', 'Avenida', 'Paulista', '1000', 'Bela Vista', '01310100', 'São Paulo', 'SP', 'Brasil', 'Portaria 24h'
FROM clientes WHERE cpf = '12345678900'
AND NOT EXISTS (SELECT 1 FROM enderecos e WHERE e.cliente_id = clientes.id AND e.tipo_endereco = 'ENTREGA');

INSERT INTO enderecos (cliente_id, tipo_endereco, tipo_residencia, tipo_logradouro, logradouro, numero, bairro, cep, cidade, estado, pais, observacoes)
SELECT id, 'COBRANCA', 'APARTAMENTO', 'Avenida', 'Paulista', '1000', 'Bela Vista', '01310100', 'São Paulo', 'SP', 'Brasil', 'Mesmo endereço'
FROM clientes WHERE cpf = '12345678900'
AND NOT EXISTS (SELECT 1 FROM enderecos e WHERE e.cliente_id = clientes.id AND e.tipo_endereco = 'COBRANCA');

-- 3. CARTÕES DE CRÉDITO (3 bandeiras diferentes para o Cliente 1)
INSERT INTO cartoes (cliente_id, numero, nome_impresso, bandeira, codigo_seguranca, validade, preferencial)
SELECT id, '4111111111111111', 'CARLOS H SILVA', 'Visa', '123', '12/29', TRUE
FROM clientes WHERE cpf = '12345678900'
AND NOT EXISTS (SELECT 1 FROM cartoes c WHERE c.cliente_id = clientes.id AND c.numero = '4111111111111111');

INSERT INTO cartoes (cliente_id, numero, nome_impresso, bandeira, codigo_seguranca, validade, preferencial)
SELECT id, '5500000000002222', 'CARLOS H SILVA', 'Mastercard', '456', '10/28', FALSE
FROM clientes WHERE cpf = '12345678900'
AND NOT EXISTS (SELECT 1 FROM cartoes c WHERE c.cliente_id = clientes.id AND c.numero = '5500000000002222');

INSERT INTO cartoes (cliente_id, numero, nome_impresso, bandeira, codigo_seguranca, validade, preferencial)
SELECT id, '6363680000003333', 'CARLOS H SILVA', 'Elo', '789', '08/30', FALSE
FROM clientes WHERE cpf = '12345678900'
AND NOT EXISTS (SELECT 1 FROM cartoes c WHERE c.cliente_id = clientes.id AND c.numero = '6363680000003333');

-- 4. CATÁLOGO DE PRODUTOS (Autopeças de Freios, Suspensão, Filtros e Ignição)
INSERT INTO produtos (codigo, nome, categoria, fabricante, preco, preco_custo, estoque, estoque_minimo, status, descricao, imagem, compatibilidade)
VALUES
    ('PEC-0001', 'Pastilha de Freio Cerâmica Traseira', 'Freios', 'Cobreq', 189.90, 95.00, 30, 5, 'Ativo',
     'Pastilha de freio de cerâmica de alta performance com frenagem silenciosa e baixa poeira.',
     '/products/1792105506271-pastilha-bosh.webp', ARRAY['Honda Civic', 'Toyota Corolla', 'Cruze']),
    ('PEC-0002', 'Filtro de Óleo Sintético Multiviscoso', 'Filtros', 'Fram', 45.50, 18.00, 20, 5, 'Ativo',
     'Filtro de óleo de alta eficiência projetado para reter até 99% das impurezas do motor.',
     '/products/1792105506271-pastilha-bosh.webp', ARRAY['VW Gol', 'Fiat Uno', 'Chevrolet Onix', 'HB20']),
    ('PEC-0003', 'Filtro de Ar do Motor de Alto Fluxo', 'Filtros', 'Tecfil', 62.00, 25.00, 25, 5, 'Ativo',
     'Elemento filtrante de alto fluxo para maior captação de ar e economia de combustível.',
     '/products/1792105506271-pastilha-bosh.webp', ARRAY['Renegade', 'Compass', 'Toro', 'Chevrolet Onix']),
    ('PEC-0004', 'Disco de Freio Ventilado Dianteiro (Par)', 'Freios', 'Fremax', 340.00, 170.00, 15, 3, 'Ativo',
     'Par de discos ventilados com acabamento carbono plus para dissipação térmica rápida.',
     '/products/1792105506271-pastilha-bosh.webp', ARRAY['Honda Civic', 'Golf TSI', 'Jetta']),
    ('PEC-0005', 'Vela de Ignição Iridium Laser (Jogo 4un)', 'Ignição', 'NGK', 220.00, 110.00, 20, 4, 'Ativo',
     'Velas com ponta ultrafina de Iridium para partida rápida e durabilidade de até 60.000 km.',
     '/products/1792105506271-pastilha-bosh.webp', ARRAY['Honda Civic', 'Toyota Corolla', 'Chevrolet Onix']),
    ('PEC-0006', 'Amortecedor Dianteiro Pressurizado a Gás', 'Suspensão', 'Monroe', 410.00, 220.00, 18, 4, 'Ativo',
     'Amortecedor pressurizado a gás para máxima estabilidade em curvas e conforto.',
     '/products/1792105506271-pastilha-bosh.webp', ARRAY['Honda Civic', 'Toyota Corolla']),
    ('REL-FRE-01', 'Kit Pastilha e Disco de Freio Cerâmico', 'Freios', 'Bosch', 450.00, 250.00, 50, 5, 'Ativo',
     'Kit completo de freios cerâmicos Bosch para alta performance.',
     '/products/1792105506271-pastilha-bosh.webp', ARRAY['Honda Civic', 'Toyota Corolla']),
    ('REL-SUS-01', 'Par Amortecedor Pressurizado Dianteiro', 'Suspensão', 'Cofap', 600.00, 350.00, 50, 5, 'Ativo',
     'Par de amortecedores pressurizados Turbo Gas Cofap.',
     '/products/1792105506271-pastilha-bosh.webp', ARRAY['Honda Civic', 'Toyota Corolla']),
    ('REL-FIL-01', 'Kit Revisão Filtros Ar, Óleo e Combustível', 'Filtros', 'Mann-Filter', 200.00, 110.00, 50, 5, 'Ativo',
     'Kit completo de filtros para revisão preventiva de 10.000 km.',
     '/products/1792105506271-pastilha-bosh.webp', ARRAY['Chevrolet Onix', 'VW Gol', 'HB20']),
    ('REL-IGN-01', 'Jogo de Velas de Ignição Iridium Laser', 'Ignição', 'NGK', 300.00, 160.00, 50, 5, 'Ativo',
     'Jogo de velas Iridium Laser NGK para motores flex.',
     '/products/1792105506271-pastilha-bosh.webp', ARRAY['Chevrolet Onix', 'VW Gol', 'HB20'])
ON CONFLICT (codigo) DO NOTHING;

-- 5. CUPONS PROMOCIONAIS E DE TROCA
INSERT INTO cupons (codigo, tipo, valor, status, descricao, cliente_id)
SELECT 'BEMVINDO10', 'Promocional', 10.00, 'Ativo', 'Cupom Promocional de Boas-Vindas (R$ 10)', id FROM clientes WHERE cpf = '12345678900'
ON CONFLICT (codigo) DO NOTHING;

INSERT INTO cupons (codigo, tipo, valor, status, descricao, cliente_id)
SELECT 'PROMO20', 'Promocional', 20.00, 'Ativo', 'Cupom Promocional Especial (R$ 20)', id FROM clientes WHERE cpf = '12345678900'
ON CONFLICT (codigo) DO NOTHING;

INSERT INTO cupons (codigo, tipo, valor, status, descricao, cliente_id)
SELECT 'TROCA-50', 'Troca', 50.00, 'Ativo', 'Cupom de Troca Parcial (R$ 50)', id FROM clientes WHERE cpf = '12345678900'
ON CONFLICT (codigo) DO NOTHING;

INSERT INTO cupons (codigo, tipo, valor, status, descricao, cliente_id)
SELECT 'TROCA-100', 'Troca', 100.00, 'Ativo', 'Cupom de Troca de Devolução (R$ 100)', id FROM clientes WHERE cpf = '12345678900'
ON CONFLICT (codigo) DO NOTHING;

-- 6. PEDIDOS HISTÓRICOS PARA O GRÁFICO DE ANÁLISE (10/11/2025 A 15/03/2026 + 04/2026 A 10/2026)
DO $$
DECLARE
    v_carlos_id INT;
    v_mariana_id INT;
    v_ped_id INT;
BEGIN
    SELECT id INTO v_carlos_id FROM clientes WHERE cpf = '12345678900' LIMIT 1;
    SELECT id INTO v_mariana_id FROM clientes WHERE cpf = '22233344455' LIMIT 1;

    -- Remove cargas anteriores do mesmo prefixo para permitir reexecução segura
    DELETE FROM itens_pedido WHERE pedido_id IN (SELECT id FROM pedidos WHERE codigo LIKE 'HIST-%' OR codigo LIKE 'IA-PED-%');
    DELETE FROM pedidos WHERE codigo LIKE 'HIST-%' OR codigo LIKE 'IA-PED-%';

    -- NOVEMBRO/2025 (14/11/2025 - ENTREGUE)
    INSERT INTO pedidos (codigo, cliente_id, cliente_nome, data_pedido, valor_subtotal, valor_frete, valor_desconto_cupons, valor_total, forma_pagamento, endereco_entrega, endereco_cobranca, status)
    VALUES ('HIST-202511-01', v_carlos_id, 'Carlos Henrique Silva', '2025-11-14', 2700.00, 0, 0, 2700.00, 'Cartão de Crédito', 'Av. Paulista, 1000 - SP', 'Av. Paulista, 1000 - SP', 'ENTREGUE') RETURNING id INTO v_ped_id;
    INSERT INTO itens_pedido (pedido_id, produto_id, nome_produto, quantidade, preco_unitario, subtotal) VALUES
        (v_ped_id, 'REL-FRE-01', 'Kit Pastilha e Disco de Freio Cerâmico', 2, 450.00, 900.00),
        (v_ped_id, 'REL-SUS-01', 'Par Amortecedor Pressurizado Dianteiro', 2, 600.00, 1200.00),
        (v_ped_id, 'REL-FIL-01', 'Kit Revisão Filtros Ar, Óleo e Combustível', 3, 200.00, 600.00);

    INSERT INTO pedidos (codigo, cliente_id, cliente_nome, data_pedido, valor_subtotal, valor_frete, valor_desconto_cupons, valor_total, forma_pagamento, endereco_entrega, endereco_cobranca, status)
    VALUES ('HIST-202511-02', v_mariana_id, 'Mariana Costa Oliveira', '2025-11-26', 600.00, 0, 0, 600.00, 'Cartão de Crédito', 'Rua Augusta, 500 - SP', 'Rua Augusta, 500 - SP', 'ENTREGUE') RETURNING id INTO v_ped_id;
    INSERT INTO itens_pedido (pedido_id, produto_id, nome_produto, quantidade, preco_unitario, subtotal) VALUES
        (v_ped_id, 'REL-IGN-01', 'Jogo de Velas de Ignição Iridium Laser', 2, 300.00, 600.00);

    -- DEZEMBRO/2025 (09/12/2025 - ENTREGUE)
    INSERT INTO pedidos (codigo, cliente_id, cliente_nome, data_pedido, valor_subtotal, valor_frete, valor_desconto_cupons, valor_total, forma_pagamento, endereco_entrega, endereco_cobranca, status)
    VALUES ('HIST-202512-01', v_carlos_id, 'Carlos Henrique Silva', '2025-12-09', 5750.00, 0, 0, 5750.00, 'Cartão de Crédito', 'Av. Paulista, 1000 - SP', 'Av. Paulista, 1000 - SP', 'ENTREGUE') RETURNING id INTO v_ped_id;
    INSERT INTO itens_pedido (pedido_id, produto_id, nome_produto, quantidade, preco_unitario, subtotal) VALUES
        (v_ped_id, 'REL-FRE-01', 'Kit Pastilha e Disco de Freio Cerâmico', 5, 450.00, 2250.00),
        (v_ped_id, 'REL-SUS-01', 'Par Amortecedor Pressurizado Dianteiro', 3, 600.00, 1800.00),
        (v_ped_id, 'REL-FIL-01', 'Kit Revisão Filtros Ar, Óleo e Combustível', 4, 200.00, 800.00),
        (v_ped_id, 'REL-IGN-01', 'Jogo de Velas de Ignição Iridium Laser', 3, 300.00, 900.00);

    -- JANEIRO/2026 (18/01/2026 - ENTREGUE)
    INSERT INTO pedidos (codigo, cliente_id, cliente_nome, data_pedido, valor_subtotal, valor_frete, valor_desconto_cupons, valor_total, forma_pagamento, endereco_entrega, endereco_cobranca, status)
    VALUES ('HIST-202601-01', v_carlos_id, 'Carlos Henrique Silva', '2026-01-18', 3550.00, 0, 0, 3550.00, 'Cartão de Crédito', 'Av. Paulista, 1000 - SP', 'Av. Paulista, 1000 - SP', 'ENTREGUE') RETURNING id INTO v_ped_id;
    INSERT INTO itens_pedido (pedido_id, produto_id, nome_produto, quantidade, preco_unitario, subtotal) VALUES
        (v_ped_id, 'REL-FRE-01', 'Kit Pastilha e Disco de Freio Cerâmico', 3, 450.00, 1350.00),
        (v_ped_id, 'REL-SUS-01', 'Par Amortecedor Pressurizado Dianteiro', 2, 600.00, 1200.00),
        (v_ped_id, 'REL-FIL-01', 'Kit Revisão Filtros Ar, Óleo e Combustível', 5, 200.00, 1000.00);

    -- FEVEREIRO/2026 (11/02/2026 - ENTREGUE)
    INSERT INTO pedidos (codigo, cliente_id, cliente_nome, data_pedido, valor_subtotal, valor_frete, valor_desconto_cupons, valor_total, forma_pagamento, endereco_entrega, endereco_cobranca, status)
    VALUES ('HIST-202602-01', v_carlos_id, 'Carlos Henrique Silva', '2026-02-11', 5400.00, 0, 0, 5400.00, 'Cartão de Crédito', 'Av. Paulista, 1000 - SP', 'Av. Paulista, 1000 - SP', 'ENTREGUE') RETURNING id INTO v_ped_id;
    INSERT INTO itens_pedido (pedido_id, produto_id, nome_produto, quantidade, preco_unitario, subtotal) VALUES
        (v_ped_id, 'REL-FRE-01', 'Kit Pastilha e Disco de Freio Cerâmico', 4, 450.00, 1800.00),
        (v_ped_id, 'REL-SUS-01', 'Par Amortecedor Pressurizado Dianteiro', 4, 600.00, 2400.00),
        (v_ped_id, 'REL-IGN-01', 'Jogo de Velas de Ignição Iridium Laser', 4, 300.00, 1200.00);

    -- MARÇO/2026 (10/03/2026 - ENTREGUE)
    INSERT INTO pedidos (codigo, cliente_id, cliente_nome, data_pedido, valor_subtotal, valor_frete, valor_desconto_cupons, valor_total, forma_pagamento, endereco_entrega, endereco_cobranca, status)
    VALUES ('HIST-202603-01', v_mariana_id, 'Mariana Costa Oliveira', '2026-03-10', 3750.00, 0, 0, 3750.00, 'Cartão de Crédito', 'Rua Augusta, 500 - SP', 'Rua Augusta, 500 - SP', 'ENTREGUE') RETURNING id INTO v_ped_id;
    INSERT INTO itens_pedido (pedido_id, produto_id, nome_produto, quantidade, preco_unitario, subtotal) VALUES
        (v_ped_id, 'REL-FRE-01', 'Kit Pastilha e Disco de Freio Cerâmico', 3, 450.00, 1350.00),
        (v_ped_id, 'REL-SUS-01', 'Par Amortecedor Pressurizado Dianteiro', 2, 600.00, 1200.00),
        (v_ped_id, 'REL-FIL-01', 'Kit Revisão Filtros Ar, Óleo e Combustível', 3, 200.00, 600.00),
        (v_ped_id, 'REL-IGN-01', 'Jogo de Velas de Ignição Iridium Laser', 2, 300.00, 600.00);

    -- ABRIL/2026 (14/04/2026 - ENTREGUE)
    INSERT INTO pedidos (codigo, cliente_id, cliente_nome, data_pedido, valor_subtotal, valor_frete, valor_desconto_cupons, valor_total, forma_pagamento, endereco_entrega, endereco_cobranca, status)
    VALUES ('HIST-202604-01', v_carlos_id, 'Carlos Henrique Silva', '2026-04-14', 3950.00, 0, 0, 3950.00, 'Cartão de Crédito', 'Av. Paulista, 1000 - SP', 'Av. Paulista, 1000 - SP', 'ENTREGUE') RETURNING id INTO v_ped_id;
    INSERT INTO itens_pedido (pedido_id, produto_id, nome_produto, quantidade, preco_unitario, subtotal) VALUES
        (v_ped_id, 'REL-FRE-01', 'Kit Pastilha e Disco de Freio Cerâmico', 3, 450.00, 1350.00),
        (v_ped_id, 'REL-SUS-01', 'Par Amortecedor Pressurizado Dianteiro', 2, 600.00, 1200.00),
        (v_ped_id, 'REL-FIL-01', 'Kit Revisão Filtros Ar, Óleo e Combustível', 4, 200.00, 800.00),
        (v_ped_id, 'REL-IGN-01', 'Jogo de Velas de Ignição Iridium Laser', 2, 300.00, 600.00);

    -- MAIO/2026 A OUTUBRO/2026 (Incluindo pedidos CANCELADO e EM TRANSPORTE para testes Cypress)
    INSERT INTO pedidos (codigo, cliente_id, cliente_nome, data_pedido, valor_subtotal, valor_frete, valor_desconto_cupons, valor_total, forma_pagamento, endereco_entrega, endereco_cobranca, status)
    VALUES ('HIST-202605-01', v_carlos_id, 'Carlos Henrique Silva', '2026-05-12', 1500.00, 0, 0, 1500.00, 'Cartão de Crédito', 'Av. Paulista, 1000 - SP', 'Av. Paulista, 1000 - SP', 'ENTREGUE') RETURNING id INTO v_ped_id;
    INSERT INTO itens_pedido (pedido_id, produto_id, nome_produto, quantidade, preco_unitario, subtotal) VALUES
        (v_ped_id, 'REL-FRE-01', 'Kit Pastilha e Disco de Freio Cerâmico', 2, 450.00, 900.00),
        (v_ped_id, 'REL-SUS-01', 'Par Amortecedor Pressurizado Dianteiro', 1, 600.00, 600.00);

    INSERT INTO pedidos (codigo, cliente_id, cliente_nome, data_pedido, valor_subtotal, valor_frete, valor_desconto_cupons, valor_total, forma_pagamento, endereco_entrega, endereco_cobranca, status)
    VALUES ('HIST-202605-02', v_mariana_id, 'Mariana Costa Oliveira', '2026-05-24', 400.00, 0, 0, 400.00, 'Cartão de Crédito', 'Rua Augusta, 500 - SP', 'Rua Augusta, 500 - SP', 'ENTREGUE') RETURNING id INTO v_ped_id;
    INSERT INTO itens_pedido (pedido_id, produto_id, nome_produto, quantidade, preco_unitario, subtotal) VALUES
        (v_ped_id, 'REL-FIL-01', 'Kit Revisão Filtros Ar, Óleo e Combustível', 2, 200.00, 400.00);

    INSERT INTO pedidos (codigo, cliente_id, cliente_nome, data_pedido, valor_subtotal, valor_frete, valor_desconto_cupons, valor_total, forma_pagamento, endereco_entrega, endereco_cobranca, status)
    VALUES ('HIST-202606-01', v_carlos_id, 'Carlos Henrique Silva', '2026-06-10', 1950.00, 0, 0, 1950.00, 'Cartão de Crédito', 'Av. Paulista, 1000 - SP', 'Av. Paulista, 1000 - SP', 'ENTREGUE') RETURNING id INTO v_ped_id;
    INSERT INTO itens_pedido (pedido_id, produto_id, nome_produto, quantidade, preco_unitario, subtotal) VALUES
        (v_ped_id, 'REL-FRE-01', 'Kit Pastilha e Disco de Freio Cerâmico', 3, 450.00, 1350.00),
        (v_ped_id, 'REL-IGN-01', 'Jogo de Velas de Ignição Iridium Laser', 2, 300.00, 600.00);

    INSERT INTO pedidos (codigo, cliente_id, cliente_nome, data_pedido, valor_subtotal, valor_frete, valor_desconto_cupons, valor_total, forma_pagamento, endereco_entrega, endereco_cobranca, status)
    VALUES ('HIST-202606-02', v_mariana_id, 'Mariana Costa Oliveira', '2026-06-21', 1800.00, 0, 0, 1800.00, 'Cartão de Crédito', 'Rua Augusta, 500 - SP', 'Rua Augusta, 500 - SP', 'ENTREGUE') RETURNING id INTO v_ped_id;
    INSERT INTO itens_pedido (pedido_id, produto_id, nome_produto, quantidade, preco_unitario, subtotal) VALUES
        (v_ped_id, 'REL-SUS-01', 'Par Amortecedor Pressurizado Dianteiro', 2, 600.00, 1200.00),
        (v_ped_id, 'REL-FIL-01', 'Kit Revisão Filtros Ar, Óleo e Combustível', 3, 200.00, 600.00);

    INSERT INTO pedidos (codigo, cliente_id, cliente_nome, data_pedido, valor_subtotal, valor_frete, valor_desconto_cupons, valor_total, forma_pagamento, endereco_entrega, endereco_cobranca, status)
    VALUES ('HIST-202607-01', v_carlos_id, 'Carlos Henrique Silva', '2026-07-15', 3300.00, 0, 0, 3300.00, 'Cartão de Crédito', 'Av. Paulista, 1000 - SP', 'Av. Paulista, 1000 - SP', 'ENTREGUE') RETURNING id INTO v_ped_id;
    INSERT INTO itens_pedido (pedido_id, produto_id, nome_produto, quantidade, preco_unitario, subtotal) VALUES
        (v_ped_id, 'REL-FRE-01', 'Kit Pastilha e Disco de Freio Cerâmico', 4, 450.00, 1800.00),
        (v_ped_id, 'REL-SUS-01', 'Par Amortecedor Pressurizado Dianteiro', 1, 600.00, 600.00),
        (v_ped_id, 'REL-IGN-01', 'Jogo de Velas de Ignição Iridium Laser', 3, 300.00, 900.00);

    INSERT INTO pedidos (codigo, cliente_id, cliente_nome, data_pedido, valor_subtotal, valor_frete, valor_desconto_cupons, valor_total, forma_pagamento, endereco_entrega, endereco_cobranca, status)
    VALUES ('HIST-202608-01', v_carlos_id, 'Carlos Henrique Silva', '2026-08-08', 3950.00, 0, 0, 3950.00, 'Cartão de Crédito', 'Av. Paulista, 1000 - SP', 'Av. Paulista, 1000 - SP', 'ENTREGUE') RETURNING id INTO v_ped_id;
    INSERT INTO itens_pedido (pedido_id, produto_id, nome_produto, quantidade, preco_unitario, subtotal) VALUES
        (v_ped_id, 'REL-FRE-01', 'Kit Pastilha e Disco de Freio Cerâmico', 3, 450.00, 1350.00),
        (v_ped_id, 'REL-SUS-01', 'Par Amortecedor Pressurizado Dianteiro', 3, 600.00, 1800.00),
        (v_ped_id, 'REL-FIL-01', 'Kit Revisão Filtros Ar, Óleo e Combustível', 4, 200.00, 800.00);

    INSERT INTO pedidos (codigo, cliente_id, cliente_nome, data_pedido, valor_subtotal, valor_frete, valor_desconto_cupons, valor_total, forma_pagamento, endereco_entrega, endereco_cobranca, status)
    VALUES ('HIST-202609-01', v_carlos_id, 'Carlos Henrique Silva', '2026-09-14', 4650.00, 0, 0, 4650.00, 'Cartão de Crédito', 'Av. Paulista, 1000 - SP', 'Av. Paulista, 1000 - SP', 'ENTREGUE') RETURNING id INTO v_ped_id;
    INSERT INTO itens_pedido (pedido_id, produto_id, nome_produto, quantidade, preco_unitario, subtotal) VALUES
        (v_ped_id, 'REL-FRE-01', 'Kit Pastilha e Disco de Freio Cerâmico', 5, 450.00, 2250.00),
        (v_ped_id, 'REL-SUS-01', 'Par Amortecedor Pressurizado Dianteiro', 2, 600.00, 1200.00),
        (v_ped_id, 'REL-IGN-01', 'Jogo de Velas de Ignição Iridium Laser', 4, 300.00, 1200.00);

    INSERT INTO pedidos (codigo, cliente_id, cliente_nome, data_pedido, valor_subtotal, valor_frete, valor_desconto_cupons, valor_total, forma_pagamento, endereco_entrega, endereco_cobranca, status)
    VALUES ('HIST-202609-CANC', v_carlos_id, 'Carlos Henrique Silva', '2026-09-19', 4500.00, 0, 0, 4500.00, 'Cartão de Crédito', 'Av. Paulista, 1000 - SP', 'Av. Paulista, 1000 - SP', 'CANCELADO') RETURNING id INTO v_ped_id;
    INSERT INTO itens_pedido (pedido_id, produto_id, nome_produto, quantidade, preco_unitario, subtotal) VALUES
        (v_ped_id, 'REL-FRE-01', 'Kit Pastilha e Disco de Freio Cerâmico', 10, 450.00, 4500.00);

    INSERT INTO pedidos (codigo, cliente_id, cliente_nome, data_pedido, valor_subtotal, valor_frete, valor_desconto_cupons, valor_total, forma_pagamento, endereco_entrega, endereco_cobranca, status)
    VALUES ('HIST-202610-01', v_carlos_id, 'Carlos Henrique Silva', '2026-10-10', 4600.00, 0, 0, 4600.00, 'Cartão de Crédito', 'Av. Paulista, 1000 - SP', 'Av. Paulista, 1000 - SP', 'ENTREGUE') RETURNING id INTO v_ped_id;
    INSERT INTO itens_pedido (pedido_id, produto_id, nome_produto, quantidade, preco_unitario, subtotal) VALUES
        (v_ped_id, 'REL-FRE-01', 'Kit Pastilha e Disco de Freio Cerâmico', 4, 450.00, 1800.00),
        (v_ped_id, 'REL-SUS-01', 'Par Amortecedor Pressurizado Dianteiro', 3, 600.00, 1800.00),
        (v_ped_id, 'REL-FIL-01', 'Kit Revisão Filtros Ar, Óleo e Combustível', 5, 200.00, 1000.00);

    INSERT INTO pedidos (codigo, cliente_id, cliente_nome, data_pedido, valor_subtotal, valor_frete, valor_desconto_cupons, valor_total, forma_pagamento, endereco_entrega, endereco_cobranca, status)
    VALUES ('HIST-202610-PENDENTE', v_carlos_id, 'Carlos Henrique Silva', '2026-10-20', 900.00, 0, 0, 900.00, 'Cartão de Crédito', 'Av. Paulista, 1000 - SP', 'Av. Paulista, 1000 - SP', 'EM TRANSPORTE') RETURNING id INTO v_ped_id;
    INSERT INTO itens_pedido (pedido_id, produto_id, nome_produto, quantidade, preco_unitario, subtotal) VALUES
        (v_ped_id, 'REL-FRE-01', 'Kit Pastilha e Disco de Freio Cerâmico', 2, 450.00, 900.00);
END $$;