# 2. Installation Guides

This document defines the system requirements, environment configurations, and step-by-step installation instructions for all three components of the **SketchTale** platform:

1. **SketchTale Backend API (`sketch-tale-backend-main/`)** — ASP.NET Core 8 Clean Architecture REST API serving authentication, stories, AI character generation, daily limits, payments, and moderation.
2. **SketchTale Web Frontend (`FE/`)** — React 19 + Vite 8 web portal for Guests/Public, Parents, Content Managers, and Administrators.
3. **SketchTale Mobile Application (Root Flutter project — `sketch_table`)** — Flutter application dedicated to the Child role (drawing canvas & AI character creation, interactive story reading, vocabulary learning, and quizzes).

---

## 2.1 System Requirements

### 2.1.1 Hardware Requirements (Development & Target Environments)

| Component | Minimum | Recommended |
| :--- | :--- | :--- |
| **Development Machine CPU** | 64-bit Dual-Core (x86_64 or ARM64) | Quad-Core or higher (for .NET API, Android Emulator & Gradle builds) |
| **Development Machine RAM** | 8 GB | 16 GB or higher |
| **Available Disk Space** | 20 GB (.NET SDK, Node.js, Flutter SDK, Android SDK, Gradle/NuGet caches) | 35 GB SSD |
| **Network** | Stable Internet connection (required for NuGet/npm/pub packages, PostgreSQL/Neon, Cloudinary, Gemini AI, PayOS, SendGrid) | Broadband connection |
| **Target Mobile Device** | Android smartphone or tablet (API level per Flutter `minSdkVersion`) | Android tablet in landscape orientation (16:9 / 16:10) |
| **Target Web Browser** | Latest Chrome, Microsoft Edge, Firefox, or Safari | Google Chrome / Microsoft Edge (latest stable) |

### 2.1.2 Software Requirements — Backend API (`sketch-tale-backend-main/`)

| Software / Tool | Required Version | Purpose |
| :--- | :--- | :--- |
| **Operating System** | Windows 10/11, macOS 12+, or Linux (Ubuntu 20.04+) | Host development / server environment |
| **.NET SDK** | **.NET 8.0 SDK (`net8.0`, C# 12)** | Building, running, and testing the ASP.NET Core 8 solution (`sketch_tale.sln`) |
| **Database Server** | **PostgreSQL 15+** (local instance or **Neon Cloud PostgreSQL**) | Primary relational database (`Npgsql.EntityFrameworkCore.PostgreSQL 8.0.0`) |
| **Docker** *(Optional)* | Docker Desktop / Engine 24+ | Containerized build & deployment (`Dockerfile` uses `mcr.microsoft.com/dotnet/aspnet:8.0` & `sdk:8.0`, ports `8080`/`8081`) |
| **IDE** *(Optional)* | Visual Studio 2022, JetBrains Rider, or VS Code (C# Dev Kit) | Code editing & debugging |
| **Git** | 2.30+ | Version control |

**Key Backend Architecture & Dependencies (`.csproj`):**
- **Solution Projects:** `sketch_tale.Domain`, `sketch_tale.Application`, `sketch_tale.Infrastructure`, `sketch_tale.API`, `sketch_tale.UnitTests`
- **ORM & Database:** `Microsoft.EntityFrameworkCore 8.0.11`, `Npgsql.EntityFrameworkCore.PostgreSQL 8.0.0`, `Microsoft.EntityFrameworkCore.Design 8.0`, `Microsoft.EntityFrameworkCore.Tools 8.0.0`
- **Auth & Identity:** `Microsoft.AspNetCore.Identity.EntityFrameworkCore 8.0.0`, `Microsoft.AspNetCore.Authentication.JwtBearer 8.0.0` (with JWT blacklist & refresh token rotation)
- **Mapping, Auditing & Docs:** `AutoMapper.Extensions.Microsoft.DependencyInjection 12.0.0`, `Audit.EntityFramework.Core 32.3.1`, `Swashbuckle.AspNetCore 6.6.2`
- **Third-Party Integrations:** `CloudinaryDotNet 1.29.3` (image & audio storage), `SendGrid 9.29.3` (transactional email), `payOS 2.1.0` (subscription checkout), Google Gemini API (drawing vision analysis & character image generation), ClearBackdrop API (character background removal)
- **Unit Testing:** `xunit 2.9.2`, `Moq 4.20.72`, `Microsoft.NET.Test.Sdk 17.12.0`, `coverlet.collector 6.0.2`

### 2.1.3 Software Requirements — Web Frontend (`FE/`)

| Software / Tool | Required Version | Purpose |
| :--- | :--- | :--- |
| **Operating System** | Windows 10/11, macOS 12+, or Linux (Ubuntu 20.04+) | Host development environment |
| **Node.js** | **20.19+** or **22.12+** | JavaScript runtime required by Vite 8 and React 19 |
| **npm** | Bundled with Node.js (v10+) | Dependency management (`package-lock.json`) |
| **Git** | 2.30+ | Version control |
| **Playwright Browsers** *(Optional — QA/Testing)* | Installed via `npx playwright install` | End-to-end, API, and accessibility testing (`@playwright/test ^1.63.0`) |

**Key Web Frontend Stack & Dependencies (`FE/package.json`):**
- **Framework & Bundler:** React `^19.2.8`, React DOM `^19.2.8`, Vite `^8.3.0`, `@vitejs/plugin-react` `^6.1.1`
- **Routing & State/Data:** `react-router-dom ^7.18.4`, `@tanstack/react-query ^5.103.1`
- **UI & Utilities:** `@fontsource-variable/nunito ^5.3.0`, `@phosphor-icons/react ^2.1.10`, `fflate ^0.8.3`
- **Code Quality & Testing:** `oxlint ^1.81.0`, `prettier ^3.9.7`, `@playwright/test ^1.63.0`, `@axe-core/playwright ^4.13.0`, `lighthouse ^13.4.1`

### 2.1.4 Software Requirements — Mobile Application (`sketch_table`)

| Software / Tool | Required Version | Purpose |
| :--- | :--- | :--- |
| **Operating System** | Windows 10/11, macOS 12+, or Linux | Flutter development environment |
| **Flutter SDK** | Compatible with **Dart SDK `^3.13.2`** | Cross-platform UI framework (`android/` and `web/` targets) |
| **Dart SDK** | **`^3.13.2`** *(bundled with Flutter SDK)* | Application language runtime (`pubspec.yaml`) |
| **Java Development Kit (JDK)** | **JDK 17** | Required by Android Gradle build (`JavaVersion.VERSION_17`, `JvmTarget.JVM_17`) |
| **Android Studio & Android SDK** | Latest stable (AGP `9.1.0`, Kotlin `2.4.0`, Gradle Wrapper `9.3.1`) | Android compilation, SDK platforms, build-tools, and Android Emulator |
| **Google Chrome** *(Optional)* | Latest stable | Running/debugging Flutter Web (`flutter run -d chrome`) |
| **Git** | 2.30+ | Version control |

**Key Mobile Dependencies (`pubspec.yaml`):**
- **Networking & Config:** `http ^1.6.0`, `http_parser ^4.1.2`, `flutter_dotenv ^6.0.1`
- **Storage & Media:** `shared_preferences ^2.5.6`, `audioplayers ^6.8.1`
- **UI & Typography:** `google_fonts ^8.2.1`, `cupertino_icons ^1.0.8`
- **Linting:** `flutter_lints ^6.0.0`

**Required Android Permissions (`android/app/src/main/AndroidManifest.xml`):**
- `android.permission.INTERNET` & `android.permission.ACCESS_NETWORK_STATE` — Backend API, audio streaming, and Cloudinary media loading.
- `android.permission.READ_EXTERNAL_STORAGE` (Android 12 and below, `maxSdkVersion="32"`) & `android.permission.READ_MEDIA_IMAGES` (Android 13+) — Uploading child drawings from device gallery.
- `android:usesCleartextTraffic="true"` — Enabled to allow local HTTP backend testing (e.g., `http://10.0.2.2:5000` or `http://10.0.2.2:8080`).

### 2.1.5 Service Endpoints & External Dependencies

| Service | Default / Staging Endpoint | Local Development Equivalent |
| :--- | :--- | :--- |
| **Backend API** | `https://sketch-tale-be.onrender.com` (Swagger: `/swagger`) | `http://localhost:5000` (`dotnet run`) or `http://localhost:8080` (Docker) |
| **Android Emulator → Local BE** | — | `http://10.0.2.2:5000` or `http://10.0.2.2:8080` |
| **Web Frontend** | `https://sketch-tale-fe-web.vercel.app` | `http://localhost:5173` (`npm run dev`) |
| **External Cloud Services** | PostgreSQL (Neon), Cloudinary (Images & Audio), Google Gemini API, ClearBackdrop API, PayOS, SendGrid | Required API keys in Backend `appsettings.Development.json` or environment variables |

---

## 2.2 Installation Instruction

### 2.2.1 Prerequisites Verification

Before installing the applications, verify all required runtimes and SDKs on your machine:

```bash
# Check Git
git --version

# Check .NET 8 SDK (for Backend API)
dotnet --version

# Check Node.js & npm (for Web FE — requires Node 20.19+ or 22.12+)
node -v
npm -v

# Check Java JDK (for Mobile Android — requires JDK 17)
java -version

# Check Flutter & Dart SDK (for Mobile — requires Dart ^3.13.2)
flutter --version
flutter doctor
```

Ensure `flutter doctor` reports no critical issues for the Flutter and Android toolchains (accept Android SDK licenses via `flutter doctor --android-licenses` if prompted).

---

### 2.2.2 Backend API (`sketch-tale-backend-main/`) Installation & Configuration

#### Step 1: Navigate to the Backend directory
```bash
cd sketch-tale-backend-main
```

#### Step 2: Configure Application Settings
Create or edit `sketch_tale.API/appsettings.Development.json` (do **not** commit real secrets to Git; in production/Docker, supply these via environment variables using `__` separators such as `ConnectionStrings__DefaultConnection`):

```json
{
  "ConnectionStrings": {
    "DefaultConnection": "Host=<POSTGRES_HOST>; Database=<DB_NAME>; Username=<DB_USER>; Password=<DB_PASSWORD>; SSL Mode=VerifyFull; Channel Binding=Require;"
  },
  "JwtSettings": {
    "Secret": "<YOUR_JWT_SECRET_MIN_32_CHARS>",
    "Issuer": "SketchTaleAPI",
    "Audience": "SketchTaleClient",
    "ExpiryMinutes": 60
  },
  "SendGridSettings": {
    "ApiKey": "<YOUR_SENDGRID_API_KEY>",
    "FromEmail": "no-reply@sketchtale.app",
    "FromName": "Sketch Tale"
  },
  "ClientSettings": {
    "ResetPasswordUrl": "http://localhost:5173/reset-password",
    "ConfirmEmailUrl": "http://localhost:5173/confirm-email"
  },
  "Cloudinary": {
    "CloudName": "<YOUR_IMAGE_CLOUD_NAME>",
    "ApiKey": "<YOUR_CLOUDINARY_API_KEY>",
    "ApiSecret": "<YOUR_CLOUDINARY_API_SECRET>"
  },
  "CloudinaryAudio": {
    "CloudName": "<YOUR_AUDIO_CLOUD_NAME>",
    "ApiKey": "<YOUR_AUDIO_CLOUDINARY_API_KEY>",
    "ApiSecret": "<YOUR_AUDIO_CLOUDINARY_API_SECRET>"
  },
  "PayOS": {
    "ClientId": "<YOUR_PAYOS_CLIENT_ID>",
    "ApiKey": "<YOUR_PAYOS_API_KEY>",
    "ChecksumKey": "<YOUR_PAYOS_CHECKSUM_KEY>",
    "ReturnUrl": "http://localhost:5173/payment/success",
    "CancelUrl": "http://localhost:5173/payment/cancel"
  },
  "GeminiSettings": {
    "ApiKey": "<YOUR_GEMINI_API_KEY>",
    "VisionModel": "gemini-3.5-flash-lite",
    "ImageGenerationModel": "gemini-2.5-flash-image"
  },
  "ClearBackdrop": {
    "ApiUrl": "https://clearbackdrop.com/api/v1/remove-background",
    "ApiKey": "<YOUR_CLEARBACKDROP_API_KEY>"
  }
}
```

#### Step 3: Restore Packages & Build the Solution
```bash
# Restore NuGet dependencies for all projects
dotnet restore sketch_tale.sln

# Build the solution
dotnet build sketch_tale.sln --no-restore
```

#### Step 4: Run Automated Unit Tests
```bash
dotnet test sketch_tale.UnitTests/sketch_tale.UnitTests.csproj --configuration Release --verbosity normal
```

#### Step 5: Run the Backend API Locally
```bash
dotnet run --project sketch_tale.API
```

> **Automatic Database Migration & Seed:**
> On startup (`Program.cs`), the API automatically executes `context.Database.MigrateAsync()` against the configured PostgreSQL database and runs `SeedData.InitializeAsync(services)` to create schema tables and default seed accounts (`admin`, `manager`, `parent`, `child`).

- **HTTP URL (default profile):** `http://localhost:5000`
- **HTTPS URL (`https` profile):** `https://localhost:7000`
- **Swagger UI:** `http://localhost:5000/swagger` (navigating to `/` automatically redirects to `/swagger`)

#### Step 6: Optional — Build & Run with Docker (Render / Container Deployment)
The repository includes a multi-stage `Dockerfile` exposing ports `8080` and `8081`:

```bash
# Build container image
docker build -t sketchtale-api .

# Run container (pass required secrets via --env-file or -e flags)
docker run -d --name sketchtale-api -p 8080:8080 \
  -e ASPNETCORE_ENVIRONMENT=Production \
  -e ConnectionStrings__DefaultConnection="<POSTGRES_CONNECTION_STRING>" \
  -e JwtSettings__Secret="<YOUR_JWT_SECRET>" \
  sketchtale-api
```
Swagger UI will be accessible at `http://localhost:8080/swagger`.

---

### 2.2.3 Web Frontend (`FE/`) Installation & Configuration

#### Step 1: Navigate to the Web Frontend directory
```bash
cd FE
```

#### Step 2: Configure Environment Variables
Vite does **not** load `.env.example` automatically. Create `.env.development` from the template before starting the dev server:

- **macOS / Linux (Bash/Zsh):**
  ```bash
  cp .env.example .env.development
  ```
- **Windows (PowerShell):**
  ```powershell
  Copy-Item .env.example .env.development
  ```

Review and update `.env.development` as needed:

```dotenv
# Primary API mode (real | mock) and Backend API base URL
VITE_API_MODE=real
VITE_API_URL=https://sketch-tale-be.onrender.com/api

# Route variant for Parent Reader pages ("pages" for Render, "published" for newer local BE)
VITE_PARENT_READER_PAGES_ROUTE=pages

# Per-module API mode overrides (real | mock | disabled)
VITE_CONTENT_API_MODE=real
VITE_PARENT_API_MODE=mock
VITE_PARENT_PROFILE_API_MODE=real
VITE_PARENT_CATALOG_API_MODE=mock
VITE_PARENT_CONTENT_REPORTS_API_MODE=disabled
VITE_PARENT_SUBSCRIPTION_API_MODE=disabled
VITE_PARENT_QUIZ_RESULTS_API_MODE=real
VITE_PARENT_PAYMENT_API_MODE=mock
VITE_PARENT_APPROVALS_API_MODE=mock
VITE_ADMIN_API_MODE=mock
VITE_ADMIN_CATALOG_API_MODE=real
VITE_ADMIN_REPORTS_API_MODE=real
VITE_ADMIN_MODERATION_CATALOG_API_MODE=real
VITE_WF05_MODERATION_API_MODE=disabled
```

> **Note:**
> - To point Web FE at your local Backend (`dotnet run`), set `VITE_API_URL=http://localhost:5000/api` (or `http://localhost:8080/api` for Docker).
> - For production builds (`npm run build`), Vite automatically reads `FE/.env.production`, where live Parent, Content Manager, and Admin modules are enabled.

#### Step 3: Install Dependencies
```bash
npm ci
```

#### Step 4: Run, Lint, Build, and Test
```bash
# Start local Vite dev server (default: http://localhost:5173)
npm run dev

# Start isolated story-demo mode (http://127.0.0.1:5175)
npm run dev:story

# Run static linter (Oxlint)
npm run lint

# Build production bundle (outputs to FE/dist/)
npm run build

# Preview production build locally
npm run preview

# Run Playwright automated tests (run `npx playwright install` first if browsers are not installed)
npm test
```

#### Step 5: Production Deployment Configuration (Vercel)
`FE/vercel.json` is preconfigured with SPA rewrites (`/(.*) -> /index.html`). When deploying to Vercel:
1. Set **Root Directory** to `FE`.
2. Set **Build Command** to `npm run build` and **Output Directory** to `dist`.
3. Configure the required `VITE_*` environment variables (matching `FE/.env.production`) in the Vercel dashboard.

---

### 2.2.4 Mobile Application (Flutter — `sketch_table`) Installation & Configuration

#### Step 1: Navigate to the Mobile Project Root
Ensure you are at the repository root containing `pubspec.yaml`:

```bash
cd <path-to-workspace-root>
```

#### Step 2: Configure Environment Variables (`.env`)
The `.env` file is registered as a Flutter asset in `pubspec.yaml` and loaded at startup via `flutter_dotenv` (`AppConfig.init()`). Create `.env` from `.env.example`:

- **macOS / Linux (Bash/Zsh):**
  ```bash
  cp .env.example .env
  ```
- **Windows (PowerShell):**
  ```powershell
  Copy-Item .env.example .env
  ```

Configure `API_BASE_URL` and endpoints inside `.env`:

```dotenv
# Backend API Base URL:
# - Staging / Production: https://sketch-tale-be.onrender.com
# - Android Emulator (Local BE): http://10.0.2.2:5000 (dotnet run) or http://10.0.2.2:8080 (Docker)
# - Web / Localhost (Local BE): http://localhost:5000 or http://localhost:8080
API_BASE_URL=https://sketch-tale-be.onrender.com

# API Endpoint Paths
API_LOGIN_CHILD_ENDPOINT=/api/auth/login/child
API_UPLOAD_AVATAR_ENDPOINT=/api/upload/avatar
API_CHARACTER_MAPPINGS_ENDPOINT=/api/user-story-character-mappings
API_CONTENT_REPORTS_ENDPOINT=/api/content-reports
API_CHAR_TYPES_ENDPOINT=/api/char-types
API_CREDIT_COSTS_ENDPOINT=/api/credit-costs
```

> **Tip:** Override `API_BASE_URL` at launch time without modifying `.env`:
> ```bash
> flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000
> ```

#### Step 3: Verify Android SDK Path (`android/local.properties`)
Flutter automatically generates `android/local.properties` on first run. Ensure it points to your local Android SDK and Flutter SDK (keep out of Git):

```properties
sdk.dir=<path-to-your-Android-SDK>
flutter.sdk=<path-to-your-Flutter-SDK>
```

#### Step 4: Install Flutter Packages
```bash
flutter pub get
```

#### Step 5: Run the Application
```bash
# List connected devices / emulators
flutter devices

# Run on an Android Emulator or physical Android device (landscape tablet recommended)
flutter run

# Or run Flutter Web preview in Google Chrome
flutter run -d chrome
```

#### Step 6: Build Release Artifacts & Verify
```bash
# Run static analysis
flutter analyze

# Run unit & widget tests
flutter test

# Build release Android APK (output: build/app/outputs/flutter-apk/app-release.apk)
flutter build apk --release

# Build Android App Bundle for Google Play (output: build/app/outputs/bundle/release/app-release.aab)
flutter build appbundle --release

# Build Flutter Web release bundle (output: build/web/)
flutter build web --release
```

> **Release Signing Note:** `android/app/build.gradle.kts` currently uses the `debug` signing config for `buildTypes.release` to streamline staging builds. Before publishing to Google Play, configure a production `keystore.jks` + `key.properties` and update `applicationId`.

---

### 2.2.5 Post-Installation Verification Checklist

| Component | Verification Step | Expected Result |
| :--- | :--- | :--- |
| **Backend API** | Open `http://localhost:5000/swagger` (or `http://localhost:8080/swagger` via Docker) and test `POST /api/auth/login` with a seed account | Swagger UI loads, database migrations & seed complete on startup, and JWT login returns `200 OK` |
| **Web Frontend** | Open `http://localhost:5173` and log in with a valid Parent / Content Manager / Admin account | Dashboard loads without console/CORS errors and retrieves live data from `VITE_API_URL` |
| **Mobile App** | Launch on Android Emulator/Device and log in with a valid Child account | Home screen loads child profile, recommended stories, story library, and drawing canvas |
| **End-to-End Flow** | Create a character on Mobile → approve in Web Parent portal → open & play a story on Mobile | Drawing analysis & generation succeed, approval updates character status, story pages & audio play properly |
