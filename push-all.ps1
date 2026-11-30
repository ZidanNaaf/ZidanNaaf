# ============================================================
# push-all.ps1 — Commit & Push semua repo sekaligus
# Usage: .\push-all.ps1 "pesan commit kamu"
# ============================================================

param(
    [Parameter(Mandatory=$true)]
    [string]$Message
)

$Root = $PSScriptRoot
$Submodules = @("my-porto", "codeboost-creative")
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

# ── 1. Commit & push tiap submodule ──────────────────────────
foreach ($sub in $Submodules) {
    $path = Join-Path $Root $sub
    Write-Step "Submodule: $sub"

    if (-not (Test-Path $path)) {
        Write-Err "Folder tidak ditemukan: $path"
        continue
    }

    Push-Location $path

    $changes = git status --porcelain
    if ($changes) {
        git add .
        git commit -m $Message
        if ($LASTEXITCODE -ne 0) { Write-Err "Commit gagal di $sub"; Pop-Location; continue }

        git push origin main
        if ($LASTEXITCODE -eq 0) { Write-Ok "Push berhasil → $sub" }
        else { Write-Err "Push gagal di $sub" }
    } else {
        Write-Skip "Tidak ada perubahan di $sub"
    }

    Pop-Location
}

# ── 2. Update pointer submodule + commit & push repo utama ───
Write-Step "Repo utama: ZidanNaaf"
Push-Location $Root

$changes = git status --porcelain
if ($changes) {
    git add .
    git commit -m $Message
    if ($LASTEXITCODE -ne 0) { Write-Err "Commit gagal di repo utama"; Pop-Location; exit 1 }

    git push origin main
    if ($LASTEXITCODE -eq 0) { Write-Ok "Push berhasil → ZidanNaaf (repo utama)" }
    else { Write-Err "Push gagal di repo utama" }
} else {
    Write-Skip "Tidak ada perubahan di repo utama"
}

Pop-Location

# ── 3. Ringkasan ─────────────────────────────────────────────
Write-Host ""
if ($HasError) {
    Write-Host "Selesai dengan beberapa error. Cek log di atas." -ForegroundColor Yellow
} else {
    Write-Host "Semua repo berhasil di-push!" -ForegroundColor Green
}
