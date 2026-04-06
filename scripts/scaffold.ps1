################################################################################
# Scaffold Script - Nunsys Framework (PowerShell Version)
# 
# Automatiza la creación de nuevos proyectos Spring Boot clonando un repositorio
# base y personalizándolo con nuevos nombres de paquete y proyecto.
#
# Soporta tanto pom.xml (Maven) como build.gradle/settings.gradle (Gradle)
################################################################################

param(
    [Parameter(Mandatory=$true)]
    [string]$BaseRepo,
    
    [Parameter(Mandatory=$true)]
    [string]$ProjectName,
    
    [Parameter(Mandatory=$true)]
    [string]$NewPackage,
    
    [string]$TargetDir = ".",
    [string]$NewRemote = "",
    [string]$OldPackage = ""
)

# Configuración de colores
$InfoColor = "Cyan"
$SuccessColor = "Green"
$WarningColor = "Yellow"
$ErrorColor = "Red"

################################################################################
# Funciones de utilidad
################################################################################

function Write-Info {
    param([string]$Message)
    Write-Host "ℹ   $Message" -ForegroundColor $InfoColor
}

function Write-Success {
    param([string]$Message)
    Write-Host "✅ $Message" -ForegroundColor $SuccessColor
}

function Write-Warning {
    param([string]$Message)
    Write-Host "⚠   $Message" -ForegroundColor $WarningColor
}

function Write-Error-Custom {
    param([string]$Message)
    Write-Host "❌ $Message" -ForegroundColor $ErrorColor
    exit 1
}

function Test-CommandExists {
    param([string]$Command)
    $null = Get-Command $Command -ErrorAction SilentlyContinue
    return $?
}

################################################################################
# Validaciones previas
################################################################################

Write-Info "Validando parámetros..."

# Validar git
if (-not (Test-CommandExists "git")) {
    Write-Error-Custom "git no está instalado"
}

# Validar directorio destino
if (-not (Test-Path -Path $TargetDir)) {
    Write-Error-Custom "Directorio destino no existe: $TargetDir"
}

# Validar que no exista el proyecto
$ProjectPath = Join-Path -Path $TargetDir -ChildPath $ProjectName
if (Test-Path -Path $ProjectPath) {
    Write-Warning "El directorio '$ProjectPath' ya existe"
    $response = Read-Host "¿Sobreescribir? (s/n)"
    if ($response -ne "s") {
        Write-Error-Custom "Operación cancelada"
    }
    Remove-Item -Path $ProjectPath -Recurse -Force
}

################################################################################
# Clonar repositorio base
################################################################################

Write-Info "Clonando repositorio base: $BaseRepo"
try {
    $output = git clone --quiet $BaseRepo $ProjectPath 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Error-Custom "Fallo al clonar repositorio: $output"
    }
}
catch {
    Write-Error-Custom "Fallo al clonar: $_"
}
Write-Success "Repositorio clonado"

# Cambiar al directorio del proyecto
Push-Location $ProjectPath

################################################################################
# Detectar herramienta de build y package original
################################################################################

Write-Info "Detectando configuración del proyecto..."

$BuildTool = ""
$GradleFile = ""
$ArtifactId = ""

# Detectar si es Gradle o Maven
if ((Test-Path "build.gradle") -or (Test-Path "build.gradle.kts")) {
    $BuildTool = "gradle"
    
    # Buscar archivo gradle
    if (Test-Path "build.gradle.kts") {
        $GradleFile = "build.gradle.kts"
    } else {
        $GradleFile = "build.gradle"
    }
    
    # Detectar package original
    if ([string]::IsNullOrEmpty($OldPackage)) {
        $content = Get-Content $GradleFile -Raw
        $match = $content | Select-String "group\s*=\s*['\"]([^'\"]+)['\"]" -AllMatches
        if ($match.Matches) {
            $OldPackage = $match.Matches[0].Groups[1].Value
        } else {
            Write-Error-Custom "No se pudo detectar group en $GradleFile. Usa -OldPackage"
        }
    }
    
    # Detectar artifact
    $settings = Get-Content "settings.gradle" -Raw
    $match = $settings | Select-String "rootProject\.name\s*=\s*['\"]([^'\"]+)['\"]"
    if ($match) {
        $ArtifactId = $match.Matches[0].Groups[1].Value
    }
    
} elseif (Test-Path "pom.xml") {
    $BuildTool = "maven"
    
    # Detectar package original
    if ([string]::IsNullOrEmpty($OldPackage)) {
        $pom = [xml](Get-Content "pom.xml")
        $OldPackage = $pom.project.groupId
        if ([string]::IsNullOrEmpty($OldPackage)) {
            Write-Error-Custom "No se pudo detectar groupId en pom.xml. Usa -OldPackage"
        }
    }
    
    # Detectar artifact
    $pom = [xml](Get-Content "pom.xml")
    $ArtifactId = $pom.project.artifactId
    
} else {
    Write-Error-Custom "No se detectó build.gradle ni pom.xml. ¿Repositorio base válido?"
}

Write-Success "Build tool: $BuildTool"
Write-Info "Package original: $OldPackage"
Write-Info "Package nuevo: $NewPackage"

################################################################################
# Refactorizar configuración
################################################################################

if ($BuildTool -eq "gradle") {
    Write-Info "Actualizando configuración Gradle..."
    
    # Actualizar settings.gradle
    $settings = Get-Content "settings.gradle" -Raw
    $settings = $settings -replace "rootProject\.name\s*=\s*['\"].*?['\"]", "rootProject.name = '$ProjectName'"
    Set-Content "settings.gradle" $settings
    
    # Actualizar build.gradle
    $gradle = Get-Content $GradleFile -Raw
    $gradle = $gradle -replace "^group\s*=\s*['\"].*?['\"]", "group = '$NewPackage'"
    
    # Actualizar mainClass si es aplicación Spring Boot
    $mainClass = "$NewPackage.$(($ProjectName -split '-' | ForEach-Object {$_[0].ToString().ToUpper() + $_.SubString(1)}) -join '')Application"
    $gradle = $gradle -replace "mainClass\s*=\s*['\"]$([regex]::Escape($OldPackage))\..*?['\"]", "mainClass = '$mainClass'"
    
    Set-Content $GradleFile $gradle
    
    Write-Success "Archivos Gradle actualizados"
    
} elseif ($BuildTool -eq "maven") {
    Write-Info "Actualizando configuración Maven..."
    
    # Leer y actualizar pom.xml
    $pom = [xml](Get-Content "pom.xml")
    $pom.project.groupId = $NewPackage
    $pom.project.artifactId = $ProjectName
    $pom.Save((Get-Location | Join-Path -ChildPath "pom.xml"))
    
    Write-Success "Archivo pom.xml actualizado"
}

################################################################################
# Refactorizar estructura Java
################################################################################

Write-Info "Refactorizando estructura Java..."

# Convertir package a path
$OldPkgPath = $OldPackage -replace '\.',  '\'
$NewPkgPath = $NewPackage -replace '\.', '\'

# Crear nueva estructura
$newMainPath = "src\main\java\$NewPkgPath"
$newTestPath = "src\test\java\$NewPkgPath"
New-Item -ItemType Directory -Path $newMainPath -Force | Out-Null
New-Item -ItemType Directory -Path $newTestPath -Force | Out-Null

# Mover archivos Java
Get-ChildItem -Path "src\main\java\$OldPkgPath" -Filter "*.java" -ErrorAction SilentlyContinue | 
    ForEach-Object { Copy-Item -Path $_.FullName -Destination $newMainPath -Force }

Get-ChildItem -Path "src\test\java\$OldPkgPath" -Filter "*.java" -ErrorAction SilentlyContinue | 
    ForEach-Object { Copy-Item -Path $_.FullName -Destination $newTestPath -Force }

Write-Success "Estructura Java creada"

################################################################################
# Refactorizar contenido de archivos
################################################################################

Write-Info "Actualizando referencias en archivos..."

$filesToProcess = Get-ChildItem -Path . -Recurse -Include *.java, *.properties, *.yml, *.yaml, *.xml, *.gradle, *.gradle.kts `
    -Exclude .git, build, .gradle | Where-Object { -not $_.PSIsContainer }

foreach ($file in $filesToProcess) {
    $content = Get-Content -Path $file.FullName -Encoding UTF8 -Raw -ErrorAction SilentlyContinue
    if ($null -ne $content) {
        $content = $content -replace [regex]::Escape($OldPackage), $NewPackage
        Set-Content -Path $file.FullName -Value $content -Encoding UTF8
    }
}

Write-Success "Referencias actualizadas"

################################################################################
# Limpiar directorios antiguos
################################################################################

Write-Info "Limpiando directorios antiguos..."

if (Test-Path "src\main\java\$OldPkgPath") {
    Remove-Item -Path "src\main\java\$OldPkgPath" -Recurse -Force
}

if (Test-Path "src\test\java\$OldPkgPath") {
    Remove-Item -Path "src\test\java\$OldPkgPath" -Recurse -Force
}

# Limpiar directorios vacíos
Get-ChildItem -Path "src" -Recurse -Directory | Where-Object { @(Get-ChildItem -Path $_.FullName -Force).Count -eq 0 } | 
    Remove-Item -Force -Recurse -ErrorAction SilentlyContinue

Write-Success "Limpieza completada"

################################################################################
# Configurar Git
################################################################################

Write-Info "Configurando repositorio Git..."

# Eliminar historial anterior
Remove-Item -Path ".git" -Recurse -Force -ErrorAction SilentlyContinue

# Inicializar nuevo repositorio
$null = git init --quiet
git config user.name "Scaffold Bot"
git config user.email "scaffold@nunsys.local"

# Primer commit
git add -A
$null = git commit -q -m "Initial commit: Scaffold de $ProjectName con package $NewPackage" -ErrorAction SilentlyContinue

Write-Success "Repositorio Git inicializado"

# Agregar remoto si se proporcionó
if (-not [string]::IsNullOrEmpty($NewRemote)) {
    Write-Info "Agregando remoto: $NewRemote"
    git remote add origin $NewRemote
    git branch -M main
    try {
        $null = git push -u origin main 2>&1
        Write-Success "Remoto agregado"
    } catch {
        Write-Warning "No se pudo hacer push. Verifica credenciales y permisos."
    }
}

################################################################################
# Resumen final
################################################################################

Pop-Location

Write-Success "Proyecto '$ProjectName' creado exitosamente!"
Write-Host ""
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor $SuccessColor
Write-Host "  Proyecto:  $ProjectName"
Write-Host "  Ubicación: $ProjectPath"
Write-Host "  Package:   $NewPackage"
Write-Host "  Build:     $BuildTool"
if (-not [string]::IsNullOrEmpty($NewRemote)) {
    Write-Host "  Remoto:    $NewRemote"
}
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor $SuccessColor
Write-Host ""
Write-Host "Próximos pasos:" -ForegroundColor $WarningColor
Write-Host "  1. cd $ProjectPath"
if ($BuildTool -eq "gradle") {
    Write-Host "  2. .\gradlew.bat build"
    Write-Host "  3. .\gradlew.bat bootRun"
} else {
    Write-Host "  2. mvnw.cmd clean install"
    Write-Host "  3. mvnw.cmd spring-boot:run"
}
Write-Host ""
