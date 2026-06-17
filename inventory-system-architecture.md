# Inventory Management System - Software Architecture Document

**Version:** 1.0  
**Date:** May 12, 2026  
**Author:** Senior Software Architect  
**Client:** Professional Inventory Management Solution

---

## Table of Contents

1. [System Overview](#1-system-overview)
2. [System Architecture](#2-system-architecture)
3. [Database Design](#3-database-design)
4. [API Architecture](#4-api-architecture)
5. [Frontend Architecture](#5-frontend-architecture)
6. [Backend Architecture](#6-backend-architecture)
7. [Authentication & Authorization](#7-authentication--authorization)
8. [Security Best Practices](#8-security-best-practices)
9. [Deployment Architecture](#9-deployment-architecture)
10. [Technology Stack](#10-technology-stack)
11. [Project Structure](#11-project-structure)
12. [Coding Standards](#12-coding-standards)
13. [Scalability Strategy](#13-scalability-strategy)
14. [Testing Strategy](#14-testing-strategy)
15. [Monitoring & Maintenance](#15-monitoring--maintenance)

---

## 1. System Overview

### 1.1 Purpose
A multi-user, role-based inventory management system designed for retail/shop businesses to manage products, track sales, monitor stock levels, and generate business reports.

### 1.2 Key Objectives
- **Real-time Inventory Tracking**: Live stock updates across all users
- **Role-Based Access Control**: Owner and Staff with distinct permissions
- **Mobile-First Design**: Optimized for handheld devices and tablets
- **Scalability**: Support growth from single shop to multi-location
- **Security**: Enterprise-grade authentication and data protection
- **Performance**: Sub-second response times for critical operations

### 1.3 System Actors

#### Owner (Administrator)
- Full system access
- User management (add/remove staff)
- Complete inventory control
- Financial reports and analytics
- System configuration
- Export capabilities

#### Staff
- Product lookup and search
- Stock updates
- Sales recording
- Limited reporting
- Barcode scanning
- No user management
- No data export

---

## 2. System Architecture

### 2.1 High-Level Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     PRESENTATION LAYER                       │
│  ┌────────────────────────────────────────────────────┐    │
│  │          Flutter Mobile Application                 │    │
│  │  (Android / iOS / Web - Mobile-First Design)       │    │
│  └────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────┘
                            ▼
                    HTTPS / REST API
                            ▼
┌─────────────────────────────────────────────────────────────┐
│                    APPLICATION LAYER                         │
│  ┌────────────────────────────────────────────────────┐    │
│  │        Next.js API Routes (Serverless)             │    │
│  │  ┌──────────┬──────────┬──────────┬─────────┐    │    │
│  │  │  Auth    │ Products │  Sales   │ Reports │    │    │
│  │  │ Service  │ Service  │ Service  │ Service │    │    │
│  │  └──────────┴──────────┴──────────┴─────────┘    │    │
│  └────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────┘
                            ▼
                      Mongoose ODM
                            ▼
┌─────────────────────────────────────────────────────────────┐
│                      DATA LAYER                              │
│  ┌────────────────────────────────────────────────────┐    │
│  │            MongoDB Atlas (Cloud)                    │    │
│  │  ┌──────┬─────────┬────────┬──────────┬────────┐  │    │
│  │  │Users │ Products│ Sales  │Inventory │Reports │  │    │
│  │  └──────┴─────────┴────────┴──────────┴────────┘  │    │
│  └────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────┘
```

### 2.2 Architecture Patterns

#### Backend: Layered Architecture
- **API Routes Layer**: Request handling and validation
- **Service Layer**: Business logic implementation
- **Data Access Layer**: Database operations via Mongoose
- **Middleware Layer**: Authentication, logging, error handling

#### Frontend: Clean Architecture
- **Presentation**: UI widgets and screens
- **Domain**: Business entities and use cases
- **Data**: Repositories and data sources

---

## 3. Database Design

### 3.1 MongoDB Collections

#### Collection: `users`
```javascript
{
  _id: ObjectId,
  email: String,              // Unique, indexed
  password: String,           // Bcrypt hashed
  firstName: String,
  lastName: String,
  role: String,               // Enum: ['owner', 'staff']
  phone: String,
  isActive: Boolean,
  businessId: ObjectId,       // Reference to business
  permissions: {
    canAddProducts: Boolean,
    canDeleteProducts: Boolean,
    canUpdatePrices: Boolean,
    canViewReports: Boolean,
    canExportData: Boolean,
    canManageUsers: Boolean
  },
  profileImage: String,       // URL or base64
  lastLogin: Date,
  createdAt: Date,
  updatedAt: Date,
  createdBy: ObjectId         // Reference to user
}

// Indexes
db.users.createIndex({ email: 1 }, { unique: true })
db.users.createIndex({ businessId: 1, role: 1 })
db.users.createIndex({ isActive: 1 })
```

#### Collection: `businesses`
```javascript
{
  _id: ObjectId,
  name: String,
  ownerId: ObjectId,          // Reference to owner user
  businessType: String,
  address: {
    street: String,
    city: String,
    state: String,
    zipCode: String,
    country: String
  },
  phone: String,
  email: String,
  taxId: String,
  logo: String,
  settings: {
    currency: String,         // Default: 'INR'
    lowStockThreshold: Number,
    enableBarcode: Boolean,
    enableNotifications: Boolean,
    reportingPeriod: String   // 'daily', 'weekly', 'monthly'
  },
  subscription: {
    plan: String,             // 'free', 'basic', 'premium'
    startDate: Date,
    endDate: Date,
    status: String            // 'active', 'expired', 'cancelled'
  },
  isActive: Boolean,
  createdAt: Date,
  updatedAt: Date
}

// Indexes
db.businesses.createIndex({ ownerId: 1 })
db.businesses.createIndex({ "subscription.status": 1 })
```

#### Collection: `products`
```javascript
{
  _id: ObjectId,
  businessId: ObjectId,       // Reference to business
  name: String,               // Indexed for search
  description: String,
  sku: String,                // Unique within business, indexed
  barcode: String,            // Indexed for scanning
  category: String,           // Indexed
  subCategory: String,
  brand: String,
  unit: String,               // 'piece', 'kg', 'liter', 'box'
  
  pricing: {
    costPrice: Number,        // Purchase price
    sellingPrice: Number,     // Retail price
    mrp: Number,              // Maximum retail price
    discount: Number,         // Percentage
    tax: Number,              // Percentage (GST/VAT)
    finalPrice: Number        // Calculated
  },
  
  inventory: {
    currentStock: Number,
    minStock: Number,         // Low stock alert threshold
    maxStock: Number,
    reorderPoint: Number,
    location: String          // Warehouse/shelf location
  },
  
  images: [String],           // Array of image URLs
  
  attributes: {               // Custom attributes
    color: String,
    size: String,
    weight: String,
    manufacturer: String
  },
  
  tracking: {
    lastRestocked: Date,
    lastSold: Date,
    totalSold: Number,
    totalPurchased: Number
  },
  
  isActive: Boolean,
  createdBy: ObjectId,        // Reference to user
  updatedBy: ObjectId,
  createdAt: Date,
  updatedAt: Date
}

// Indexes
db.products.createIndex({ businessId: 1, isActive: 1 })
db.products.createIndex({ businessId: 1, sku: 1 }, { unique: true })
db.products.createIndex({ businessId: 1, barcode: 1 })
db.products.createIndex({ businessId: 1, name: "text" })
db.products.createIndex({ businessId: 1, category: 1 })
db.products.createIndex({ "inventory.currentStock": 1 })
```

#### Collection: `sales`
```javascript
{
  _id: ObjectId,
  businessId: ObjectId,
  invoiceNumber: String,      // Auto-generated, unique, indexed
  saleType: String,           // 'retail', 'wholesale', 'online'
  
  items: [
    {
      productId: ObjectId,
      productName: String,    // Denormalized for reporting
      sku: String,
      quantity: Number,
      unitPrice: Number,
      tax: Number,
      discount: Number,
      subtotal: Number
    }
  ],
  
  payment: {
    subtotal: Number,
    taxAmount: Number,
    discountAmount: Number,
    totalAmount: Number,
    paidAmount: Number,
    dueAmount: Number,
    paymentMethod: String,    // 'cash', 'card', 'upi', 'credit'
    paymentStatus: String     // 'paid', 'partial', 'pending'
  },
  
  customer: {
    name: String,
    phone: String,
    email: String,
    address: String
  },
  
  notes: String,
  soldBy: ObjectId,           // Reference to staff/owner user
  saleDate: Date,             // Indexed for reporting
  createdAt: Date,
  updatedAt: Date
}

// Indexes
db.sales.createIndex({ businessId: 1, invoiceNumber: 1 }, { unique: true })
db.sales.createIndex({ businessId: 1, saleDate: -1 })
db.sales.createIndex({ businessId: 1, soldBy: 1, saleDate: -1 })
db.sales.createIndex({ "payment.paymentStatus": 1 })
```

#### Collection: `inventory_transactions`
```javascript
{
  _id: ObjectId,
  businessId: ObjectId,
  productId: ObjectId,
  transactionType: String,    // 'purchase', 'sale', 'adjustment', 'return'
  quantity: Number,           // Positive for in, negative for out
  previousStock: Number,
  newStock: Number,
  unitCost: Number,
  totalCost: Number,
  
  reference: {
    type: String,             // 'sale', 'purchase', 'manual'
    id: ObjectId              // Reference to sale/purchase doc
  },
  
  notes: String,
  performedBy: ObjectId,      // Reference to user
  transactionDate: Date,
  createdAt: Date
}

// Indexes
db.inventory_transactions.createIndex({ businessId: 1, productId: 1, transactionDate: -1 })
db.inventory_transactions.createIndex({ businessId: 1, transactionType: 1 })
```

#### Collection: `notifications`
```javascript
{
  _id: ObjectId,
  businessId: ObjectId,
  userId: ObjectId,           // Recipient user
  type: String,               // 'low_stock', 'sale', 'system'
  title: String,
  message: String,
  priority: String,           // 'low', 'medium', 'high'
  
  data: {                     // Context data
    productId: ObjectId,
    currentStock: Number,
    threshold: Number
  },
  
  isRead: Boolean,
  readAt: Date,
  createdAt: Date,
  expiresAt: Date            // Auto-delete after expiry
}

// Indexes
db.notifications.createIndex({ userId: 1, isRead: 1, createdAt: -1 })
db.notifications.createIndex({ expiresAt: 1 }, { expireAfterSeconds: 0 })
```

#### Collection: `audit_logs`
```javascript
{
  _id: ObjectId,
  businessId: ObjectId,
  userId: ObjectId,
  action: String,             // 'create', 'update', 'delete'
  entity: String,             // 'product', 'sale', 'user'
  entityId: ObjectId,
  changes: {
    before: Object,           // Previous state
    after: Object             // New state
  },
  ipAddress: String,
  userAgent: String,
  timestamp: Date
}

// Indexes
db.audit_logs.createIndex({ businessId: 1, timestamp: -1 })
db.audit_logs.createIndex({ userId: 1, timestamp: -1 })
db.audit_logs.createIndex({ entity: 1, entityId: 1 })
```

### 3.2 Database Relationships

```
Business (1) ──── (N) Users
Business (1) ──── (N) Products
Business (1) ──── (N) Sales
Products (N) ──── (N) Sales (through items array)
Users (1) ──── (N) Sales (as soldBy)
Products (1) ──── (N) InventoryTransactions
```

---

## 4. API Architecture

### 4.1 API Design Principles

- **RESTful Design**: Resource-based URLs
- **Stateless**: No server-side session storage
- **JWT Authentication**: Token-based auth
- **Versioning**: `/api/v1/` prefix for future compatibility
- **Consistent Response Format**: Standardized success/error responses
- **Rate Limiting**: Prevent abuse
- **CORS**: Configured for Flutter app origin

### 4.2 API Endpoints Structure

#### Authentication Endpoints

```
POST   /api/v1/auth/register          # Register new business (owner)
POST   /api/v1/auth/login             # Login (owner/staff)
POST   /api/v1/auth/refresh           # Refresh access token
POST   /api/v1/auth/logout            # Logout
POST   /api/v1/auth/forgot-password   # Request password reset
POST   /api/v1/auth/reset-password    # Reset password with token
GET    /api/v1/auth/me                # Get current user details
PUT    /api/v1/auth/me                # Update current user profile
```

#### User Management Endpoints (Owner Only)

```
GET    /api/v1/users                  # List all staff users
POST   /api/v1/users                  # Create new staff user
GET    /api/v1/users/:id              # Get user by ID
PUT    /api/v1/users/:id              # Update user
DELETE /api/v1/users/:id              # Deactivate user
PUT    /api/v1/users/:id/permissions  # Update user permissions
PUT    /api/v1/users/:id/activate     # Activate user
PUT    /api/v1/users/:id/deactivate   # Deactivate user
```

#### Product Endpoints

```
GET    /api/v1/products               # List products (with pagination, search, filter)
POST   /api/v1/products               # Create product
GET    /api/v1/products/:id           # Get product by ID
PUT    /api/v1/products/:id           # Update product
DELETE /api/v1/products/:id           # Delete product (soft delete)
GET    /api/v1/products/search        # Search products (name, sku, barcode)
GET    /api/v1/products/barcode/:code # Get product by barcode
GET    /api/v1/products/low-stock     # Get low stock products
POST   /api/v1/products/bulk-import   # Bulk import products (CSV/Excel)
GET    /api/v1/products/export        # Export products (Owner only)
PUT    /api/v1/products/:id/stock     # Update stock quantity
```

#### Sales Endpoints

```
GET    /api/v1/sales                  # List sales (with filters)
POST   /api/v1/sales                  # Create new sale
GET    /api/v1/sales/:id              # Get sale by ID
PUT    /api/v1/sales/:id              # Update sale (limited time)
DELETE /api/v1/sales/:id              # Cancel sale (Owner only)
GET    /api/v1/sales/invoice/:number  # Get sale by invoice number
POST   /api/v1/sales/:id/payment      # Record payment
GET    /api/v1/sales/:id/invoice      # Generate invoice PDF
```

#### Inventory Endpoints

```
GET    /api/v1/inventory              # Get inventory overview
GET    /api/v1/inventory/transactions # List all transactions
POST   /api/v1/inventory/adjust       # Manual stock adjustment
GET    /api/v1/inventory/product/:id  # Get product inventory history
```

#### Reports Endpoints

```
GET    /api/v1/reports/dashboard      # Dashboard summary
GET    /api/v1/reports/sales          # Sales report (daily/monthly/custom)
GET    /api/v1/reports/inventory      # Inventory report
GET    /api/v1/reports/top-products   # Top selling products
GET    /api/v1/reports/revenue        # Revenue analytics
GET    /api/v1/reports/profit-loss    # P&L statement (Owner only)
GET    /api/v1/reports/export         # Export report (Owner only)
```

#### Notifications Endpoints

```
GET    /api/v1/notifications          # Get user notifications
PUT    /api/v1/notifications/:id/read # Mark as read
PUT    /api/v1/notifications/read-all # Mark all as read
DELETE /api/v1/notifications/:id      # Delete notification
```

#### Business Settings Endpoints (Owner Only)

```
GET    /api/v1/settings               # Get business settings
PUT    /api/v1/settings               # Update business settings
PUT    /api/v1/settings/logo          # Update business logo
```

### 4.3 Request/Response Format

#### Standard Success Response
```json
{
  "success": true,
  "data": {
    // Response data
  },
  "message": "Operation successful",
  "timestamp": "2026-05-12T10:30:00Z"
}
```

#### Paginated Response
```json
{
  "success": true,
  "data": [
    // Array of items
  ],
  "pagination": {
    "page": 1,
    "limit": 20,
    "totalPages": 5,
    "totalItems": 100,
    "hasNextPage": true,
    "hasPrevPage": false
  },
  "timestamp": "2026-05-12T10:30:00Z"
}
```

#### Standard Error Response
```json
{
  "success": false,
  "error": {
    "code": "INVALID_CREDENTIALS",
    "message": "Invalid email or password",
    "details": {
      "field": "email"
    }
  },
  "timestamp": "2026-05-12T10:30:00Z"
}
```

### 4.4 Query Parameters Standards

```
# Pagination
?page=1&limit=20

# Sorting
?sortBy=createdAt&order=desc

# Filtering
?category=electronics&isActive=true

# Search
?search=laptop&fields=name,sku

# Date Range
?startDate=2026-05-01&endDate=2026-05-12

# Combined Example
/api/v1/products?search=apple&category=electronics&sortBy=name&order=asc&page=1&limit=20
```

---

## 5. Frontend Architecture (Flutter)

### 5.1 Recommended Flutter Packages

```yaml
dependencies:
  flutter:
    sdk: flutter
  
  # State Management
  flutter_riverpod: ^2.5.1              # Modern state management
  
  # Networking
  dio: ^5.4.3                            # HTTP client
  retrofit: ^4.1.0                       # Type-safe API calls
  json_annotation: ^4.9.0                # JSON serialization
  
  # Local Storage
  hive_flutter: ^1.1.0                   # Lightweight NoSQL database
  flutter_secure_storage: ^9.0.0        # Secure token storage
  shared_preferences: ^2.2.3            # Simple key-value storage
  
  # Authentication
  jwt_decoder: ^2.0.1                    # JWT token parsing
  
  # UI Components
  google_fonts: ^6.2.1                   # Custom fonts
  flutter_svg: ^2.0.10                   # SVG support
  cached_network_image: ^3.3.1          # Image caching
  shimmer: ^3.0.0                        # Loading skeleton
  pull_to_refresh: ^2.0.0               # Pull to refresh
  
  # Forms & Validation
  flutter_form_builder: ^9.2.1          # Form building
  form_builder_validators: ^10.0.1      # Validators
  
  # Barcode Scanning
  mobile_scanner: ^5.0.0                 # QR/Barcode scanner
  
  # Charts & Analytics
  fl_chart: ^0.68.0                      # Beautiful charts
  
  # Date & Time
  intl: ^0.19.0                          # Internationalization
  
  # Notifications
  flutter_local_notifications: ^17.1.0   # Local notifications
  
  # PDF Generation
  pdf: ^3.10.8                           # PDF creation
  printing: ^5.12.0                      # PDF printing
  
  # Permissions
  permission_handler: ^11.3.1            # Permission management
  
  # Routing
  go_router: ^14.1.0                     # Declarative routing
  
  # Utilities
  logger: ^2.2.0                         # Logging
  connectivity_plus: ^6.0.3              # Network connectivity
  package_info_plus: ^6.0.0              # App info

dev_dependencies:
  # Code Generation
  build_runner: ^2.4.9
  json_serializable: ^6.7.1
  retrofit_generator: ^8.1.0
  
  # Testing
  flutter_test:
    sdk: flutter
  mockito: ^5.4.4
  flutter_lints: ^3.0.2
```

### 5.2 State Management Strategy (Riverpod)

**Why Riverpod?**
- Compile-time safety
- No BuildContext dependency
- Easy testing
- Provider lifecycle management
- Better performance

**State Organization:**

```dart
// Authentication State
final authStateProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(authRepositoryProvider));
});

// Products State
final productsProvider = StateNotifierProvider<ProductsNotifier, ProductsState>((ref) {
  return ProductsNotifier(ref.read(productRepositoryProvider));
});

// Cart State (for sales)
final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  return CartNotifier();
});

// User Profile State
final userProfileProvider = FutureProvider<User>((ref) {
  return ref.read(authRepositoryProvider).getCurrentUser();
});
```

### 5.3 Flutter Project Structure

```
lib/
├── main.dart
├── app.dart                              # Root app widget
│
├── core/
│   ├── constants/
│   │   ├── api_constants.dart            # API endpoints
│   │   ├── app_constants.dart            # App-wide constants
│   │   ├── storage_keys.dart             # Storage key constants
│   │   └── route_paths.dart              # Route path constants
│   │
│   ├── theme/
│   │   ├── app_theme.dart                # Theme configuration
│   │   ├── app_colors.dart               # Color palette
│   │   ├── app_text_styles.dart          # Typography
│   │   └── app_dimensions.dart           # Spacing, sizes
│   │
│   ├── utils/
│   │   ├── validators.dart               # Form validators
│   │   ├── formatters.dart               # Text formatters
│   │   ├── extensions.dart               # Dart extensions
│   │   ├── date_utils.dart               # Date helpers
│   │   └── permission_handler.dart       # Permission utilities
│   │
│   ├── network/
│   │   ├── dio_client.dart               # Dio configuration
│   │   ├── api_interceptor.dart          # Auth interceptor
│   │   ├── network_info.dart             # Connectivity check
│   │   └── api_exception.dart            # Custom exceptions
│   │
│   ├── storage/
│   │   ├── secure_storage.dart           # Token storage
│   │   ├── local_storage.dart            # Hive database
│   │   └── cache_manager.dart            # Cache management
│   │
│   └── router/
│       ├── app_router.dart               # GoRouter configuration
│       └── route_guards.dart             # Auth guards
│
├── features/
│   ├── authentication/
│   │   ├── data/
│   │   │   ├── models/
│   │   │   │   ├── login_request.dart
│   │   │   │   ├── login_response.dart
│   │   │   │   └── user_model.dart
│   │   │   ├── datasources/
│   │   │   │   ├── auth_remote_datasource.dart
│   │   │   │   └── auth_local_datasource.dart
│   │   │   └── repositories/
│   │   │       └── auth_repository_impl.dart
│   │   │
│   │   ├── domain/
│   │   │   ├── entities/
│   │   │   │   └── user.dart
│   │   │   ├── repositories/
│   │   │   │   └── auth_repository.dart
│   │   │   └── usecases/
│   │   │       ├── login_usecase.dart
│   │   │       ├── logout_usecase.dart
│   │   │       └── get_current_user_usecase.dart
│   │   │
│   │   └── presentation/
│   │       ├── providers/
│   │       │   └── auth_provider.dart
│   │       ├── screens/
│   │       │   ├── login_screen.dart
│   │       │   ├── register_screen.dart
│   │       │   └── forgot_password_screen.dart
│   │       └── widgets/
│   │           ├── login_form.dart
│   │           └── auth_button.dart
│   │
│   ├── products/
│   │   ├── data/
│   │   │   ├── models/
│   │   │   │   ├── product_model.dart
│   │   │   │   └── product_response.dart
│   │   │   ├── datasources/
│   │   │   │   └── product_remote_datasource.dart
│   │   │   └── repositories/
│   │   │       └── product_repository_impl.dart
│   │   │
│   │   ├── domain/
│   │   │   ├── entities/
│   │   │   │   └── product.dart
│   │   │   ├── repositories/
│   │   │   │   └── product_repository.dart
│   │   │   └── usecases/
│   │   │       ├── get_products_usecase.dart
│   │   │       ├── create_product_usecase.dart
│   │   │       ├── update_product_usecase.dart
│   │   │       └── delete_product_usecase.dart
│   │   │
│   │   └── presentation/
│   │       ├── providers/
│   │       │   └── products_provider.dart
│   │       ├── screens/
│   │       │   ├── products_list_screen.dart
│   │       │   ├── product_detail_screen.dart
│   │       │   ├── add_product_screen.dart
│   │       │   └── edit_product_screen.dart
│   │       └── widgets/
│   │           ├── product_card.dart
│   │           ├── product_search_bar.dart
│   │           └── product_filter_sheet.dart
│   │
│   ├── sales/
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   │       ├── screens/
│   │       │   ├── new_sale_screen.dart
│   │       │   ├── sales_history_screen.dart
│   │       │   └── sale_detail_screen.dart
│   │       └── widgets/
│   │           ├── cart_item.dart
│   │           ├── payment_section.dart
│   │           └── invoice_preview.dart
│   │
│   ├── inventory/
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   │       ├── screens/
│   │       │   ├── inventory_screen.dart
│   │       │   └── stock_adjustment_screen.dart
│   │       └── widgets/
│   │           └── stock_level_indicator.dart
│   │
│   ├── reports/
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   │       ├── screens/
│   │       │   ├── dashboard_screen.dart
│   │       │   ├── sales_report_screen.dart
│   │       │   └── inventory_report_screen.dart
│   │       └── widgets/
│   │           ├── revenue_chart.dart
│   │           ├── top_products_chart.dart
│   │           └── summary_card.dart
│   │
│   ├── users/
│   │   └── presentation/
│   │       ├── screens/
│   │       │   ├── users_list_screen.dart
│   │       │   └── add_user_screen.dart
│   │       └── widgets/
│   │           └── user_card.dart
│   │
│   ├── barcode/
│   │   └── presentation/
│   │       ├── screens/
│   │       │   └── barcode_scanner_screen.dart
│   │       └── widgets/
│   │           └── scanner_overlay.dart
│   │
│   └── notifications/
│       └── presentation/
│           ├── screens/
│           │   └── notifications_screen.dart
│           └── widgets/
│               └── notification_card.dart
│
└── shared/
    ├── widgets/
    │   ├── custom_app_bar.dart
    │   ├── custom_button.dart
    │   ├── custom_text_field.dart
    │   ├── loading_indicator.dart
    │   ├── error_widget.dart
    │   ├── empty_state.dart
    │   └── bottom_nav_bar.dart
    │
    └── models/
        ├── api_response.dart
        └── pagination.dart
```

---

## 6. Backend Architecture (Next.js)

### 6.1 Recommended Backend Packages

```json
{
  "dependencies": {
    "next": "^14.2.3",
    "react": "^18.3.1",
    "react-dom": "^18.3.1",
    
    "mongoose": "^8.3.5",
    "bcryptjs": "^2.4.3",
    "jsonwebtoken": "^9.0.2",
    "cookie-parser": "^1.4.6",
    
    "zod": "^3.23.8",
    "joi": "^17.13.1",
    
    "winston": "^3.13.0",
    "morgan": "^1.10.0",
    
    "cors": "^2.8.5",
    "helmet": "^7.1.0",
    "express-rate-limit": "^7.2.0",
    "express-mongo-sanitize": "^2.2.0",
    "xss-clean": "^0.1.4",
    
    "nodemailer": "^6.9.13",
    "cloudinary": "^2.2.0",
    
    "date-fns": "^3.6.0",
    "lodash": "^4.17.21"
  },
  "devDependencies": {
    "typescript": "^5.4.5",
    "@types/node": "^20.12.12",
    "@types/bcryptjs": "^2.4.6",
    "@types/jsonwebtoken": "^9.0.6",
    "@types/cors": "^2.8.17",
    
    "eslint": "^8.57.0",
    "prettier": "^3.2.5",
    
    "jest": "^29.7.0",
    "@types/jest": "^29.5.12",
    "supertest": "^7.0.0"
  }
}
```

### 6.2 Next.js Project Structure

```
inventory-backend/
├── src/
│   ├── app/
│   │   └── api/
│   │       └── v1/
│   │           ├── auth/
│   │           │   ├── login/
│   │           │   │   └── route.ts
│   │           │   ├── register/
│   │           │   │   └── route.ts
│   │           │   ├── refresh/
│   │           │   │   └── route.ts
│   │           │   └── me/
│   │           │       └── route.ts
│   │           │
│   │           ├── products/
│   │           │   ├── route.ts                # GET, POST /api/v1/products
│   │           │   ├── [id]/
│   │           │   │   └── route.ts            # GET, PUT, DELETE /api/v1/products/:id
│   │           │   ├── search/
│   │           │   │   └── route.ts
│   │           │   ├── barcode/
│   │           │   │   └── [code]/
│   │           │   │       └── route.ts
│   │           │   └── low-stock/
│   │           │       └── route.ts
│   │           │
│   │           ├── sales/
│   │           │   ├── route.ts
│   │           │   ├── [id]/
│   │           │   │   └── route.ts
│   │           │   └── invoice/
│   │           │       └── [number]/
│   │           │           └── route.ts
│   │           │
│   │           ├── inventory/
│   │           │   ├── route.ts
│   │           │   ├── transactions/
│   │           │   │   └── route.ts
│   │           │   └── adjust/
│   │           │       └── route.ts
│   │           │
│   │           ├── reports/
│   │           │   ├── dashboard/
│   │           │   │   └── route.ts
│   │           │   ├── sales/
│   │           │   │   └── route.ts
│   │           │   └── inventory/
│   │           │       └── route.ts
│   │           │
│   │           ├── users/
│   │           │   ├── route.ts
│   │           │   └── [id]/
│   │           │       └── route.ts
│   │           │
│   │           ├── notifications/
│   │           │   └── route.ts
│   │           │
│   │           └── settings/
│   │               └── route.ts
│   │
│   ├── lib/
│   │   ├── database/
│   │   │   ├── mongoose.ts                     # MongoDB connection
│   │   │   └── models/
│   │   │       ├── User.ts
│   │   │       ├── Business.ts
│   │   │       ├── Product.ts
│   │   │       ├── Sale.ts
│   │   │       ├── InventoryTransaction.ts
│   │   │       ├── Notification.ts
│   │   │       └── AuditLog.ts
│   │   │
│   │   ├── services/
│   │   │   ├── authService.ts
│   │   │   ├── productService.ts
│   │   │   ├── saleService.ts
│   │   │   ├── inventoryService.ts
│   │   │   ├── reportService.ts
│   │   │   ├── notificationService.ts
│   │   │   ├── emailService.ts
│   │   │   └── pdfService.ts
│   │   │
│   │   ├── middleware/
│   │   │   ├── auth.ts                         # JWT verification
│   │   │   ├── roleGuard.ts                    # Role-based access
│   │   │   ├── validateRequest.ts              # Input validation
│   │   │   ├── errorHandler.ts                 # Global error handler
│   │   │   ├── rateLimiter.ts                  # Rate limiting
│   │   │   └── auditLog.ts                     # Audit logging
│   │   │
│   │   ├── utils/
│   │   │   ├── apiResponse.ts                  # Response formatter
│   │   │   ├── apiError.ts                     # Custom error class
│   │   │   ├── jwt.ts                          # JWT utilities
│   │   │   ├── bcrypt.ts                       # Password hashing
│   │   │   ├── validators.ts                   # Validation schemas
│   │   │   ├── pagination.ts                   # Pagination helper
│   │   │   └── logger.ts                       # Winston logger
│   │   │
│   │   ├── config/
│   │   │   ├── database.ts                     # DB configuration
│   │   │   ├── jwt.ts                          # JWT config
│   │   │   ├── cors.ts                         # CORS config
│   │   │   └── email.ts                        # Email config
│   │   │
│   │   └── constants/
│   │       ├── errorCodes.ts
│   │       ├── roles.ts
│   │       └── permissions.ts
│   │
│   └── types/
│       ├── auth.ts
│       ├── product.ts
│       ├── sale.ts
│       └── index.ts
│
├── .env.local
├── .env.production
├── .eslintrc.json
├── .prettierrc
├── tsconfig.json
├── next.config.js
└── package.json
```

### 6.3 Key Backend Files Implementation

#### Middleware: Authentication (`src/lib/middleware/auth.ts`)
```typescript
import { NextRequest, NextResponse } from 'next/server';
import jwt from 'jsonwebtoken';
import { ApiError } from '../utils/apiError';

export async function authenticate(req: NextRequest) {
  try {
    const token = req.headers.get('authorization')?.replace('Bearer ', '');
    
    if (!token) {
      throw new ApiError(401, 'UNAUTHORIZED', 'No token provided');
    }
    
    const decoded = jwt.verify(token, process.env.JWT_SECRET!) as {
      userId: string;
      businessId: string;
      role: string;
    };
    
    return decoded;
  } catch (error) {
    throw new ApiError(401, 'INVALID_TOKEN', 'Invalid or expired token');
  }
}
```

#### Middleware: Role Guard
```typescript
export function requireRole(...allowedRoles: string[]) {
  return async (req: NextRequest, user: any) => {
    if (!allowedRoles.includes(user.role)) {
      throw new ApiError(403, 'FORBIDDEN', 'Insufficient permissions');
    }
    return true;
  };
}
```

#### Service: Product Service
```typescript
import Product from '../database/models/Product';
import InventoryTransaction from '../database/models/InventoryTransaction';

export class ProductService {
  async createProduct(businessId: string, productData: any, userId: string) {
    const product = await Product.create({
      ...productData,
      businessId,
      createdBy: userId,
    });
    
    // Create initial inventory transaction
    await InventoryTransaction.create({
      businessId,
      productId: product._id,
      transactionType: 'purchase',
      quantity: productData.inventory.currentStock,
      previousStock: 0,
      newStock: productData.inventory.currentStock,
      performedBy: userId,
    });
    
    return product;
  }
  
  async getProducts(businessId: string, filters: any, pagination: any) {
    const { page = 1, limit = 20, search, category, sortBy = 'createdAt', order = 'desc' } = filters;
    
    const query: any = { businessId, isActive: true };
    
    if (search) {
      query.$text = { $search: search };
    }
    
    if (category) {
      query.category = category;
    }
    
    const skip = (page - 1) * limit;
    const sort = { [sortBy]: order === 'desc' ? -1 : 1 };
    
    const [products, total] = await Promise.all([
      Product.find(query).sort(sort).skip(skip).limit(limit),
      Product.countDocuments(query),
    ]);
    
    return {
      products,
      pagination: {
        page,
        limit,
        totalPages: Math.ceil(total / limit),
        totalItems: total,
      },
    };
  }
  
  async updateStock(productId: string, quantity: number, userId: string) {
    const product = await Product.findById(productId);
    
    if (!product) {
      throw new ApiError(404, 'PRODUCT_NOT_FOUND', 'Product not found');
    }
    
    const previousStock = product.inventory.currentStock;
    const newStock = previousStock + quantity;
    
    if (newStock < 0) {
      throw new ApiError(400, 'INSUFFICIENT_STOCK', 'Insufficient stock');
    }
    
    product.inventory.currentStock = newStock;
    await product.save();
    
    // Log transaction
    await InventoryTransaction.create({
      businessId: product.businessId,
      productId: product._id,
      transactionType: quantity > 0 ? 'purchase' : 'adjustment',
      quantity,
      previousStock,
      newStock,
      performedBy: userId,
    });
    
    // Check for low stock notification
    if (newStock <= product.inventory.minStock) {
      // Trigger low stock notification
    }
    
    return product;
  }
}
```

---

## 7. Authentication & Authorization

### 7.1 Authentication Flow

```
┌─────────┐                    ┌─────────┐                    ┌─────────┐
│ Flutter │                    │ Next.js │                    │ MongoDB │
│   App   │                    │   API   │                    │         │
└────┬────┘                    └────┬────┘                    └────┬────┘
     │                              │                              │
     │  POST /api/v1/auth/login     │                              │
     │  { email, password }         │                              │
     ├─────────────────────────────>│                              │
     │                              │                              │
     │                              │  Find user by email          │
     │                              ├─────────────────────────────>│
     │                              │                              │
     │                              │  User document               │
     │                              │<─────────────────────────────┤
     │                              │                              │
     │                              │  Verify password (bcrypt)    │
     │                              │                              │
     │                              │  Generate JWT tokens         │
     │                              │  - Access token (15 min)     │
     │                              │  - Refresh token (7 days)    │
     │                              │                              │
     │  { accessToken, refreshToken,│                              │
     │    user { id, role, ... } }  │                              │
     │<─────────────────────────────┤                              │
     │                              │                              │
     │  Store tokens in             │                              │
     │  FlutterSecureStorage        │                              │
     │                              │                              │
     │  Subsequent API requests     │                              │
     │  Header: Authorization:      │                              │
     │  Bearer {accessToken}        │                              │
     ├─────────────────────────────>│                              │
     │                              │                              │
     │                              │  Verify JWT                  │
     │                              │  Extract user info           │
     │                              │                              │
```

### 7.2 JWT Token Structure

#### Access Token (Expires: 15 minutes)
```json
{
  "userId": "507f1f77bcf86cd799439011",
  "businessId": "507f1f77bcf86cd799439012",
  "role": "owner",
  "email": "owner@business.com",
  "iat": 1715512800,
  "exp": 1715513700
}
```

#### Refresh Token (Expires: 7 days)
```json
{
  "userId": "507f1f77bcf86cd799439011",
  "type": "refresh",
  "iat": 1715512800,
  "exp": 1716117600
}
```

### 7.3 Role-Based Permissions Matrix

| Feature                    | Owner | Staff |
|----------------------------|-------|-------|
| View Dashboard             | ✓     | ✓     |
| View Products              | ✓     | ✓     |
| Add Product                | ✓     | ✓*    |
| Edit Product               | ✓     | ✓*    |
| Delete Product             | ✓     | ✗     |
| Update Stock               | ✓     | ✓     |
| Create Sale                | ✓     | ✓     |
| View Sales                 | ✓     | ✓**   |
| Cancel Sale                | ✓     | ✗     |
| View Reports               | ✓     | ✓***  |
| Export Data                | ✓     | ✗     |
| Manage Users               | ✓     | ✗     |
| Change Settings            | ✓     | ✗     |
| View Notifications         | ✓     | ✓     |

\* Based on permissions assigned by owner  
\*\* Can only view own sales  
\*\*\* Limited reports only

### 7.4 Security Implementation

#### Password Hashing
```typescript
import bcrypt from 'bcryptjs';

// Hashing (during registration)
const hashedPassword = await bcrypt.hash(password, 12);

// Verification (during login)
const isValid = await bcrypt.compare(password, user.password);
```

#### Secure Token Storage (Flutter)
```dart
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  final _storage = const FlutterSecureStorage();
  
  Future<void> saveAccessToken(String token) async {
    await _storage.write(key: 'access_token', value: token);
  }
  
  Future<String?> getAccessToken() async {
    return await _storage.read(key: 'access_token');
  }
  
  Future<void> deleteTokens() async {
    await _storage.deleteAll();
  }
}
```

---

## 8. Security Best Practices

### 8.1 API Security Measures

1. **HTTPS Only**: All API calls must use HTTPS
2. **JWT Authentication**: Stateless token-based auth
3. **Rate Limiting**: 100 requests per 15 minutes per IP
4. **Input Validation**: Zod/Joi validation for all inputs
5. **SQL Injection Prevention**: Mongoose parameterized queries
6. **XSS Protection**: Sanitize all user inputs
7. **CORS Configuration**: Whitelist specific origins
8. **Helmet.js**: Security headers
9. **Request Size Limits**: Max 10MB per request
10. **Error Handling**: Never expose stack traces in production

### 8.2 Data Security

1. **Password Hashing**: bcrypt with salt rounds = 12
2. **Sensitive Data Encryption**: Encrypt PII at rest
3. **Token Rotation**: Refresh tokens after 7 days
4. **Audit Logging**: Log all critical operations
5. **Role-Based Access**: Enforce permissions at API level
6. **Business Isolation**: Users can only access their business data

### 8.3 Environment Variables (.env.local)

```env
# Database
MONGODB_URI=mongodb+srv://user:password@cluster.mongodb.net/inventory_db

# JWT
JWT_SECRET=your-super-secret-jwt-key-min-32-chars
JWT_EXPIRES_IN=15m
JWT_REFRESH_SECRET=your-refresh-token-secret
JWT_REFRESH_EXPIRES_IN=7d

# App
NODE_ENV=production
API_URL=https://your-api.vercel.app
FRONTEND_URL=https://your-app.com

# Email (Nodemailer)
EMAIL_HOST=smtp.gmail.com
EMAIL_PORT=587
EMAIL_USER=your-email@gmail.com
EMAIL_PASSWORD=your-app-password

# Cloudinary (for images)
CLOUDINARY_CLOUD_NAME=your-cloud-name
CLOUDINARY_API_KEY=your-api-key
CLOUDINARY_API_SECRET=your-api-secret

# Rate Limiting
RATE_LIMIT_WINDOW_MS=900000
RATE_LIMIT_MAX_REQUESTS=100
```

### 8.4 Input Validation Example (Zod)

```typescript
import { z } from 'zod';

const createProductSchema = z.object({
  name: z.string().min(2).max(100),
  sku: z.string().min(3).max(50),
  barcode: z.string().optional(),
  category: z.string().min(2),
  pricing: z.object({
    costPrice: z.number().positive(),
    sellingPrice: z.number().positive(),
    mrp: z.number().positive(),
  }),
  inventory: z.object({
    currentStock: z.number().min(0),
    minStock: z.number().min(0),
  }),
});

// In route handler
export async function POST(req: NextRequest) {
  const body = await req.json();
  const validatedData = createProductSchema.parse(body);
  // Proceed with validated data
}
```

---

## 9. Deployment Architecture

### 9.1 Vercel Deployment (Next.js Backend)

```
┌──────────────────────────────────────────────────┐
│              Vercel Edge Network                  │
│  ┌────────────────────────────────────────────┐  │
│  │      Next.js API Routes (Serverless)       │  │
│  │  - Auto-scaling                             │  │
│  │  - Global CDN                               │  │
│  │  - Zero-config deployment                   │  │
│  └────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────┘
                      ▼
         MongoDB Atlas (Database as a Service)
```

#### Vercel Configuration (vercel.json)
```json
{
  "version": 2,
  "env": {
    "MONGODB_URI": "@mongodb-uri",
    "JWT_SECRET": "@jwt-secret"
  },
  "build": {
    "env": {
      "NODE_ENV": "production"
    }
  },
  "functions": {
    "app/api/**/*.ts": {
      "memory": 1024,
      "maxDuration": 10
    }
  },
  "regions": ["bom1"]
}
```

### 9.2 Flutter App Distribution

**Android:**
- Google Play Store
- APK direct download (for internal testing)

**iOS:**
- Apple App Store

**Web:**
- Deploy on Vercel/Netlify
- Domain: app.yourshop.com

### 9.3 Database Hosting

**MongoDB Atlas** (Recommended)
- Cluster: M10 or higher for production
- Region: Mumbai (ap-south-1) for India
- Backup: Automated daily backups
- Monitoring: Built-in performance monitoring

### 9.4 CI/CD Pipeline

```yaml
# .github/workflows/deploy.yml
name: Deploy to Production

on:
  push:
    branches: [main]

jobs:
  deploy-backend:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - name: Deploy to Vercel
        uses: amondnet/vercel-action@v20
        with:
          vercel-token: ${{ secrets.VERCEL_TOKEN }}
          vercel-org-id: ${{ secrets.ORG_ID }}
          vercel-project-id: ${{ secrets.PROJECT_ID }}
          vercel-args: '--prod'

  build-flutter:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - uses: subosito/flutter-action@v2
      - run: flutter pub get
      - run: flutter test
      - run: flutter build apk --release
```

---

## 10. Technology Stack Summary

### Frontend
- **Framework**: Flutter 3.22+
- **Language**: Dart 3.4+
- **State Management**: Riverpod 2.5+
- **HTTP Client**: Dio 5.4+
- **Local Storage**: Hive + Secure Storage
- **Charts**: FL Chart
- **Barcode**: Mobile Scanner

### Backend
- **Framework**: Next.js 14+
- **Runtime**: Node.js 20+
- **Language**: TypeScript 5.4+
- **API Style**: RESTful
- **Authentication**: JWT

### Database
- **Database**: MongoDB 7.0+
- **ODM**: Mongoose 8.3+
- **Hosting**: MongoDB Atlas
- **Backup**: Automated

### DevOps
- **Backend Hosting**: Vercel
- **Database**: MongoDB Atlas
- **Version Control**: Git
- **CI/CD**: GitHub Actions
- **Monitoring**: Vercel Analytics

---

## 11. Project Structure

### 11.1 Repository Structure

```
inventory-management-system/
├── backend/                    # Next.js backend
│   ├── src/
│   ├── .env.local
│   ├── .env.production
│   ├── package.json
│   └── vercel.json
│
├── mobile/                     # Flutter app
│   ├── android/
│   ├── ios/
│   ├── lib/
│   ├── test/
│   ├── pubspec.yaml
│   └── README.md
│
├── docs/                       # Documentation
│   ├── architecture.md
│   ├── api-documentation.md
│   └── deployment-guide.md
│
├── .github/
│   └── workflows/
│       ├── backend-deploy.yml
│       └── mobile-build.yml
│
└── README.md
```

---

## 12. Coding Standards

### 12.1 Naming Conventions

#### Flutter (Dart)
```dart
// Classes: PascalCase
class ProductRepository {}

// Files: snake_case
product_repository.dart

// Variables/Functions: camelCase
final productList = [];
void fetchProducts() {}

// Constants: lowerCamelCase
const apiBaseUrl = 'https://api.example.com';

// Private members: _prefixed
String _privateMethod() {}
```

#### Backend (TypeScript)
```typescript
// Interfaces: PascalCase with I prefix
interface IProduct {}

// Classes: PascalCase
class ProductService {}

// Files: camelCase
productService.ts

// Functions: camelCase
async function createProduct() {}

// Constants: UPPER_SNAKE_CASE
const API_VERSION = 'v1';
```

### 12.2 Code Organization

#### Flutter Features
- Feature-first folder structure
- Clean Architecture layers (data/domain/presentation)
- Single Responsibility Principle
- Repository pattern for data access

#### Backend Services
- Service layer for business logic
- Middleware for cross-cutting concerns
- Utility functions in separate files
- Type-safe with TypeScript

### 12.3 Git Commit Standards

```
feat: Add barcode scanning feature
fix: Resolve stock update bug
docs: Update API documentation
refactor: Improve product service logic
test: Add unit tests for auth service
chore: Update dependencies
```

---

## 13. Scalability Strategy

### 13.1 Current Architecture (Single Business)

```
Owner + Multiple Staff → Single Business → Single Database
```

### 13.2 Future Scalability (Multi-Business SaaS)

#### Phase 1: Multi-Location Support
- Add `locations` collection
- Product inventory per location
- Location-based sales tracking
- Consolidated reporting across locations

#### Phase 2: Multi-Tenant Architecture
- Shared database with `businessId` isolation
- Tenant-based rate limiting
- Business-specific customization

#### Phase 3: Microservices (If needed)
```
┌─────────────┐   ┌─────────────┐   ┌─────────────┐
│   Auth      │   │  Inventory  │   │   Sales     │
│  Service    │   │   Service   │   │   Service   │
└─────────────┘   └─────────────┘   └─────────────┘
        │                 │                 │
        └─────────────────┴─────────────────┘
                        │
                  API Gateway
```

### 13.3 Performance Optimization

1. **Database Indexing**: All critical queries indexed
2. **Caching**: Redis for frequently accessed data
3. **Pagination**: Default 20 items per page
4. **Image Optimization**: Compress images via Cloudinary
5. **Lazy Loading**: Load data on-demand in Flutter
6. **Database Sharding**: When data exceeds 100GB
7. **Read Replicas**: For heavy read operations

### 13.4 Feature Roadmap

**V1.0 (MVP)**
- ✓ Authentication & Authorization
- ✓ Product Management
- ✓ Sales Tracking
- ✓ Basic Reports
- ✓ Barcode Scanning

**V1.1**
- Customer Management
- Purchase Orders
- Advanced Analytics
- Email Invoices
- Bulk Import/Export

**V2.0**
- Multi-Location Support
- Payment Gateway Integration
- Mobile POS
- Offline Mode
- Real-time Sync

**V3.0**
- AI-Powered Insights
- Demand Forecasting
- Supplier Management
- Accounting Integration

---

## 14. Testing Strategy

### 14.1 Flutter Testing

```dart
// Unit Tests
test('should parse product from JSON', () {
  final json = {'id': '1', 'name': 'Test Product'};
  final product = Product.fromJson(json);
  expect(product.name, 'Test Product');
});

// Widget Tests
testWidgets('ProductCard should display product name', (tester) async {
  await tester.pumpWidget(ProductCard(product: testProduct));
  expect(find.text('Test Product'), findsOneWidget);
});

// Integration Tests
testWidgets('Login flow should work end-to-end', (tester) async {
  // Test full login flow
});
```

### 14.2 Backend Testing

```typescript
// Unit Tests (Jest)
describe('ProductService', () => {
  it('should create a product', async () => {
    const product = await productService.create(productData);
    expect(product.name).toBe('Test Product');
  });
});

// Integration Tests (Supertest)
describe('POST /api/v1/products', () => {
  it('should create product with valid data', async () => {
    const response = await request(app)
      .post('/api/v1/products')
      .set('Authorization', `Bearer ${token}`)
      .send(productData)
      .expect(201);
    
    expect(response.body.data.name).toBe('Test Product');
  });
});
```

---

## 15. Monitoring & Maintenance

### 15.1 Application Monitoring

**Backend (Vercel)**
- Vercel Analytics for performance
- Error tracking with Sentry
- Custom logging with Winston
- API response time monitoring

**Frontend (Flutter)**
- Crashlytics for crash reporting
- Analytics for user behavior
- Performance monitoring

### 15.2 Database Monitoring

**MongoDB Atlas**
- Query performance insights
- Slow query alerts
- Storage usage tracking
- Connection pool monitoring

### 15.3 Logging Strategy

```typescript
// Winston Logger Configuration
const logger = winston.createLogger({
  level: 'info',
  format: winston.format.json(),
  transports: [
    new winston.transports.File({ filename: 'error.log', level: 'error' }),
    new winston.transports.File({ filename: 'combined.log' }),
  ],
});

// Usage
logger.info('Product created', { productId, userId });
logger.error('Failed to create product', { error, productData });
```

### 15.4 Backup Strategy

1. **Database**: Automated daily backups via MongoDB Atlas
2. **Configuration**: Environment variables in secure vault
3. **Code**: Git version control
4. **Disaster Recovery**: 7-day backup retention

---

## Appendix A: Dashboard Structure

### Owner Dashboard
```
┌─────────────────────────────────────────────────┐
│  Summary Cards                                   │
│  ┌─────────┐ ┌─────────┐ ┌─────────┐ ┌────────┐│
│  │ Today's │ │ Monthly │ │ Products││Low     ││
│  │ Sales   │ │ Revenue │ │ Count   ││Stock   ││
│  └─────────┘ └─────────┘ └─────────┘ └────────┘│
├─────────────────────────────────────────────────┤
│  Sales Chart (Last 7 Days)                      │
│  ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░│
├─────────────────────────────────────────────────┤
│  Top Selling Products                           │
│  1. Product A    ₹12,000                        │
│  2. Product B    ₹10,500                        │
│  3. Product C    ₹8,900                         │
├─────────────────────────────────────────────────┤
│  Recent Sales                                    │
│  Invoice #1234   ₹5,600   2 hours ago          │
│  Invoice #1233   ₹3,200   4 hours ago          │
└─────────────────────────────────────────────────┘
```

### Staff Dashboard
```
┌─────────────────────────────────────────────────┐
│  Quick Actions                                   │
│  ┌──────────┐ ┌──────────┐ ┌──────────┐        │
│  │ New Sale │ │  Search  │ │  Scan    │        │
│  │          │ │ Products │ │ Barcode  │        │
│  └──────────┘ └──────────┘ └──────────┘        │
├─────────────────────────────────────────────────┤
│  My Sales Today                                  │
│  Total: ₹18,500  |  Transactions: 12           │
├─────────────────────────────────────────────────┤
│  Low Stock Alerts                               │
│  Product X   Current: 5  Min: 10                │
│  Product Y   Current: 2  Min: 5                 │
└─────────────────────────────────────────────────┘
```

---

## Appendix B: API Response Examples

### Success Response (Single Item)
```json
{
  "success": true,
  "data": {
    "_id": "507f1f77bcf86cd799439011",
    "name": "Apple iPhone 15",
    "sku": "IPH15-128-BLK",
    "pricing": {
      "sellingPrice": 79900,
      "finalPrice": 79900
    },
    "inventory": {
      "currentStock": 25
    }
  },
  "message": "Product retrieved successfully",
  "timestamp": "2026-05-12T10:30:00.000Z"
}
```

### Error Response
```json
{
  "success": false,
  "error": {
    "code": "PRODUCT_NOT_FOUND",
    "message": "Product with ID 507f1f77bcf86cd799439011 not found",
    "statusCode": 404
  },
  "timestamp": "2026-05-12T10:30:00.000Z"
}
```

---

## Document Version History

| Version | Date       | Author                | Changes              |
|---------|------------|-----------------------|----------------------|
| 1.0     | 2026-05-12 | Senior Architect      | Initial release      |

---

**End of Document**

This architecture document provides a complete blueprint for building a production-ready inventory management system. All technical decisions are based on industry best practices, scalability requirements, and modern development standards.
