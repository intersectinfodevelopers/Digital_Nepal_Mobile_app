import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/session/session_manager.dart';
import '../../../data/datasources/remote/remote_api.dart';
import '../../../data/models/user_account.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => const [];
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.user);

  final UserAccount user;

  @override
  List<Object?> get props => [user.id];
}

class AuthError extends AuthState {
  const AuthError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

/// Drives the sign-in/out session. Tokens go to secure storage via
/// [SessionManager]; the mock enforces the 5-failure lockout
/// (ERR_AUTH_ACCOUNT_LOCKED) exactly like the future backend.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._api, this._session) : super(const AuthInitial());

  final RemoteApi _api;
  final SessionManager _session;

  Future<void> login(String username, String password) async {
    if (username.trim().isEmpty || password.isEmpty) {
      emit(const AuthError('Enter your username and password.'));
      return;
    }
    emit(const AuthLoading());
    try {
      final auth = await _api.login(username.trim(), password);
      await _session.signIn(auth);
      emit(AuthAuthenticated(auth.user));
    } on AppFailure catch (f) {
      emit(AuthError(f.message));
    } catch (e) {
      emit(AuthError('Sign-in failed: $e'));
    }
  }

  Future<void> logout() async {
    try {
      await _api.logout();
    } finally {
      await _session.signOut();
      emit(const AuthInitial());
    }
  }
}
