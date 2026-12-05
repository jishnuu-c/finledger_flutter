import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as legacy_provider;
import '../../core/auth/permission_helper.dart';
import '../../core/services/token_service.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';

/// Declarative permission gate mirroring Angular's `HasPermissionDirective`.
///
/// Renders [child] when [permission] / [permissions] is empty or the active
/// user possesses at least one of the specified permission strings.
/// Otherwise renders [fallback] (defaults to [SizedBox.shrink]).
class HasPermission extends ConsumerStatefulWidget {
  final String? permission;
  final List<String> permissions;
  final Set<String>? grantedPermissionsOverride;
  final Widget child;
  final Widget fallback;

  const HasPermission({
    super.key,
    this.permission,
    this.permissions = const [],
    this.grantedPermissionsOverride,
    this.fallback = const SizedBox.shrink(),
    required this.child,
  });

  /// Convenience constructor accepting a list of allowed permissions (OR logic).
  const HasPermission.any({
    super.key,
    required this.permissions,
    this.grantedPermissionsOverride,
    this.fallback = const SizedBox.shrink(),
    required this.child,
  }) : permission = null;

  @override
  ConsumerState<HasPermission> createState() => _HasPermissionState();
}

class _HasPermissionState extends ConsumerState<HasPermission> {
  TokenService? _observedTokenService;

  void _onTokenChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _attachTokenListener(TokenService? service) {
    if (identical(_observedTokenService, service)) return;
    _observedTokenService?.removeListener(_onTokenChanged);
    _observedTokenService = service;
    _observedTokenService?.addListener(_onTokenChanged);
  }

  @override
  void dispose() {
    _observedTokenService?.removeListener(_onTokenChanged);
    super.dispose();
  }

  List<String> get _requiredPermissions {
    final list = <String>[];
    if (widget.permission != null && widget.permission!.trim().isNotEmpty) {
      list.add(widget.permission!.trim());
    }
    for (final p in widget.permissions) {
      if (p.trim().isNotEmpty) {
        list.add(p.trim());
      }
    }
    return list;
  }

  Set<String> _resolveGrantedPermissions(BuildContext context) {
    if (widget.grantedPermissionsOverride != null) {
      return widget.grantedPermissionsOverride!;
    }

    TokenService? tokenService;
    try {
      tokenService = legacy_provider.Provider.of<TokenService>(context, listen: true);
    } on legacy_provider.ProviderNotFoundException {
      try {
        tokenService = ref.read(tokenServiceProvider);
      } catch (_) {
        tokenService = null;
      }
    } catch (_) {
      tokenService = null;
    }

    if (tokenService != null) {
      _attachTokenListener(tokenService);
      if (tokenService.currentUser != null) {
        return tokenService.permissionSet;
      }
    }

    return ref.watch(permissionsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final required = _requiredPermissions;
    if (required.isEmpty) {
      return widget.child;
    }

    final granted = _resolveGrantedPermissions(context);
    final allowed = required.any(granted.contains);
    return allowed ? widget.child : widget.fallback;
  }
}
