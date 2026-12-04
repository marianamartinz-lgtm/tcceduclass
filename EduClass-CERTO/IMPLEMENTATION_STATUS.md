# EduClass — revisão funcional

## Alterações desta entrega

- Cadastro/edição de turmas com série, disciplina, dias da semana, horário inicial/final, ano letivo e professor.
- Cadastro e edição individual de alunos.
- Importação de nomes colando lista em linhas ou CSV; duplicados na mesma turma são ignorados.
- Preparação de exportação CSV identificada com escola, turma, disciplina, dias, horário, nome e e-mail. O CSV é copiado para a área de transferência para ser salvo pelo usuário como `.csv`.
- Chamada por data e disciplina com presença, falta e falta justificada, incluindo campo para motivo.
- Histórico de chamadas com contagem de presentes, faltas e justificativas.
- Relatório por turma e relatório individual com frequência, média e notas por avaliação.
- Cadastro de prova, trabalho e atividade com data, descrição, critérios, valor máximo, disciplina, período e observações.
- Salvar/editar notas com validação contra o valor máximo e consultar as notas persistidas.
- Ao salvar uma avaliação, criar/atualizar um evento vinculado no calendário.
- Migração SQLite aditiva para corrigir as colunas de eventos e normalizar o status de chamadas antigas sem apagar os registros existentes.
- Corrigido o salvamento de turmas/alunos novos para preencher `created_at`, obrigatório no esquema.
- Removidas da navegação as áreas de Materiais e atalhos de ferramentas já removidos na revisão anterior; a tabela antiga `materials` é mantida no banco para preservar dados.

## Limitações conhecidas

- A importação atual aceita texto colado (linhas/CSV), não abre diretamente arquivos XLSX/PDF/DOCX.
- A exportação atual prepara e copia o CSV; ainda não gera automaticamente um arquivo baixável em todas as plataformas.
- O banco é local/offline-first. Sincronização real entre dispositivos e autenticação compartilhada no backend ainda precisam ser configuradas.
- Não foi gerado APK nesta sessão.

## Validação

O ambiente desta sessão não possui executáveis Flutter/Dart. Portanto, não foi possível executar `flutter analyze`, testes automatizados ou compilar APK/web após as alterações. É necessário validar no computador do projeto com `flutter pub get`, `flutter analyze` e `flutter run -d chrome`. O código foi revisado estaticamente, mas a compilação não está confirmada.
