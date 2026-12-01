import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/src/toast/engine/toastification.dart';

extension ContextExt on BuildContext {
  ToastificationThemeData get toastTheme => ToastificationTheme.of(this);
}
