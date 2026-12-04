import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/utils/app_config.dart';

class SyncService {
  Future<bool> health() async {
    if (AppConfig.backendBaseUrl.isEmpty) return false;
    try { final r=await http.get(Uri.parse('${AppConfig.backendBaseUrl}/health')).timeout(const Duration(seconds:5)); return r.statusCode==200; } catch (_) { return false; }
  }
  Future<void> push(Map<String,dynamic> payload) async {
    if (AppConfig.backendBaseUrl.isEmpty) return;
    await http.post(Uri.parse('${AppConfig.backendBaseUrl}/sync'),headers:{'content-type':'application/json'},body:jsonEncode(payload)).timeout(const Duration(seconds:10));
  }
}
