# ============================================================
# push-all.ps1 — Commit & Push semua repo sekaligus
# Tiap repo (my-porto, codeboost-creative, ZidanNaaf) diperlakukan
# sebagai repo mandiri — push langsung ke main masing-masing.
# Usage: .\push-all.ps1 "pesan commit kamu"
# ============================================================

param(
    [Parameter(Mandatory=$true)]
    [string]$Message
)

$Root = $PSScriptRoot

# Daftar semua repo: folder relatif → nama remote/branch tujuan
$Repos = @(
    @{ Path = "my-porto";           Label = "my-porto (portofolio pribadi)" },
    @{ Path = "codeboost-creative"; Label = "codeboost-creative (bisnis)"   },
    @{ Path = "";                   Label = "ZidanNaaf (GitHub profile)"    }
)

$HasError = $false

function Write-Step($text) {
    Write-Host "`n>>> $text" -ForegroundColor Cyan
}

function Write-Ok($text) {
    Write-Host "    [OK] $text" -ForegroundColor Green
}

function Write-Skip($text) {
    Write-Host "    [--] $text" -ForegroundColor DarkGray
}

function Write-Err($text) {
    Write-Host "    [!!] $text" -ForegroundColor Red
    $script:HasError = $true
}

foreach ($repo in $Repos) {
    $repoPath = if ($repo.Path -eq "") { $Root } else { Join-Path $Root $repo.Path }

    Write-Step $repo.Label

    if (-not (Test-Path $repoPath)) {
        Write-Err "Folder tidak ditemukan: $repoPath"
        continue
    }

    Push-Location $repoPath

    # Pastikan di branch main sebelum commit
    $currentBranch = git rev-parse --abbrev-ref HEAD 2>$null
    if ($currentBranch -ne "main") {
        git checkout main 2>$null
        if ($LASTEXITCODE -ne 0) {
            Write-Err "Gagal pindah ke branch main di $($repo.Label)"
            Pop-Location
            continue
        }
    }

    # Khusus repo parent (ZidanNaaf): exclude perubahan submodule pointer,
    # hanya commit file nyata (README, .github, dll)
    if ($repo.Path -eq "") {
        # Ambil hanya file yang bukan submodule pointer
        $realChanges = git status --porcelain | Where-Object {
            $_ -notmatch "^ M (my-porto|codeboost-creative)$"
        }
        $changes = $realChanges
    } else {
        $changes = git status --porcelain
    }

    if ($changes) {
        if ($repo.Path -eq "") {
            # Tambahkan hanya file bukan submodule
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

        git push origin main
        if ($LASTEXITCODE -eq 0) { Write-Ok "Push berhasil → $($repo.Label)" }
        else { Write-Err "Push gagal di $($repo.Label)" }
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
