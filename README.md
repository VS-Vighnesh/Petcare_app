# Petcare App

A comprehensive Flutter application for pet care management. This app enables pet owners to manage their pets, book veterinary appointments, track vaccinations, and view medical histories. Veterinarians can manage appointments and create diagnoses, while administrators can oversee the entire system.

## Features

### For Pet Owners
- Register and manage pet profiles
- Book veterinary appointments
- Track vaccination schedules and receive alerts
- View medical history and diagnoses
- Manage multiple pets

### For Veterinarians
- View scheduled appointments
- Create and manage diagnoses
- Write prescriptions
- Access pet medical histories

### For Administrators
- Manage users and veterinarians
- View system reports
- Oversee all platform activities

## Project Structure

```
lib/
├── main.dart                    # App entry point
├── firebase_options.dart        # Firebase configuration (auto-generated)
│
├── models/                      # Data models
│   ├── user_model.dart
│   ├── pet_model.dart
│   ├── appointment_model.dart
│   ├── vet_model.dart
│   ├── diagnosis_model.dart
│   └── vaccine_model.dart
│
├── services/                    # Backend services
│   ├── auth_service.dart       # Firebase Authentication
│   └── firestore_service.dart  # Firestore Database operations
│
└── screens/                     # UI Screens
    ├── auth/
    │   ├── login_screen.dart
    │   └── register_screen.dart
    ├── admin/
    │   └── admin_panel.dart
    ├── vet/
    │   ├── vet_dashboard.dart
    │   ├── add_diagnosis_screen.dart
    │   └── write_prescription_screen.dart
    └── pet_owner/
        ├── owner_dashboard.dart
        ├── my_pets_screen.dart
        ├── add_pet_screen.dart
        ├── book_appointment_screen.dart
        ├── vaccine_alerts_screen.dart
        └── visit_history_screen.dart
```

## Getting Started

### Prerequisites
- Flutter SDK (version 3.10.7 or higher)
- Dart SDK
- Firebase project setup
- Android Studio or Xcode (for mobile development)

### Installation

1. **Clone the repository:**
   ```bash
   git clone <repository-url>
   cd petcare_app
   ```

2. **Install dependencies:**
   ```bash
   flutter pub get
   ```

3. **Configure Firebase:**
   ```bash
   flutterfire configure
   ```
   This will generate `firebase_options.dart` with your Firebase project credentials.

4. **Run the app:**
   ```bash
   flutter run
   ```

## Firebase Setup

The app uses Firebase for backend services:

- **Firebase Authentication:** User login and registration
- **Firestore Database:** Storing user, pet, appointment, diagnosis, and vaccine data
- **Firebase Storage:** Storing user photos and documents

### Collections in Firestore:
- `users` - User accounts and profiles
- `pets` - Pet information
- `appointments` - Veterinary appointments
- `vets` - Veterinarian profiles
- `diagnoses` - Medical diagnoses
- `vaccines` - Vaccination records

## Dependencies

- **firebase_core:** Firebase initialization
- **firebase_auth:** User authentication
- **cloud_firestore:** Database operations
- **firebase_storage:** File storage
- **provider:** State management

## Development

### Code Structure

Each screen is organized as a StatefulWidget with:
- TextEditingControllers for form inputs
- Loading states for API calls
- Proper initialization and disposal of resources

Each model includes:
- Factory constructor for creating instances from Firestore data
- `toMap()` method for converting to Firestore format
- All relevant fields with null safety

Services provide:
- Authentication operations (login, register, logout, password reset)
- CRUD operations for all data models
- Error handling and exception management

## Building for Production

### Android:
```bash
flutter build apk
# or for app bundle
flutter build appbundle
```

### iOS:
```bash
flutter build ios
```

## Testing

Run tests with:
```bash
flutter test
```

## Troubleshooting

### Firebase Configuration Issues
If `firebase_options.dart` is missing, run:
```bash
flutterfire configure
```

### Dependency Issues
Clear and reinstall dependencies:
```bash
flutter clean
flutter pub get
```

### Build Issues
- Clean build cache: `flutter clean`
- Get latest dependencies: `flutter pub get`
- Rebuild: `flutter run`

## Contributing

1. Create a feature branch
2. Commit your changes
3. Push to the repository
4. Create a Pull Request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For issues or questions, please open an issue on the repository.

## Future Enhancements

- [ ] Real-time notifications for appointments
- [ ] Prescription management with reminder notifications
- [ ] Veterinary clinic search and ratings
- [ ] Payment integration
- [ ] Video consultation support
- [ ] Medical report generation
- [ ] Integration with pet health wearables

---

**Note:** This is a template structure. Implement the UI and business logic according to your requirements.
