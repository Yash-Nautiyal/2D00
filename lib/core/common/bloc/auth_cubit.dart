import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthCubit extends Cubit<User?> {
  AuthCubit() : super(Supabase.instance.client.auth.currentUser);

  Future<void> signIn(String email, String password) async {
    final res = await Supabase.instance.client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    if (res.user == null || res.session == null) {
      throw AuthException('Sign in failed. Please check your credentials.');
    }
    emit(res.user);
  }

  Future<void> signUp(
    String email,
    String password, {
    String? firstName,
    String? lastName,
  }) async {
    final res = await Supabase.instance.client.auth.signUp(
      email: email,
      password: password,
      data: {
        if (firstName != null) 'first_name': firstName,
        if (lastName != null) 'last_name': lastName,
      },
    ); // :contentReference[oaicite:1]{index=1}

    if (res.user == null || res.session == null) {
      throw AuthException('Sign Up failed. Please check your credentials.');
    }
    emit(res.user);
  }

  Future<void> signOut() async {
    await Supabase.instance.client.auth.signOut();
    emit(null);
  }

  void refreshUser() {
    emit(Supabase.instance.client.auth.currentUser);
  }
}
