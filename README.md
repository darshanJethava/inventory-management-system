# Inventory Management System

A robust and modern Inventory Management System featuring a full-stack architecture with a Next.js backend and a Flutter mobile frontend. This application provides real-time inventory tracking, seamless management of products, and an optimized user experience across devices.

## 🚀 Features

- **Real-time Inventory Tracking:** Keep an eye on your stock levels in real-time.
- **Product Management:** Add, edit, delete, and categorize inventory items easily.
- **Cross-Platform Mobile App:** Built with Flutter, offering a smooth native experience for both Android and iOS.
- **Modern Backend API:** Fast and scalable RESTful backend powered by Next.js and MongoDB.
- **Secure Authentication:** JWT-based user authentication.

## 💻 Tech Stack

**Frontend (Mobile App):**
- [Flutter](https://flutter.dev/)
- Dart

**Backend:**
- [Next.js](https://nextjs.org/) (API Routes)
- [MongoDB](https://www.mongodb.com/) (Database)
- Mongoose
- JSON Web Tokens (JWT)

## 🛠️ Setup Instructions

### Prerequisites
- Node.js (v16+)
- MongoDB instance (local or MongoDB Atlas)
- Flutter SDK
- Android Studio / Xcode (for mobile development)

### Backend Setup
1. Navigate to the backend directory:
   ```bash
   cd backend
   ```
2. Install dependencies:
   ```bash
   npm install
   ```
3. Set up your environment variables (see below).
4. Run the development server:
   ```bash
   npm run dev
   ```

### Frontend (Mobile) Setup
1. Navigate to the mobile directory:
   ```bash
   cd mobile
   ```
2. Install dependencies:
   ```bash
   flutter pub get
   ```
3. Run the app on an emulator or physical device:
   ```bash
   flutter run
   ```

## 🔐 Environment Variables

To run this project, you will need to add the following environment variables.

**Backend (`backend/.env`):**
```env
MONGODB_URI=your_mongodb_connection_string
JWT_SECRET=your_jwt_secret_key
# Do not commit the actual .env file to version control!
```

**Frontend (`mobile/lib/core/config/api_config.dart`):**
Ensure that the `_physicalDeviceBase` or `_androidEmulatorBase` is configured with the correct IP address pointing to your backend development server.

## 📱 Screenshots

*(Add screenshots of your mobile application and backend dashboard here)*

| Login Screen | Dashboard | Inventory List |
| :---: | :---: | :---: |
| ![Login]() | ![Dashboard]() | ![List]() |

## 🚀 Deployment

**Backend (Vercel / Render):**
1. Push your code to GitHub.
2. Import the repository into your Vercel or Render dashboard.
3. Add the `MONGODB_URI` and `JWT_SECRET` environment variables.
4. Deploy the Next.js project.

**Frontend (Play Store / App Store):**
1. Follow the official Flutter documentation to [build and release for Android](https://docs.flutter.dev/deployment/android).
2. Follow the official Flutter documentation to [build and release for iOS](https://docs.flutter.dev/deployment/ios).
