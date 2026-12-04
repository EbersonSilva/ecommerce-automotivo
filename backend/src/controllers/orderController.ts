import { Request, Response } from 'express'
import { pool, query } from '../database/db.js'

/**
 * ==============================================================================
 * CONTROLLER DE PEDIDOS (Módulo de Pedidos - DRS_LES_1_2026)
 * Atende: RF0031 a RF0038, RN0031 a RN0036
 * ==============================================================================
 */

/**
 * 1. CRIAR NOVO PEDIDO COM ITENS (Transação ACID no PostgreSQL)
 * POST /api/pedidos
 */
export const createOrder = async (req: Request, res: Response): Promise<void> => {
  const client = await pool.connect()

  try {
    const {
      clienteId,
      clienteNome,
      codigo,
      valorSubtotal,
      valorFrete,
      valorDescontoCupons,
      valorTotal,
      formaPagamento,
      enderecoEntrega,
      enderecoCobranca,
      status,
      itens,
      pagamentosCartoes,
      cuponsUtilizados
    } = req.body

    if (!clienteId || !itens || itens.length === 0) {
      res.status(400).json({ error: 'Cliente e ao menos um item são obrigatórios para registrar o pedido.' })
      return
    }

    // --------------------------------------------------------------------------
    // REGRAS DE NEGÓCIO NO BACKEND (Seção 9.1 — RN0031, RN0034, RN0035)
    // --------------------------------------------------------------------------
    // 1. Recálculo e conferência do subtotal, frete, cupons e total líquido
    const calculatedSubtotal = Number(
      itens
        .reduce(
          (acc: number, item: any) =>
            acc + parseFloat(item.precoUnitario || item.price || 0) * parseInt(item.quantidade || item.quantity || 1, 10),
          0
        )
        .toFixed(2)
    )
    const subtotal = calculatedSubtotal > 0 ? calculatedSubtotal : parseFloat(valorSubtotal || 0)
    const frete = parseFloat(valorFrete || 0)
    const desconto = parseFloat(valorDescontoCupons || 0)
    const expectedRemaining = Number(Math.max(0, subtotal + frete - desconto).toFixed(2))
    const total = valorTotal !== undefined ? parseFloat(valorTotal) : expectedRemaining

    // 2. Validação dos cartões de crédito (RN0034: mínimo R$ 10,00 por cartão em múltiplos cartões)
    const cardsList: any[] = Array.isArray(pagamentosCartoes) ? pagamentosCartoes : []
    const couponsList: any[] = Array.isArray(cuponsUtilizados) ? cuponsUtilizados : []

    if (cardsList.length > 1 && expectedRemaining > 0) {
      for (let i = 0; i < cardsList.length; i++) {
        const cardVal = parseFloat(cardsList[i].valor || 0)
        if (cardVal < 10) {
          res.status(400).json({
            error: `Regra RN0034 violada: No pagamento com múltiplos cartões, o valor mínimo por cartão é de R$ 10,00 (Cartão ${i + 1} informado: R$ ${cardVal.toFixed(2)}).`
          })
          return
        }
      }

      const cardsSum = Number(
        cardsList.reduce((acc: number, c: any) => acc + parseFloat(c.valor || 0), 0).toFixed(2)
      )
      if (Math.abs(cardsSum - expectedRemaining) > 0.05) {
        res.status(400).json({
          error: `A soma dos cartões (R$ ${cardsSum.toFixed(2)}) não confere com o valor restante do pedido (R$ ${expectedRemaining.toFixed(2)}).`
        })
        return
      }
    } else if (cardsList.length === 1 && expectedRemaining > 0) {
      const cardVal = parseFloat(cardsList[0].valor || 0)
      // RN0035: Valor menor que R$ 10,00 no cartão só é permitido se houver cupom aplicado
      if (cardVal < 10 && desconto <= 0 && couponsList.length === 0) {
        res.status(400).json({
          error: 'Regra RN0035 violada: O valor mínimo para pagamento com cartão de crédito sem cupom é de R$ 10,00.'
        })
        return
      }
    }

    const orderCode = codigo || `PED-${Math.floor(1000 + Math.random() * 9000)}`
    const orderStatus = status || 'EM PROCESSAMENTO'

    // Garante existência da tabela 'pagamentos_pedido' para rastreabilidade completa no PostgreSQL
    await client.query(`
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
      )
    `)

    // Inicia transação ACID no PostgreSQL
    await client.query('BEGIN')

    // 3. Verificação de Estoque Disponível no PostgreSQL (RN0031) antes de gravar o pedido
    for (const item of itens) {
      const itemQty = parseInt(item.quantidade || item.quantity || 1, 10)
      const prodRef = String(item.produtoId || item.productId || '')
      if (prodRef) {
        const stockCheck = await client.query(
          `SELECT id, nome, estoque FROM produtos WHERE id::text = $1 OR codigo = $1 LIMIT 1`,
          [prodRef]
        )
        if (stockCheck.rows.length > 0) {
          const currentStock = Number(stockCheck.rows[0].estoque || 0)
          if (currentStock < itemQty) {
            await client.query('ROLLBACK')
            res.status(400).json({
              error: `Estoque insuficiente para "${stockCheck.rows[0].nome}". Disponível: ${currentStock} un., solicitado: ${itemQty} un.`
            })
            return
          }
        }
      }
    }

    // 4. Insere o cabeçalho do pedido na tabela 'pedidos'
    const insertOrderSql = `
      INSERT INTO pedidos (
        codigo,
        cliente_id,
        cliente_nome,
        data_pedido,
        valor_subtotal,
        valor_frete,
        valor_desconto_cupons,
        valor_total,
        forma_pagamento,
        endereco_entrega,
        endereco_cobranca,
        status
      ) VALUES ($1, $2, $3, CURRENT_DATE, $4, $5, $6, $7, $8, $9, $10, $11)
      RETURNING *
    `

    const orderResult = await client.query(insertOrderSql, [
      orderCode,
      clienteId,
      clienteNome || 'Cliente',
      subtotal,
      frete,
      desconto,
      total,
      formaPagamento || 'Cartão de Crédito',
      enderecoEntrega || '',
      enderecoCobranca || enderecoEntrega || '',
      orderStatus
    ])

    const createdOrder = orderResult.rows[0]
    const orderId = createdOrder.id

    // 5. Insere os itens na tabela 'itens_pedido' e realiza a baixa de estoque em 'produtos'
    const insertItemSql = `
      INSERT INTO itens_pedido (
        pedido_id,
        produto_id,
        nome_produto,
        quantidade,
        preco_unitario,
        subtotal
      ) VALUES ($1, $2, $3, $4, $5, $6)
      RETURNING *
    `

    const createdItems = []
    for (const item of itens) {
      const itemPrice = parseFloat(item.precoUnitario || item.price || 0)
      const itemQty = parseInt(item.quantidade || item.quantity || 1, 10)
      const itemSubtotal = Number((itemPrice * itemQty).toFixed(2))
      const prodRef = String(item.produtoId || item.productId || '')

      const itemRes = await client.query(insertItemSql, [
        orderId,
        prodRef,
        item.nomeProduto || item.name || '',
        itemQty,
        itemPrice,
        itemSubtotal
      ])
      createdItems.push(itemRes.rows[0])

      // Baixa o estoque do produto vendido
      if (prodRef) {
        await client.query(
          `UPDATE produtos SET estoque = GREATEST(0, estoque - $1) WHERE id::text = $2 OR codigo = $2`,
          [itemQty, prodRef]
        )
      }
    }

    // 6. Grava cada pagamento individualmente na tabela 'pagamentos_pedido' (Cartões + Cupons)
    for (const c of cardsList) {
      await client.query(
        `INSERT INTO pagamentos_pedido (pedido_id, tipo_pagamento, bandeira, cartao_final, titular, valor)
         VALUES ($1, 'CARTAO_CREDITO', $2, $3, $4, $5)`,
        [orderId, c.bandeira || 'Visa', c.finalCartao || '', c.titular || '', parseFloat(c.valor || 0)]
      )
    }

    for (const cup of couponsList) {
      await client.query(
        `INSERT INTO pagamentos_pedido (pedido_id, tipo_pagamento, codigo_cupom, valor)
         VALUES ($1, $2, $3, $4)`,
        [
          orderId,
          cup.tipo === 'Troca' ? 'CUPOM_TROCA' : 'CUPOM_PROMOCIONAL',
          cup.codigo || '',
          parseFloat(cup.valor || 0)
        ]
      )
    }

    // Caso tenha pago via Pix ou Boleto sem lista de cartões
    if (cardsList.length === 0 && total > 0) {
      await client.query(
        `INSERT INTO pagamentos_pedido (pedido_id, tipo_pagamento, valor)
         VALUES ($1, $2, $3)`,
        [orderId, formaPagamento || 'OUTRO', total]
      )
    }

    // Confirma a transação ACID
    await client.query('COMMIT')

    res.status(201).json({
      id: String(createdOrder.id),
      code: createdOrder.codigo,
      customerId: String(createdOrder.cliente_id),
      customerName: createdOrder.cliente_nome,
      date: createdOrder.data_pedido,
      subtotal: parseFloat(createdOrder.valor_subtotal),
      shipping: parseFloat(createdOrder.valor_frete),
      couponDiscount: parseFloat(createdOrder.valor_desconto_cupons),
      total: parseFloat(createdOrder.valor_total),
      paymentMethod: createdOrder.forma_pagamento,
      shippingAddress: createdOrder.endereco_entrega,
      billingAddress: createdOrder.endereco_cobranca,
      status: createdOrder.status,
      items: createdItems.map((i: any) => ({
        id: String(i.id),
        productId: String(i.produto_id),
        name: i.nome_produto,
        quantity: i.quantidade,
        price: parseFloat(i.preco_unitario),
        subtotal: parseFloat(i.subtotal)
      }))
    })
  } catch (error: any) {
    await client.query('ROLLBACK')
    console.error('❌ Erro ao criar pedido no PostgreSQL:', error)
    res.status(500).json({ error: 'Erro ao persistir pedido no banco de dados.', details: error.message })
  } finally {
    client.release()
  }
}

/**
 * 2. LISTAR PEDIDOS DE UM CLIENTE ESPECÍFICO
 * GET /api/clientes/:clienteId/pedidos
 */
export const getOrdersByCustomer = async (req: Request, res: Response): Promise<void> => {
  try {
    const { clienteId } = req.params

    const ordersSql = `
      SELECT 
        p.id,
        p.codigo AS "code",
        p.cliente_id AS "customerId",
        p.cliente_nome AS "customerName",
        TO_CHAR(p.data_pedido, 'YYYY-MM-DD') AS "date",
        p.valor_subtotal AS "subtotal",
        p.valor_frete AS "shipping",
        p.valor_desconto_cupons AS "couponDiscount",
        p.valor_total AS "total",
        p.forma_pagamento AS "paymentMethod",
        p.endereco_entrega AS "shippingAddress",
        p.endereco_cobranca AS "billingAddress",
        p.status,
        p.created_at AS "createdAt"
      FROM pedidos p
      WHERE p.cliente_id = $1
      ORDER BY p.id DESC
    `

    const ordersResult = await query(ordersSql, [clienteId])
    const orders = ordersResult.rows

    // Para cada pedido, busca seus respectivos itens
    for (const order of orders) {
      const itemsSql = `
        SELECT 
          id,
          produto_id AS "productId",
          nome_produto AS "name",
          quantidade AS "quantity",
          preco_unitario AS "price",
          subtotal
        FROM itens_pedido
        WHERE pedido_id = $1
        ORDER BY id ASC
      `
      const itemsResult = await query(itemsSql, [order.id])
      order.id = String(order.id)
      order.customerId = String(order.customerId)
      order.subtotal = parseFloat(order.subtotal) || 0
      order.shipping = parseFloat(order.shipping) || 0
      order.couponDiscount = parseFloat(order.couponDiscount) || 0
      order.total = parseFloat(order.total) || 0
      order.items = itemsResult.rows.map((i: any) => ({
        id: String(i.id),
        productId: String(i.productId),
        name: i.name,
        quantity: i.quantity,
        price: parseFloat(i.price) || 0,
        subtotal: parseFloat(i.subtotal) || 0
      }))
    }

    res.status(200).json(orders)
  } catch (error: any) {
    console.error('❌ Erro ao buscar pedidos do cliente:', error)
    res.status(500).json({ error: 'Erro ao buscar pedidos do cliente no banco de dados.' })
  }
}

/**
 * 3. LISTAR TODOS OS PEDIDOS (Para Admin / Dashboard)
 * GET /api/pedidos
 */
export const getAllOrders = async (_req: Request, res: Response): Promise<void> => {
  try {
    const ordersSql = `
      SELECT 
        p.id,
        p.codigo AS "code",
        p.cliente_id AS "customerId",
        p.cliente_nome AS "customerName",
        TO_CHAR(p.data_pedido, 'YYYY-MM-DD') AS "date",
        p.valor_subtotal AS "subtotal",
        p.valor_frete AS "shipping",
        p.valor_desconto_cupons AS "couponDiscount",
        p.valor_total AS "total",
        p.forma_pagamento AS "paymentMethod",
        p.endereco_entrega AS "shippingAddress",
        p.endereco_cobranca AS "billingAddress",
        p.status,
        p.created_at AS "createdAt"
      FROM pedidos p
      ORDER BY p.id DESC
    `

    const ordersResult = await query(ordersSql)
    const orders = ordersResult.rows

    for (const order of orders) {
      const itemsSql = `
        SELECT 
          id,
          produto_id AS "productId",
          nome_produto AS "name",
          quantidade AS "quantity",
          preco_unitario AS "price",
          subtotal
        FROM itens_pedido
        WHERE pedido_id = $1
        ORDER BY id ASC
      `
      const itemsResult = await query(itemsSql, [order.id])
      order.id = String(order.id)
      order.customerId = String(order.customerId)
      order.subtotal = parseFloat(order.subtotal) || 0
      order.shipping = parseFloat(order.shipping) || 0
      order.couponDiscount = parseFloat(order.couponDiscount) || 0
      order.total = parseFloat(order.total) || 0
      order.items = itemsResult.rows.map((i: any) => ({
        id: String(i.id),
        productId: String(i.productId),
        name: i.name,
        quantity: i.quantity,
        price: parseFloat(i.price) || 0,
        subtotal: parseFloat(i.subtotal) || 0
      }))
    }

    res.status(200).json(orders)
  } catch (error: any) {
    console.error('❌ Erro ao listar pedidos:', error)
    res.status(500).json({ error: 'Erro ao listar pedidos do banco de dados.' })
  }
}

/**
 * 4. BUSCAR DETALHES DE UM PEDIDO POR ID OU CÓDIGO
 * GET /api/pedidos/:id
 */
export const getOrderById = async (req: Request, res: Response): Promise<void> => {
  try {
    const { id } = req.params

    const orderSql = `
      SELECT 
        p.id,
        p.codigo AS "code",
        p.cliente_id AS "customerId",
        p.cliente_nome AS "customerName",
        TO_CHAR(p.data_pedido, 'YYYY-MM-DD') AS "date",
        p.valor_subtotal AS "subtotal",
        p.valor_frete AS "shipping",
        p.valor_desconto_cupons AS "couponDiscount",
        p.valor_total AS "total",
        p.forma_pagamento AS "paymentMethod",
        p.endereco_entrega AS "shippingAddress",
        p.endereco_cobranca AS "billingAddress",
        p.status,
        p.created_at AS "createdAt"
      FROM pedidos p
      WHERE p.id::text = $1 OR p.codigo = $1
    `

    const orderResult = await query(orderSql, [id])
    if (orderResult.rows.length === 0) {
      res.status(404).json({ error: 'Pedido não encontrado.' })
      return
    }

    const order = orderResult.rows[0]
    const itemsSql = `
      SELECT 
        id,
        produto_id AS "productId",
        nome_produto AS "name",
        quantidade AS "quantity",
        preco_unitario AS "price",
        subtotal
      FROM itens_pedido
      WHERE pedido_id = $1
      ORDER BY id ASC
    `
    const itemsResult = await query(itemsSql, [order.id])
    order.id = String(order.id)
    order.customerId = String(order.customerId)
    order.subtotal = parseFloat(order.subtotal) || 0
    order.shipping = parseFloat(order.shipping) || 0
    order.couponDiscount = parseFloat(order.couponDiscount) || 0
    order.total = parseFloat(order.total) || 0
    order.items = itemsResult.rows.map((i: any) => ({
      id: String(i.id),
      productId: String(i.productId),
      name: i.name,
      quantity: i.quantity,
      price: parseFloat(i.price) || 0,
      subtotal: parseFloat(i.subtotal) || 0
    }))

    res.status(200).json(order)
  } catch (error: any) {
    console.error('❌ Erro ao buscar pedido:', error)
    res.status(500).json({ error: 'Erro ao buscar pedido no banco de dados.' })
  }
}

/**
 * 5. ATUALIZAR STATUS DO PEDIDO
 * PATCH /api/pedidos/:id/status
 */
export const updateOrderStatus = async (req: Request, res: Response): Promise<void> => {
  try {
    const { id } = req.params
    const { status } = req.body

    const validStatuses = [
      'EM PROCESSAMENTO',
      'PAGAMENTO APROVADO',
      'PAGAMENTO RECUSADO',
      'EM TRANSPORTE',
      'ENTREGUE',
      'CANCELADO',
      'TROCA SOLICITADA'
    ]

    if (!validStatuses.includes(status)) {
      res.status(400).json({ error: `Status inválido. Status permitidos: ${validStatuses.join(', ')}` })
      return
    }

    const updateSql = `
      UPDATE pedidos 
      SET status = $1 
      WHERE id::text = $2 OR codigo = $2
      RETURNING *
    `

    const result = await query(updateSql, [status, id])
    if (result.rows.length === 0) {
      res.status(404).json({ error: 'Pedido não encontrado.' })
      return
    }

    res.status(200).json(result.rows[0])
  } catch (error: any) {
    console.error('❌ Erro ao atualizar status do pedido:', error)
    res.status(500).json({ error: 'Erro ao atualizar status do pedido no banco de dados.' })
  }
}
