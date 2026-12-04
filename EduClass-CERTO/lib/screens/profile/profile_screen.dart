import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../wellness/wellness_screen.dart';
import '../progress/progress_screen.dart';
import '../notifications/notifications_screen.dart';

class ProfileScreen extends StatelessWidget {
  final Professor? user;
  final VoidCallback onLogout;
  final bool isDarkMode;
  final VoidCallback onToggleTheme;

  const ProfileScreen({
    super.key,
    this.user,
    required this.onLogout,
    this.isDarkMode = false,
    required this.onToggleTheme,
  });

  @override
  Widget build(BuildContext c) {
    final initial = (user?.name.isNotEmpty ?? false)
        ? user!.name[0].toUpperCase()
        : 'P';

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CircleAvatar(radius: 30, child: Text(initial)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? 'Professor',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(user?.email ?? ''),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: SwitchListTile.adaptive(
              secondary: Icon(isDarkMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded),
              title: const Text('Tema escuro'),
              subtitle: Text(isDarkMode ? 'Modo escuro ativado' : 'Modo claro ativado'),
              value: isDarkMode,
              onChanged: (_) => onToggleTheme(),
            ),
          ),
          const SizedBox(height: 8),
          _item(c, Icons.insights, 'Meu progresso', () {
            Navigator.push(c, MaterialPageRoute(builder: (_) => const ProgressScreen()));
          }),
          _item(c, Icons.notifications_none, 'Notificações', () {
            Navigator.push(c, MaterialPageRoute(builder: (_) => const NotificationsScreen()));
          }),
          _item(c, Icons.self_improvement, 'Mente e Bem-Estar', () {
            Navigator.push(c, MaterialPageRoute(builder: (_) => const WellnessScreen()));
          }),
          _item(c, Icons.logout, 'Sair', () async {
            await AuthService().logout();
            onLogout();
          }),
          const SizedBox(height: 30),
          const Text(
            'EduClass • rotina docente offline-first',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _item(BuildContext c, IconData i, String t, VoidCallback fn) {
    return Card(
      child: ListTile(
        leading: Icon(i),
        title: Text(t),
        trailing: const Icon(Icons.chevron_right),
        onTap: fn,
      ),
    );
  }
}
