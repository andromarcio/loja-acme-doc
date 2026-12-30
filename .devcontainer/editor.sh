#!/usr/bin/env bash
# Traz o editor (repositório do engine, ao lado deste), inicia em segundo plano e mostra o endereço. Pode rodar quantas vezes quiser.
set -euo pipefail
instancia="$(cd "$(dirname "$0")/.." && pwd)"
engine="${ENGINE_DIR:-$(dirname "$instancia")/docqui-caixa-engine}"
origem="${ENGINE_ORIGEM:-https://github.com/andromarcio/docqui-caixa-engine}"
ramo="${ENGINE_RAMO:-claude/exciting-albattani-soqfk0}"   # onde o editor está enquanto é proposta; muda quando ele entrar no engine
porta="${PORTA:-8787}"; log="${TMPDIR:-/tmp}/editor-docqui-$porta.log"
responde() { curl -fs -o /dev/null "http://127.0.0.1:$porta/api/tree"; }
if ! responde; then
  if [ -d "$engine/.git" ]; then git -C "$engine" pull -q --ff-only || echo "Não deu para atualizar o editor; sigo com a versão já baixada."
  elif ! git clone -q --depth 1 --branch "$ramo" "$origem" "$engine"; then
    echo "Não deu para baixar o editor. Ele fica num repositório privado: ao criar o Codespace, é preciso autorizar o acesso ao docqui-caixa-engine."; exit 1
  fi
  git -C "$instancia" fetch -q origin "+refs/heads/main:refs/remotes/origin/main" || true   # o editor compara a branch com a main
  setsid nohup node "$engine/docs/propostas/editor/server.mjs" "$instancia" "$porta" > "$log" 2>&1 < /dev/null &
  for _ in $(seq 1 30); do if responde; then break; fi; sleep 1; done
fi
if ! responde; then echo "O editor não iniciou. Registro em $log:"; cat "$log"; exit 1; fi
if [ -n "${CODESPACE_NAME:-}" ]; then url="https://$CODESPACE_NAME-$porta.${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN:-app.github.dev}"; else url="http://localhost:$porta"; fi
printf '\n  Editor Docqui pronto. Abra (Ctrl ou Cmd + clique):\n\n  %s\n\n' "$url"
