import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../../models/models.dart';
import '../../repositories/repositories.dart';
import '../../services/auth_service.dart';
import '../classroom/classroom_screen.dart';

const _blue = Color(0xFF2166B2);
const _navy = Color(0xFF123D70);
const _cyan = Color(0xFF21A6A1);

class SchoolScreen extends StatefulWidget {
  final ValueChanged<int>? onSchoolSaved;
  const SchoolScreen({super.key, this.onSchoolSaved});
  @override State<SchoolScreen> createState() => _SchoolScreenState();
}

class _SchoolScreenState extends State<SchoolScreen> {
  final SchoolRepository repo = SchoolRepository();
  final AuthService auth = AuthService();
  List<School> items = [];
  bool loading = true;
  String filter = '';

  @override void initState() { super.initState(); load(); }

  Future<void> load() async {
    try {
      final user = await auth.current();
      final result = user?.id == null ? <School>[] : await repo.all(user!.id!);
      if (mounted) setState(() { items = result; loading = false; });
    } catch (_) { if (mounted) setState(() => loading = false); }
  }

  String locationQuery(School s) => [s.name, s.address, s.neighborhood, s.city, s.state, s.cep].where((v) => v.trim().isNotEmpty).join(', ');

  Future<void> openMap(String query) async {
    if (query.trim().isEmpty) return;
    final uri = Uri.https('www.openstreetmap.org', '/search', {'query': query});
    if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> edit([School? school]) async {
    final name = TextEditingController(text: school?.name ?? '');
    final cep = TextEditingController(text: school?.cep ?? '');
    final address = TextEditingController(text: school?.address ?? '');
    final neighborhood = TextEditingController(text: school?.neighborhood ?? '');
    final city = TextEditingController(text: school?.city ?? '');
    final uf = TextEditingController(text: school?.state ?? '');
    final complement = TextEditingController(text: school?.complement ?? '');
    bool lookingUp = false;
    bool dialogOpen = true;
    String? lookupMessage;
    String? error;
    String mapQuery() => [name.text, address.text, neighborhood.text, city.text, uf.text, cep.text].where((v) => v.trim().isNotEmpty).join(', ');

    Future<void> lookup(StateSetter refresh) async {
      // O diálogo pode ser fechado enquanto a consulta HTTP está em andamento.
      // Nesse caso, não atualize o StatefulBuilder nem acesse os controllers.
      void safeRefresh(VoidCallback update) {
        if (dialogOpen) refresh(update);
      }

      final digits = cep.text.replaceAll(RegExp(r'\D'), '');
      if (digits.length != 8) {
        safeRefresh(() => lookupMessage = 'Digite um CEP com 8 números.');
        return;
      }
      safeRefresh(() { lookingUp = true; lookupMessage = null; });
      try {
        // Consulta dois serviços ao mesmo tempo e usa a primeira resposta válida.
        // Assim, a tela não fica presa esperando um único provedor lento.
        Future<Map<String, dynamic>> viaCep() async {
          final response = await http
              .get(Uri.https('viacep.com.br', '/ws/$digits/json/'))
              .timeout(const Duration(seconds: 6));
          if (response.statusCode != 200) {
            throw Exception('ViaCEP indisponível.');
          }
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          if (data['erro'] == true) {
            throw Exception('CEP não encontrado.');
          }
          return data;
        }

        Future<Map<String, dynamic>> brasilApi() async {
          final response = await http
              .get(Uri.https('brasilapi.com.br', '/api/cep/v1/$digits'))
              .timeout(const Duration(seconds: 6));
          if (response.statusCode != 200) {
            throw Exception('BrasilAPI indisponível.');
          }
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          return {
            'logradouro': data['street'],
            'bairro': data['neighborhood'],
            'localidade': data['city'],
            'uf': data['state'],
          };
        }

        final result = Completer<Map<String, dynamic>>();
        void accept(Future<Map<String, dynamic>> request) {
          request.then<void>((data) {
            if (!result.isCompleted) result.complete(data);
          }, onError: (Object _) {
            // Aguarda a resposta do outro provedor se este falhar.
          });
        }

        accept(viaCep());
        accept(brasilApi());
        final data = await result.future.timeout(
          const Duration(seconds: 7),
          onTimeout: () => throw Exception(
            'Não foi possível consultar o CEP agora. Tente novamente.',
          ),
        );
        safeRefresh(() {
          address.text = data['logradouro']?.toString() ?? address.text;
          neighborhood.text = data['bairro']?.toString() ?? neighborhood.text;
          city.text = (data['localidade'] ?? data['city'])?.toString() ?? city.text;
          uf.text = (data['uf'] ?? data['state'])?.toString() ?? uf.text;
          lookupMessage = 'Endereço encontrado. Confira os dados antes de salvar.';
        });
      } catch (e) {
        safeRefresh(() => lookupMessage = e.toString().replaceFirst('Exception: ', ''));
      } finally {
        safeRefresh(() => lookingUp = false);
      }
    }

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, refresh) => AlertDialog(
            insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
            title: Text(school == null ? 'Adicionar escola' : 'Editar escola', style: const TextStyle(fontWeight: FontWeight.w800)),
            content: SizedBox(width: 520, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _SectionLabel('IDENTIFICAÇÃO'),
              TextField(controller: name, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Nome da escola *', prefixIcon: Icon(Icons.school_outlined), hintText: 'Ex.: Escola Municipal Horizonte')),
              const SizedBox(height: 14),
              const _SectionLabel('ENDEREÇO E CEP'),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: TextField(controller: cep, keyboardType: TextInputType.number, maxLength: 9, decoration: const InputDecoration(labelText: 'CEP', counterText: '', prefixIcon: Icon(Icons.markunread_mailbox_outlined), hintText: '00000-000'), onChanged: (value) {
                  final digits = value.replaceAll(RegExp(r'\D'), '');
                  final formatted = digits.length > 5 ? '${digits.substring(0, 5)}-${digits.substring(5, digits.length > 8 ? 8 : digits.length)}' : digits;
                  if (formatted != value && digits.length <= 8) cep.value = TextEditingValue(text: formatted, selection: TextSelection.collapsed(offset: formatted.length));
                })),
                const SizedBox(width: 8),
                Padding(padding: const EdgeInsets.only(top: 4), child: FilledButton.tonalIcon(onPressed: lookingUp ? null : () => lookup(refresh), icon: lookingUp ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.travel_explore), label: const Text('Buscar'))),
              ]),
              if (lookupMessage != null) Padding(padding: const EdgeInsets.only(top: 4, bottom: 8), child: Text(lookupMessage!, style: TextStyle(fontSize: 12, color: lookupMessage!.startsWith('Endereço') ? Colors.green.shade700 : Colors.deepOrange.shade700))),
              const SizedBox(height: 8),
              TextField(controller: address, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Rua / avenida', prefixIcon: Icon(Icons.route_outlined))),
              const SizedBox(height: 10),
              Row(children: [Expanded(child: TextField(controller: neighborhood, decoration: const InputDecoration(labelText: 'Bairro'))), const SizedBox(width: 10), Expanded(child: TextField(controller: complement, decoration: const InputDecoration(labelText: 'Complemento')))]),
              const SizedBox(height: 10),
              Row(children: [Expanded(flex: 3, child: TextField(controller: city, decoration: const InputDecoration(labelText: 'Cidade *'))), const SizedBox(width: 10), Expanded(child: TextField(controller: uf, maxLength: 2, decoration: const InputDecoration(labelText: 'UF', counterText: '')))]),
              const SizedBox(height: 14),
              _MiniMap(title: name.text.trim().isEmpty ? 'Prévia da localização' : name.text.trim(), subtitle: mapQuery().isEmpty ? 'Preencha o endereço para localizar a escola.' : mapQuery(), onOpen: mapQuery().trim().isEmpty ? null : () => openMap(mapQuery())),
              if (error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(error!, style: const TextStyle(color: Colors.red))),
            ]))),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
              FilledButton.icon(onPressed: () async {
                if (name.text.trim().isEmpty || city.text.trim().isEmpty) { refresh(() => error = 'Informe o nome da escola e a cidade.'); return; }
                final user = await auth.current();
                if (user?.id == null) { refresh(() => error = 'Entre novamente na sua conta para salvar.'); return; }
                try {
                  final savedId = await repo.save(School(id: school?.id, professorId: user!.id, name: name.text.trim(), city: city.text.trim(), state: uf.text.trim().toUpperCase(), cep: cep.text.trim(), address: address.text.trim(), neighborhood: neighborhood.text.trim(), complement: complement.text.trim()));
                  final schoolId = school?.id ?? savedId;
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                  await load();
                  if (mounted) widget.onSchoolSaved?.call(schoolId);
                } catch (e) { refresh(() => error = 'Não foi possível salvar: $e'); }
              }, icon: const Icon(Icons.check_rounded), label: const Text('Salvar escola')),
            ],
          ),
        ),
      );
    } finally {
      // Bloqueia callbacks de consultas HTTP que terminarem após fechar o diálogo.
      dialogOpen = false;
      // Evita liberar controllers enquanto o diálogo ainda anima o fechamento.
      await Future<void>.delayed(const Duration(milliseconds: 300));
      name.dispose(); cep.dispose(); address.dispose(); neighborhood.dispose(); city.dispose(); uf.dispose(); complement.dispose();
    }
  }

  Future<void> delete(School school) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Excluir escola?'), content: Text('Deseja excluir “${school.name}”?'), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Excluir'))]));
    if (ok == true && school.id != null) { await repo.delete(school.id!); await load(); }
  }

  @override
  Widget build(BuildContext context) {
    final shown = items
        .where((school) =>
            '${school.name} ${school.city} ${school.state} ${school.cep}'
                .toLowerCase()
                .contains(filter.toLowerCase()))
        .toList();

    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 100),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_navy, _blue, _cyan]),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SEU ESPAÇO DE TRABALHO',
                  style: TextStyle(
                    color: Colors.white70,
                    letterSpacing: 1.3,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Todas as escolas,\nem um só lugar.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    height: 1.12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Icon(
                      Icons.domain_verification_outlined,
                      color: Colors.white70,
                      size: 19,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${items.length} ${items.length == 1 ? 'unidade cadastrada' : 'unidades cadastradas'}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Minhas escolas',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                ),
              ),
              FilledButton.icon(
                onPressed: () => edit(),
                icon: const Icon(Icons.add_business_outlined),
                label: const Text('Adicionar'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            onChanged: (value) => setState(() => filter = value),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              hintText: 'Buscar por escola, cidade ou CEP',
              filled: true,
            ),
          ),
          const SizedBox(height: 14),
          if (loading)
            const Padding(
              padding: EdgeInsets.all(36),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (shown.isEmpty)
            _EmptySchools(hasFilter: filter.isNotEmpty, onAdd: edit)
          else
            ...shown.map(
              (school) => _SchoolCard(
                school: school,
                query: locationQuery(school),
                onOpen: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ClassroomScreen(school: school),
                  ),
                ),
                onMap: () => openMap(locationQuery(school)),
                onEdit: () => edit(school),
                onDelete: () => delete(school),
              ),
            ),
          const SizedBox(height: 8),
          const _SchoolTip(),
        ],
      ),
    );
  }

}

class _SectionLabel extends StatelessWidget {
  final String text; const _SectionLabel(this.text);
  @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(text, style: const TextStyle(fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w800, color: _blue)));
}

class _MiniMap extends StatelessWidget {
  final String title, subtitle; final VoidCallback? onOpen;
  const _MiniMap({required this.title, required this.subtitle, required this.onOpen});
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(gradient: const LinearGradient(colors: [_navy, _blue]), borderRadius: BorderRadius.circular(17)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Row(children: [Icon(Icons.radar_rounded, color: Colors.white), SizedBox(width: 8), Expanded(child: Text('PRÉVIA DA LOCALIZAÇÃO', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1))), Icon(Icons.satellite_alt_rounded, color: Colors.white70)]),
    const SizedBox(height: 10),
    Container(height: 112, width: double.infinity, decoration: BoxDecoration(color: const Color(0xFFE4EFF8), borderRadius: BorderRadius.circular(12)), child: Stack(alignment: Alignment.center, children: [Positioned.fill(child: CustomPaint(painter: _MapGridPainter())), const Icon(Icons.location_on_rounded, color: Color(0xFFDC445B), size: 42), Positioned(bottom: 7, child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)), child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: _navy))))])),
    const SizedBox(height: 8), Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12)),
    Align(alignment: Alignment.centerRight, child: TextButton.icon(onPressed: onOpen, icon: const Icon(Icons.open_in_new, color: Colors.white, size: 16), label: const Text('Abrir mapa real', style: TextStyle(color: Colors.white)))),
  ]));
}

class _MapGridPainter extends CustomPainter {
  @override void paint(Canvas canvas, Size size) {
    final road = Paint()..color = const Color(0xFFA9C6D8)..strokeWidth = 5;
    final fine = Paint()..color = const Color(0xFFC5D9E7)..strokeWidth = 1.2;
    for (var i = 0; i < 5; i++) { final y = size.height * i / 4; canvas.drawLine(Offset(0, y), Offset(size.width, y + (i.isEven ? 13 : -8)), road); }
    for (var i = 0; i < 6; i++) { final x = size.width * i / 5; canvas.drawLine(Offset(x, 0), Offset(x + (i.isEven ? 15 : -9), size.height), road); }
    for (var i = 1; i < 8; i++) { final y = size.height * i / 8; canvas.drawLine(Offset(0, y), Offset(size.width, y), fine); }
  }
  @override bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SchoolCard extends StatelessWidget {
  final School school; final String query; final VoidCallback onOpen, onMap, onEdit, onDelete;
  const _SchoolCard({required this.school, required this.query, required this.onOpen, required this.onMap, required this.onEdit, required this.onDelete});
  @override Widget build(BuildContext context) => Container(margin: const EdgeInsets.only(bottom: 12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: _blue.withOpacity(.10)), boxShadow: [BoxShadow(color: _navy.withOpacity(.035), blurRadius: 14, offset: const Offset(0, 5))]), child: InkWell(borderRadius: BorderRadius.circular(18), onTap: onOpen, child: Padding(padding: const EdgeInsets.all(15), child: Row(children: [
    Container(width: 52, height: 52, decoration: BoxDecoration(color: const Color(0xFFE6F0FD), borderRadius: BorderRadius.circular(15)), child: const Icon(Icons.school_rounded, color: _blue, size: 27)),
    const SizedBox(width: 13),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(school.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)), const SizedBox(height: 5), Text([school.address, school.neighborhood, school.city, school.state].where((x) => x.trim().isNotEmpty).join(' • '), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.black54, fontSize: 12)), if (school.cep.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 7), child: Row(children: [const Icon(Icons.location_on_outlined, size: 14, color: _cyan), const SizedBox(width: 4), Text(school.cep, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _navy))]))])),
    PopupMenuButton<String>(onSelected: (v) { if (v == 'map') onMap(); if (v == 'edit') onEdit(); if (v == 'delete') onDelete(); }, itemBuilder: (_) => const [PopupMenuItem(value: 'map', child: Text('Abrir mapa')), PopupMenuItem(value: 'edit', child: Text('Editar')), PopupMenuItem(value: 'delete', child: Text('Excluir'))]),
  ]))));
}

class _EmptySchools extends StatelessWidget {
  final bool hasFilter; final VoidCallback onAdd;
  const _EmptySchools({required this.hasFilter, required this.onAdd});
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(28), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: _blue.withOpacity(.1))), child: Column(children: [Icon(hasFilter ? Icons.search_off_rounded : Icons.add_business_outlined, size: 48, color: _blue), const SizedBox(height: 12), Text(hasFilter ? 'Nenhuma escola encontrada' : 'Comece adicionando uma escola', textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)), const SizedBox(height: 6), Text(hasFilter ? 'Tente buscar por outro nome ou cidade.' : 'Cadastre endereço e CEP para manter a localização organizada.', textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)), if (!hasFilter) Padding(padding: const EdgeInsets.only(top: 14), child: FilledButton.icon(onPressed: onAdd, icon: const Icon(Icons.add), label: const Text('Adicionar primeira escola')))]));
}

class _SchoolTip extends StatelessWidget {
  const _SchoolTip();
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: const Color(0xFFE7F2FC), borderRadius: BorderRadius.circular(16)), child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.tips_and_updates_outlined, color: _blue), SizedBox(width: 10), Expanded(child: Text('Dica: toque em uma escola para organizar suas turmas. O botão de opções permite editar os dados ou abrir o endereço no mapa.', style: TextStyle(color: _navy, fontSize: 12, height: 1.4)))]));
}
