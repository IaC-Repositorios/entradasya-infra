# Investigación Técnica: Tenable Cybersecurity vs. CyberLens en DevSecOps

## 1. Visión General

### Tenable Cybersecurity (Tenable One / Nessus / Terrascan)
**Tenable** es una plataforma empresarial líder en gestión de exposición cibernética (*Exposure Management*). Su ecosistema abarca desde el escaneo clásico de vulnerabilidades de red e infraestructura (**Nessus**) hasta la plataforma unificada **Tenable One** y análisis de seguridad en la nube/código (**Tenable Cloud Security** e IaC con **Terrascan**).
* **Priorización basada en riesgo (VPR - *Vulnerability Priority Rating*):** combina CVSS con inteligencia de amenazas reales, disponibilidad de exploits y contexto del activo para priorizar qué parchear primero.
* **Cobertura en contenedores y DevSecOps:** escanea imágenes en registros, hosts Docker/Kubernetes, configuraciones IaC (Terraform, Dockerfiles, manifiestos K8s) y cumplimiento normativo (CIS Benchmarks).

### CyberLens
**CyberLens** se enfoca en **auditoría, descubrimiento de superficie de ataque externa (EASM)**, evaluación de aplicaciones web/APIs y servicios especializados de **pentesting / monitoreo SOC**.
* **Enfoque de superficie expuesta:** identifica activos expuestos a Internet (dominios, subdominios, APIs, puertos abiertos, certificados TLS, encabezados HTTP de seguridad y configuraciones expuestas) desde la perspectiva de un atacante externo.
* **Validación continua y pruebas ofensivas:** complementa los escáneres automáticos con verificación de hallazgos explotables en APIs, gateways y aplicaciones web antes y después del despliegue.

---

## 2. Tabla Comparativa

| Criterio | Tenable (Tenable One / Nessus / Cloud Security) | CyberLens |
|---|---|---|
| **Categoría principal** | Gestión integral de vulnerabilidades y exposición (*VM / CNAPP*) | Auditoría de superficie externa, pentesting web/API y servicios SOC |
| **Foco de análisis** | Hosts, redes internas, contenedores, registros, cloud e IaC | Perímetro expuesto, aplicaciones web, APIs REST/GraphQL y postura externa |
| **Métrica de priorización** | **VPR** (*Vulnerability Priority Rating*) + CVSS + contexto del activo | Severidad de explotabilidad web/API, impacto de negocio y hallazgos validados |
| **Integración CI/CD** | Escaneo IaC (Terrascan), imágenes de contenedor y políticas antes del push | Pruebas dinámicas (DAST) y auditorías sobre entornos desplegados (staging/prod) |
| **Detección en infraestructura** | Muy alta (CVEs de SO, paquetes, kernels, CIS Benchmarks con Nessus) | Enfocada en servicios expuestos, misconfigurations de gateway y endpoints |
| **Perfil de uso en equipo** | Equipos DevSecOps / SecOps / Cumplimiento corporativo | Equipos AppSec / Red Team / SOC enfocados en perímetro y APIs |

---

## 3. Ubicación en la Cadena de Suministro DevSecOps (Caso EntradasYa)

En una arquitectura de microservicios como **EntradasYa** (`web` Nginx en el borde + 7 backends internos en red privada `intranet`):

1. **Fase Pre-Despliegue (Build / IaC / Registry):**
   * Se cubren código, dependencias, Dockerfiles e imágenes con herramientas de pipeline (**Gitleaks, Semgrep, OSV-Scanner, Hadolint, Checkov, Trivy, Grype, Syft, Cosign**).
   * **Tenable (Cloud Security / Terrascan)** encaja aquí reforzando la gobernanza centralizada: auditoría de IaC/Dockerfiles, inventario de CVEs en imágenes del registry con priorización VPR y cumplimiento CIS del host Docker.
2. **Fase Post-Despliegue / Perímetro y Runtime:**
   * **En runtime interno del host:** **Falco** vigila llamadas al sistema (`exec`, lectura de `/etc/shadow`, escrituras en `/etc`) dentro de la red `intranet`.
   * **Hacia el perímetro expuesto (`web` / API Gateway Nginx en puerto `8080`):** **CyberLens** encaja evaluando la superficie externa accesible por los clientes: validar que rutas internas (`/api/payments`, `/api/notifications`, `/api/.../internal/`) sigan bloqueadas desde afuera, comprobar cabeceras HTTP, TLS y detectar vulnerabilidades web/API en tiempo de ejecución.

**Conclusión:** Tenable y CyberLens **no son excluyentes sino complementarios**: Tenable aporta visibilidad profunda y priorización VPR sobre infraestructura, contenedores e IaC; CyberLens aporta visión ofensiva sobre la superficie web/API expuesta al usuario final.
