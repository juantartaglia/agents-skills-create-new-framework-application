#!/bin/bash

################################################################################
# Scaffold Script - Nunsys Framework
# 
# Automatiza la creación de nuevos proyectos Spring Boot clonando un repositorio
# base y personalizándolo con nuevos nombres de paquete y proyecto.
#
# Soporta tanto pom.xml (Maven) como build.gradle/settings.gradle (Gradle)
################################################################################

set -euo pipefail

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Variables por defecto
TARGET_DIR="."
NEW_REMOTE_URL=""
OLD_PACKAGE=""
BUILD_TOOL=""  # Detectado automáticamente

################################################################################
# Funciones de utilidad
################################################################################

print_usage() {
    cat << EOF
Uso: $0 --base-repo <URL> --project-name <NOMBRE> --new-package <PACKAGE> [OPCIONES]

Parametros requeridos:
  --base-repo      URL del repositorio base a clonar
  --project-name   Nombre del nuevo proyecto (kebab-case)
  --new-package    Package Java base (ej: com.nunsys.proyecto)

Parametros opcionales:
  --target-dir     Directorio destino (default: actual)
  --new-remote     URL remota para el nuevo repositorio
  --old-package    Package original (detectado automáticamente si no se proporciona)
  -h, --help       Mostrar esta ayuda

Ejemplo:
  $0 --base-repo https://github.com/empresa/framework.git \\
     --project-name mi-proyecto \\
     --new-package com.empresa.miproyecto

EOF
}

log_info() {
    echo -e "${BLUE}ℹ${NC}  $1"
}

log_success() {
    echo -e "${GREEN}✅${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}⚠${NC}  $1"
}

log_error() {
    echo -e "${RED}❌${NC} $1" >&2
}

die() {
    log_error "$1"
    exit 1
}

################################################################################
# Parsing de argumentos
################################################################################

BASE_REPO_URL=""
PROJECT_NAME=""
NEW_PACKAGE=""

while [[ $# -gt 0 ]]; do
    case $1 in
        --base-repo)
            BASE_REPO_URL="$2"
            shift 2
            ;;
        --project-name)
            PROJECT_NAME="$2"
            shift 2
            ;;
        --new-package)
            NEW_PACKAGE="$2"
            shift 2
            ;;
        --target-dir)
            TARGET_DIR="$2"
            shift 2
            ;;
        --new-remote)
            NEW_REMOTE_URL="$2"
            shift 2
            ;;
        --old-package)
            OLD_PACKAGE="$2"
            shift 2
            ;;
        -h|--help)
            print_usage
            exit 0
            ;;
        *)
            log_error "Opción desconocida: $1"
            print_usage
            exit 1
            ;;
    esac
done

# Validar parámetros requeridos
[[ -z "$BASE_REPO_URL" ]] && die "Falta --base-repo"
[[ -z "$PROJECT_NAME" ]] && die "Falta --project-name"
[[ -z "$NEW_PACKAGE" ]] && die "Falta --new-package"

# Validar que git esté disponible
command -v git >/dev/null 2>&1 || die "git no está instalado"

################################################################################
# Validaciones previas
################################################################################

log_info "Validando parámetros..."

# Validar que el directorio destino exista
[[ -d "$TARGET_DIR" ]] || die "Directorio destino no existe: $TARGET_DIR"

# Validar que no exista ya el proyecto
PROJECT_PATH="$TARGET_DIR/$PROJECT_NAME"
if [[ -d "$PROJECT_PATH" ]]; then
    log_warning "El directorio '$PROJECT_PATH' ya existe"
    read -p "¿Sobreescribir? (s/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Ss]$ ]]; then
        die "Operación cancelada"
    fi
    rm -rf "$PROJECT_PATH"
fi

################################################################################
# Clonar repositorio base
################################################################################

log_info "Clonando repositorio base: $BASE_REPO_URL"
if ! git clone --quiet "$BASE_REPO_URL" "$PROJECT_PATH" 2>/dev/null; then
    die "Fallo al clonar repositorio. Verifica URL y credenciales."
fi
log_success "Repositorio clonado"

cd "$PROJECT_PATH"

################################################################################
# Detectar herramienta de build y package original
################################################################################

log_info "Detectando configuración del proyecto..."

if [[ -f "build.gradle" ]] || [[ -f "build.gradle.kts" ]]; then
    BUILD_TOOL="gradle"
    GRADLE_FILE=$(ls build.gradle* 2>/dev/null | head -1)
    
    # Detectar package original desde build.gradle
    if [[ -z "$OLD_PACKAGE" ]]; then
        OLD_PACKAGE=$(grep -m1 "^group\s*=" "$GRADLE_FILE" | sed "s/group\s*=\s*['\"]//;s/['\"].*//" || echo "")
        [[ -z "$OLD_PACKAGE" ]] && die "No se pudo detectar package en $GRADLE_FILE. Usa --old-package"
    fi
    
elif [[ -f "pom.xml" ]]; then
    BUILD_TOOL="maven"
    
    # Detectar package original desde pom.xml
    if [[ -z "$OLD_PACKAGE" ]]; then
        OLD_PACKAGE=$(grep -m1 "<groupId>" pom.xml | sed 's/<[^>]*>//g' | xargs || echo "")
        [[ -z "$OLD_PACKAGE" ]] && die "No se pudo detectar groupId en pom.xml. Usa --old-package"
    fi
else
    die "No se detectó build.gradle ni pom.xml. ¿Repositorio base válido?"
fi

log_success "Build tool: $BUILD_TOOL"
log_info "Package original: $OLD_PACKAGE"
log_info "Package nuevo: $NEW_PACKAGE"

################################################################################
# Refactorizar configuración según build tool
################################################################################

if [[ "$BUILD_TOOL" == "gradle" ]]; then
    log_info "Actualizando configuración Gradle..."
    
    # Obtener nombre de artifact original del settings.gradle
    OLD_ARTIFACT=$(grep "rootProject.name" settings.gradle | sed "s/rootProject.name\s*=\s*['\"]//;s/['\"].*//" || echo "")
    
    # Actualizar settings.gradle
    sed -i "s/rootProject.name\s*=\s*['\"].*['\"]/rootProject.name = '$PROJECT_NAME'/" settings.gradle
    
    # Actualizar build.gradle
    sed -i "s/^group\s*=\s*['\"].*['\"]/group = '$NEW_PACKAGE'/" $GRADLE_FILE
    sed -i "s/mainClass\s*=\s*['\"].*['\"]/$OLD_PACKAGE/mainClass = '$OLD_PACKAGE.${PROJECT_NAME^}Application'/" $GRADLE_FILE || true
    
    log_success "Archivos Gradle actualizados"
    
elif [[ "$BUILD_TOOL" == "maven" ]]; then
    log_info "Actualizando configuración Maven..."
    
    # Obtener artifact original
    OLD_ARTIFACT=$(grep -m1 "<artifactId>" pom.xml | sed 's/<[^>]*>//g' | xargs || echo "")
    
    # Actualizar pom.xml
    sed -i "s/<groupId>$OLD_PACKAGE<\/groupId>/<groupId>$NEW_PACKAGE<\/groupId>/" pom.xml
    sed -i "s/<artifactId>.*<\/artifactId>/<artifactId>${PROJECT_NAME}<\/artifactId>/" pom.xml
    
    log_success "Archivo pom.xml actualizado"
fi

################################################################################
# Refactorizar estructura Java
################################################################################

log_info "Refactorizando estructura Java..."

# Convertir package a path
OLD_PKG_PATH=$(echo "$OLD_PACKAGE" | tr '.' '/')
NEW_PKG_PATH=$(echo "$NEW_PACKAGE" | tr '.' '/')

# Crear nueva estructura de directorios
mkdir -p "src/main/java/$NEW_PKG_PATH"
mkdir -p "src/test/java/$NEW_PKG_PATH"

# Mover archivos Java
if [[ -d "src/main/java/$OLD_PKG_PATH" ]]; then
    find "src/main/java/$OLD_PKG_PATH" -type f -name "*.java" \
        -exec cp {} "src/main/java/$NEW_PKG_PATH/" \;
fi

if [[ -d "src/test/java/$OLD_PKG_PATH" ]]; then
    find "src/test/java/$OLD_PKG_PATH" -type f -name "*.java" \
        -exec cp {} "src/test/java/$NEW_PKG_PATH/" \;
fi

log_success "Estructura Java creada"

################################################################################
# Refactorizar contenido de archivos
################################################################################

log_info "Actualizando referencias en archivos..."

# Archivos a procesar
FILES_TO_PROCESS=$(find . -type f \( \
    -name "*.java" \
    -o -name "*.properties" \
    -o -name "*.yml" \
    -o -name "*.yaml" \
    -o -name "*.xml" \
    -o -name "*.gradle" \
    -o -name "*.gradle.kts" \
    \) -not -path "./.git/*" -not -path "./build/*" -not -path "./.gradle/*")

# Reemplazar referencias de package
OLD_PKG_ESCAPED=$(echo "$OLD_PACKAGE" | sed 's/\./\\./g')
NEW_PKG_ESCAPED=$(echo "$NEW_PACKAGE" | sed 's/\./\\./g')

echo "$FILES_TO_PROCESS" | while read -r file; do
    if [[ -f "$file" ]]; then
        sed -i "s/${OLD_PKG_ESCAPED}/${NEW_PKG_ESCAPED}/g" "$file"
    fi
done

log_success "Referencias actualizadas"

################################################################################
# Limpiar directorio antiguo
################################################################################

log_info "Limpiando directorios antiguos..."

if [[ -d "src/main/java/$OLD_PKG_PATH" ]] && [[ "$OLD_PKG_PATH" != "$NEW_PKG_PATH" ]]; then
    rm -rf "src/main/java/$OLD_PKG_PATH"
fi

if [[ -d "src/test/java/$OLD_PKG_PATH" ]] && [[ "$OLD_PKG_PATH" != "$NEW_PKG_PATH" ]]; then
    rm -rf "src/test/java/$OLD_PKG_PATH"
fi

# Limpiar directorios vacíos
find src -type d -empty -delete 2>/dev/null || true

log_success "Limpieza completada"

################################################################################
# Configurar Git
################################################################################

log_info "Configurando repositorio Git..."

# Eliminar historial anterior
rm -rf .git

# Inicializar nuevo repositorio
git init --quiet
git config user.name "Scaffold Bot"
git config user.email "scaffold@nunsys.local"

# Primer commit
git add -A
git commit -q -m "Initial commit: Scaffold de $PROJECT_NAME con package $NEW_PACKAGE" || true

log_success "Repositorio Git inicializado"

# Agregar remoto si se proporcionó
if [[ -n "$NEW_REMOTE_URL" ]]; then
    log_info "Agregando remoto: $NEW_REMOTE_URL"
    git remote add origin "$NEW_REMOTE_URL"
    git branch -M main
    git push -u origin main || log_warning "No se pudo hacer push. Verifica credenciales y permisos."
    log_success "Remoto agregado"
fi

################################################################################
# Resumen final
################################################################################

log_success "Proyecto '$PROJECT_NAME' creado exitosamente!"
echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}  Proyecto:  ${NC}$PROJECT_NAME"
echo -e "${GREEN}  Ubicación: ${NC}$PROJECT_PATH"
echo -e "${GREEN}  Package:   ${NC}$NEW_PACKAGE"
echo -e "${GREEN}  Build:     ${NC}$BUILD_TOOL"
if [[ -n "$NEW_REMOTE_URL" ]]; then
    echo -e "${GREEN}  Remoto:    ${NC}$NEW_REMOTE_URL"
fi
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${YELLOW}Próximos pasos:${NC}"
echo "  1. cd $PROJECT_PATH"
if [[ "$BUILD_TOOL" == "gradle" ]]; then
    echo "  2. ./gradlew build"
    echo "  3. ./gradlew bootRun"
else
    echo "  2. ./mvnw clean install"
    echo "  3. ./mvnw spring-boot:run"
fi
echo ""
