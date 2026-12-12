#!/usr/bin/env bash
# handoff-kit の自己テスト。使い方: ./test.sh
set -u
K="$(cd "$(dirname "$0")" && pwd)/handoff"; T=$(mktemp -d); fail=0
ok() { if eval "$2"; then echo "PASS $1"; else echo "FAIL $1"; fail=1; fi; }

# git ありPJ
G="$T/g"; mkdir "$G"; git -C "$G" init -q; echo a > "$G/a"; git -C "$G" add a; git -C "$G" -c user.email=t@t -c user.name=t commit -qm first
echo "# 既存" > "$G/CLAUDE.md"
"$K" init -y "$G" >/dev/null
ok "init: 4ファイル+フックができる" '[ -f $G/HANDOFF.md ] && [ -f $G/AGENTS.md ] && [ -f $G/GEMINI.md ] && [ -f $G/.claude/settings.local.json ]'
ok "init: 既存 CLAUDE.md を消さず追記" 'grep -q "# 既存" $G/CLAUDE.md && grep -q "@AGENTS.md" $G/CLAUDE.md'
ok "update: 自動欄に git 情報" 'grep -q "first" $G/HANDOFF.md'
before=$(md5 -q "$G/AGENTS.md"); "$K" init -y "$G" >/dev/null
ok "init: 2回目は冪等" '[ "$before" = "$(md5 -q $G/AGENTS.md)" ] && [ "$(grep -c "@AGENTS.md" $G/CLAUDE.md)" = 1 ] && [ "$(jq ".hooks.Stop|length" $G/.claude/settings.local.json)" = 1 ]'
echo "手書きメモ" >> "$G/HANDOFF.md"; echo b > "$G/b"; "$K" update "$G"
ok "update: 手書き部分を保持し変更を反映" 'grep -q "手書きメモ" $G/HANDOFF.md && grep -q "?? b" $G/HANDOFF.md'

# git管理外の作業が自動欄に出る
printf 'legacy/\n' > "$G/.gitignore"; mkdir "$G/legacy"; echo x > "$G/legacy/作業メモ.md"; "$K" update "$G"
ok "git管理外: 直近の更新が日本語名のまま出る" 'grep -q "legacy/作業メモ.md" $G/HANDOFF.md'

# 秘密情報の拒否（ダミー値）
cp "$G/HANDOFF.md" "$T/snap"; echo "api_key: abcdEFGH1234567890zz" >> "$G/HANDOFF.md"
"$K" update "$G" 2>/dev/null; rc=$?
ok "秘密情報: 検出して中止(終了コード2)" '[ $rc = 2 ]'
echo "ghp_$(printf 'A%.0s' {1..36})" > "$T/x"; sed -i '' '$d' "$G/HANDOFF.md"; cat "$T/x" >> "$G/HANDOFF.md"
"$K" update "$G" 2>/dev/null; ok "秘密情報: GitHubトークン形式も検出" '[ $? = 2 ]'
sed -i '' '$d' "$G/HANDOFF.md"; "$K" update "$G"; ok "秘密情報: 消せば再び通る" '[ $? = 0 ]'

# git なしPJ
N="$T/n"; mkdir "$N"; "$K" init -y "$N" >/dev/null
ok "git なし: 動く・git init しない" '[ -f $N/HANDOFF.md ] && [ ! -d $N/.git ] && grep -q "git なし" $N/HANDOFF.md'

# prompt
ok "prompt: 貼り付け文が出る" '"$K" prompt "$G" | grep -q "HANDOFF.md"'
rm -rf "$T"; [ $fail = 0 ] && echo "ALL PASS" || { echo "FAILED"; exit 1; }
