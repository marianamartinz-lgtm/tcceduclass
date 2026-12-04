# Configurações externas indispensáveis

O núcleo offline-first não precisa de chaves. As integrações abaixo são opcionais/externas:

- YouTube Data API: forneça `--dart-define=YOUTUBE_API_KEY=...` para pesquisa real.
- OpenAlex: funciona sem chave; `OPENALEX_MAILTO` é opcional.
- Google Sign-In: precisa dos identificadores OAuth e arquivos de configuração da conta Google.
- Assistente externo: `AI_ENDPOINT` e `AI_API_KEY` somente se você decidir trocar o assistente local por um provedor externo.

Nenhuma chave secreta é embutida no código-fonte.


## Obrigatório para executar no Chrome (SQLite Web)

O pacote `sqflite_common_ffi_web` precisa dos arquivos WebAssembly e do worker. Depois de `flutter pub get`, execute na raiz do projeto:

```powershell
dart run sqflite_common_ffi_web:setup --force
```

Esse comando gera `web/sqlite3.wasm` e `web/sqflite_sw.js`. Se a configuração já existir e precisar ser recriada:

```powershell
dart run sqflite_common_ffi_web:setup --force
```

Depois execute `flutter run -d chrome`. O banco Web é armazenado no IndexedDB do navegador e fica vinculado à origem/porta usada. A implementação Web do SQLite é experimental; para produção, considere um banco de dados de servidor.
