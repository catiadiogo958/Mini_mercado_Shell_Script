#!/usr/bin/env bash
# ============================================================
#  Mini Mercado — Sistema de Gestão em Bash
#  Ponto de entrada: ./main.sh
# ============================================================

export LC_NUMERIC=C   # garante ponto decimal nos printf/awk

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Bibliotecas
source "$DIR/lib/cores.sh"
source "$DIR/lib/config.sh"
source "$DIR/lib/utils.sh"

# Módulos
source "$DIR/modules/auth.sh"
source "$DIR/modules/produtos.sh"
source "$DIR/modules/stock.sh"
source "$DIR/modules/clientes.sh"
source "$DIR/modules/vendas.sh"
source "$DIR/modules/relatorios.sh"

mostrar_opcao() { # número módulo texto
    tem_permissao "$2" && echo -e "  ${AMARELO}$1${RESET}) $3"
}

menu_principal() {
    local op
    while true; do
        cabecalho "MENU PRINCIPAL"
        mostrar_opcao 1 vendas       "Vendas"
        mostrar_opcao 2 produtos     "Produtos"
        mostrar_opcao 3 stock        "Stock"
        mostrar_opcao 4 clientes     "Clientes"
        mostrar_opcao 5 relatorios   "Relatórios"
        mostrar_opcao 6 utilizadores "Utilizadores"
        echo -e "  ${AMARELO}7${RESET}) Alterar a minha senha"
        echo -e "  ${AMARELO}0${RESET}) Terminar sessão"
        echo; read -r -p "Opção: " op

        case "$op" in
            1) tem_permissao vendas       && menu_vendas      || { msg_erro "Sem permissão."; sleep 1; } ;;
            2) tem_permissao produtos     && menu_produtos    || { msg_erro "Sem permissão."; sleep 1; } ;;
            3) tem_permissao stock        && menu_stock       || { msg_erro "Sem permissão."; sleep 1; } ;;
            4) tem_permissao clientes     && menu_clientes    || { msg_erro "Sem permissão."; sleep 1; } ;;
            5) tem_permissao relatorios   && menu_relatorios  || { msg_erro "Sem permissão."; sleep 1; } ;;
            6) tem_permissao utilizadores && menu_utilizadores || { msg_erro "Sem permissão."; sleep 1; } ;;
            7) alterar_senha ;;
            0) return ;;
            *) msg_erro "Opção inválida."; sleep 1 ;;
        esac
    done
}

main() {
    init_dados
    if login; then
        menu_principal
        echo -e "\n${VERDE}Sessão terminada. Até breve!${RESET}"
    else
        msg_erro "Demasiadas tentativas falhadas."
        exit 1
    fi
}

main
