# EduClass Desktop (Web)

Esta pasta contém uma versão desktop separada para executar no navegador do computador. A interface funcional é a mesma implementação Flutter usada pelo mobile: os arquivos `lib/` são compartilhados, então alterações feitas nesses arquivos podem ser compiladas tanto para Android quanto para desktop/web. O pacote desktop não inclui o projeto Android.

## Requisitos
- Flutter instalado e configurado no computador.
- Node.js (somente para executar a API incluída).

## Executar o desktop
Abra o PowerShell nesta pasta (onde está `pubspec.yaml`) e execute:

```powershell
flutter pub get
flutter run -d chrome
```

Para gerar os arquivos estáticos do site:

```powershell
flutter build web --release
```

Os arquivos gerados ficam em `build/web/`.

## Executar a API incluída
Em outro terminal:

```powershell
cd backend
npm install
npm start
```

Teste a API em `http://localhost:3000/health`.

## Importante sobre sincronização mobile ↔ desktop
O app usa SQLite local no dispositivo/navegador. No código recebido, o endpoint `/sync` do backend apenas confirma que recebeu a requisição; ele **não persiste nem distribui** os dados e o `SyncService` não faz sincronização automática das tabelas. Portanto, esta entrega compartilha a implementação/telas entre builds, mas ainda não sincroniza cadastros, chamadas, notas e calendário entre aparelhos diferentes. Para isso, é necessária uma camada de API com armazenamento central e integração dos repositórios Flutter; não seria correto afirmar que a sincronização já funciona.

## Limites desta versão
- A interface é desenhada pelo Flutter; `web/desktop.css` cuida apenas da moldura/página do navegador, não substitui as telas Dart por HTML/CSS puro.
- A compilação deve ser validada no computador com `flutter analyze` e `flutter run -d chrome`.
- Configure `BACKEND_BASE_URL` com `--dart-define` quando for integrar chamadas à API. Para um celular acessar uma API hospedada no PC, `localhost` não representa o computador; use o IP local do PC ou um endereço publicado e configure CORS/HTTPS conforme o ambiente.
