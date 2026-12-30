# Cloud Notes

A Flutter mobile cloud app using Firebase Authentication, Cloud Firestore and a REST API.

## Features

- Register, log in, log out and password reset
- Create, edit, delete and search private notes
- Quotes from https://dummyjson.com/quotes with pull-to-refresh
- Input validation, error messages and confirmation dialogs
- Custom app icon

## Setup

1. Create a Firebase project and enable Email/Password authentication.
2. Create a Firestore database in production mode.
3. Run `flutterfire configure --platforms=android`.
4. Publish the rules in `firestore.rules`.
5. Run `flutter pub get`, then `flutter run`.

## Database structure

`users/{uid}/notes/{noteId}`

| Field | Type | Validation |
|---|---|---|
| title | string | required, 1-100 characters |
| body | string | up to 2000 characters |
| createdAt | timestamp | required |
| updatedAt | timestamp | server time on every write |

## Security

Users can access only their own notes. Writes with missing or extra fields are rejected.

## Screenshots

<img src="screenshots/login.jpg" width="250" alt="Login">
<img src="screenshots/notes.jpg" width="250" alt="Notes">
<img src="screenshots/quotes.jpg" width="250" alt="Quotes">
<img src="screenshots/firestore.png" width="700" alt="Firestore">
