import 'package:firebase_auth/firebase_auth.dart';

Future<bool> isAccountVerified() async {
  User? user = FirebaseAuth.instance.currentUser;

  await user?.reload();
  if (user?.email == null) {
    return true;
  }
  return user?.emailVerified ?? false;
}
