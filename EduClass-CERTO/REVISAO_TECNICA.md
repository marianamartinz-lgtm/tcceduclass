# EduClass — revisão técnica da versão entregue

## Ajustes aplicados nesta revisão
- Removidas da navegação principal e do perfil as entradas de Materiais, YouTube/Google Acadêmico e Assistente/ferramentas.
- Removidas as telas e o serviço de conteúdo que implementavam essas áreas.
- Removido o indicador de Materiais do painel de progresso e a tabela Materiais da tela administrativa de consulta.
- Mantida a tabela `materials` no SQLite e mantidos os dados existentes: ela não é apagada nem migrada para fora do banco, para evitar perda de dados de instalações anteriores.
- Removido `android/local.properties`, que continha caminhos absolutos de Flutter/Android SDK de outro computador. O Flutter recria esse arquivo localmente.
- Mantida a estrutura de migração SQLite versão 5 já existente no projeto.

## Limitações importantes — não declarar como concluído
A versão recebida ainda não implementa integralmente todos os requisitos pedidos. Em particular:
- importação de listas de alunos de CSV/XLSX/TXT com pré-visualização e exportação identificada;
- fluxo completo de chamada por data/turma/disciplina com falta justificada e consulta de histórico;
- campos completos de avaliação, sincronização automática com calendário e edição de notas com leitura prévia de valores salvos;
- relatórios individuais e por turma com médias e frequência;
- sincronização/autorização real entre dispositivos no backend.

## Validação
Não foi possível executar `flutter pub get`, `flutter analyze`, testes automatizados ou gerar APK neste ambiente, pois os executáveis `flutter` e `dart` não estão instalados. Portanto, esta entrega ZIP contém as alterações de código descritas, mas a compilação Android e a execução em Android/desktop permanecem **não verificadas**. Não foi incluído APK porque não foi possível compilá-lo e validá-lo com segurança.
