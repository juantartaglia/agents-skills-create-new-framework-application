# Guía de Implementación - Create New Framework Application Skill

## 🚀 Instrucciones para Usar esta Skill

### Para el Agente (GitHub Copilot)

1. **Detectar Contexto**: 
   - Usuario menciona "nuevo proyecto", "nueva app", "scaffolding", "clonar base"
   - Proyectos Spring Boot o proyectos familiares con framework base Git

2. **Recopilar Información** usando `vscode_askQuestions`:
   ```
   ¿Cuál es la URL del repositorio base del framework?
   ¿Cuál es el nombre del nuevo proyecto?
   ¿Cuál es el package Java base para el nuevo proyecto?
   ¿URL remota para el nuevo repositorio? (opcional)
   ```

3. **Detectar Sistema Operativo**:
   - Si Windows → Usar `scaffold.ps1`
   - Si Linux/macOS → Usar `scaffold.sh`

4. **Ejecutar Script**:
   - Usar `run_in_terminal` para ejecutar con los parámetros recopilados
   - Capturar output y reportar resultado

5. **Validar Resultado**:
   - Verificar que se creó la carpeta del proyecto
   - Verificar que los archivos tienen el nuevo package
   - Reportar información de próximos pasos

### Validaciones de Entrada

```
PROJECT_NAME:
  - Debe estar en kebab-case (mi-proyecto, user-service)
  - Longitud 3-50 caracteres
  - Solo letras, números y guiones (sin espacios)

NEW_PACKAGE:
  - Formato: com.empresa.proyecto (separado por puntos)
  - Mínimo 3 partes (com.algo.proyecto)
  - Solo letras, números, guiones bajos

BASE_REPO_URL:
  - URL Git válida HTTP/HTTPS
  - Debe ser accesible sin autenticación OR usuario proporciona credenciales
```

---

## 🔧 Flujo Detallado de Ejecución

```mermaid
graph TD
    A[Usuario solicita nuevo proyecto] -->|Recopila parámetros| B[vscode_askQuestions]
    B --> C[Valida entradas]
    C -->|Error| D[Muestra error y solicita corrección]
    D --> B
    C -->|OK| E{Detecta SO}
    E -->|Windows| F[run_in_terminal: scaffold.ps1]
    E -->|Linux/macOS| G[run_in_terminal: scaffold.sh]
    F --> H[Script ejecuta todas las transformaciones]
    G --> H
    H -->|Éxito| I[Reporta resultado con próximos pasos]
    H -->|Error| J[Captura error y reporta a usuario]
    I --> K[FIN - Proyecto listo]
    J --> L[FIN - Usuario debe corregir]
```

---

## 📝 Template de Interacción

```
Usuario: "Necesito crear un nuevo microservicio para gestión de usuarios"

Agente:
1. Entiende que necesita scaffold de nuevo proyecto
2. Hace preguntas:
   - "¿Cuál es la URL del repositorio base?"
   - "¿Cómo se llamará el proyecto? (ej: user-management)"
   - "¿Package Java? (ej: com.empresa.usermanagement)"
   - "¿Remoto en GitHub? (opcional)"

3. Valida respuestas:
   - URL formato correcto y accesible
   - PROJECT_NAME en kebab-case
   - PACKAGE formato com.x.y

4. Ejecuta script apropiado para el SO:
   ```powershell
   # Windows
   & .github\scripts\scaffold.ps1 -BaseRepo "..." -ProjectName "user-management" ...
   ```
   ```bash
   # Linux/macOS
   bash .github/scripts/scaffold.sh --base-repo "..." --project-name "user-management" ...
   ```

5. Reporta:
   ✅ Proyecto 'user-management' creado en '...'
   
   📍 Ubicación: c:\projects\user-management
   📦 Package:   com.empresa.usermanagement
   🏗️  Arquitectura: Hexagonal + Spring Boot + Spring Modulith
   
   Próximos pasos:
   1. cd c:\projects\user-management
   2. .\gradlew.bat build
   3. .\gradlew.bat bootRun

6. Ofrece crear módulos:
   "¿Deseas crear módulos específicos dentro del proyecto? 
    Puedo usar la skill 'nunsys-create-module-api' para agregar módulos..."
```

---

## 🛡️ Manejo de Errores Comunes

### Error: git no encontrado
```
Mensaje: "git no está instalado"
Acción: 
  1. Informar al usuario
  2. Proporcionar enlace de descarga: https://git-scm.com
  3. Pedir que reintente después de instalar
```

### Error: URL de repositorio inválida
```
Mensaje: "Fallo al clonar repositorio. Verifica URL y credenciales."
Acción:
  1. Mostrar URL que se intentó clonar
  2. Pedir que verifique:
     - URL correcta
     - Repositorio es público o usuario tiene acceso
     - Credenciales de Git configuradas (si es privado)
  3. Ofrecer reintentarlo con URL correcta
```

### Error: Directorio ya existe
```
Mensaje: "El directorio 'x' ya existe. ¿Sobreescribir?"
Acción:
  1. Script pide confirmación interactivamente
  2. Si usuario dice "no":
     - Script cancela
     - Solicitar nombre diferente
  3. Si usuario dice "sí":
     - Script procede a limpiar y recrear
```

### Error: Package no detectado automáticamente
```
Mensaje: "No se pudo detectar package en build.gradle. Usa --old-package"
Acción:
  1. Pedir al usuario que especifique el package original
  2. Reintentarcon parámetro --old-package
  3. Persistir el parámetro para futura referencia
```

---

## ✨ Mejores Prácticas

### Para Nombres de Proyecto
✅ Correcto:
```
- user-service
- payment-api
- order-management
- api-gateway
```

❌ Incorrecto:
```
- UserService (PascalCase)
- user_service (snake_case)
- user service (con espacio)
- userService (camelCase)
```

### Para Packages Java
✅ Correcto:
```
- com.empresa.userservice
- com.startup.paymentapi
- com.company.ordermanagement
```

❌ Incorrecto:
```
- userservice (sin dominio)
- com-empresa-userservice (con guiones)
- com.empresa.UserService (con mayúsculas)
```

### Remoto en GitHub
✅ Con remoto:
```
- Proyecto sincronizado automáticamente
- Push inicial hecho
- Listo para colaboración en equipo
```

❌ Sin remoto:
```
- Proyecto local solamente
- Requiere crear repo manualmente después
- No hay sincronización automática
```

---

## 📊 Flujo de QA Esperado

Después de scaffold, validar:

```
☑ Proyecto creado en ubicación correcta
☑ Estructura de directorio válida (src/main/java, src/test/java, etc.)
☑ Archivo build.gradle actualizado con nuevo package
☑ Archivo settings.gradle con nombre correcto
☑ Archivos Java compilables (sin errores de package)
☑ Repositorio Git inicializado
☑ Remoto agregado (si se proporcionó URL)
☑ Primer commit presente
☑ README.md o documentación pertenece a la aplicación

Comando de validación:
  cd <PROJECT_LOCATION>
  ./gradlew clean build -x test  # Compilar sin ejecutar tests
```

---

## 🔒 Consideraciones de Seguridad

1. **Validar URLs**: Confirmar que el repositorio base es confiable
2. **Credenciales Git**: Nunca pasar credenciales en parámetros explícitos
3. **Permisos**: El usuario debe tener permisos de escritura en el directorio
4. **Historial**: Los scripts limpian el historial `.git` del repo base
5. **Acceso al remoto**: Verificar que usuario tiene credenciales Git configuradas

---

## 📚 Referencias

- Script Bash: `.github/scripts/scaffold.sh`
- Script PowerShell: `.github/scripts/scaffold.ps1`
- Skill Definition: `.github/skills/create-new-framework-application/SKILL.md`
- Framework Base: Definido por usuario en `BASE_REPO_URL`
