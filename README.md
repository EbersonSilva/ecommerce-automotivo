# AutoParts — E-commerce Automotivo (LES 2026)

Sistema completo de comércio eletrônico voltado para o segmento de autopeças, desenvolvido para a disciplina de **Laboratório de Engenharia de Software (LES)**, contemplando loja pública do cliente, painel administrativo, fluxo completo de vendas e trocas, gráfico analítico por categoria/período, chatbot de recomendação com IA generativa e suíte de testes E2E automatizados.

---

## 1. Tecnologias e Versões Utilizadas

| Camada | Ferramenta / Tecnologia | Versão |
| :--- | :--- | :--- |
| **Runtime** | Node.js | `v24.18.0` (compatível com Node 20+) |
| **Gerenciador de Pacotes** | npm | `10+` |
| **Frontend** | React + TypeScript + Vite + Tailwind CSS | React `19.2.8`, Vite `8.2.0`, Tailwind `4.3.3` |
| **Backend** | Node.js + Express + TypeScript (`tsx`) | Express `5.2.1`, TypeScript `7.0.2` |
| **Banco de Dados** | PostgreSQL (`pg`) | PostgreSQL `15+` (driver `pg 8.23.0`) |
| **Gráfico de Análise** | SVG Nativo em React (Multi-séries) | Integrado ao React `19` |
| **IA Generativa** | Meta Llama 3 via Groq Cloud API + Pipeline de Pesos/Fine-Tuning no PostgreSQL | REST API (`api.groq.com`) |
| **Testes Automatizados** | Cypress E2E | Cypress `16.1.0` |

---

## 2. Estrutura de Diretórios

```text
ecommerce-automotivo/
├── database/
│   ├── 01_create_tables.sql      # Criação completa de todas as tabelas (PostgreSQL)
│   └── 02_seed_data.sql          # Carga de clientes, produtos, cupons e vendas (11/2025 a 10/2026)
├── backend/
│   ├── .env.example              # Modelo de variáveis de ambiente (sem chaves reais)
│   ├── migrations/               # Histórico incremental de migrations do semestre
│   ├── training/
│   │   └── fine_tuning_dataset.jsonl  # Dataset supervisionado gerado com vendas e feedbacks
│   └── src/
│       ├── server.ts             # Entrada da API Express (porta 3001)
│       ├── database/db.ts        # Pool de conexões PostgreSQL
│       ├── controllers/          # Regras de negócio (Clientes, Produtos, Pedidos, Trocas, Relatórios, IA)
│       └── routes/               # Definição dos endpoints REST
└── frontend/
    ├── cypress/e2e/              # Suítes automatizadas E2E (Clientes, Pedidos, Trocas, Gráfico)
    └── src/
        ├── pages/client/         # Loja pública, Carrinho, Checkout, Minha Conta, Pedidos
        ├── pages/admin/          # Dashboard, Clientes, Produtos, Estoque, Pedidos, Trocas, Relatórios
        ├── components/Chatbot.tsx # Assistente Virtual com IA Generativa e Feedback (Útil / Não Útil)
        └── services/             # Serviços HTTP de integração com a API REST
```

---

## 3. Passo a Passo para Montar o Ambiente do Zero

### Passo 1 — Pré-requisitos
Certifique-se de ter instalado na máquina:
- **Node.js 20+** (`node -v`)
- **PostgreSQL 15+** em execução na porta `5432`
- **Git**

### Passo 2 — Criar e Popular o Banco de Dados PostgreSQL
1. Crie um banco de dados chamado `ecommerce` no PostgreSQL (via `psql` ou pgAdmin):
   ```sql
   CREATE DATABASE ecommerce;
   ```
2. Execute o script de criação de tabelas:
   ```powershell
   psql -U postgres -d ecommerce -f database/01_create_tables.sql
   ```
3. Execute o script de carga inicial (clientes, produtos, cupons e vendas de `10/11/2025` a `15/03/2026` e `04/2026` a `10/2026`):
   ```powershell
   psql -U postgres -d ecommerce -f database/02_seed_data.sql
   ```

### Passo 3 — Configurar Variáveis de Ambiente e Chaves de API
1. Dentro da pasta `backend/`, copie o arquivo de exemplo `.env.example` para `.env`:
   ```powershell
   Copy-Item backend/.env.example backend/.env
   ```
2. Abra `backend/.env` e configure:
   - `DB_USER` e `DB_PASSWORD`: credenciais do seu PostgreSQL local.
   - `GROQ_API_KEY`: gere uma chave gratuita em [https://console.groq.com/keys](https://console.groq.com/keys) e cole em `GROQ_API_KEY`. *(Caso não informe a chave, o chatbot continua operando em modo local usando os pesos treinados do PostgreSQL).*

### Passo 4 — Instalar Dependências e Subir o Backend
Em um terminal:
```powershell
cd backend
npm install
npm run dev
```
Verifique se a API e o banco estão online acessando:
- `http://localhost:3001/api/status`
- `http://localhost:3001/api/db-test`

### Passo 5 — Instalar Dependências e Subir o Frontend
Em um segundo terminal:
```powershell
cd frontend
npm install
npm run dev
```
Acesse a aplicação no navegador:
- **Loja do Cliente:** `http://localhost:5173/`
- **Painel Administrativo:** `http://localhost:5173/admin`

### Contas de Acesso Pré-carregadas (Login por CPF em `/cadastro`)
- **Cliente 1 (Freios / Suspensão — Honda Civic):** CPF `123.456.789-00` (Carlos Henrique Silva)
- **Cliente 2 (Filtros / Ignição — Chevrolet Onix):** CPF `222.333.444-55` (Mariana Costa Oliveira)
- **Administrador:** CPF `999.999.999-99` (Eduardo Silva)

---

## 4. Execução dos Testes Automatizados (Cypress)

Com o **backend** (`localhost:3001`) e o **frontend** (`localhost:5173`) em execução, rode em um terceiro terminal:

```powershell
cd frontend
npm run cy:open
```
Selecione **E2E Testing** e execute as 5 suítes localizadas em `frontend/cypress/e2e/`:
1. `clientes_crud.cy.ts` — CRUD de Clientes, Endereços e Regras de Inativação
2. `cliente_loja_cadastro.cy.ts` — Cadastro Público e Minha Conta
3. `pedidos_checkout.cy.ts` — Carrinho, Frete, Múltiplos Cartões, Cupons e Checkout
4. `trocas_devolucoes.cy.ts` — Fluxo completo de Troca, Recebimento e Geração de Cupom
5. `analise_vendas_grafico.cy.ts` — Gráfico de Linhas por Categoria, Período, Permissão Admin e Tempo `< 1s`

Para rodar todas em modo terminal (headless):
```powershell
cd frontend
npm run cy:run
```

---

## 5. Instruções de Build e Deploy em Produção

### Backend (Node.js + Express — ex.: Render, Railway ou VPS)
1. Compile o TypeScript para JavaScript em `backend/dist`:
   ```powershell
   cd backend
   npm run build
   ```
2. Configure no provedor de nuvem as variáveis de ambiente descritas em `backend/.env.example` apontando para a instância gerenciada de PostgreSQL.
3. Defina o comando de inicialização como:
   ```powershell
   npm start
   ```

### Frontend (React + Vite — ex.: Vercel ou Netlify)
1. Gere o bundle estático otimizado em `frontend/dist`:
   ```powershell
   cd frontend
   npm run build
   ```
2. Publique o diretório `frontend/dist` configurando o fallback de SPA (`/* -> /index.html`) e apontando a URL base da API nos serviços (`frontend/src/services/`) para o endereço publicado do backend.