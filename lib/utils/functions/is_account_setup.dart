import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<bool> isAccountSetup() async {
  try {
    User? user = FirebaseAuth.instance.currentUser;
    DocumentSnapshot<Map<String, dynamic>> snapshot = await FirebaseFirestore
        .instance
        .collection('users')
        .doc(user?.uid)
        .get();
    if (snapshot.exists) {
      return snapshot.get('accountSetup');
    }
  } on Exception {
    return false;
  }
  return false;
}
