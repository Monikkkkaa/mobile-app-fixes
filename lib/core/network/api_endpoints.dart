class ApiEndpoints {
  static const String baseUrl = 'https://api.hundredplus.com';
  // Auth Endpoints
  static const String sendOtp = '/api/v1/auth/user/otp-send';
  static const String verifyOtp = '/api/v1/auth/user/otp-verify';
  static const String getProfile = '/api/v1/user/profile';
  static const String updateProfile = '/api/v1/user/profile';
}
