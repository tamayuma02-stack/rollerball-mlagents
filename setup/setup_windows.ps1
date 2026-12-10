param(
    [switch]$Gpu
)

$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
$VenvDir = Join-Path $RepoRoot "mlagents-env"
$VenvPython = Join-Path $VenvDir "Scripts\python.exe"
$MlagentsLearn = Join-Path $VenvDir "Scripts\mlagents-learn.exe"

Write-Host "リポジトリルート: $RepoRoot"

if (-not (Test-Path $VenvDir)) {
    $PythonFound = $false

    if (Get-Command py -ErrorAction SilentlyContinue) {
        $PrevEap = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        try {
            $PyVerOutput = (& py -3.10 --version 2>&1) | Out-String
            $PyExitCode = $LASTEXITCODE
        }
        catch {
            $PyVerOutput = ""
            $PyExitCode = 1
        }
        finally {
            $ErrorActionPreference = $PrevEap
        }
        if ($PyExitCode -eq 0 -and $PyVerOutput -match "Python 3\.10\.") {
            $PythonFound = $true
            Write-Host "Python 3.10 を使用して仮想環境 mlagents-env を作成します..."
            & py -3.10 -m venv $VenvDir
            if ($LASTEXITCODE -ne 0) {
                Write-Host "仮想環境の作成に失敗しました。" -ForegroundColor Red
                exit 1
            }
        }
    }

    if (-not $PythonFound) {
        $PythonCmd = Get-Command python -ErrorAction SilentlyContinue
        if ($PythonCmd) {
            $PrevEap = $ErrorActionPreference
            $ErrorActionPreference = "Continue"
            try {
                $VerOutput = (& python --version 2>&1) | Out-String
                $PyExitCode = $LASTEXITCODE
            }
            catch {
                $VerOutput = ""
                $PyExitCode = 1
            }
            finally {
                $ErrorActionPreference = $PrevEap
            }
            if ($PyExitCode -eq 0 -and $VerOutput -match "Python 3\.10\.") {
                $PythonFound = $true
                $VerText = $VerOutput.Trim()
                Write-Host "Python ($VerText) を使用して仮想環境 mlagents-env を作成します..."
                & python -m venv $VenvDir
                if ($LASTEXITCODE -ne 0) {
                    Write-Host "仮想環境の作成に失敗しました。" -ForegroundColor Red
                    exit 1
                }
            }
        }
    }

    if (-not $PythonFound) {
        Write-Host ""
        Write-Host "Python 3.10 が見つかりませんでした。" -ForegroundColor Red
        Write-Host "PowerShell で次のコマンドを実行して Python 3.10 をインストールしてください:" -ForegroundColor Yellow
        Write-Host "  winget install -e --id Python.Python.3.10"
        Write-Host "※ winget 導入後は PowerShell を開き直してから、このスクリプトを再実行してください。" -ForegroundColor Yellow
        Write-Host ""
        exit 1
    }
}
else {
    Write-Host "既存の仮想環境が見つかったため再作成をスキップします: $VenvDir"
}

if (-not (Test-Path $VenvPython)) {
    Write-Host "仮想環境内の Python が見つかりません: $VenvPython" -ForegroundColor Red
    exit 1
}

if (-not (Test-Path $MlagentsLearn)) {
    Write-Host "pip とビルド依存パッケージ (setuptools<70, wheel) をインストールします..."
    & $VenvPython -m pip install --upgrade pip
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    & $VenvPython -m pip install "setuptools<70" wheel
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    if ($Gpu) {
        $TorchIndexUrl = "https://download.pytorch.org/whl/cu121"
        Write-Host "GPU (CUDA 12.1) 版 PyTorch をインストールします..."
    }
    else {
        $TorchIndexUrl = "https://download.pytorch.org/whl/cpu"
        Write-Host "CPU 版 PyTorch をインストールします..."
    }

    & $VenvPython -m pip install "torch~=2.2.1" --index-url $TorchIndexUrl
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    Write-Host "mlagents==1.1.0 をインストールします..."
    & $VenvPython -m pip install "mlagents==1.1.0"
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}
else {
    Write-Host "mlagents-learn は既にインストール済みのため、パッケージ導入をスキップします。"
}

Write-Host "動作確認のため mlagents-learn --help を実行します..."
& $MlagentsLearn --help
if ($LASTEXITCODE -ne 0) {
    Write-Host "mlagents-learn --help の実行に失敗しました。" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "セットアップが完了しました。" -ForegroundColor Green
Write-Host "仮想環境を有効化するには次を実行してください（スクリプト実行が拒否される場合は事前に Set-ExecutionPolicy -Scope CurrentUser RemoteSigned）:"
Write-Host "  .\mlagents-env\Scripts\Activate.ps1"
