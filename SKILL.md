---
name: create-new-framework-application
description: >
  Scaffolding completo para nuevos proyectos Spring Boot/Nunsys a partir del repositorio base.
  Usa cuando: crear nuevo proyecto, inicializar app, scaffolding de microservicio, clonar 
  framework base, "nuevo proyecto", "nueva app", "clonar base", "template Spring Boot" o 
  cualquier variación de "quiero crear un nuevo microservicio/servicio".
---

# Create New Framework Application Skill

Automatiza la creación de nuevos proyectos Spring Boot clonando un repositorio base (Maven o Gradle)
y personalizándolo completamente con nuevos nombres de paquete, proyecto y configuración.

---

## Información requerida
🎯 Cuándo Usar Esta Skill

Use cuando:
- Usuario solicita crear **nuevo proyecto**
- Menciona **inicializar una nueva app**
- Pide **scaffolding de microservicio**
- Quiere **clonar el framework base** para nuevo servicio
- Dice "**nuevo proyecto**", "**nueva app**", "**template Spring Boot**"
- Cualquier variación de "**quiero un nuevo microservicio**"

## 📋 Información Requerida

Recopile del usuario (o dedúcela del contexto):

| Parámetro | Variable | Ejemplo | Requerido |
|---|---|---|---|
| URL del repositorio base | BASE_REPO_URL | https://github.com/juantartaglia/framework-basecode.git | Sí |
| Nombre del nuevo proyecto | PROJECT_NAME | mi-proyecto | Sí |
| Package Java nuevo | NEW_PACKAGE | com.empresa.miproyecto | Sí |
| Directorio destino | TARGET_DIR | /path/to/dir | No |
| URL remota | NEW_REMOTE_URL | https://github.com/empresa/mi-proyecto.git | No |

### Paso 1: Recopilación de Parámetros
Recopila información del usuario mediante `vscode_askQuestions`:
- URL del repositorio base (utiliza por defecto https://github.com/juantartaglia/framework-basecode.git y valida su utilización)
- Nombre del nuevo proyecto (validar formato kebab-case)
- Package Java nuevo (validar formato)
- Directorio destino (opcional)
- URL remota (opcional)

### Paso 2: Seleccionar Script Apropiado
Detecta el SO del usuario:
- **Windows**: Usar `scaffold.ps1` con PowerShell
- **macOS/Linux**: Usar `scaffold.sh` con Bash

### Paso 3: Ejecutar Script
Ejecuta el script con los parámetros recopilados:

**Bash (Linux/macOS):**
```bash
bash .github/scripts/scaffold.sh \
  --base-repo    "<BASE_REPO_URL>" \
  --project-name "<PROJECT_NAME>" \
  --new-package  "<NEW_PACKAGE>" \
  --target-dir   "<TARGET_DIR>" \
  --new-remote   "<NEW_REMOTE_URL>"
```

**PowerShell (Windows):**
```powershell
& .github\scripts\scaffold.ps1 `
  -BaseRepo "<BASE_REPO_URL>" `
  -ProjectName "<PROJECT_NAME>" `
  -NewPackage "<NEW_PACKAGE>" `
  -TargetDir "<TARGET_DIR>" `
  -NewRemote "<NEW_REMOTE_URL>"
```

### Paso 4: Reportar Resultado
Muestra resumen y próximos pasos

---

## 🛠️ Qué Hacen los Scripts

Ambos scripts (Bash y PowerShell) automaticen:

1. **Validación**
   - Verifica que `git` esté disponible
   - Valida que el directorio destino exista
   - Verifica que el proyecto no exista (o pregunta si sobreescribir)

2. **Clonación**
   - Clona `BASE_REPO_URL` en `TARGET_DIR/PROJECT_NAME`

3. **Detección Automática**
   - Detecta si es proyecto **Maven** (pom.xml) o **Gradle** (build.gradle/settings.gradle)
   - Detecta automáticamente el package base original (`OLD_PACKAGE`)
   - Identifica el artifact ID original

4. **Refactorización**
   - Actualiza `pom.xml` para Maven o `build.gradle`/`settings.gradle` para Gradle
   - Crea nueva estructura de directorios Java (`src/main/java/<NEW_PACKAGE>`)
   - Copia archivos Java al nuevo location
   - Actualiza **todas las referencias** del package viejo al nuevo en:
     - Archivos `.java`
     - Archivos `.properties`
     - Archivos `.yml` / `.yaml`
     - Archivos `.xml`
     - Archivos `.gradle` / `.gradle.kts`

5. **Limpieza**
   - Elimina el directorio antiguo del package
   - Limpia directorios vacíos
   - Remueve archivos temporales

6. **Configuración Git**
   - Elimina historial anterior (`.git`)
   - Inicializa nuevo repositorio Git
   - Crea primer commit con mensaje descriptivo
   - Agrega remoto y hace push si `NEW_REMOTE_URL` fue provided

---

## ✅ Output Esperado

Al completar con éxito:

```
✅ Proyecto 'mi-proyecto' creado exitosamente!

═══════════════════════════════════════════════════════════
  Proyecto:  mi-proyecto
  Ubicación: /path/to/mi-proyecto
  Package:   com.empresa.miproyecto
  Build:     gradle
  Remoto:    https://github.com/empresa/mi-proyecto.git
═══════════════════════════════════════════════════════════

Próximos pasos:
  1. cd /path/to/mi-proyecto
  2. ./gradlew build
  3. ./gradlew bootRun
```

---

## 🚨 Manejo de Errores Robusto

| Error | Causa | Acción |
|-------|-------|--------|
| `git` no disponible | Git no instalado | Indica al usuario que instale git |
| Fallo al clonar | URL inválida/auth requerida | Muestra error de git, pide verificar URL y credenciales |
| Directorio existe | Proyecto ya está presente | Pregunta si sobreescribir o cancelar |
| Package no detectado | build tool inválido | Pide especificar `--old-package` manualmente |
| Fallo en push | Permisos insuficientes | Advierte y continúa, proyecto local está OK |

---

## 📚 Complementarias Skills

Después de ejecutar `create-new-framework-application`:
- Usar **`nunsys-create-module-api`** para agregar módulos al proyecto creado
- Usar **`suggest-fix-issue`** si hay problemas con el scaffold

---

## 🎓 Casos de Uso

### Caso 1: Crear proyecto Gradle simple
```
Usuario: "Quiero un nuevo proyecto Spring Boot"
→ Recopila parámetros
→ Ejecuta scaffold.sh/scaffold.ps1
→ Proyecto Gradle con package personalizado
```

### Caso 2: Crear proyecto con remoto
```
Usuario: "Crear nuevo microservicio user-service en GitHub"
→ Solicita URL del repositorio remoto
→ Ejecuta scaffold con --new-remote
→ Push automático a GitHub completado
```

### Caso 3: Crear múltiples proyectos
```
Usuario: "Quiero crear 3 módulos independientes"
→ Ejecutar skill 3 veces con diferentes nombres/packages
→ Todos heredan estructura del framework base
```
  cd <TARGET_DIR>/<PROJECT_NAME>
  ./mvnw spring-boot:run
```

---

## Manejo de errores

| Error | Acción |
|---|---|
| `git` no disponible | Indica al usuario que instale git y reintente |
| Fallo al clonar (auth/URL inválida) | Muestra el error de git y pide verificar la URL y credenciales |
| Package original no detectado en pom.xml | Pide al usuario que lo especifique manualmente con `--old-package` |
| Directorio destino ya existe | Pregunta si sobreescribir o elegir otro nombre |