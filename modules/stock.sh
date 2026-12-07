#!/usr/bin/env bash
# Gestão de stock: entradas, ajustes, alertas e histórico

# Soma (ou subtrai, se negativo) uma quantidade ao stock do produto
ajustar_stock() { # produto_id delta
    local tmp; tmp=$(mktemp)
    awk -F';' -v OFS=';' -v id="$1" -v d="$2" '$1==id{$7=$7+d} {print}' "$F_PRODUTOS" > "$tmp" \
        && mv "$tmp" "$F_PRODUTOS"
}

entrada_stock() {
    cabecalho "ENTRADA DE STOCK"
    listar_produtos; echo
    local id linha qtd obs nome
    read -r -p "ID do produto: " id
    linha=$(buscar_por_id "$F_PRODUTOS" "$id")
    [ -z "$linha" ] && { msg_erro "Produto não encontrado."; pausar; return; }
    read -r -p "Quantidade recebida: " qtd
    if ! e_inteiro "$qtd" || [ "$qtd" -le 0 ]; then
        msg_erro "Quantidade inválida."; pausar; return
    fi
    read -r -p "Observações (fornecedor, fatura...): " obs
    nome=$(echo "$linha" | cut -d';' -f3)
    ajustar_stock "$id" "$qtd"
    registar_movimento "$id" "entrada" "$qtd" "$obs"
    msg_ok "+$qtd unidades de '$nome'."; pausar
}

ajuste_stock() {
    cabecalho "AJUSTE / QUEBRA DE STOCK"
    listar_produtos; echo
    local id linha qtd motivo atual nome
    read -r -p "ID do produto: " id
    linha=$(buscar_por_id "$F_PRODUTOS" "$id")
    [ -z "$linha" ] && { msg_erro "Produto não encontrado."; pausar; return; }
    atual=$(echo "$linha" | cut -d';' -f7); nome=$(echo "$linha" | cut -d';' -f3)
    read -r -p "Quantidade a retirar (stock atual: $atual): " qtd
    if ! e_inteiro "$qtd" || [ "$qtd" -le 0 ] || [ "$qtd" -gt "$atual" ]; then
        msg_erro "Quantidade inválida."; pausar; return
    fi
    read -r -p "Motivo (validade, dano, perda...): " motivo
    [ -z "$motivo" ] && { msg_erro "O motivo é obrigatório."; pausar; return; }
    ajustar_stock "$id" "-$qtd"
    registar_movimento "$id" "quebra" "$qtd" "$motivo"
    msg_ok "-$qtd unidades de '$nome' registadas."; pausar
}

alertas_stock() {
    cabecalho "PRODUTOS COM STOCK BAIXO"
    printf "${AMARELO}%-9s %-26s %7s %7s${RESET}\n" "CÓDIGO" "NOME" "STOCK" "MÍNIMO"
    linha
    local n
    n=$(awk -F';' '$9==1 && $7<=$8' "$F_PRODUTOS" | wc -l)
    if [ "$n" -eq 0 ]; then
        msg_ok "Nenhum produto abaixo do stock mínimo."
    else
        awk -F';' '$9==1 && $7<=$8 {printf "%-9s %-26s %7d %7d\n", $2,substr($3,1,26),$7,$8}' "$F_PRODUTOS"
    fi
    pausar
}

historico_movimentos() {
    cabecalho "ÚLTIMOS 20 MOVIMENTOS"
    printf "${AMARELO}%-19s %-4s %-8s %5s  %s${RESET}\n" "DATA" "PROD" "TIPO" "QTD" "OBS"
    linha
    tail -n 20 "$F_MOVIMENTOS" | awk -F';' '{printf "%-19s %-4s %-8s %5s  %s\n", $1,$2,$3,$4,$5}'
    pausar
}

menu_stock() {
    local op
    while true; do
        cabecalho "STOCK"
        echo -e "  ${AMARELO}1${RESET}) Entrada de stock"
        echo -e "  ${AMARELO}2${RESET}) Ajuste / quebra"
        echo -e "  ${AMARELO}3${RESET}) Alertas de stock baixo"
        echo -e "  ${AMARELO}4${RESET}) Histórico de movimentos"
        echo -e "  ${AMARELO}0${RESET}) Voltar"
        echo; read -r -p "Opção: " op
        case "$op" in
            1) entrada_stock ;;
            2) ajuste_stock ;;
            3) alertas_stock ;;
            4) historico_movimentos ;;
            0) return ;;
            *) msg_erro "Opção inválida."; sleep 1 ;;
        esac
    done
}
