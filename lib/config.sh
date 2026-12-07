#!/usr/bin/env bash
# Configuração global: caminhos, ficheiros de dados e inicialização

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DATA_DIR="${MINIMERCADO_DATA:-$BASE_DIR/data}"

F_UTILIZADORES="$DATA_DIR/utilizadores.csv"   # id;username;hash;perfil;nome;ativo
F_PRODUTOS="$DATA_DIR/produtos.csv"           # id;codigo;nome;categoria;custo;venda;stock;stock_min;ativo
F_CLIENTES="$DATA_DIR/clientes.csv"           # id;nome;telefone;pontos
F_VENDAS="$DATA_DIR/vendas.csv"               # id;data;operador;cliente_id;total;pagamento
F_ITENS="$DATA_DIR/itens_venda.csv"           # venda_id;produto_id;nome;qtd;preco;subtotal
F_MOVIMENTOS="$DATA_DIR/movimentos.csv"       # data;produto_id;tipo;qtd;obs;utilizador

MOEDA="Kz"
PONTOS_POR_KZ=100   # 1 ponto de fidelidade por cada 100 Kz gastos

# Categorias e respectivos prefixos de código
CATEGORIAS=("Alimentação:ALI" "Bebidas:BEB" "Higiene:HIG" "Limpeza:LIM" "Padaria:PAD" "Congelados:CON" "Outros:OUT")

init_dados() {
    mkdir -p "$DATA_DIR"
    local f
    for f in "$F_UTILIZADORES" "$F_PRODUTOS" "$F_CLIENTES" "$F_VENDAS" "$F_ITENS" "$F_MOVIMENTOS"; do
        [ -f "$f" ] || touch "$f"
    done

    # Primeiro arranque: cria o administrador por omissão
    if [ ! -s "$F_UTILIZADORES" ]; then
        local h
        h=$(printf '%s' "admin123" | sha256sum | cut -d' ' -f1)
        echo "1;admin;$h;admin;Administrador;1" >> "$F_UTILIZADORES"
    fi
}
