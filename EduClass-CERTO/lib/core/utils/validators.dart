class Validators {
  static String? required(String? value, {String label = 'Campo'}) => value == null || value.trim().isEmpty ? '$label é obrigatório.' : null;
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'E-mail é obrigatório.';
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim());
    return ok ? null : 'Informe um e-mail válido.';
  }
  static String? password(String? value) => value == null || value.length < 6 ? 'A senha deve ter pelo menos 6 caracteres.' : null;
  static String? grade(double? value) => value == null || value < 0 || value > 10 ? 'A nota deve estar entre 0 e 10.' : null;
}
