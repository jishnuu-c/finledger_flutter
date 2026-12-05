import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as legacy_provider;
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../services/token_service.dart';

/// Reads the current user's permission set safely from Riverpod or Provider context.
final permissionsProvider = Provider<Set<String>>((ref) {
  try {
    final authState = ref.watch(authNotifierProvider);
    final user = authState.user;
    if (user != null) {
      return user.permissions.toSet();
    }
  } catch (_) {
    // authNotifierProvider may be uninitialized if tokenServiceProvider isn't overridden in tests.
  }
  try {
    final tokenService = ref.watch(tokenServiceProvider);
    return tokenService.permissionSet;
  } catch (_) {
    return const <String>{};
  }
});

/// Permission utilities mirroring Angular's AuthService permission helpers.
class PermissionHelper {
  const PermissionHelper._();

  /// Safely resolves the [TokenService] from either legacy Provider or Riverpod.
  static TokenService? maybeResolveTokenService(
    BuildContext context, {
    WidgetRef? ref,
    bool listen = false,
  }) {
    try {
      return legacy_provider.Provider.of<TokenService>(context, listen: listen);
    } on legacy_provider.ProviderNotFoundException {
      // Fallback to Riverpod if available.
    } catch (_) {
      // Ignore non-provider errors.
    }

    if (ref != null) {
      try {
        return ref.read(tokenServiceProvider);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  /// Checks whether the active user holds [permission].
  static bool hasPermission(
    BuildContext context,
    String permission, {
    WidgetRef? ref,
  }) {
    if (permission.isEmpty) return true;
    return hasAnyPermission(context, [permission], ref: ref);
  }

  /// Checks whether [required] is empty or the active user holds at least one permission in [required].
  static bool hasAnyPermission(
    BuildContext context,
    List<String> required, {
    WidgetRef? ref,
  }) {
    if (required.isEmpty) return true;

    final tokenService = maybeResolveTokenService(context, ref: ref);
    if (tokenService != null) {
      return tokenService.hasAnyPermission(required);
    }

    if (ref != null) {
      final perms = ref.read(permissionsProvider);
      return required.any(perms.contains);
    }

    return false;
  }
}
