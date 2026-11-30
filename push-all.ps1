# ============================================================
# push-all.ps1 — Commit & Push semua repo sekaligus
#
# Branch tujuan tiap repo:
#   ZidanNaaf (GitHub profile) → main
#   codeboost-creative          → codeboost
#   my-porto                    → my-porto
#
# Usage: .\push-all.ps1 "pesan commit kamu"
# ============================================================

param(
    [Parameter(Mandatory=$true)]
    [string]$Message
)

$Root = $PSScriptRoot

$Repos = @(
    @{ Path = "my-porto";           Label = "my-porto";           Branch = "my-porto"  },
    @{ Path = "codeboost-creative"; Label = "codeboost-creative"; Branch = "codeboost" },
    @{ Path = "";                   Label = "ZidanNaaf";          Branch = "main"      }
)

$HasError = $false

function Write-Step($text) { Write-Host "`n>>> $text" -ForegroundColor Cyan }
function Write-Ok($text)   { Write-Host "    [OK] $text" -ForegroundColor Green }
function Write-Skip($text) { Write-Host "    [--] $text" -ForegroundColor DarkGray }
function Write-Err($text)  { Write-Host "    [!!] $text" -ForegroundColor Red; $script:HasError = $true }

foreach ($repo in $Repos) {
    $repoPath     = if ($repo.Path -eq "") { $Root } else { Join-Path $Root $repo.Path }
    $targetBranch = $repo.Branch

    Write-Step "$($repo.Label)  [branch: $targetBranch]"

    if (-not (Test-Path (Join-Path $repoPath ".git"))) {
        Write-Err "Bukan repo git: $repoPath"
        continue
    }

    Push-Location $repoPath

    # ── 1. Pastikan di branch yang benar ───────────────────
    $cur = git rev-parse --abbrev-ref HEAD 2>$null
    if ($cur -ne $targetBranch) {
        $exists = git branch --list $targetBranch
        if ($exists) {
            git checkout $targetBranch 2>$null
        } else {
            git checkout -b $targetBranch 2>$null
            Write-Ok "Branch '$targetBranch' dibuat baru"
        }
        if ($LASTEXITCODE -ne 0) {
            Write-Err "Gagal pindah ke branch '$targetBranch'"
            Pop-Location; continue
        }
    }

    # ── 2. Cek perubahan ───────────────────────────────────
    # Repo parent ZidanNaaf: ignore submodule pointer (my-porto & codeboost-creative)
    if ($repo.Path -eq "") {
        $changes = git status --porcelain | Where-Object {
            ($_ -notmatch "^\s*M\s+my-porto\s*$") -and
            ($_ -notmatch "^\s*M\s+codeboost-creative\s*$")
        }
    } else {
        $changes = git status --porcelain
    }

    if (-not $changes) {
        Write-Skip "Tidak ada perubahan"
        Pop-Location; continue
    }

    # ── 3. Stage file ──────────────────────────────────────
    if ($repo.Path -eq "") {
        # Stage semua kecuali submodule pointer
        git add README.md .github 2>$null
        # Stage file lain yang bukan folder submodule
        git status --porcelain | Where-Object {
            ($_ -notmatch "my-porto") -and ($_ -notmatch "codeboost-creative")
        } | ForEach-Object {
            $file = $_.Substring(3).Trim()
            if (Test-Path (Join-Path $repoPath $file)) {
                git add $file 2>$null
            }
        }
    } else {
        git add .
    }

    # ── 4. Commit ──────────────────────────────────────────
    git commit -m $Message
    if ($LASTEXITCODE -ne 0) {
        Write-Err "Commit gagal — mungkin tidak ada file yang ter-stage"
        Pop-Location; continue
    }

    # ── 5. Push (set upstream otomatis jika branch baru) ──
    git push -u origin $targetBranch
    if ($LASTEXITCODE -eq 0) {
        Write-Ok "Push berhasil → origin/$targetBranch"
    } else {
        Write-Err "Push gagal"
    }

    Pop-Location
}

Write-Host ""
if ($HasError) {
    Write-Host "Selesai dengan beberapa error. Cek pesan di atas." -ForegroundColor Yellow
} else {
    Write-Host "Semua repo berhasil di-push!" -ForegroundColor Green
}
