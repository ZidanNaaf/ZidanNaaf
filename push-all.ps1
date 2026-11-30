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

# Path relatif, label tampilan, branch tujuan di GitHub
$Repos = @(
    @{ Path = "my-porto";           Label = "my-porto (portofolio pribadi)"; Branch = "my-porto"  },
    @{ Path = "codeboost-creative"; Label = "codeboost-creative (bisnis)";   Branch = "codeboost" },
    @{ Path = "";                   Label = "ZidanNaaf (GitHub profile)";    Branch = "main"      }
)

$HasError = $false

function Write-Step($text) { Write-Host "`n>>> $text" -ForegroundColor Cyan }
function Write-Ok($text)   { Write-Host "    [OK] $text" -ForegroundColor Green }
function Write-Skip($text) { Write-Host "    [--] $text" -ForegroundColor DarkGray }
function Write-Err($text)  { Write-Host "    [!!] $text" -ForegroundColor Red; $script:HasError = $true }

foreach ($repo in $Repos) {
    $repoPath    = if ($repo.Path -eq "") { $Root } else { Join-Path $Root $repo.Path }
    $targetBranch = $repo.Branch

    Write-Step "$($repo.Label)  →  branch: $targetBranch"

    if (-not (Test-Path $repoPath)) {
        Write-Err "Folder tidak ditemukan: $repoPath"
        continue
    }

    Push-Location $repoPath

    # ── Pastikan branch tujuan ada & aktif ──────────────────
    $currentBranch = git rev-parse --abbrev-ref HEAD 2>$null

    if ($currentBranch -ne $targetBranch) {
        # Cek apakah branch sudah ada secara lokal
        $localBranches = git branch --list $targetBranch
        if ($localBranches) {
            git checkout $targetBranch 2>$null
        } else {
            # Branch belum ada — buat dari kondisi sekarang
            git checkout -b $targetBranch 2>$null
            Write-Ok "Branch '$targetBranch' dibuat baru"
        }

        if ($LASTEXITCODE -ne 0) {
            Write-Err "Gagal pindah ke branch '$targetBranch' di $($repo.Label)"
            Pop-Location
            continue
        }
    }

    # ── Khusus repo parent: skip perubahan submodule pointer ─
    if ($repo.Path -eq "") {
        $changes = git status --porcelain | Where-Object {
            $_ -notmatch "^ M (my-porto|codeboost-creative)$"
        }
    } else {
        $changes = git status --porcelain
    }

    if ($changes) {
        if ($repo.Path -eq "") {
            git diff --name-only HEAD | Where-Object {
                $_ -notmatch "^(my-porto|codeboost-creative)$"
            } | ForEach-Object { git add $_ }
            git diff --cached --name-only --diff-filter=A | ForEach-Object { git add $_ }
        } else {
            git add .
        }

        git commit -m $Message
        if ($LASTEXITCODE -ne 0) {
            Write-Err "Commit gagal di $($repo.Label)"
            Pop-Location
            continue
        }

        # Push ke branch tujuan, set upstream otomatis jika baru
        git push -u origin $targetBranch
        if ($LASTEXITCODE -eq 0) { Write-Ok "Push berhasil → $($repo.Label) [$targetBranch]" }
        else                      { Write-Err "Push gagal di $($repo.Label)" }
    } else {
        Write-Skip "Tidak ada perubahan di $($repo.Label)"
    }

    Pop-Location
}

# ── Ringkasan ─────────────────────────────────────────────────
Write-Host ""
if ($HasError) {
    Write-Host "Selesai dengan beberapa error. Cek log di atas." -ForegroundColor Yellow
} else {
    Write-Host "Semua repo berhasil di-push!" -ForegroundColor Green
}
