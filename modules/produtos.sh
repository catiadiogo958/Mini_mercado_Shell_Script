#!/usr/bin/env bash
# Gestão de produtos

# Devolve o prefixo de uma categoria pelo índice (1..N)
categoria_nome()   { local e="${CATEGORIAS[$(($1 - 1))]}"; echo "${e%%:*}"; }
categoria_prefixo() { local e="${CATEGORIAS[$(($1 - 1))]}"; echo "${e##*:}"; }

# Gera código automático: prefixo + sequência de 4 dígitos (ex.: BEB0003)
gerar_codigo() {
    local pref="$1" n
    n=$(awk -F';' -v p="$pref" 'index($2,p)==1{v=substr($2,length(p)+1)+0; if(v>m)m=v} END{print m+1}' "$F_PRODUTOS")
    printf '%s%04d' "$pref" "$n"
}

buscar_produto_codigo() { awk -F';' -v c="$1" '$2==c && $9==1{print; exit}' "$F_PRODUTOS"; }

listar_produtos() { # filtro opcional (texto no nome/código)
    local filtro="$1"
    printf "${AMARELO}%-4s %-9s %-24s %-11s %10s %7s${RESET}\n" "ID" "CÓDIGO" "NOME" "CATEGORIA" "PREÇO($MOEDA)" "STOCK"
    linha
    FILTRO="$filtro" awk -F';' '
        $9==1 {
            f=tolower(ENVIRON["FILTRO"])
            if (f=="" || index(tolower($3),f) || index(tolower($2),f))
                printf "%-4s %-9s %-24s %-11s %10.2f %7d\n", $1,$2,substr($3,1,24),$4,$6,$7
        }' "$F_PRODUTOS"
}

adicionar_produto() {
    cabecalho "NOVO PRODUTO"
    local nome i op cat pref custo venda smin codigo id
    read -r -p "Nome: " nome; nome=$(limpar_texto "$nome")
    [ -z "$nome" ] && { msg_erro "Nome vazio."; pausar; return; }

    echo; echo "Categorias:"
    for i in "${!CATEGORIAS[@]}"; do
        echo -e "  ${AMARELO}$((i + 1))${RESET}) $(categoria_nome $((i + 1)))"
    done
    read -r -p "Categoria: " op
    if ! e_inteiro "$op" || [ "$op" -lt 1 ] || [ "$op" -gt "${#CATEGORIAS[@]}" ]; then
        msg_erro "Categoria inválida."; pausar; return
    fi
    cat=$(categoria_nome "$op"); pref=$(categoria_prefixo "$op")

    read -r -p "Preço de custo ($MOEDA): " custo; custo=$(normalizar_decimal "$custo")
    read -r -p "Preço de venda ($MOEDA): " venda; venda=$(normalizar_decimal "$venda")
    if ! e_decimal "$custo" || ! e_decimal "$venda"; then
        msg_erro "Preços inválidos."; pausar; return
    fi
    if ! maior_ou_igual "$venda" "$custo"; then
        msg_aviso "O preço de venda é inferior ao custo!"
        confirmar "Continuar mesmo assim?" || return
    fi
    read -r -p "Stock mínimo (alerta) [5]: " smin; smin=${smin:-5}
    e_inteiro "$smin" || { msg_erro "Stock mínimo inválido."; pausar; return; }

    codigo=$(gerar_codigo "$pref")
    id=$(proximo_id "$F_PRODUTOS")
    echo "$id;$codigo;$nome;$cat;$custo;$venda;0;$smin;1" >> "$F_PRODUTOS"
    msg_ok "Produto criado: $codigo ($nome). Stock inicial 0 — registe uma entrada em Stock."
    pausar
}

editar_preco() {
    cabecalho "ALTERAR PREÇO"
    listar_produtos; echo
    local id linha novo
    read -r -p "ID do produto: " id
    linha=$(buscar_por_id "$F_PRODUTOS" "$id")
    [ -z "$linha" ] && { msg_erro "Produto não encontrado."; pausar; return; }
    read -r -p "Novo preço de venda ($MOEDA): " novo; novo=$(normalizar_decimal "$novo")
    e_decimal "$novo" || { msg_erro "Valor inválido."; pausar; return; }
    substituir_linha "$F_PRODUTOS" "$id" "$(echo "$linha" | awk -F';' -v OFS=';' -v p="$novo" '{$6=p; print}')"
    msg_ok "Preço atualizado."; pausar
}

desativar_produto() {
    cabecalho "REMOVER PRODUTO"
    listar_produtos; echo
    local id linha
    read -r -p "ID do produto: " id
    linha=$(buscar_por_id "$F_PRODUTOS" "$id")
    [ -z "$linha" ] && { msg_erro "Produto não encontrado."; pausar; return; }
    confirmar "Remover este produto do catálogo?" || return
    substituir_linha "$F_PRODUTOS" "$id" "$(echo "$linha" | awk -F';' -v OFS=';' '{$9=0; print}')"
    msg_ok "Produto removido (o histórico de vendas é preservado)."; pausar
}

menu_produtos() {
    local op termo
    while true; do
        cabecalho "PRODUTOS"
        echo -e "  ${AMARELO}1${RESET}) Listar produtos"
        echo -e "  ${AMARELO}2${RESET}) Pesquisar"
        if pode_editar_produtos; then
            echo -e "  ${AMARELO}3${RESET}) Adicionar produto"
            echo -e "  ${AMARELO}4${RESET}) Alterar preço"
            echo -e "  ${AMARELO}5${RESET}) Remover produto"
        fi
        echo -e "  ${AMARELO}0${RESET}) Voltar"
        echo; read -r -p "Opção: " op
        case "$op" in
            1) cabecalho "PRODUTOS"; listar_produtos; pausar ;;
            2) read -r -p "Pesquisar por nome ou código: " termo
               cabecalho "RESULTADOS"; listar_produtos "$termo"; pausar ;;
            3) pode_editar_produtos && adicionar_produto || { msg_erro "Sem permissão."; sleep 1; } ;;
            4) pode_editar_produtos && editar_preco || { msg_erro "Sem permissão."; sleep 1; } ;;
            5) pode_editar_produtos && desativar_produto || { msg_erro "Sem permissão."; sleep 1; } ;;
            0) return ;;
            *) msg_erro "Opção inválida."; sleep 1 ;;
        esac
    done
}
