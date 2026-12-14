import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/i18n.dart';
import 'auth.dart';

void toast(BuildContext context, String msg) {
  if (msg.isEmpty) return;
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
}

/// True when signed in; otherwise offers the login page and returns false.
bool requireLogin(BuildContext context, String why) {
  if (Auth.me != null) return true;
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(why),
      behavior: SnackBarBehavior.floating,
      action: SnackBarAction(label: tx('লগইন', 'Log in'), onPressed: () => context.push('/login')),
    ));
  return false;
}
