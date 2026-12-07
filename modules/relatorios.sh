#!/usr/bin/env bash
# Relatórios de gestão

relatorio_vendas_hoje() {
    cabecalho "VENDAS DE HOJE ($(data_hoje))"
    awk -F';' -v hoje="$(data_hoje)" '
        index($2,hoje)==1 { n++; t+=$5; pag[$6]+=$5 }
        END {
            printf "Número de vendas : %d\n", n
            printf "Total faturado   : %.2f\n", t
            printf "Ticket médio     : %.2f\n", (n>0 ? t/n : 0)
            print ""
            for (p in pag) printf "  %-14s %12.2f\n", p, pag[p]
        }' "$F_VENDAS"
    pausar
}

relatorio_vendas_por_dia() {
    cabecalho "VENDAS POR DIA"
    printf "${AMARELO}%-12s %8s %14s${RESET}\n" "DIA" "VENDAS" "TOTAL"
    linha
    awk -F';' '{d=substr($2,1,10); n[d]++; t[d]+=$5} END{for(d in n) printf "%-12s %8d %14.2f\n", d,n[d],t[d]}' "$F_VENDAS" | sort -r | head -n 15
    pausar
}

relatorio_top_produtos() {
    cabecalho "PRODUTOS MAIS VENDIDOS"
    printf "${AMARELO}%-26s %8s %14s${RESET}\n" "PRODUTO" "UNIDADES" "RECEITA"
    linha
    awk -F';' '{q[$3]+=$4; r[$3]+=$6} END{for(p in q) printf "%s;%d;%.2f\n", p,q[p],r[p]}' "$F_ITENS" \
        | sort -t';' -k2,2nr | head -n 10 \
        | awk -F';' '{printf "%-26s %8d %14.2f\n", substr($1,1,26),$2,$3}'
    pausar
}

relatorio_inventario() {
    cabecalho "VALOR DO INVENTÁRIO"
    awk -F';' '$9==1 {u+=$7; c+=$7*$5; v+=$7*$6}
        END {
            printf "Unidades em stock      : %d\n", u
            printf "Valor ao custo         : %.2f\n", c
            printf "Valor a preço de venda : %.2f\n", v
            printf "Lucro potencial        : %.2f\n", v-c
        }' "$F_PRODUTOS"
    pausar
}

relatorio_lucro() {
    cabecalho "LUCRO ESTIMADO (histórico completo)"
    # custo atual de cada produto aplicado às quantidades vendidas
    awk -F';' 'NR==FNR{custo[$1]=$5; next} {rec+=$6; cst+=$4*custo[$2]}
        END {
            printf "Receita total : %.2f\n", rec
            printf "Custo estimado: %.2f\n", cst
            printf "Lucro bruto   : %.2f\n", rec-cst
        }' "$F_PRODUTOS" "$F_ITENS"
    echo
    msg_aviso "Estimativa: usa o preço de custo atual dos produtos."
    pausar
}

menu_relatorios() {
    local op
    while true; do
        cabecalho "RELATÓRIOS"
        echo -e "  ${AMARELO}1${RESET}) Vendas de hoje"
        echo -e "  ${AMARELO}2${RESET}) Vendas por dia"
        echo -e "  ${AMARELO}3${RESET}) Produtos mais vendidos"
        echo -e "  ${AMARELO}4${RESET}) Valor do inventário"
        echo -e "  ${AMARELO}5${RESET}) Lucro estimado"
        echo -e "  ${AMARELO}0${RESET}) Voltar"
        echo; read -r -p "Opção: " op
        case "$op" in
            1) relatorio_vendas_hoje ;;
            2) relatorio_vendas_por_dia ;;
            3) relatorio_top_produtos ;;
            4) relatorio_inventario ;;
            5) relatorio_lucro ;;
            0) return ;;
            *) msg_erro "Opção inválida."; sleep 1 ;;
        esac
    done
}
