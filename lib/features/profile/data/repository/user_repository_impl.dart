import 'package:dio/dio.dart';
import '../../../../core/network/api_endpoints.dart';

import '../../domain/repository/user_repository.dart';

class UserRepositoryImpl implements UserRepository {
  final Dio _dio;
  UserRepositoryImpl(this._dio);

  @override
  Future<Map<String, dynamic>> getProfile() async {
    final response = await _dio.get(ApiEndpoints.getProfile);
    return response.data['data'] as Map<String, dynamic>;
  }

  @override
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    final response = await _dio.put(ApiEndpoints.updateProfile, data: data);
    return response.data['data'] as Map<String, dynamic>;
  }
}
