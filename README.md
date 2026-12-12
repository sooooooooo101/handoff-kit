# handoff-kit

AIの利用制限が来ても、**別のAIがプロジェクトの方針とタスクを読んで作業を続けられる**ようにする、依存なしの bash スクリプトです。

*English: a dependency-free bash tool that keeps a `HANDOFF.md` in your repo so another AI coding agent (Codex, Claude Code, Gemini/Antigravity, ...) can pick up where the previous one stopped, e.g. after a usage limit. The generated files are in Japanese; edit `templates/` to translate.*

## 仕組み

- プロジェクトに **`HANDOFF.md`**（現在の方針・今のタスク・進捗・決定ログ・次の一手・ハマりどころ・コマンド・AI交代ログ）を置く。
- **`AGENTS.md`** に「引き継ぎを受けたAIの手順」を書く。`CLAUDE.md` と `GEMINI.md` は `@AGENTS.md` の1行で参照する。
- `HANDOFF.md` の「自動更新欄」を、`handoff update` が git の状態（ブランチ・未コミットの変更・直近コミット・リモートとの差・git管理外で最近更新したファイル）で書き換える。Claude Code の Stop フックで自動実行できる。
- 制限に当たった後はAIに何も書かせられないので、**常に最新に保つ**前提の設計。

引き継ぎを受けたAIは、次の順で動く: `HANDOFF.md` を読む → `git` と照合（食い違えば git が正）→ 食い違いをユーザーに報告 → 方針・仕様の変更は確認を取る → 作業後に `HANDOFF.md` を更新。

## 必要なもの

`bash`、`git`、`jq`、`awk`（`python3` は不要）。macOS / Linux で動作を想定（`test.sh` は macOS の `md5 -q` と `sed -i ''` を使うため、Linux では調整が要る）。公開リポジトリの警告には `gh`（任意）を使う。

## 導入

```bash
git clone https://github.com/sooooooooo101/handoff-kit.git ~/handoff-kit
cd /path/to/your/project
~/handoff-kit/handoff init        # 作る内容を表示し、確認してから書き込む（-y で確認を省略）
```

`init` が行うこと（既存ファイルは上書きしない）:

| ファイル | 内容 |
|---|---|
| `HANDOFF.md` | テンプレートから新規作成。1〜7を実際の内容で埋める |
| `AGENTS.md` | 引き継ぎルールを新規作成、または末尾に追記 |
| `CLAUDE.md` / `GEMINI.md` | `@AGENTS.md` の1行を作成、または追記 |
| `.claude/settings.local.json` | Stop フックを追加（個人用の設定。コミットしない。絶対パスを含むため） |

## コマンド

```bash
handoff init [-y] [dir]   # 導入
handoff update [dir]      # 自動更新欄を書き換える（秘密情報を検出したら中止）
handoff prompt [dir]      # 別のAIに貼る「引き継いで」の一文を出す
```

AIがフォルダを自動で読むとは限りません。読まないアプリでは `handoff prompt` の出力を最初に貼ってください。

## 安全面

- `HANDOFF.md` は git にコミットする前提です。**キー・トークン・パスワードは書かない**でください。`update` は代表的な形式（`sk-…`、`AKIA…`、`ghp_…`、`xox…`、秘密鍵、JWT、`api_key: …` など）を検出すると、行番号だけ表示して中止します（値は表示しません）。網羅的な検査ではないので、`gitleaks` などとの併用を勧めます。
- 公開リポジトリでは `HANDOFF.md` も公開されます。`init` は `gh` があれば警告を出します。
- `git init` は勝手にしません。git なしのプロジェクトでは、自動欄は時刻だけになります。

## テスト

```bash
./test.sh
```

## ライセンス

MIT
