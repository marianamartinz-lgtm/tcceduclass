import 'package:flutter/material.dart';

import '../../core/utils/validators.dart';
import '../../services/auth_service.dart';
import '../../services/google_auth_service.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback onLogin;
  final VoidCallback onAdminLogin;

  const LoginScreen({
    super.key,
    required this.onLogin,
    required this.onAdminLogin,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final email = TextEditingController();
  final pass = TextEditingController();
  final name = TextEditingController();
  final municipality = TextEditingController();
  final state = TextEditingController();
  final city = TextEditingController();
  final school = TextEditingController();
  final classCount = TextEditingController();
  final auth = AuthService();

  bool register = false;
  bool busy = false;
  bool showPassword = false;
  final selectedYears = <String>{};
  final selectedSubjects = <String>{};

  static const availableYears = [
    'Educação Infantil',
    '1º ano',
    '2º ano',
    '3º ano',
    '4º ano',
    '5º ano',
    '6º ano',
    '7º ano',
    '8º ano',
    '9º ano',
    '1ª série EM',
    '2ª série EM',
    '3ª série EM',
  ];

  static const availableSubjects = [
    'Português',
    'Matemática',
    'Ciências',
    'História',
    'Geografia',
    'Inglês',
    'Arte',
    'Educação Física',
    'Física',
    'Química',
    'Biologia',
    'Filosofia',
    'Sociologia',
    'Outra',
  ];

  @override
  void dispose() {
    email.dispose();
    pass.dispose();
    name.dispose();
    municipality.dispose();
    state.dispose();
    city.dispose();
    school.dispose();
    classCount.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy || !_formKey.currentState!.validate()) return;

    if (register) {
      if (selectedYears.isEmpty || selectedSubjects.isEmpty) {
        _message('Selecione pelo menos um ano/série e uma matéria.');
        return;
      }

      final count = int.tryParse(classCount.text.trim());
      if (count == null || count < 1) {
        _message('Informe quantas turmas você atende (mínimo 1).');
        return;
      }
    }

    setState(() => busy = true);
    try {
      if (register) {
        final count = int.parse(classCount.text.trim());
        await auth.register(
          name.text,
          email.text,
          pass.text,
          municipality: municipality.text,
          state: state.text,
          city: city.text,
          schoolName: school.text,
          numberOfClasses: count,
          years: selectedYears.join(', '),
          subjects: selectedSubjects.join(', '),
        );
      } else {
        await auth.login(email.text, pass.text);
      }

      if (mounted) widget.onLogin();
    } catch (e) {
      if (mounted) {
        _message(e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> google() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final professor = await GoogleAuthService().signIn();
      if (mounted && professor != null) widget.onLogin();
    } catch (e) {
      if (mounted) {
        _message(
          'O acesso Google ainda precisa da configuração OAuth. '
          '${e.toString().replaceFirst('Exception: ', '')}',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= 900;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      body: SafeArea(
        child: desktop
            ? Row(
                children: [
                  Expanded(
                    flex: 11,
                    child: _BrandPanel(register: register),
                  ),
                  Expanded(
                    flex: 9,
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 44,
                          vertical: 32,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 430),
                          child: _formContent(),
                        ),
                      ),
                    ),
                  ),
                ],
              )
            : Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(22),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      children: [
                        const _CompactBrand(),
                        const SizedBox(height: 28),
                        _formContent(),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _formContent() {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          register ? 'Crie sua conta' : 'Boas-vindas de volta',
          style: const TextStyle(
            fontSize: 29,
            height: 1.15,
            fontWeight: FontWeight.w800,
            color: Color(0xFF18233B),
            letterSpacing: -0.7,
          ),
        ),
        const SizedBox(height: 9),
        Text(
          register
              ? 'Organize sua rotina docente em um só lugar.'
              : 'Entre para continuar organizando sua rotina docente.',
          style: const TextStyle(
            fontSize: 14,
            height: 1.5,
            color: Color(0xFF69748A),
          ),
        ),
        const SizedBox(height: 28),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (register) ...[
                _label('Nome completo'),
                TextFormField(
                  controller: name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: (v) => Validators.required(v, label: 'Nome'),
                  decoration: _decoration(
                    'Como podemos te chamar?',
                    Icons.person_outline_rounded,
                  ),
                ),
                const SizedBox(height: 17),
                _label('Município'),
                TextFormField(
                  controller: municipality,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: (v) => Validators.required(v, label: 'Município'),
                  decoration: _decoration(
                    'Município onde você trabalha',
                    Icons.location_city_outlined,
                  ),
                ),
                const SizedBox(height: 15),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('Estado (UF)'),
                          TextFormField(
                            controller: state,
                            textCapitalization: TextCapitalization.characters,
                            maxLength: 2,
                            textInputAction: TextInputAction.next,
                            validator: (v) =>
                                (v == null || v.trim().length != 2)
                                    ? 'Informe a UF'
                                    : null,
                            decoration: _decoration(
                              'Ex.: SP',
                              Icons.map_outlined,
                            ).copyWith(counterText: ''),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('Cidade'),
                          TextFormField(
                            controller: city,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            validator: (v) =>
                                Validators.required(v, label: 'Cidade'),
                            decoration: _decoration(
                              'Sua cidade',
                              Icons.place_outlined,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                _label('Escola'),
                TextFormField(
                  controller: school,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: (v) => Validators.required(v, label: 'Escola'),
                  decoration: _decoration(
                    'Nome da escola',
                    Icons.school_outlined,
                  ),
                ),
                const SizedBox(height: 15),
                _label('Quantas turmas você atende?'),
                TextFormField(
                  controller: classCount,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  validator: (v) {
                    final n = int.tryParse((v ?? '').trim());
                    return n == null || n < 1
                        ? 'Informe pelo menos 1 turma'
                        : null;
                  },
                  decoration: _decoration(
                    'Ex.: 4',
                    Icons.groups_outlined,
                  ),
                ),
                const SizedBox(height: 17),
                _label('Quais anos/séries você leciona?'),
                _choiceChips(availableYears, selectedYears),
                const SizedBox(height: 15),
                _label('Quais matérias você leciona?'),
                _choiceChips(availableSubjects, selectedSubjects),
                const SizedBox(height: 17),
              ],
              _label('E-mail'),
              TextFormField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: Validators.email,
                decoration: _decoration(
                  'voce@exemplo.com',
                  Icons.mail_outline_rounded,
                ),
              ),
              const SizedBox(height: 17),
              _label('Senha'),
              TextFormField(
                controller: pass,
                obscureText: !showPassword,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => submit(),
                validator: Validators.password,
                decoration: _decoration(
                  'Mínimo de 6 caracteres',
                  Icons.lock_outline_rounded,
                ).copyWith(
                  suffixIcon: IconButton(
                    tooltip: showPassword ? 'Ocultar senha' : 'Mostrar senha',
                    onPressed: () =>
                        setState(() => showPassword = !showPassword),
                    icon: Icon(
                      showPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 23),
              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: busy ? null : submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2166B2),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: busy
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          register ? 'Criar minha conta' : 'Entrar na plataforma',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(child: Divider(color: Colors.blueGrey.shade100)),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'ou continue com',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF8490A4),
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: Colors.blueGrey.shade100)),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: busy ? null : google,
                  icon: const Icon(Icons.g_mobiledata_rounded, size: 27),
                  label: const Text(
                    'Google',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF34405A),
                    side: const BorderSide(color: Color(0xFFDCE2ED)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    backgroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 21),
        Center(
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                register ? 'Já tem uma conta? ' : 'Ainda não tem conta? ',
                style: const TextStyle(
                  color: Color(0xFF68748A),
                  fontSize: 13,
                ),
              ),
              TextButton(
                onPressed: busy ? null : () => setState(() => register = !register),
                style: TextButton.styleFrom(
                  foregroundColor: colors.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                ),
                child: Text(
                  register ? 'Entrar' : 'Criar conta',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton.icon(
            onPressed: busy ? null : _openAdminAccess,
            icon: const Icon(Icons.admin_panel_settings_outlined, size: 18),
            label: const Text('Acesso do administrador'),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF2166B2),
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 14,
                color: Color(0xFF8B96A9),
              ),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Seus dados ficam salvos neste dispositivo.',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF8B96A9),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _choiceChips(List<String> options, Set<String> selected) {
    return Wrap(
      spacing: 7,
      runSpacing: 2,
      children: options.map((option) {
        return FilterChip(
          label: Text(option, style: const TextStyle(fontSize: 12)),
          selected: selected.contains(option),
          onSelected: busy
              ? null
              : (value) {
                  setState(() {
                    if (value) {
                      selected.add(option);
                    } else {
                      selected.remove(option);
                    }
                  });
                },
          selectedColor: const Color(0xFFDCE9FC),
          checkmarkColor: const Color(0xFF2166B2),
          side: BorderSide(
            color: selected.contains(option)
                ? const Color(0xFF2166B2)
                : const Color(0xFFDCE5E8),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        );
      }).toList(),
    );
  }

  Future<void> _openAdminAccess() async {
    final username = TextEditingController();
    final password = TextEditingController();
    var show = false;

    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, refresh) => AlertDialog(
          icon: const Icon(
            Icons.admin_panel_settings_rounded,
            color: Color(0xFF2166B2),
            size: 34,
          ),
          title: const Text('Acesso administrativo'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Área restrita para consultar os dados do sistema.'),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: username,
                  decoration: const InputDecoration(
                    labelText: 'Usuário',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: password,
                  obscureText: !show,
                  decoration: InputDecoration(
                    labelText: 'Senha',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      onPressed: () => refresh(() => show = !show),
                      icon: Icon(show ? Icons.visibility_off : Icons.visibility),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                const allowedUsers = {
                  'gloria@gmail',
                  'gloria@gmail.com',
                  'ana@gmail',
                  'ana@gmail.com',
                  'estella@gmail',
                  'estella@gmail.com',
                };
                final valid = allowedUsers.contains(
                      username.text.trim().toLowerCase(),
                    ) &&
                    password.text == '1234567';
                Navigator.pop(dialogContext, valid);
              },
              child: const Text('Entrar como admin'),
            ),
          ],
        ),
      ),
    );

    // Aguarda a animação de fechamento do diálogo antes de liberar os campos.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    username.dispose();
    password.dispose();

    if (!mounted || accepted == null) return;
    if (accepted) {
      widget.onAdminLogin();
    } else {
      _message('Usuário ou senha administrativa incorretos.');
    }
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFF34405A),
          ),
        ),
      );

  InputDecoration _decoration(String hint, IconData icon) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 14, color: Color(0xFF9AA4B5)),
        prefixIcon: Icon(icon, size: 20, color: const Color(0xFF7B879C)),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 17),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDCE2ED)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDCE2ED)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF2166B2), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFCF4141)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFCF4141), width: 1.5),
        ),
      );
}

class _BrandPanel extends StatelessWidget {
  final bool register;

  const _BrandPanel({required this.register});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(14),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF123D70),
            Color(0xFF2166B2),
            Color(0xFF21A6A1),
          ],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxHeight < 700;
          final narrow = constraints.maxWidth < 600;
          final horizontalPadding = narrow ? 24.0 : 42.0;
          final verticalPadding = compact ? 20.0 : 30.0;
          final titleSize = compact ? 29.0 : 36.0;
          final sectionSpacing = compact ? 14.0 : 22.0;

          return Stack(
            children: [
              Positioned(
                right: -95,
                top: -90,
                child: _Orb(
                  size: 300,
                  color: Colors.white.withValues(alpha: 0.045),
                ),
              ),
              Positioned(
                right: 20,
                bottom: -100,
                child: _Orb(
                  size: 260,
                  color: const Color(0xFF6F8FFF)
                      .withValues(alpha: 0.15),
                ),
              ),
              SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: verticalPadding,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: _BrandMark(size: 52),
                    ),
                    SizedBox(height: sectionSpacing),
                    Text(
                      register
                          ? 'Seu próximo\ncapítulo começa aqui.'
                          : 'Ensinar fica mais leve\nquando tudo se organiza.',
                      style: TextStyle(
                        fontSize: titleSize,
                        height: 1.12,
                        letterSpacing: -0.8,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: compact ? 12 : 18),
                    Text(
                      register
                          ? 'Monte seu espaço de trabalho e acompanhe cada etapa da sua rotina.'
                          : 'Planejamento, turmas e avaliações reunidos em um espaço feito para você.',
                      style: TextStyle(
                        fontSize: compact ? 14 : 16,
                        height: 1.55,
                        color: Colors.white.withValues(alpha: 0.82),
                      ),
                    ),
                    SizedBox(height: sectionSpacing),
                    const _Feature(
                      icon: Icons.calendar_month_outlined,
                      title: 'Planeje com clareza',
                      subtitle: 'Agenda e atividades no mesmo lugar',
                    ),
                    SizedBox(height: compact ? 12 : 17),
                    const _Feature(
                      icon: Icons.groups_2_outlined,
                      title: 'Acompanhe suas turmas',
                      subtitle: 'Registros de alunos, presença e avaliações',
                    ),
                    SizedBox(height: compact ? 12 : 17),
                    const _Feature(
                      icon: Icons.insights_outlined,
                      title: 'Tudo em um só lugar',
                      subtitle: 'Planejamento e agenda conectados',
                    ),
                    SizedBox(height: sectionSpacing),
                    Text(
                      'UM ESPAÇO DE TRABALHO DOCENTE',
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 1.8,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}


class _CompactBrand extends StatelessWidget {
  const _CompactBrand();

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/educlass_logo.png',
        width: 230,
        height: 78,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => const Text(
          'EduClass',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1A5AA4),
          ),
        ),
      );
}

class _BrandMark extends StatelessWidget {
  final double size;

  const _BrandMark({required this.size});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size * 2.6,
        height: size,
        child: Image.asset(
          'assets/educlass_logo.png',
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => const Text(
            'EduClass',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      );
}

class _Feature extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _Feature({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Colors.white, size: 21),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
}

class _Orb extends StatelessWidget {
  final double size;
  final Color color;

  const _Orb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
        ),
      );
}
