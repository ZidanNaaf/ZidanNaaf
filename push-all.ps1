# ============================================================
# push-all.ps1 — Commit & Push semua branch sekaligus
#
# Semua branch berada dalam 1 repo (ZidanNaaf/ZidanNaaf)
# menggunakan git worktree:
#   ZidanNaaf (root)      → branch: main
#   my-porto/             → branch: my-porto
#   codeboost-creative/   → branch: codeboost
#
# Usage: .\push-all.ps1 "pesan commit kamu"
# ============================================================

param(
    [Parameter(Mandatory=$true)]
    [string]$Message
)

$Root = $PSScriptRoot

$Targets = @(
    @{ Path = "my-porto";           Label = "my-porto";           Branch = "my-porto"  },
    @{ Path = "codeboost-creative"; Label = "codeboost-creative"; Branch = "codeboost" },
    @{ Path = "";                   Label = "ZidanNaaf";          Branch = "main"      }
)

$HasError = $false

function Write-Step($text) { Write-Host "`n>>> $text" -ForegroundColor Cyan }
function Write-Ok($text)   { Write-Host "    [OK] $text" -ForegroundColor Green }
function Write-Skip($text) { Write-Host "    [--] $text" -ForegroundColor DarkGray }
function Write-Err($text)  { Write-Host "    [!!] $text" -ForegroundColor Red; $script:HasError = $true }

foreach ($t in $Targets) {
    $targetPath   = if ($t.Path -eq "") { $Root } else { Join-Path $Root $t.Path }
    $targetBranch = $t.Branch

    Write-Step "$($t.Label)  [branch: $targetBranch]"

    if (-not (Test-Path (Join-Path $targetPath ".git"))) {
        Write-Err "Bukan git repo/worktree: $targetPath"
        continue
    }

    Push-Location $targetPath

    $cur = git rev-parse --abbrev-ref HEAD 2>$null
    if ($cur -ne $targetBranch) {
        git checkout $targetBranch 2>$null
        if ($LASTEXITCODE -ne 0) {
            Write-Err "Gagal pindah ke branch '$targetBranch'"
            Pop-Location; continue
        }
    }

    $changes = git status --porcelain
    $didCommit = $false

    if ($changes) {
        git add .
        git commit -m $Message
        if ($LASTEXITCODE -ne 0) {
            Write-Err "Commit gagal di $($t.Label)"
            Pop-Location; continue
        }
        $didCommit = $true
    }

    # Cek apakah ada commit lokal yang belum di-push atau upstream belum ada
    $upstream = git rev-parse --abbrev-ref "@{u}" 2>$null
    $needsPush = $didCommit -or (-not $upstream)
    if ($upstream -and -not $needsPush) {
        $ahead = git rev-list --count "$upstream..HEAD" 2>$null
        if ([int]$ahead -gt 0) { $needsPush = $true }
    }

    if ($needsPush) {
        git push -u origin $targetBranch
        if ($LASTEXITCODE -eq 0) {
            Write-Ok "Push berhasil → origin/$targetBranch"
        } else {
            Write-Err "Push gagal ke origin/$targetBranch"
        }
    } else {
        Write-Skip "Tidak ada perubahan"
    }

    Pop-Location
}

Write-Host ""
if ($HasError) {
    Write-Host "Selesai dengan beberapa error. Cek pesan di atas." -ForegroundColor Yellow
} else {
    Write-Host "Semua branch berhasil di-push!" -ForegroundColor Green
}
