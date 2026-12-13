[CmdletBinding()]
param(
    [switch]$DryRun,
    [string[]]$Exclude = @()
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$TargetGitHubUser = 'rdias612'

function Get-GhActiveAccount {
    if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
        return $null
    }

    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $lines = & gh auth status 2>&1 | ForEach-Object { $_.ToString() }
    }
    finally {
        $ErrorActionPreference = $prevPref
        $global:LASTEXITCODE = 0
    }

    $listedAccount = $null
    foreach ($line in $lines) {
        if ($line -match 'Logged in to github\.com account (\S+)') {
            $listedAccount = $Matches[1]
        }
        elseif ($line -match 'Active account:\s*true' -and $listedAccount) {
            return $listedAccount
        }
    }

    return $null
}

function Invoke-WithGitHubAccount {
    param(
        [Parameter(Mandatory = $true)]
        [string]$TargetUser,
        [Parameter(Mandatory = $true)]
        [scriptblock]$Action
    )

    $previousAccount = $null
    $switchedAccount = $false

    if (Get-Command gh -ErrorAction SilentlyContinue) {
        $previousAccount = Get-GhActiveAccount
        if ($previousAccount -and -not [string]::Equals($previousAccount, $TargetUser, [System.StringComparison]::OrdinalIgnoreCase)) {
            Write-Host "Trocando conta do GitHub CLI de '$previousAccount' para '$TargetUser'..." -ForegroundColor Cyan
            & gh auth switch -u $TargetUser
            if ($LASTEXITCODE -ne 0) {
                Write-Error "Não foi possível trocar para a conta '$TargetUser' no GitHub CLI."
                exit 1
            }
            $switchedAccount = $true
        }
        elseif (-not $previousAccount) {
            Write-Warning "Não foi possível identificar a conta ativa no 'gh auth status'. Tentando continuar mesmo assim."
        }
    }
    else {
        Write-Warning "Comando 'gh' não encontrado. Não foi possível validar a conta '$TargetUser' antes da operação."
    }

    $actionFailed = $false
    try {
        & $Action
    }
    catch {
        Write-Error $_.Exception.Message
        $actionFailed = $true
    }
    finally {
        if ($switchedAccount -and $previousAccount) {
            Write-Host "Retornando conta do GitHub CLI para '$previousAccount'..." -ForegroundColor DarkGray
            & gh auth switch -u $previousAccount | Out-Null
            if ($LASTEXITCODE -ne 0) {
                Write-Warning "Não foi possível retornar para a conta '$previousAccount'."
                $global:LASTEXITCODE = 0
            }
        }
    }

    if ($actionFailed) {
        exit 1
    }
}

function Invoke-GitPush {
    param(
        [Parameter(Mandatory = $true)]
        [string]$RepositoryPath,
        [string]$FailureMessage = "Falha ao executar 'git push'."
    )

    if (Get-Command gh -ErrorAction SilentlyContinue) {
        # Sobrescreve o credential.helper global (ex.: Git Credential Manager) apenas neste comando
        # para usar o token da conta ativa no 'gh' (rdias612).
        & git -c credential.helper= -c 'credential.helper=!gh auth git-credential' -C $RepositoryPath push
    }
    else {
        & git -C $RepositoryPath push
    }

    if ($LASTEXITCODE -ne 0) {
        throw $FailureMessage
    }
}

function Get-AheadCommitCount {
    param(
        [Parameter(Mandatory = $true)]
        [string]$RepositoryPath
    )

    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $output = & git -C $RepositoryPath rev-list --count '@{u}..HEAD' 2>$null
        $code = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $prevPref
        $global:LASTEXITCODE = 0
    }

    if ($code -ne 0) {
        return 0
    }

    $count = 0
    if ([int]::TryParse(($output | Select-Object -First 1), [ref]$count)) {
        return $count
    }

    return 0
}

$RepoRoot = $PSScriptRoot
$SourcePluginsDir = Join-Path $HOME '.gemini\config\plugins'
$ConfigJsonPath = Join-Path $HOME '.gemini\config\config.json'
$TargetAntigravityDir = Join-Path $RepoRoot 'antigravity'

# Fallback para plugins oficiais/parceiros caso config.json não exista ou esteja incompleto
$KnownThirdPartyPlugins = @(
    'android-cli-plugin',
    'modern-web-guidance-plugin',
    'supabase',
    'vercel-plugin'
)

if (-not (Test-Path -LiteralPath $SourcePluginsDir -PathType Container)) {
    Write-Error "Diretório de plugins não encontrado: $SourcePluginsDir"
    exit 1
}

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Error "O comando 'git' não foi encontrado no PATH."
    exit 1
}

if (-not (Get-Command robocopy -ErrorAction SilentlyContinue)) {
    Write-Error "O comando 'robocopy' não foi encontrado no PATH."
    exit 1
}

if (-not (Test-Path -LiteralPath $TargetAntigravityDir -PathType Container)) {
    if ($DryRun) {
        Write-Host "[DryRun] Criaria o diretório destino: $TargetAntigravityDir" -ForegroundColor Yellow
    }
    else {
        New-Item -ItemType Directory -Force -Path $TargetAntigravityDir | Out-Null
    }
}

# Descobre plugins instalados via marketplace no config.json (possuem installedFrom ou installProvenance)
$MarketplacePlugins = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
foreach ($name in $KnownThirdPartyPlugins) {
    [void]$MarketplacePlugins.Add($name)
}
foreach ($name in $Exclude) {
    if (-not [string]::IsNullOrWhiteSpace($name)) {
        [void]$MarketplacePlugins.Add($name.Trim())
    }
}

if (Test-Path -LiteralPath $ConfigJsonPath -PathType Leaf) {
    try {
        $config = Get-Content -LiteralPath $ConfigJsonPath -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($null -ne $config -and $null -ne $config.plugins) {
            foreach ($prop in $config.plugins.PSObject.Properties) {
                $meta = $prop.Value
                $hasInstalledFrom = ($null -ne $meta) -and ($meta.PSObject.Properties.Name -contains 'installedFrom') -and ($null -ne $meta.installedFrom)
                $hasProvenance = ($null -ne $meta) -and ($meta.PSObject.Properties.Name -contains 'installProvenance') -and ($null -ne $meta.installProvenance)
                if ($hasInstalledFrom -or $hasProvenance) {
                    [void]$MarketplacePlugins.Add($prop.Name)
                }
            }
        }
    }
    catch {
        Write-Warning "Não foi possível ler '$ConfigJsonPath' ($($_.Exception.Message)). Usando apenas a lista de exclusão padrão."
    }
}

$OwnedPlugins = @()
$IgnoredPlugins = @()

foreach ($dir in (Get-ChildItem -LiteralPath $SourcePluginsDir -Directory | Sort-Object Name)) {
    $manifestPath = Join-Path $dir.FullName 'plugin.json'
    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
        $IgnoredPlugins += "$($dir.Name) (sem plugin.json)"
        continue
    }

    if ($MarketplacePlugins.Contains($dir.Name)) {
        $IgnoredPlugins += "$($dir.Name) (marketplace/terceiro)"
        continue
    }

    $version = $null
    try {
        $manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($manifest.PSObject.Properties.Name -contains 'version') {
            $version = $manifest.version
        }
    }
    catch {
        Write-Warning "Aviso: falha ao ler versão de '$manifestPath'."
    }

    $OwnedPlugins += [PSCustomObject]@{
        Name    = $dir.Name
        Source  = $dir.FullName
        Version = $version
        DirInfo = $dir
    }
}

Write-Host ""
Write-Host "Origem : $SourcePluginsDir" -ForegroundColor Cyan
Write-Host "Destino: $TargetAntigravityDir" -ForegroundColor Cyan

if ($IgnoredPlugins.Count -gt 0) {
    Write-Host "Ignorados: $($IgnoredPlugins -join ', ')" -ForegroundColor DarkGray
}

if ($OwnedPlugins.Count -eq 0) {
    Write-Warning "Nenhum plugin pessoal encontrado em '$SourcePluginsDir'. Nenhuma alteração foi feita."
    exit 0
}

$OwnedNames = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
$SyncedSummary = @()

foreach ($plugin in $OwnedPlugins) {
    [void]$OwnedNames.Add($plugin.Name)
    $destDir = Join-Path $TargetAntigravityDir $plugin.Name
    $label = if ($plugin.Version) { "$($plugin.Name) v$($plugin.Version)" } else { $plugin.Name }

    # Protege contra auto-espelhamento caso o usuário use Junction/Symlink apontando direto para este repo
    if ($plugin.DirInfo.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
        $resolvedSource = (Resolve-Path -LiteralPath $plugin.Source).Path
        $resolvedTarget = if (Test-Path -LiteralPath $destDir) { (Resolve-Path -LiteralPath $destDir).Path } else { $destDir }
        if ([string]::Equals($resolvedSource, $resolvedTarget, [System.StringComparison]::OrdinalIgnoreCase)) {
            Write-Host "Pulando '$label' (link simbólico/junction já aponta para '$destDir')." -ForegroundColor Yellow
            $SyncedSummary += $label
            continue
        }
    }

    $robocopyArgs = @(
        $plugin.Source,
        $destDir,
        '/MIR',
        '/XD', '.git',
        '/R:2', '/W:1',
        '/NJH', '/NJS', '/NP'
    )

    if ($DryRun) {
        Write-Host "[DryRun] Espelharia '$label' -> $destDir" -ForegroundColor Yellow
        $robocopyArgs += '/L'
        & robocopy @robocopyArgs
    }
    else {
        Write-Host "Sincronizando '$label' -> $destDir" -ForegroundColor Green
        & robocopy @robocopyArgs | Out-Null
    }

    $rc = $LASTEXITCODE
    $global:LASTEXITCODE = 0
    if ($rc -ge 8) {
        Write-Error "Falha ao espelhar '$($plugin.Name)' (robocopy exit code: $rc)."
        exit $rc
    }

    $SyncedSummary += $label
}

# Remove plugins obsoletos em antigravity/ que não existem mais nos plugins pessoais locais
if (Test-Path -LiteralPath $TargetAntigravityDir -PathType Container) {
    foreach ($existing in (Get-ChildItem -LiteralPath $TargetAntigravityDir -Directory)) {
        $existingManifest = Join-Path $existing.FullName 'plugin.json'
        if ((Test-Path -LiteralPath $existingManifest -PathType Leaf) -and (-not $OwnedNames.Contains($existing.Name))) {
            if ($DryRun) {
                Write-Host "[DryRun] Removeria plugin obsoleto do repositório: $($existing.Name)" -ForegroundColor Yellow
            }
            else {
                Write-Host "Removendo plugin obsoleto do repositório: $($existing.Name)" -ForegroundColor Yellow
                Remove-Item -LiteralPath $existing.FullName -Recurse -Force
            }
        }
    }
}

if ($DryRun) {
    Write-Host ""
    Write-Host "[DryRun] Simulação concluída. Nenhuma alteração foi gravada." -ForegroundColor Yellow
    exit 0
}

$antigravityChanges = & git -C $RepoRoot status --porcelain -- antigravity
if ($LASTEXITCODE -ne 0) {
    Write-Error "Falha ao consultar 'git status' em '$RepoRoot'."
    exit 1
}

$hasAntigravityChanges = -not [string]::IsNullOrWhiteSpace(($antigravityChanges -join "`n"))
$aheadCount = Get-AheadCommitCount -RepositoryPath $RepoRoot

if (-not $hasAntigravityChanges) {
    if ($aheadCount -eq 0) {
        Write-Host ""
        Write-Host "Nenhuma alteração detectada em antigravity/. Tudo já está atualizado." -ForegroundColor Green
        exit 0
    }

    Write-Host ""
    Write-Host "Nenhuma alteração pendente em antigravity/, mas há $aheadCount commit(s) local(is) ainda não enviado(s) para o remote:" -ForegroundColor Yellow
    & git -C $RepoRoot log --oneline '@{u}..HEAD'

    Write-Host ""
    $pushAnswer = Read-Host "Deseja enviar esses commits para o remote (git push)? (S/n)"
    if (-not [string]::IsNullOrWhiteSpace($pushAnswer) -and $pushAnswer.Trim() -notmatch '^(s|sim|y|yes)$') {
        Write-Host "Sincronização concluída sem push." -ForegroundColor Yellow
        exit 0
    }

    Invoke-WithGitHubAccount -TargetUser $TargetGitHubUser -Action {
        Invoke-GitPush -RepositoryPath $RepoRoot
    }

    Write-Host ""
    Write-Host "Push concluído com sucesso!" -ForegroundColor Green
    exit 0
}

Write-Host ""
Write-Host "Alterações detectadas em antigravity/:" -ForegroundColor Cyan
& git -C $RepoRoot status --short -- antigravity

if ($aheadCount -gt 0) {
    Write-Host ""
    Write-Host "Aviso: também existem $aheadCount commit(s) local(is) pendente(s) de push para o remote." -ForegroundColor DarkYellow
}

$otherChanges = & git -C $RepoRoot status --porcelain -- . ':!antigravity'
if (-not [string]::IsNullOrWhiteSpace(($otherChanges -join "`n"))) {
    Write-Host ""
    Write-Host "Aviso: existem outras alterações fora de antigravity/ que NÃO serão incluídas neste commit." -ForegroundColor DarkYellow
}

Write-Host ""
$answer = Read-Host "Deseja fazer commit e push dessas alterações para o remote? (S/n)"
if (-not [string]::IsNullOrWhiteSpace($answer) -and $answer.Trim() -notmatch '^(s|sim|y|yes)$') {
    Write-Host "Sincronização concluída sem commit/push." -ForegroundColor Yellow
    exit 0
}

$defaultMsg = "Atualiza plugins do Antigravity ($($SyncedSummary -join ', '))"
$commitMsg = Read-Host "Mensagem do commit (Enter para padrão: `"$defaultMsg`")"
if ([string]::IsNullOrWhiteSpace($commitMsg)) {
    $commitMsg = $defaultMsg
}

Invoke-WithGitHubAccount -TargetUser $TargetGitHubUser -Action {
    & git -C $RepoRoot add -A -- antigravity
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao executar 'git add'."
    }

    & git -C $RepoRoot commit -m $commitMsg
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao executar 'git commit'."
    }

    Invoke-GitPush -RepositoryPath $RepoRoot -FailureMessage "Commit criado localmente, mas falhou o 'git push'."
}

Write-Host ""
Write-Host "Commit e push concluídos com sucesso!" -ForegroundColor Green
