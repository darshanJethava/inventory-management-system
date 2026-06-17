import 'package:flutter/foundation.dart';

/// Minimal [Listenable] used as [GoRouter.refreshListenable].
class RouterNotifier extends ChangeNotifier {
  void ping() => notifyListeners();
}
