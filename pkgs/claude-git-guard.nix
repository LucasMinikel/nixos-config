{ writeShellApplication, jq, gnugrep }:

# Hook PreToolUse do Bash que bloqueia comandos git que apagam trabalho ou
# reescrevem histórico. Com o modo auto e threads rodando sem acompanhamento,
# é a última barreira; o bloqueio vale até em bypassPermissions.
# Custa 0 token: só escreve algo quando bloqueia.

writeShellApplication {
  name = "claude-git-guard";
  runtimeInputs = [ jq gnugrep ];
  text = ''
    cmd="$(jq -r '.tool_input.command // empty' 2>/dev/null)" || exit 0
    [ -n "$cmd" ] || exit 0

    # Início de um comando git (também depois de ; && || | e dentro de $( )),
    # com opções globais como -C <dir> antes do subcomando.
    git='(^|[;&|(`]|\$\()[[:space:]]*(sudo[[:space:]]+)?git([[:space:]]+(-[Cc][[:space:]]+[^[:space:]]+|--[^[:space:]]+))*[[:space:]]+'
    args='([[:space:]][^;&|]*)?[[:space:]]'

    check() {
      if printf '%s\n' "$cmd" | grep -qE "$git$1"; then
        printf 'Bloqueado pelo claude-git-guard: %s. Não tente contornar; se for mesmo necessário, explique o motivo e peça ao usuário para rodar o comando.\n' "$2" >&2
        exit 2
      fi
    }

    check "push$args(-f|--force)([[:space:]]|$)" 'push --force reescreve o histórico remoto (--force-with-lease é aceito)'
    check "reset$args--hard" 'reset --hard descarta mudanças não commitadas'
    check "clean$args-[a-zA-Z]*f" 'clean -f apaga arquivos não rastreados'
    check "branch$args-D([[:space:]]|$)" 'branch -D apaga a branch mesmo sem merge'

    exit 0
  '';
}
