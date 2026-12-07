#!/usr/bin/env bash
# Clientes e cartão de fidelidade

listar_clientes() { # filtro opcional
    printf "${AMARELO}%-4s %-26s %-14s %8s${RESET}\n" "ID" "NOME" "TELEFONE" "PONTOS"
    linha
    FILTRO="$1" awk -F';' '{
        f=tolower(ENVIRON["FILTRO"])
        if (f=="" || index(tolower($2),f) || index($3,f))
            printf "%-4s %-26s %-14s %8d\n", $1,substr($2,1,26),$3,$4
    }' "$F_CLIENTES"
}

adicionar_cliente() {
    cabecalho "NOVO CLIENTE"
    local nome tel
    read -r -p "Nome: " nome; nome=$(limpar_texto "$nome")
    [ -z "$nome" ] && { msg_erro "Nome vazio."; pausar; return; }
    read -r -p "Telefone: " tel; tel=$(limpar_texto "$tel")
    echo "$(proximo_id "$F_CLIENTES");$nome;$tel;0" >> "$F_CLIENTES"
    msg_ok "Cliente registado com cartão de fidelidade."; pausar
}

# Soma pontos a um cliente
adicionar_pontos() { # cliente_id pontos
    local tmp; tmp=$(mktemp)
    awk -F';' -v OFS=';' -v id="$1" -v p="$2" '$1==id{$4=$4+p} {print}' "$F_CLIENTES" > "$tmp" \
        && mv "$tmp" "$F_CLIENTES"
}

menu_clientes() {
    local op termo
    while true; do
        cabecalho "CLIENTES"
        echo -e "  ${AMARELO}1${RESET}) Listar clientes"
        echo -e "  ${AMARELO}2${RESET}) Pesquisar"
        echo -e "  ${AMARELO}3${RESET}) Novo cliente"
        echo -e "  ${AMARELO}0${RESET}) Voltar"
        echo; read -r -p "Opção: " op
        case "$op" in
            1) cabecalho "CLIENTES"; listar_clientes; pausar ;;
            2) read -r -p "Nome ou telefone: " termo
               cabecalho "RESULTADOS"; listar_clientes "$termo"; pausar ;;
            3) adicionar_cliente ;;
            0) return ;;
            *) msg_erro "Opção inválida."; sleep 1 ;;
        esac
    done
}
