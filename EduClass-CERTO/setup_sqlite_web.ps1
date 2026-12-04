$ErrorActionPreference = 'Stop'
Write-Host 'Preparando os arquivos SQLite Web do EduClass...' -ForegroundColor Cyan
flutter pub get
dart run sqflite_common_ffi_web:setup --force
Write-Host 'Concluído. Agora execute: flutter run -d chrome' -ForegroundColor Green
