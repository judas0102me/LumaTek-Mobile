import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';

/// Igual que en la web: solo los administradores crean, editan, activan o
/// desactivan invernaderos, zonas, dispositivos y sensores, y cambian la
/// configuración de riego. El empleado consulta, riega y atiende alertas.
/// El servidor lo exige de todos modos; esto solo evita mostrar botones que fallarían.
bool canManage(BuildContext context) => context.watch<AuthService>().user?.role == 'company_admin';
