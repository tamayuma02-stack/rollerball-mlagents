#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
VENV_DIR="$REPO_ROOT/mlagents-env"
VENV_PYTHON="$VENV_DIR/bin/python"
MLAGENTS_LEARN="$VENV_DIR/bin/mlagents-learn"

echo "リポジトリルート: $REPO_ROOT"

if ! command -v uv >/dev/null 2>&1; then
    echo "エラー: uv が見つかりませんでした（mlagents 1.1.0 に必要な Python 3.10.12 を導入するため uv が必須です）。" >&2
    echo "以下のいずれかを実行して uv をインストールしてから、再度このスクリプトを実行してください:" >&2
    echo "  brew install uv" >&2
    echo "  または公式インストーラ: curl -LsSf https://astral.sh/uv/install.sh | sh" >&2
    exit 1
fi

if [ ! -d "$VENV_DIR" ]; then
    echo "uv を使用して Python 3.10.12 の仮想環境 mlagents-env を作成します..."
    uv venv --python 3.10.12 "$VENV_DIR"
else
    echo "既存の仮想環境が見つかったため再作成をスキップします: $VENV_DIR"
fi

if [ ! -x "$VENV_PYTHON" ]; then
    echo "エラー: 仮想環境内の Python が見つかりません: $VENV_PYTHON" >&2
    exit 1
fi

if [ ! -x "$MLAGENTS_LEARN" ]; then
    CONSTRAINT_FILE="$(mktemp)"
    trap 'rm -f "$CONSTRAINT_FILE"' EXIT
    printf 'setuptools<70\n' > "$CONSTRAINT_FILE"

    echo "uv pip で torch~=2.2.1 / setuptools<70 / mlagents==1.1.0 をインストールします..."
    uv pip install --python "$VENV_PYTHON" --build-constraint "$CONSTRAINT_FILE" \
        "torch~=2.2.1" "setuptools<70" "mlagents==1.1.0"
else
    echo "mlagents-learn は既にインストール済みのため、パッケージ導入をスキップします。"
fi

echo "動作確認のため mlagents-learn --help を実行します..."
"$MLAGENTS_LEARN" --help

echo ""
echo "セットアップが完了しました。"
echo "仮想環境を有効化するには次を実行してください:"
echo "  source mlagents-env/bin/activate"
