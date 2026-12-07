#!/usr/bin/env bash
# Autenticação, permissões e gestão de utilizadores

USER_ID=""; USER_NOME=""; USER_PERFIL=""

login() {
    local tentativas=0 user pass h linha
    while [ "$tentativas" -lt 3 ]; do
        cabecalho "LOGIN"
        read -r -p "Utilizador: " user
        read -r -s -p "Senha: " pass; echo
        h=$(hash_senha "$pass")
        linha=$(awk -F';' -v u="$user" -v h="$h" '$2==u && $3==h && $6==1 {print; exit}' "$F_UTILIZADORES")
        if [ -n "$linha" ]; then
            USER_ID=$(echo "$linha" | cut -d';' -f1)
            USER_PERFIL=$(echo "$linha" | cut -d';' -f4)
            USER_NOME=$(echo "$linha" | cut -d';' -f5)
            return 0
        fi
        msg_erro "Credenciais inválidas."
        tentativas=$((tentativas + 1))
        sleep 1
    done
    return 1
}

# Perfis: admin | gerente | caixa | repositor
tem_permissao() {
    case "$USER_PERFIL" in
        admin)     return 0 ;;
        gerente)   [ "$1" != "utilizadores" ] ;;
        caixa)     case "$1" in vendas|clientes) return 0 ;; *) return 1 ;; esac ;;
        repositor) case "$1" in produtos|stock) return 0 ;; *) return 1 ;; esac ;;
        *)         return 1 ;;
    esac
}

pode_editar_produtos() { [ "$USER_PERFIL" = "admin" ] || [ "$USER_PERFIL" = "gerente" ]; }

# ---------- Gestão de utilizadores (só admin) ----------
listar_utilizadores() {
    printf "${AMARELO}%-4s %-15s %-12s %-22s %-6s${RESET}\n" "ID" "USERNAME" "PERFIL" "NOME" "ATIVO"
    linha
    awk -F';' '{printf "%-4s %-15s %-12s %-22s %-6s\n", $1,$2,$4,$5,($6==1?"sim":"não")}' "$F_UTILIZADORES"
}

criar_utilizador() {
    cabecalho "NOVO UTILIZADOR"
    local username nome pass perfil
    read -r -p "Username: " username
    username=$(limpar_texto "$username")
    [ -z "$username" ] && { msg_erro "Username vazio."; pausar; return; }
    if awk -F';' -v u="$username" '$2==u{f=1} END{exit !f}' "$F_UTILIZADORES"; then
        msg_erro "Esse username já existe."; pausar; return
    fi
    read -r -p "Nome completo: " nome; nome=$(limpar_texto "$nome")
    read -r -s -p "Senha: " pass; echo
    [ ${#pass} -lt 4 ] && { msg_erro "Senha demasiado curta (mínimo 4)."; pausar; return; }
    echo "Perfis: 1) admin  2) gerente  3) caixa  4) repositor"
    read -r -p "Perfil: " perfil
    case "$perfil" in
        1) perfil="admin" ;; 2) perfil="gerente" ;; 3) perfil="caixa" ;; 4) perfil="repositor" ;;
        *) msg_erro "Perfil inválido."; pausar; return ;;
    esac
    echo "$(proximo_id "$F_UTILIZADORES");$username;$(hash_senha "$pass");$perfil;$nome;1" >> "$F_UTILIZADORES"
    msg_ok "Utilizador criado."; pausar
}

alternar_utilizador() {
    cabecalho "ATIVAR / DESATIVAR UTILIZADOR"
    listar_utilizadores; echo
    local id linha ativo novo
    read -r -p "ID do utilizador: " id
    linha=$(buscar_por_id "$F_UTILIZADORES" "$id")
    [ -z "$linha" ] && { msg_erro "Não encontrado."; pausar; return; }
    [ "$id" = "$USER_ID" ] && { msg_erro "Não pode desativar a sua própria conta."; pausar; return; }
    ativo=$(echo "$linha" | cut -d';' -f6)
    [ "$ativo" = "1" ] && novo=0 || novo=1
    substituir_linha "$F_UTILIZADORES" "$id" "$(echo "$linha" | awk -F';' -v OFS=';' -v n="$novo" '{$6=n; print}')"
    msg_ok "Estado alterado."; pausar
}

alterar_senha() {
    cabecalho "ALTERAR A MINHA SENHA"
    local atual nova h linha
    read -r -s -p "Senha atual: " atual; echo
    linha=$(buscar_por_id "$F_UTILIZADORES" "$USER_ID")
    if [ "$(echo "$linha" | cut -d';' -f3)" != "$(hash_senha "$atual")" ]; then
        msg_erro "Senha atual incorreta."; pausar; return
    fi
    read -r -s -p "Nova senha: " nova; echo
    [ ${#nova} -lt 4 ] && { msg_erro "Senha demasiado curta."; pausar; return; }
    h=$(hash_senha "$nova")
    substituir_linha "$F_UTILIZADORES" "$USER_ID" "$(echo "$linha" | awk -F';' -v OFS=';' -v h="$h" '{$3=h; print}')"
    msg_ok "Senha alterada."; pausar
}

menu_utilizadores() {
    local op
    while true; do
        cabecalho "UTILIZADORES"
        echo -e "  ${AMARELO}1${RESET}) Listar"
        echo -e "  ${AMARELO}2${RESET}) Criar utilizador"
        echo -e "  ${AMARELO}3${RESET}) Ativar / desativar"
        echo -e "  ${AMARELO}0${RESET}) Voltar"
        echo; read -r -p "Opção: " op
        case "$op" in
            1) cabecalho "UTILIZADORES"; listar_utilizadores; pausar ;;
            2) criar_utilizador ;;
            3) alternar_utilizador ;;
            0) return ;;
            *) msg_erro "Opção inválida."; sleep 1 ;;
        esac
    done
}
