# Mini Mercado — Sistema de Gestão em Bash

Sistema de gestão para um mini mercado, feito inteiramente em **Shell Script (Bash)**, com dados guardados em ficheiros **CSV** e acesso por perfis.

## Funcionalidades

- **Autenticação** com senhas guardadas em hash SHA-256 e 3 tentativas de login
- **Perfis de acesso:** `admin`, `gerente`, `caixa`, `repositor`
- **Produtos:** adicionar, listar, pesquisar, alterar preço, remover, com código gerado por categoria (ex.: `BEB0003`)
- **Stock:** entradas, quebras/ajustes, alertas de stock baixo e histórico de movimentos
- **Vendas (POS):** carrinho, validação de stock, métodos de pagamento, troco e recibo
- **Clientes:** registo e cartão de fidelidade (1 ponto por cada 100 Kz)
- **Relatórios:** vendas de hoje, vendas por dia, mais vendidos, valor do inventário, lucro estimado

## Requisitos

- Linux ou macOS com **Bash 3.2+**
- `awk`, `sha256sum`, `sort`, `mktemp` (já vêm no Ubuntu)

## Como usar

```bash
git clone https://github.com/catiadiogo958/minimercado-shell.git
cd minimercado-shell
chmod +x main.sh scripts/seed_demo.sh

# (opcional) carregar produtos e clientes de exemplo
./scripts/seed_demo.sh

./main.sh
```

**Primeiro acesso:** utilizador `admin`, senha `admin123`. Altera a senha logo no primeiro login (opção 7 do menu principal).

## Permissões por perfil

| Módulo        | admin | gerente | caixa | repositor |
|---------------|:-----:|:-------:|:-----:|:---------:|
| Vendas        |   ✔   |    ✔    |   ✔   |           |
| Produtos      |   ✔   |    ✔    |       | só ver    |
| Stock         |   ✔   |    ✔    |       |     ✔     |
| Clientes      |   ✔   |    ✔    |   ✔   |           |
| Relatórios    |   ✔   |    ✔    |       |           |
| Utilizadores  |   ✔   |         |       |           |

## Estrutura do projecto

```
minimercado-shell/
├── main.sh                 # ponto de entrada e menu principal
├── lib/
│   ├── cores.sh            # paleta ANSI
│   ├── config.sh           # caminhos, categorias e inicialização dos dados
│   └── utils.sh            # interface, validação e funções CSV
├── modules/
│   ├── auth.sh             # login, permissões, utilizadores
│   ├── produtos.sh
│   ├── stock.sh
│   ├── clientes.sh
│   ├── vendas.sh
│   └── relatorios.sh
├── scripts/
│   └── seed_demo.sh        # dados de exemplo
└── data/                   # CSVs gerados em execução (ignorados pelo git)
```

## Formato dos dados (CSV, separador `;`)

| Ficheiro           | Colunas |
|--------------------|---------|
| `utilizadores.csv` | id;nome;usuario;senha(hash SHA-256);perfil |
| `produtos.csv`     | id;codigo;nome;categoria;custo;venda;stock;stock_min;ativo |
| `clientes.csv`     | id;nome;telefone;pontos |
| `vendas.csv`       | id;data;operador;cliente_id;total;pagamento |
| `itens_venda.csv`  | venda_id;produto_id;nome;qtd;preco;subtotal |
| `movimentos.csv`   | data;produto_id;tipo;qtd;obs;utilizador |

## Decisões de design

- **Sem `bc`:** os cálculos decimais usam `awk`, para funcionar em qualquer sistema.
- **Compatível com Bash 3 e 4:** sem `${var,,}` nem arrays associativos.
- **Sem referências circulares:** só o `main.sh` faz `source`, nunca os módulos entre si.
- **Remoção lógica:** produtos removidos ficam com `ativo=0`, para o histórico de vendas continuar válido.
- **Dados fora do git:** o `.gitignore` exclui os CSVs, que contêm utilizadores e vendas reais.

## Autora

Catia Augusto Diogo — Universidade Católica de Angola (UCAN), Faculdade de Engenharia.
