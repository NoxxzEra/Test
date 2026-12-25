import 'qris_injector.dart';

class Router {
  Router._();

  static Map<String, dynamic> handleLocal(String text) {
    if (text.startsWith('/qris ')) {
      final parts = text.split(RegExp(r'\s+'));
      if (parts.length < 4) {
        return {
          'ok': false,
          'msg': 'usage: /qris <amount> <ref> <static_qris>'
        };
      }
      final amount = int.tryParse(parts[1]);
      if (amount == null) {
        return {'ok': false, 'msg': 'amount invalid'};
      }
      final ref = parts[2];
      final staticQris = parts.sublist(3).join();
      final payload = QrisInjector.makeDynamic(staticQris, amount, ref);
      return {
        'ok': true,
        'payload': payload,
        'ref': ref,
        'amount': amount
      };
    }
    return {'ok': false, 'msg': 'unknown'};
  }
}