import 'package:cloud_firestore/cloud_firestore.dart';

typedef Json = Map<String, dynamic>;

extension DocX on DocumentSnapshot<Json> {
  /// Data with the document id merged in as `id`, or null if missing.
  Json? withId() {
    final d = data();
    return d == null ? null : {...d, 'id': id};
  }
}

extension QueryX on QuerySnapshot<Json> {
  List<T> mapDocs<T>(T Function(Json) f) => [
    for (final d in docs) f({...d.data(), 'id': d.id}),
  ];
}
