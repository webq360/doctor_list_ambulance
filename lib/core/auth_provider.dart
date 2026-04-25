import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'api_client.dart';

class UserModel {
  final String id;
  final String name;
  final String phone;
  final String role;
  UserModel({required this.id, required this.name, required this.phone, required this.role});
  factory UserModel.fromJson(Map<String, dynamic> j) => UserModel(
        id: j['id'] ?? j['_id'] ?? '',
        name: j['name'] ?? '',
        phone: j['phone'] ?? '',
        role: j['role'] ?? 'ambulance_user',
      );
}

class AuthProvider extends ChangeNotifier {
  static const _storage = FlutterSecureStorage();
  UserModel? user;
  bool isLoading = false;
  String? error;

  Future<({bool success})> phoneLogin(String phone, String otp) async {
    isLoading = true; error = null; notifyListeners();
    try {
      final res = await ApiClient.dio.post('/auth/phone-login', data: {'phone': phone, 'otp': otp});
      final role = res.data['user']['role'];
      if (role != 'ambulance_user') {
        error = 'This app is for ambulance drivers only.';
        return (success: false);
      }
      await _storage.write(key: 'token', value: res.data['token']);
      user = UserModel.fromJson(res.data['user']);
      return (success: true);
    } on DioException catch (e) {
      error = e.response?.data?['message'] ?? 'Connection failed';
      return (success: false);
    } catch (_) {
      error = 'Something went wrong';
      return (success: false);
    } finally {
      isLoading = false; notifyListeners();
    }
  }

  Future<void> logout() async {
    await _storage.delete(key: 'token');
    user = null;
    notifyListeners();
  }

  Future<bool> isLoggedIn() async {
    final token = await _storage.read(key: 'token');
    if (token == null) return false;
    try {
      final res = await ApiClient.dio.get('/users/me');
      final role = res.data['role'];
      if (role != 'ambulance_user') { await _storage.delete(key: 'token'); return false; }
      user = UserModel.fromJson(res.data);
      notifyListeners();
      return true;
    } catch (_) { return false; }
  }
}
