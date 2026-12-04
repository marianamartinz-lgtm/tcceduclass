# EduClass

Plataforma Flutter offline-first para organizar a rotina docente.

## Executar no Chrome

No PowerShell, abra esta pasta (a pasta que contém `pubspec.yaml`) e rode:

```powershell
flutter pub get
flutter analyze
flutter run -d chrome
```

## Executar no Android

Com Android Studio e Android SDK configurados:

```powershell
flutter devices
flutter run
```

Para gerar APK debug:

```powershell
flutter build apk --debug
```

## Funcionalidades pedagógicas revisadas

- Cadastro de escolas, turmas, disciplinas e horários.
- Cadastro individual de alunos e importação por lista colada.
- Exportação CSV via área de transferência.
- Chamada por data com presença, falta e falta justificada, mais histórico.
- Avaliações com critérios, data, valor máximo e integração com calendário.
- Lançamento/consulta de notas e relatórios por aluno/turma.

Consulte `IMPLEMENTATION_STATUS.md` para limites conhecidos e validação pendente. A compilação desta revisão ainda precisa ser confirmada no ambiente Flutter local.
