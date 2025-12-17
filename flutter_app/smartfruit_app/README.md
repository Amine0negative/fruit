# SmartFruit Flutter App

## Setup Instructions

### 1. Install Flutter
Make sure Flutter is installed: https://flutter.dev/docs/get-started/install

### 2. Install Dependencies
```bash
cd flutter_app/smartfruit_app
flutter pub get
```

### 3. Firebase Setup
1. Create a Firebase project at https://console.firebase.google.com
2. Add Android/iOS apps to your Firebase project
3. Download `google-services.json` (Android) and `GoogleService-Info.plist` (iOS)
4. Place them in:
   - Android: `android/app/google-services.json`
   - iOS: `ios/Runner/GoogleService-Info.plist`

### 4. Add TFLite Models
Copy trained models to:
- `assets/models/fruit_recognition.tflite`
- `assets/models/fruit_recognition_final.h5`
- `assets/models/fruit_classes.json`
- `assets/models/ripeness_detection.tflite`
- `assets/models/ripeness_classes.json`

### 5. Configure API Keys
Edit `lib/services/voice_service.dart`:
- Add your OpenAI API key OR Gemini API key
- Set `useGemini = true` if using Gemini

Edit `lib/services/nutrition_service.dart`:
- Add your USDA API key

### 6. Run the App
```bash
flutter run
```

## Features

- ✅ Firebase Authentication (Email/Password)
- ✅ Fruit Classification (TFLite)
- ✅ Ripeness Detection
- ✅ Voice Assistant (Speech-to-Text + GPT/Gemini + Text-to-Speech)
- ✅ Nutritional Information (USDA API)
- ✅ Smoothie Recipes
- ✅ Storage Tips
- ✅ Classification History

## Project Structure

```
lib/
├── main.dart
├── screens/
│   ├── auth/ (Login, Signup, Forgot Password)
│   ├── home/ (Main navigation)
│   ├── classification/ (Fruit recognition)
│   ├── voice/ (Voice assistant)
│   ├── history/ (Classification history)
│   ├── profile/ (User profile)
│   └── about/ (About screen)
├── services/
│   ├── auth_service.dart
│   ├── firebase_service.dart
│   ├── ml_service.dart
│   ├── voice_service.dart
│   └── nutrition_service.dart
└── widgets/
    └── fruit_result_card.dart
```

