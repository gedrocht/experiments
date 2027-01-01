# Builds halo2voice.exe. Needs git and gcc (MinGW-w64, 64-bit) on the PATH.
#
#   powershell -ExecutionPolicy Bypass -File build.ps1
#
# The two libraries are downloaded once into deps\, each at a fixed version:
#   Codec 2 1.2.0      LGPL 2.1               https://github.com/drowe67/codec2
#   miniaudio 0.11.25  public domain or MIT-0 https://github.com/mackron/miniaudio
# Everything is linked into the one .exe, so it needs no DLLs of its own.

$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

function Invoke-Tool {
    $tool, $rest = $args
    & $tool @rest
    if ($LASTEXITCODE -ne 0) { throw "$tool failed" }
}

function Get-Library($name, $tag, $commit) {
    $folder = "deps/$($name.Split('/')[1])"
    if (-not (Test-Path $folder)) {
        Invoke-Tool git -c advice.detachedHead=false clone --quiet --depth 1 --branch $tag "https://github.com/$name" $folder
    }
    $found = Invoke-Tool git -C $folder rev-parse HEAD
    if ($found -ne $commit) { throw "$folder is not the expected version. Delete it and try again." }
}

foreach ($tool in 'git', 'gcc') {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) { throw "$tool is not installed, or not on the PATH" }
}
# gcc fails without a word if Windows finds another program's copy of its DLLs first.
$env:PATH = (Split-Path (Get-Command gcc).Source) + ';' + $env:PATH

Get-Library 'drowe67/codec2' '1.2.0' '06d4c11e699b0351765f10398abb4f663a984f36'
Get-Library 'mackron/miniaudio' '0.11.25' '9634bedb5b5a2ca38c1ee7108a9358a4e233f14d'

New-Item -ItemType Directory -Force build/codec2 | Out-Null
Set-Content -Encoding ascii build/codec2/version.h '#define CODEC2_VERSION "1.2.0"'

# Codec 2 keeps its number tables as text and turns them into C with a small program of its own.
$source = 'deps/codec2/src'
$books = "$source/codebook"
Invoke-Tool gcc -O2 -w -Ibuild -o build/generate_codebook.exe "$source/generate_codebook.c"
$tables = @{
    codebook               = @('lsp_cb') + (1..10 | ForEach-Object { "$books/lsp$_.txt" })
    codebookd              = @('lsp_cbd') + (1..10 | ForEach-Object { "$books/dlsp$_.txt" })
    codebookjmv            = @('lsp_cbjmv') + (1..3 | ForEach-Object { "$books/lspjmv$_.txt" })
    codebookge             = @('ge_cb', "$books/gecb.txt")
    codebooknewamp1        = @('newamp1vq_cb', "$books/train_120_1.txt", "$books/train_120_2.txt")
    codebooknewamp1_energy = @('newamp1_energy_cb', "$books/newamp1_energy_q.txt")
    codebooknewamp2        = @('newamp2vq_cb', "$books/codes_450.txt")
    codebooknewamp2_energy = @('newamp2_energy_cb', "$books/newamp2_energy_q.txt")
}
$files = @('codec2', 'codec2_fft', 'dump', 'interp', 'kiss_fft', 'kiss_fftr', 'lpc', 'lsp', 'mbest', 'newamp1',
    'nlp', 'pack', 'phase', 'postfilter', 'quantise', 'sine') | ForEach-Object { "$source/$_.c" }
foreach ($name in $tables.Keys) {
    $options = $tables[$name]
    Invoke-Tool build/generate_codebook.exe @options | Set-Content -Encoding ascii "build/codec2/$name.c"
    $files += "build/codec2/$name.c"
}

Invoke-Tool gcc -std=gnu11 -O2 -w -static -o halo2voice.exe halo2voice.c @files `
    "-I$source" -Ibuild -Ideps/miniaudio -lole32 -lwinmm
Write-Host 'Built halo2voice.exe'
