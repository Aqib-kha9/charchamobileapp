import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../models/app_user.dart';
import '../../services/auth_service.dart';

/// Authority Profile (doc §5.1.11).
///
/// Shows the officer's account info, allows switching between demo
/// authority roles (for judges), and provides logout.
class AuthorityProfileScreen extends StatefulWidget {
  final AppUser user;
  const AuthorityProfileScreen({super.key, required this.user});

  @override
  State<AuthorityProfileScreen> createState() =>
      _AuthorityProfileScreenState();
}

class _AuthorityProfileScreenState
    extends State<AuthorityProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser ?? widget.user;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _ProfileHeader(user: user),
          const SizedBox(height: 16),
          _AccountInfo(user: user),
          const SizedBox(height: 16),
          _RoleSwitcher(current: user),
          const SizedBox(height: 16),
          _DangerZone(),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// Profile header
// ──────────────────────────────────────────────
class _ProfileHeader extends StatelessWidget {
  final AppUser user;
  const _ProfileHeader({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: AppTheme.surface.withValues(alpha: 0.3),
            child: Text(
              user.roleEmoji,
              style: const TextStyle(fontSize: 32),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            user.name,
            style: const TextStyle(
              color: AppTheme.onPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            user.roleLabel,
            style: TextStyle(
              color: AppTheme.onPrimary.withValues(alpha: 0.8),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            user.designation ?? user.department ?? '—',
            style: TextStyle(
              color: AppTheme.onPrimary.withValues(alpha: 0.7),
              fontSize: 12,
            ),
          ),
          if (user.isVerifiedAuthority) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.surface.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.verified, size: 14, color: AppTheme.onPrimary),
                  SizedBox(width: 6),
                  Text(
                    'Verified Official',
                    style: TextStyle(
                        color: AppTheme.onPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// Account info
// ──────────────────────────────────────────────
class _AccountInfo extends StatelessWidget {
  final AppUser user;
  const _AccountInfo({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Account Information',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          const SizedBox(height: 12),
          _InfoRow(label: 'Email', value: user.email),
          _InfoRow(
              label: 'Department',
              value: user.department ?? '—'),
          _InfoRow(
              label: 'Ward / Zone',
              value: user.ward ?? user.zone ?? 'City-wide'),
          _InfoRow(
              label: 'Designation',
              value: user.designation ?? '—'),
          _InfoRow(
              label: 'Resolution Score',
              value: '${user.resolutionScore}/100'),
          _InfoRow(
              label: 'Issues Resolved',
              value: '${user.issuesResolved}'),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// Role switcher (demo convenience for judges)
// ──────────────────────────────────────────────

/// Seeded demo accounts (password: `password123`) that judges can switch
/// between to explore each role's view.  These correspond to the users
/// created by `backend/src/utils/seedData.js`.
const _demoAccounts = <_DemoAccount>[
  _DemoAccount(
    email: 'commissioner@lucknowmc.gov.in',
    name: 'Dr. Ananya Mishra',
    roleLabel: 'Super Admin',
    emoji: '🏛️',
  ),
  _DemoAccount(
    email: 'ce-pwd@up.gov.in',
    name: 'Rajesh Verma',
    roleLabel: 'Department Head',
    emoji: '👨‍💼',
  ),
  _DemoAccount(
    email: 'ward-hazratganj@lucknowmc.gov.in',
    name: 'Imran Khan',
    roleLabel: 'Ward Officer',
    emoji: '🛡️',
  ),
  _DemoAccount(
    email: 'aarav.sharma@email.com',
    name: 'Aarav Sharma',
    roleLabel: 'Citizen',
    emoji: '👤',
  ),
];

class _DemoAccount {
  final String email;
  final String name;
  final String roleLabel;
  final String emoji;
  const _DemoAccount({
    required this.email,
    required this.name,
    required this.roleLabel,
    required this.emoji,
  });
}

class _RoleSwitcher extends StatefulWidget {
  final AppUser current;
  const _RoleSwitcher({required this.current});

  @override
  State<_RoleSwitcher> createState() => _RoleSwitcherState();
}

class _RoleSwitcherState extends State<_RoleSwitcher> {
  String? _switchingEmail;

  Future<void> _switchTo(String email) async {
    setState(() => _switchingEmail = email);
    try {
      await AuthService.instance.login(email: email, password: 'password123');
    } catch (_) {
      // ignore — the snackbar is handled by the caller if needed
    } finally {
      if (mounted) setState(() => _switchingEmail = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.swap_horiz, size: 18,
                  color: Color(0xFF3B82F6)),
              const SizedBox(width: 8),
              const Text(
                'Switch Role (Demo)',
                style: TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Jump between roles to explore each view. Uses seeded accounts (password: password123).',
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 12),
          ..._demoAccounts.map(
            (a) => _RoleTile(
              emoji: a.emoji,
              name: a.name,
              subtitle: a.roleLabel,
              isCurrent: a.email == widget.current.email,
              isLoading: _switchingEmail == a.email,
              onTap: () => _switchTo(a.email),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleTile extends StatelessWidget {
  final String emoji;
  final String name;
  final String subtitle;
  final bool isCurrent;
  final bool isLoading;
  final VoidCallback onTap;
  const _RoleTile({
    required this.emoji,
    required this.name,
    required this.subtitle,
    required this.isCurrent,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        radius: 16,
        backgroundColor: const Color(0xFF1E3A8A).withValues(alpha: 0.1),
        child: Text(
          emoji,
          style: const TextStyle(fontSize: 16),
        ),
      ),
      title: Text(
        name,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontSize: 11,
          color: Colors.grey.shade600,
        ),
      ),
      trailing: isLoading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : isCurrent
              ? const Icon(Icons.check_circle,
                  color: Color(0xFF10B981), size: 20)
              : const Icon(Icons.chevron_right, color: Colors.grey),
      onTap: isCurrent || isLoading ? null : onTap,
    );
  }
}

// ──────────────────────────────────────────────
// Danger zone (logout)
// ──────────────────────────────────────────────
class _DangerZone extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEF4444).withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: const Color(0xFFEF4444).withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Session',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: Color(0xFFEF4444),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFEF4444),
                side: const BorderSide(
                    color: Color(0xFFEF4444)),
              ),
              onPressed: () => _confirmLogout(context),
              icon: const Icon(Icons.logout, size: 18),
              label: const Text('Log Out'),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log Out?'),
        content: const Text(
            'You will be returned to the login screen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await AuthService.instance.logout();
    }
  }
}
