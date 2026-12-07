#!/usr/bin/env bash
# Ponto de venda: carrinho, pagamento, recibo e baixa de stock

# Carrinho (ficheiro temporário): produto_id;nome;qtd;preco;subtotal

mostrar_carrinho() {
    local carrinho="$1"
    printf "${AMARELO}%-24s %5s %10s %11s${RESET}\n" "PRODUTO" "QTD" "PREÇO" "SUBTOTAL"
    linha
    if [ -s "$carrinho" ]; then
        awk -F';' '{printf "%-24s %5d %10.2f %11.2f\n", substr($2,1,24),$3,$4,$5}' "$carrinho"
        linha
        printf "${BRANCO}%-41s %11.2f %s${RESET}\n" "TOTAL" "$(total_carrinho "$carrinho")" "$MOEDA"
    else
        echo "  (carrinho vazio)"
    fi
    echo
}

total_carrinho() { awk -F';' '{s+=$5} END{printf "%.2f", s}' "$1"; }

# Quantidade do produto já no carrinho
qtd_no_carrinho() { awk -F';' -v id="$2" '$1==id{s+=$3} END{print s+0}' "$1"; }

imprimir_recibo() { # venda_id
    local vid="$1" v data op cli total pag nome_cli="Cliente balcão"
    v=$(buscar_por_id "$F_VENDAS" "$vid")
    IFS=';' read -r _ data op cli total pag <<< "$v"
    if [ -n "$cli" ] && [ "$cli" != "0" ]; then
        nome_cli=$(buscar_por_id "$F_CLIENTES" "$cli" | cut -d';' -f2)
    fi
    echo
    echo -e "${CIANO}┌──────────────────────────────────────────────────────┐${RESET}"
    printf "${CIANO}│${RESET} %-52s ${CIANO}│${RESET}\n" "MINI MERCADO — RECIBO Nº $(printf '%06d' "$vid")"
    printf "${CIANO}│${RESET} %-52s ${CIANO}│${RESET}\n" "$data  |  Operador: $op"
    printf "${CIANO}│${RESET} %-52s ${CIANO}│${RESET}\n" "Cliente: $nome_cli"
    echo -e "${CIANO}├──────────────────────────────────────────────────────┤${RESET}"
    awk -F';' -v id="$vid" -v c="${CIANO}" -v r="${RESET}" '$1==id{
        printf "%s│%s %-24s %4d x %9.2f %10.2f %s│%s\n", c,r,substr($3,1,24),$4,$5,$6,c,r}' "$F_ITENS"
    echo -e "${CIANO}├──────────────────────────────────────────────────────┤${RESET}"
    printf "${CIANO}│${RESET} ${BRANCO}%-52s${RESET} ${CIANO}│${RESET}\n" "TOTAL: $total $MOEDA   Pagamento: $pag"
    echo -e "${CIANO}└──────────────────────────────────────────────────────┘${RESET}"
}

nova_venda() {
    local carrinho cod linha_prod qtd ja
    carrinho=$(mktemp)

    while true; do
        cabecalho "NOVA VENDA"
        mostrar_carrinho "$carrinho"
        echo "Código do produto  |  ENTER = finalizar  |  0 = cancelar  |  ? = pesquisar"
        read -r -p "> " cod

        [ -z "$cod" ] && break
        if [ "$cod" = "0" ]; then
            rm -f "$carrinho"; msg_aviso "Venda cancelada."; pausar; return
        fi
        if [ "$cod" = "?" ]; then
            read -r -p "Pesquisar: " cod
            listar_produtos "$cod"; pausar; continue
        fi

        cod=$(echo "$cod" | tr 'a-z' 'A-Z')
        linha_prod=$(buscar_produto_codigo "$cod")
        if [ -z "$linha_prod" ]; then
            msg_erro "Produto '$cod' não encontrado."; sleep 1; continue
        fi

        local pid pcod pnome pcat pcusto pvenda pstock pmin pativo
        IFS=';' read -r pid pcod pnome pcat pcusto pvenda pstock pmin pativo <<< "$linha_prod"

        read -r -p "Quantidade de '$pnome' [1]: " qtd; qtd=${qtd:-1}
        if ! e_inteiro "$qtd" || [ "$qtd" -le 0 ]; then
            msg_erro "Quantidade inválida."; sleep 1; continue
        fi
        ja=$(qtd_no_carrinho "$carrinho" "$pid")
        if [ $((qtd + ja)) -gt "$pstock" ]; then
            msg_erro "Stock insuficiente (disponível: $pstock, já no carrinho: $ja)."; sleep 2; continue
        fi
        echo "$pid;$pnome;$qtd;$pvenda;$(multiplicar "$qtd" "$pvenda")" >> "$carrinho"
    done

    if [ ! -s "$carrinho" ]; then
        rm -f "$carrinho"; msg_aviso "Carrinho vazio. Venda não registada."; pausar; return
    fi

    # ----- Cliente (opcional) -----
    local total cli_id="" cli_linha
    total=$(total_carrinho "$carrinho")
    cabecalho "FINALIZAR VENDA"
    mostrar_carrinho "$carrinho"
    read -r -p "ID do cliente com cartão (ENTER = sem cliente): " cli_id
    if [ -n "$cli_id" ]; then
        cli_linha=$(buscar_por_id "$F_CLIENTES" "$cli_id")
        if [ -z "$cli_linha" ]; then
            msg_aviso "Cliente não encontrado — venda sem cartão."; cli_id=""
        else
            msg_ok "Cliente: $(echo "$cli_linha" | cut -d';' -f2)"
        fi
    fi

    # ----- Pagamento -----
    local pag recebido troco="0.00"
    echo; echo "Pagamento: 1) Dinheiro  2) Multicaixa  3) Transferência"
    read -r -p "Método: " pag
    case "$pag" in
        1) pag="dinheiro"
           while true; do
               read -r -p "Valor recebido ($MOEDA): " recebido; recebido=$(normalizar_decimal "$recebido")
               if e_decimal "$recebido" && maior_ou_igual "$recebido" "$total"; then
                   troco=$(subtrair "$recebido" "$total"); break
               fi
               msg_erro "Valor insuficiente ou inválido. (0 para cancelar)"
               [ "$recebido" = "0" ] && { rm -f "$carrinho"; msg_aviso "Venda cancelada."; pausar; return; }
           done ;;
        2) pag="multicaixa" ;;
        3) pag="transferencia" ;;
        *) rm -f "$carrinho"; msg_erro "Método inválido. Venda cancelada."; pausar; return ;;
    esac

    # ----- Gravar -----
    local vid; vid=$(proximo_id "$F_VENDAS")
    echo "$vid;$(data_hora);$USER_NOME;${cli_id:-0};$total;$pag" >> "$F_VENDAS"

    local pid nome q preco sub
    while IFS=';' read -r pid nome q preco sub; do
        echo "$vid;$pid;$nome;$q;$preco;$sub" >> "$F_ITENS"
        ajustar_stock "$pid" "-$q"
        registar_movimento "$pid" "saida" "$q" "venda #$vid"
    done < "$carrinho"
    rm -f "$carrinho"

    if [ -n "$cli_id" ]; then
        local pts; pts=$(awk -v t="$total" -v k="$PONTOS_POR_KZ" 'BEGIN{printf "%d", t/k}')
        adicionar_pontos "$cli_id" "$pts"
        [ "$pts" -gt 0 ] && msg_ok "Cliente ganhou $pts ponto(s)."
    fi

    imprimir_recibo "$vid"
    [ "$pag" = "dinheiro" ] && echo -e "${AMARELO}Troco: $troco $MOEDA${RESET}"
    pausar
}

historico_vendas() {
    cabecalho "ÚLTIMAS 15 VENDAS"
    printf "${AMARELO}%-5s %-19s %-14s %11s %-12s${RESET}\n" "Nº" "DATA" "OPERADOR" "TOTAL" "PAGAMENTO"
    linha
    tail -n 15 "$F_VENDAS" | awk -F';' '{printf "%-5s %-19s %-14s %11.2f %-12s\n", $1,$2,substr($3,1,14),$5,$6}'
    pausar
}

reimprimir_recibo() {
    cabecalho "REIMPRIMIR RECIBO"
    local id
    read -r -p "Nº da venda: " id
    if [ -z "$(buscar_por_id "$F_VENDAS" "$id")" ]; then
        msg_erro "Venda não encontrada."; pausar; return
    fi
    imprimir_recibo "$id"; pausar
}

menu_vendas() {
    local op
    while true; do
        cabecalho "VENDAS"
        echo -e "  ${AMARELO}1${RESET}) Nova venda"
        echo -e "  ${AMARELO}2${RESET}) Histórico de vendas"
        echo -e "  ${AMARELO}3${RESET}) Reimprimir recibo"
        echo -e "  ${AMARELO}0${RESET}) Voltar"
        echo; read -r -p "Opção: " op
        case "$op" in
            1) nova_venda ;;
            2) historico_vendas ;;
            3) reimprimir_recibo ;;
            0) return ;;
            *) msg_erro "Opção inválida."; sleep 1 ;;
        esac
    done
}
