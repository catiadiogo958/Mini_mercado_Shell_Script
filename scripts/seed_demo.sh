#!/usr/bin/env bash
# Carrega dados de exemplo (produtos, clientes e stock inicial) para testar o sistema.
# Uso: ./scripts/seed_demo.sh

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$DIR/lib/config.sh"

init_dados

if [ -s "$F_PRODUTOS" ]; then
    echo "Já existem produtos em $F_PRODUTOS. Apague a pasta data/ para recomeçar."
    exit 1
fi

# id;codigo;nome;categoria;custo;venda;stock;stock_min;ativo
cat > "$F_PRODUTOS" <<'EOF'
1;ALI0001;Arroz 1kg;Alimentação;600.00;850.00;50;10;1
2;ALI0002;Feijão 1kg;Alimentação;700.00;1000.00;40;10;1
3;ALI0003;Óleo de cozinha 1L;Alimentação;1200.00;1600.00;30;8;1
4;BEB0001;Água 1.5L;Bebidas;150.00;250.00;100;20;1
5;BEB0002;Sumo de laranja 1L;Bebidas;500.00;750.00;3;10;1
6;HIG0001;Sabonete;Higiene;120.00;200.00;60;15;1
7;LIM0001;Detergente 500ml;Limpeza;450.00;650.00;25;5;1
8;PAD0001;Pão (unidade);Padaria;40.00;70.00;80;20;1
EOF

cat > "$F_CLIENTES" <<'EOF'
1;Maria Santos;923000001;0
2;João Pereira;923000002;0
EOF

echo "Dados de exemplo carregados."
echo "Nota: o produto 'Sumo de laranja 1L' começa abaixo do stock mínimo, para testar os alertas."
