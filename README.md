# RollerBall（Unity 6.3 LTS / ML-Agents 4.0.0 対応版）

書籍『Unity ML-Agents』（第2章「はじめての学習環境の作成」）の **RollerBall** を、2026年時点の安定構成（Unity 6.3 LTS + `com.unity.ml-agents` 4.0.0 + Python 3.10 + `mlagents` 1.1.0）で動かせるように構成した配布用リポジトリです。

ブラウザで開ける Windows 向けコピペ手順ページも同梱しています（[docs/index.html](docs/index.html)）。

## 目的

- 書籍第2章の RollerBall 環境（ボールがターゲットに向かって転がる強化学習）を、最新の開発環境で迷わず再現できるようにする
- Unity シーンの手動構築を自動化するエディタメニュー（`RollerBall/シーンを自動生成`）を提供する
- Windows / Mac それぞれの Python 仮想環境セットアップスクリプトを提供する

## 動作確認済み環境と検証状況

| 項目 | 採用バージョン | 検証状況 |
|---|---|---|
| Unity | Unity 6.3 LTS (`6000.3.30f1`) | **未検証**（API・手順は公式ドキュメントに基づき設計） |
| ML-Agents (Unity) | `com.unity.ml-agents` `4.0.0` | **未検証**（公式 API 仕様に基づき実装） |
| Python | Python `3.10`（Windows: `3.10.11` / Mac: `3.10.12`） | **Mac (M1) のみ実測済み** |
| ML-Agents (Python) | `mlagents==1.1.0` | **Mac (M1) のみ実測済み**（`mlagents-learn --help` 確認） |
| PyTorch / ビルド依存 | `torch~=2.2.1` / `setuptools<70` | **Mac (M1) のみ実測済み** |
| Windows 手順・スクリプト | PowerShell 構築・実機学習/推論 | **Windows 実機では未検証** |

> **注記**: Mac（Apple Silicon M1）での Python 側環境構築と `mlagents-learn --help` の起動確認のみ実測済みです。Windows 実機でのセットアップ、および Unity 6.3 LTS 実機上での学習・推論は未検証です。

## セットアップと実行手順

### 1. Python 環境の構築

リポジトリを取得し、リポジトリ直下に仮想環境 `mlagents-env` を作成します（Windows で `git` が未導入の場合は事前に `winget install -e --id Git.Git` を実行し、**Git を入れたら PowerShell を開き直してから**次へ進んでください）。

```powershell
git clone https://github.com/tamayuma02-stack/rollerball-mlagents.git
cd rollerball-mlagents
```

GitHub から ZIP で入手した場合、展開フォルダ名は `rollerball-mlagents-main` になるため、そのフォルダへ `cd` してからブロック解除を実行してください：

```powershell
cd rollerball-mlagents-main
Get-ChildItem -Recurse | Unblock-File
```

#### Windows（PowerShell）

```powershell
powershell -ExecutionPolicy Bypass -File .\setup\setup_windows.ps1
# NVIDIA GPU (CUDA 12.1) を使う場合:
powershell -ExecutionPolicy Bypass -File .\setup\setup_windows.ps1 -Gpu
```

> 既存の `mlagents-env` に `mlagents-learn` がある場合はパッケージ導入をスキップするため、CPU 版と GPU 版を切り替えるときは `mlagents-env` フォルダを削除してから再実行してください。

<details>
<summary>手動で構築する場合のコマンド（Windows PowerShell）</summary>

```powershell
winget install -e --id Python.Python.3.10
py -3.10 -m venv mlagents-env
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned   # Activate.ps1 が拒否される場合のみ
.\mlagents-env\Scripts\Activate.ps1
python -m pip install --upgrade pip
pip install "setuptools<70" wheel
pip install torch~=2.2.1 --index-url https://download.pytorch.org/whl/cpu   # GPU なら cpu を cu121 に変更
pip install mlagents==1.1.0
mlagents-learn --help
```

</details>

#### Mac（zsh / bash）

```bash
bash setup/setup_mac.sh
```

<details>
<summary>手動で構築する場合のコマンド（uv 使用・Mac M1 実測済み）</summary>

```bash
uv venv --python 3.10.12 mlagents-env
source mlagents-env/bin/activate
echo 'setuptools<70' > /tmp/bc.txt
uv pip install --build-constraint /tmp/bc.txt "torch~=2.2.1" "setuptools<70" mlagents==1.1.0
mlagents-learn --help
```

</details>

### 2. Unity Hub で Unity 6.3 LTS をインストール

1. Unity Hub をインストールして起動します（https://unity.com/download）。
2. Unity ID でサインインします（無ければ作成します）。
3. **Personal（無料）ライセンス** を有効化します。
4. 「インストール」タブから **Unity 6.3 LTS (`6000.3.30f1`)** をインストールします。
5. モジュール選択で、利用 OS 向けのビルドサポート（Windows Build Support / Mac Build Support）を含めます。

> **補足（新しい Unity 6 系を使う場合）**: 2026-12-04 に Mac の Unity **6000.6.12f1** でも動作を確認済みです（コンパイルエラー 0 件、シーン自動生成、学習で Mean Reward 1.0 到達、`.onnx` の書き出しと取り込みまで確認）。
> 6.6 系など新しい Unity 6 で開くと `com.unity.ml-agents` が `4.0.0` から `4.2.0` に自動で上がりますが、Python 側（`mlagents 1.1.0`）はそのままで接続・学習できました。Unity Hub に入っている新しい Unity 6 をそのまま使っても構いません（迷ったら推奨版 6.3 LTS を選んでください）。

### 3. Unity プロジェクトを開き、入力設定を確認

1. Unity Hub の「プロジェクト」タブで **Add → Add project from disk** を選び、この `rollerball-mlagents` フォルダを開きます。
2. `Packages/manifest.json` により `com.unity.ml-agents` (`4.0.0`) が自動で導入されます。
3. **【重要】入力方式の設定を確認する**
   - 本リポジトリの `RollerAgent.cs` は旧 Input Manager の `Input.GetAxis` を使用しています。
   - **Active Input Handling** が `Input System Package (New)` になっている場合は **Both（または Input Manager (Old)）** に変えてください（そのまま Play すると `InvalidOperationException` が発生します）。
   - メニュー **Edit → Project Settings → Player → Other Settings → Configuration → Active Input Handling** を **Both（または Input Manager (Old)）** に変更し、表示されるダイアログでエディタを再起動してください。

### 4. メニューでシーンを自動生成

1. Unity エディタ上部メニューから **RollerBall → シーンを自動生成** をクリックします。
2. `Assets/Materials/`（`Gray`, `Brown`, `Blue`）と `Assets/Scenes/RollerBall.unity` が生成・保存されます。
   - `Main Camera`: Position `(0, 4, -10)`, Rotation `(20, 0, 0)`
   - `Floor` (Plane, Gray): Position `(0, 0, 0)`, Scale `(1, 1, 1)`
   - `Target` (Cube, Brown): Position `(3, 0.5, 3)`
   - `RollerAgent` (Sphere, Blue): `Rigidbody`, `RollerAgent` (`MaxStep=1000`, `target=Target`), `BehaviorParameters` (`BehaviorName=RollerBall`, `VectorObservationSize=6`, `ContinuousActions=2`), `DecisionRequester` (`DecisionPeriod=10`)

### 5. Play でヒューリスティック操作（動作確認）

1. Hierarchy で `RollerAgent` を選択し、Inspector の `Behavior Parameters → Behavior Type` を **Heuristic Only** に変更します。
2. Unity 上部の **Play** ボタンを押し、矢印キーまたは WASD キーで青いボールが転がることを確認します。
3. 確認が終わったら **Play** を止め、`Behavior Type` を **Default** に戻してシーンを保存（`Ctrl+S` / `Cmd+S`）します。

### 6. 学習の実行

1. ターミナル / PowerShell でリポジトリ直下に移動し、仮想環境を有効化します。
   - Windows: `.\mlagents-env\Scripts\Activate.ps1`
   - Mac: `source mlagents-env/bin/activate`
2. 学習コマンドを実行します。

```bash
mlagents-learn config/RollerBall.yaml --run-id=RollerBall-1
```

3. `Listening on port 5004. Start training by pressing the Play button in the Unity Editor.` と表示されたら、Unity エディタの **Play** ボタンを押します。
4. `Mean Reward` が `1.000` 付近に到達したら、ターミナルで `Ctrl+C` を押して学習を終了します（最大 500,000 ステップ）。
   - 途中から再開: `mlagents-learn config/RollerBall.yaml --run-id=RollerBall-1 --resume`
   - 同じ ID でやり直し: `mlagents-learn config/RollerBall.yaml --run-id=RollerBall-1 --force`
   - 学習済みモデルは `results/RollerBall-1/RollerBall.onnx` に出力されます。

### 7. 学習済みモデルで推論

1. `results/RollerBall-1/RollerBall.onnx` を Unity プロジェクトの `Assets/` フォルダにコピーします。
2. `RollerAgent` の Inspector → `Behavior Parameters` で、`Model` 欄に `RollerBall` をドラッグ＆ドロップします。
3. `Behavior Type` が **Default** または **Inference Only** になっていることを確認し、**Play** ボタンを押すと、ボールが自動でターゲットへ向かって転がります。

### 8. 学習の高速化（任意）

書籍第2章（2-5節）の高速化手法もそのまま利用できます（以下のコマンドはビルド済み実行ファイルをリポジトリ直下に置いた例です）。

- **アプリ化して学習**: `File → Build Profiles`（旧 `Build Settings`）でビルドし、`--env` を指定して実行します（`--env` にはビルドした実行ファイルのパスを拡張子なしで指定します。例: `Build/RollerBall`。画面サイズ変更は `--width` / `--height`、描画省略は `--no-graphics`）。
  ```bash
  mlagents-learn config/RollerBall.yaml --run-id=RollerBall-hs-1 --env=RollerBall --no-graphics
  ```
- **複数環境を同時起動**:（`--env` には同様に拡張子なしの実行ファイルパスを指定します）
  ```bash
  mlagents-learn config/RollerBall.yaml --run-id=RollerBall-hs-2 --env=RollerBall --num-envs=8
  ```
- **1シーン内に複数エージェント配置**: `RollerArea` 空オブジェクト配下に `Floor`・`Target`・`RollerAgent` を入れてプレハブ化し、重ならない位置へ 9 個複製して通常コマンドで学習します。

参考（書籍での計測値）: エディタ 196秒 / アプリ化 176秒 / `--num-envs=8` 62秒 / 9エリア配置 33秒

## つまずきポイント

- **`InvalidOperationException: You are trying to read Input using the UnityEngine.Input class...`**: `Active Input Handling` が `Input System Package (New)` になっています。**Both（または Input Manager (Old)）** に変更して Unity を再起動してください。
- **`ModuleNotFoundError: No module named 'pkg_resources'`**: `setuptools` 70 以降で発生します。`setuptools<70` を指定してインストールしてください（セットアップスクリプトは対応済み）。
- **`--resume` 時にモデルのロードに失敗する**: PyTorch 2.6 以降で `torch.load` の既定が変わった影響を避けるため、`torch~=2.2.1` を使用してください。
- **PowerShell で `Activate.ps1` が実行できない**: `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned` を一度実行してください。
- **Windows でファイアウォール許可ダイアログが出る**: Unity と Python 間の通信（ポート 5004）のため「許可」してください。
- **YAML 読み込みエラー（Windows）**: `config/RollerBall.yaml` に非 ASCII 文字（日本語コメント等）を入れると Windows 環境で失敗するため、ASCII のみで記述しています。
- **macOS で初回実行時に開発元確認エラーが出る**: 「システム設定 → プライバシーとセキュリティ」から「このまま許可」を押してください。

## 書籍との差分

| 項目 | 書籍（第2章） | 本リポジトリ（2026年構成） |
|---|---|---|
| Unity バージョン | `2020.3.38f1` | `6000.3.30f1`（Unity 6.3 LTS） |
| ML-Agents (Unity) | `2.2.1-exp.1`（Release 19、手動 zip 導入） | `4.0.0`（`manifest.json` により自動導入、`extensions` 統合済み） |
| ML-Agents (Python) | `0.28.0`（GitHub zip から `-e` 導入） | `1.1.0`（PyPI から導入） |
| Python / PyTorch | Python `3.8` / `torch~=1.7.1` | Python `3.10` / `torch~=2.2.1`（`setuptools<70` 指定、M1 ネイティブ対応） |
| 推論エンジン | Barracuda（`NNModel`） | Inference Engine（`ModelAsset`、`Inference Device` 選択肢変更） |
| 速度プロパティ | `Rigidbody.velocity` | `Rigidbody.linearVelocity` |
| Vector Observation | 6個（Target X/Z, 自分 X/Z, 速度 X/Z） | 同じ（6個: Target X/Z, 自分 X/Z, 速度 X/Z） |
| シーン構築 | 手動作成（`SampleScene`） | メニュー「RollerBall/シーンを自動生成」（`Assets/Scenes/RollerBall.unity`） |
