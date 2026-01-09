# Production Orders API

API REST desarrollada con Rails 8.1 para gestionar órdenes de producción con diferentes prioridades, autenticación JWT y autorización basada en roles.

## Características

- 🔐 **Autenticación JWT** con Devise
- 👥 **Autorización basada en roles** (Admin, Responsable, Operario) usando Pundit
- 📦 **STI (Single Table Inheritance)** para órdenes normales y urgentes con auto-increment separado
- 🔍 **Filtros avanzados** con Ransack
- 📄 **Paginación** con Kaminari
- 📧 **Emails automatizados** con Action Mailer
- ⚡ **Background jobs** con Solid Queue
- ✅ **Cobertura completa de tests** con RSpec (111 ejemplos)

## Requisitos Previos

- Ruby 3.4.8 o superior
- Rails 8.1.1
- MySQL 8.0
- Bundler

## Instalación

### 1. Clonar el repositorio

```bash
git clone <repository-url>
cd api-test-rails
```

### 2. Instalar dependencias

```bash
bundle install
```

### 3. Configurar la base de datos

Edita `config/database.yml` con tus credenciales de MySQL:

```yaml
default: &default
  adapter: mysql2
  encoding: utf8mb4
  pool: <%= ENV.fetch("RAILS_MAX_THREADS") { 5 } %>
  username: root
  password: # Tu password de MySQL (dejar vacío si no tiene)
  host: localhost
  socket: /tmp/mysql.sock
```

### 4. Crear y migrar la base de datos

```bash
rails db:create
rails db:migrate
```

### 5. Cargar el schema de Solid Queue

```bash
rails runner "ActiveRecord::Schema.define do load Rails.root.join('db/queue_schema.rb') end"
```

### 6. (Opcional) Cargar datos de prueba

```bash
rails console
```

```ruby
# Crear usuarios de ejemplo
admin = User.create!(email: 'admin@test.com', password: 'password123', name: 'Admin User', role: :admin)
responsable = User.create!(email: 'responsable@test.com', password: 'password123', name: 'Responsable User', role: :responsable)
operario = User.create!(email: 'operario@test.com', password: 'password123', name: 'Operario User', role: :operario)

# Crear órdenes de ejemplo
NormalProductionOrder.create!(
  start_date: Date.today,
  expected_end_date: Date.today + 7.days,
  responsible: responsable,
  status: :pending
)

UrgentProductionOrder.create!(
  start_date: Date.today,
  expected_end_date: Date.today + 5.days,
  deadline: Date.today + 5.days,
  responsible: responsable,
  status: :pending
)
```

## Ejecución del Proyecto

### Iniciar el servidor

```bash
rails server
```

El servidor estará disponible en `http://localhost:3000`

### Iniciar Solid Queue (para background jobs)

En otra terminal:

```bash
bin/jobs
```

## Ejecución de Tests

### Ejecutar todos los tests

```bash
rspec
```

### Ejecutar tests específicos

```bash
# Tests de modelos
rspec spec/models

# Tests de requests (integración)
rspec spec/requests

# Tests de policies (autorización)
rspec spec/policies

# Test específico
rspec spec/models/user_spec.rb
```

### Cobertura actual

```
111 examples, 0 failures

- 47 tests de modelos
- 38 tests de requests
- 26 tests de policies
```

## Documentación del API

### Base URL

```
http://localhost:3000/api/v1
```

### Autenticación

El API usa JWT (JSON Web Tokens) para autenticación. Después de hacer login o signup, recibirás un token que debes incluir en el header `Authorization` de todas las peticiones:

```
Authorization: Bearer <tu_token_jwt>
```

---

## Endpoints

### Autenticación

#### Registro de usuario (Signup)

```http
POST /api/v1/signup
Content-Type: application/json

{
  "user": {
    "email": "nuevo@test.com",
    "password": "password123",
    "password_confirmation": "password123",
    "name": "Nombre Usuario",
    "role": "operario"
  }
}
```

**Respuesta exitosa (201):**
```json
{
  "message": "Signed up successfully",
  "user": {
    "id": 1,
    "email": "nuevo@test.com",
    "name": "Nombre Usuario",
    "role": "operario"
  },
  "token": "eyJhbGciOiJIUzI1NiJ9..."
}
```

#### Login

```http
POST /api/v1/login
Content-Type: application/json

{
  "user": {
    "email": "admin@test.com",
    "password": "password123"
  }
}
```

**Respuesta exitosa (200):**
```json
{
  "message": "Logged in successfully",
  "user": {
    "id": 1,
    "email": "admin@test.com",
    "name": "Admin User",
    "role": "admin"
  },
  "token": "eyJhbGciOiJIUzI1NiJ9..."
}
```

#### Logout

```http
DELETE /api/v1/logout
Authorization: Bearer <token>
```

---

### Órdenes de Producción

#### Listar órdenes (con filtros y paginación)

```http
GET /api/v1/production_orders
Authorization: Bearer <token>
```

**Parámetros opcionales:**
- `page`: Número de página (default: 1)
- `per_page`: Elementos por página (default: 10)
- `q[status_eq]`: Filtrar por status (0=pending, 1=finished, 2=cancelled)
- `q[type_eq]`: Filtrar por tipo (NormalProductionOrder o UrgentProductionOrder)
- `q[start_date_gteq]`: Fecha de inicio mayor o igual
- `q[responsible_id_eq]`: Filtrar por responsable

**Ejemplo con filtros:**
```http
GET /api/v1/production_orders?q[status_eq]=0&q[type_eq]=UrgentProductionOrder&page=1&per_page=5
```

**Respuesta exitosa (200):**
```json
{
  "data": [
    {
      "id": 1,
      "order_number": 1,
      "start_date": "2026-01-08",
      "expected_end_date": "2026-01-15",
      "status": "pending",
      "deadline": "2026-01-13",
      "responsible": {
        "id": 2,
        "name": "Responsable User",
        "email": "responsable@test.com"
      },
      "tasks": []
    }
  ],
  "meta": {
    "current_page": 1,
    "total_pages": 1,
    "total_count": 1,
    "per_page": 10
  }
}
```

#### Ver orden específica

```http
GET /api/v1/production_orders/:id
Authorization: Bearer <token>
```

#### Crear orden

```http
POST /api/v1/production_orders
Authorization: Bearer <token>
Content-Type: application/json

{
  "production_order": {
    "type": "NormalProductionOrder",
    "start_date": "2026-01-08",
    "expected_end_date": "2026-01-15",
    "responsible_id": 2,
    "status": "pending"
  }
}
```

**Crear orden urgente con deadline:**
```json
{
  "production_order": {
    "type": "UrgentProductionOrder",
    "start_date": "2026-01-08",
    "expected_end_date": "2026-01-12",
    "deadline": "2026-01-12",
    "responsible_id": 2,
    "status": "pending"
  }
}
```

**Crear orden con tareas (nested attributes):**
```json
{
  "production_order": {
    "type": "NormalProductionOrder",
    "start_date": "2026-01-08",
    "expected_end_date": "2026-01-15",
    "responsible_id": 2,
    "status": "pending",
    "tasks_attributes": [
      {
        "description": "Tarea 1",
        "expected_end_date": "2026-01-10",
        "status": "pending"
      },
      {
        "description": "Tarea 2",
        "expected_end_date": "2026-01-12",
        "status": "pending"
      }
    ]
  }
}
```

#### Actualizar orden

```http
PATCH /api/v1/production_orders/:id
Authorization: Bearer <token>
Content-Type: application/json

{
  "production_order": {
    "status": "finished"
  }
}
```

#### Eliminar orden

```http
DELETE /api/v1/production_orders/:id
Authorization: Bearer <token>
```

---

### Endpoints Personalizados

#### Estadísticas

```http
GET /api/v1/production_orders/statistics
Authorization: Bearer <token>
```

**Respuesta (200):**
```json
{
  "orders_starting_this_month": 5,
  "urgent_orders_deadline_this_month": 2
}
```

#### Órdenes urgentes con detalles

Retorna órdenes urgentes con información agregada de tareas en una sola consulta SQL.

```http
GET /api/v1/production_orders/urgent_with_details
Authorization: Bearer <token>
```

**Respuesta (200):**
```json
[
  {
    "id": 1,
    "order_number": 1,
    "start_date": "2026-01-08",
    "expected_end_date": "2026-01-15",
    "deadline": "2026-01-13",
    "status": "pending",
    "responsible": {
      "id": 2,
      "name": "Responsable User",
      "email": "responsable@test.com"
    },
    "last_pending_task_date": "2026-01-12",
    "pending_tasks_count": 3,
    "finished_tasks_count": 1,
    "completion_percentage": 25.0
  }
]
```

#### Órdenes urgentes con tareas vencidas

```http
GET /api/v1/production_orders/urgent_with_expired_tasks
Authorization: Bearer <token>
```

---

## Autorización (Pundit)

### Roles y permisos

| Acción | Admin | Responsable | Operario |
|--------|-------|-------------|----------|
| Ver lista de órdenes | ✅ Todas | ✅ Asignadas | ✅ Asignadas |
| Ver orden específica | ✅ Todas | ✅ Asignadas | ✅ Asignadas |
| Crear orden | ✅ | ✅ | ❌ |
| Actualizar orden | ✅ Todas | ✅ Asignadas | ❌ |
| Eliminar orden | ✅ Todas | ✅ Asignadas | ❌ |
| Ver estadísticas | ✅ | ✅ | ❌ |
| Ver órdenes urgentes con detalles | ✅ | ✅ | ❌ |

---

## Background Jobs

### Reporte semanal de órdenes urgentes

El job `SendWeeklyUrgentOrdersReportJob` envía un email semanal a responsables y admins con las órdenes urgentes cuyo deadline está dentro de los próximos 7 días.

**Ejecutar manualmente:**
```ruby
rails console
SendWeeklyUrgentOrdersReportJob.perform_now
```

**Programar (ejemplo con cron):**
```ruby
# En config/initializers/solid_queue.rb o usando whenever gem
```

---

## Estructura del Proyecto

```
app/
├── controllers/
│   └── api/v1/
│       ├── base_controller.rb          # Autenticación JWT manual
│       ├── production_orders_controller.rb
│       ├── registrations_controller.rb
│       └── sessions_controller.rb
├── jobs/
│   └── send_weekly_urgent_orders_report_job.rb
├── mailers/
│   └── urgent_orders_mailer.rb
├── models/
│   ├── jwt_denylist.rb
│   ├── normal_production_order.rb      # STI
│   ├── production_order.rb             # STI base
│   ├── task.rb
│   ├── urgent_production_order.rb      # STI
│   └── user.rb
├── policies/
│   ├── application_policy.rb
│   └── production_order_policy.rb
└── views/
    └── urgent_orders_mailer/
        ├── weekly_report.html.erb
        └── weekly_report.text.erb

spec/
├── factories/
│   ├── production_orders.rb
│   ├── tasks.rb
│   └── users.rb
├── models/
│   ├── production_order_spec.rb
│   ├── task_spec.rb
│   ├── urgent_production_order_spec.rb
│   └── user_spec.rb
├── policies/
│   └── production_order_policy_spec.rb
└── requests/
    └── api/v1/
        ├── authentication_spec.rb
        └── production_orders_spec.rb
```

---

## Tecnologías Utilizadas

- **Rails 8.1.1** - Framework web
- **MySQL 8.0** - Base de datos
- **Devise** - Autenticación
- **Devise-JWT** - Tokens JWT
- **Pundit** - Autorización
- **Ransack** - Filtros avanzados
- **Kaminari** - Paginación
- **Solid Queue** - Background jobs (Rails 8 default)
- **Action Mailer** - Envío de emails
- **RSpec** - Testing framework
- **FactoryBot** - Test fixtures
- **Faker** - Datos de prueba
- **Shoulda Matchers** - Matchers para RSpec
- **DatabaseCleaner** - Limpieza de BD en tests

---

## Notas Técnicas

### STI con Auto-increment Separado

Las órdenes normales y urgentes usan Single Table Inheritance (STI) pero mantienen numeración independiente:

```ruby
# NormalProductionOrder: 1, 2, 3...
# UrgentProductionOrder: 1, 2, 3...
```

Implementado mediante callback `before_validation :set_order_number` que usa `self.class.maximum(:order_number)`.

### Autenticación JWT Manual

Debido a incompatibilidades entre Devise-JWT y Rails 8 namespaces, la autenticación se implementó manualmente:

- **Generación de token**: `Warden::JWTAuth::UserEncoder`
- **Validación de token**: `JWT.decode` en `BaseController#authenticate_user!`

### Solid Queue vs Sidekiq

Rails 8 usa Solid Queue por defecto (no requiere Redis), a diferencia de versiones anteriores que usaban Sidekiq.

---

## Ejemplos de Uso con cURL

### Login y guardar token

```bash
# Login
TOKEN=$(curl -X POST http://localhost:3000/api/v1/login \
  -H "Content-Type: application/json" \
  -d '{"user":{"email":"admin@test.com","password":"password123"}}' \
  | jq -r '.token')

echo $TOKEN
```

### Crear orden con el token

```bash
curl -X POST http://localhost:3000/api/v1/production_orders \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -d '{
    "production_order": {
      "type": "UrgentProductionOrder",
      "start_date": "2026-01-08",
      "expected_end_date": "2026-01-15",
      "deadline": "2026-01-13",
      "responsible_id": 2,
      "status": "pending"
    }
  }'
```

### Listar con filtros

```bash
curl -X GET "http://localhost:3000/api/v1/production_orders?q[status_eq]=0&page=1&per_page=5" \
  -H "Authorization: Bearer $TOKEN"
```

---

## Licencia

Este proyecto es una prueba técnica de Kiuey

---

## Autor

Desarrollado con Rails 8.1 y siguiendo las mejores prácticas de la comunidad hecho por Jorge Montañez
