class AuthInterceptor {
  const AuthInterceptor();

  Map<String, String> headers([String? token]) {
    return token == null ? const {} : {'Authorization': 'Bearer $token'};
  }
}
