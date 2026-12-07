#!/usr/bin/env bash
# Funções utilitárias: interface, validação e acesso aos ficheiros CSV

limpar_ecra() { [ -t 1 ] && clear; }

cabecalho() {
    limpar_ecra
    echo -e "${CIANO}╔══════════════════════════════════════════════════════╗${RESET}"
    printf "${CIANO}║${RESET} ${AMARELO}%-52s${RESET} ${CIANO}║${RESET}\n" "$1"
    if [ -n "$USER_NOME" ]; then
        printf "${CIANO}║${RESET} ${BRANCO}%-52s${RESET} ${CIANO}║${RESET}\n" "Utilizador: $USER_NOME ($USER_PERFIL)"
    fi
    echo -e "${CIANO}╚══════════════════════════════════════════════════════╝${RESET}"
    echo
}

linha() { echo -e "${CIANO}────────────────────────────────────────────────────────${RESET}"; }

msg_ok()    { echo -e "${VERDE}✔ $1${RESET}"; }
msg_erro()  { echo -e "${VERMELHO}✘ $1${RESET}"; }
msg_aviso() { echo -e "${AMARELO}! $1${RESET}"; }

pausar() { echo; read -r -p "Prima ENTER para continuar..." _; }

# Pergunta sim/não. Devolve 0 para sim.
confirmar() {
    local r
    read -r -p "$1 (s/N): " r
    [ "$r" = "s" ] || [ "$r" = "S" ]
}

# ---------- Validação ----------
e_inteiro() { [[ "$1" =~ ^[0-9]+$ ]]; }
e_decimal() { [[ "$1" =~ ^[0-9]+([.][0-9]+)?$ ]]; }

# Aceita vírgula como separador decimal
normalizar_decimal() { echo "${1//,/.}"; }

# O CSV usa ';' como separador, por isso removemos ';' do texto do utilizador
limpar_texto() { echo "${1//;/,}"; }

# ---------- Segurança ----------
hash_senha() { printf '%s' "$1" | sha256sum | cut -d' ' -f1; }

# ---------- Data ----------
data_hora() { date '+%Y-%m-%d %H:%M:%S'; }
data_hoje() { date '+%Y-%m-%d'; }

# ---------- Cálculos (awk, para evitar depender do bc) ----------
multiplicar() { awk -v a="$1" -v b="$2" 'BEGIN{printf "%.2f", a*b}'; }
somar()       { awk -v a="$1" -v b="$2" 'BEGIN{printf "%.2f", a+b}'; }
subtrair()    { awk -v a="$1" -v b="$2" 'BEGIN{printf "%.2f", a-b}'; }
maior_ou_igual() { awk -v a="$1" -v b="$2" 'BEGIN{exit !(a>=b)}'; }

# ---------- CSV ----------
# Próximo ID (máximo da 1ª coluna + 1)
proximo_id() {
    awk -F';' 'BEGIN{m=0} $1+0>m{m=$1+0} END{print m+1}' "$1"
}

# Substitui a linha cujo ID (coluna 1) é igual a $2 por $3
substituir_linha() {
    local ficheiro="$1" id="$2" nova="$3" tmp
    tmp=$(mktemp)
    NOVA="$nova" awk -F';' -v id="$id" '$1==id{print ENVIRON["NOVA"]; next} {print}' "$ficheiro" > "$tmp" \
        && mv "$tmp" "$ficheiro"
}

# Devolve a linha completa com o ID dado
buscar_por_id() { awk -F';' -v id="$2" '$1==id{print; exit}' "$1"; }

# Regista um movimento de stock
registar_movimento() { # produto_id tipo qtd obs
    echo "$(data_hora);$1;$2;$3;$(limpar_texto "$4");${USER_NOME:-sistema}" >> "$F_MOVIMENTOS"
}
