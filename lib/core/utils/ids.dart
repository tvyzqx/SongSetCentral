import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// Generates a new globally-unique id for a database row.
String newId() => _uuid.v4();
