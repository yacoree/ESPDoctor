import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/config/app_config.dart';
import '../../core/services/com_port_service.dart';
import '../../l10n/app_localizations.dart';
import '../widgets/dashboard_view.dart';
import '../widgets/commands_view.dart';
import '../widgets/esp_setup_view.dart';
import '../widgets/settings_view.dart';

/// Main screen with modern bottom navigation
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with TickerProviderStateMixin {
  int _currentIndex = 0;
  late final PageController _pageController;
  late final AnimationController _fabAnimationController;
  late final Animation<double> _fabScaleAnimation;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    
    _fabAnimationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _fabScaleAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _fabAnimationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _fabAnimationController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() => _currentIndex = index);
    if (index == 0 || index == 3) {
      _fabAnimationController.forward();
    } else {
      _fabAnimationController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final comState = ref.watch(comPortProvider);
    final config = ref.watch(appConfigProvider);
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Row(
        children: [
          // Modern Side Navigation
          _buildSideNav(context, colorScheme, l10n),
          
          VerticalDivider(thickness: 1, width: 1, color: colorScheme.outlineVariant.withOpacity(0.3)),
          
          // Main Content
          Expanded(
            child: Column(
              children: [
                // Top Bar with Connection Status
                _buildTopBar(context, comState, config, l10n, colorScheme),
                
                // Page Content
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: _onPageChanged,
                    physics: const NeverScrollableScrollPhysics(),
                    children: const [
                      DashboardView(),
                      CommandsView(),
                      EspSetupView(),
                      SettingsView(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSideNav(BuildContext context, ColorScheme colorScheme, AppLocalizations l10n) {
    final navItems = [
      (_NavItem(icon: Icons.dashboard_outlined, selectedIcon: Icons.dashboard, label: l10n.navDashboard), 0),
      (_NavItem(icon: Icons.code_outlined, selectedIcon: Icons.code, label: l10n.navCommands), 1),
      (_NavItem(icon: Icons.wifi_outlined, selectedIcon: Icons.wifi, label: l10n.navEspSetup), 2),
      (_NavItem(icon: Icons.settings_outlined, selectedIcon: Icons.settings, label: l10n.navSettings), 3),
    ];

    return Container(
      width: 88,
      color: colorScheme.surface,
      child: Column(
        children: [
          const SizedBox(height: 20),
          
          // App Icon
          _AnimatedNavIcon(
            isSelected: true,
            colorScheme: colorScheme,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [colorScheme.primary, colorScheme.tertiary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: colorScheme.primary.withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(Icons.memory, color: Colors.white, size: 26),
            ),
          ),
          const SizedBox(height: 6),
          Text('ESP', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: colorScheme.primary)),
          
          const SizedBox(height: 24),
          
          // Navigation Items
          Expanded(
            child: Column(
              children: navItems.map((item) {
                final navItem = item.$1;
                final index = item.$2;
                final isSelected = _currentIndex == index;
                
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: _NavButton(
                    icon: navItem.icon,
                    selectedIcon: navItem.selectedIcon,
                    label: navItem.label,
                    isSelected: isSelected,
                    colorScheme: colorScheme,
                    onTap: () {
                      _pageController.animateToPage(
                        index,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(
    BuildContext context,
    ComPortState comState,
    AppConfig config,
    AppLocalizations l10n,
    ColorScheme colorScheme,
  ) {
    final titles = [l10n.navDashboard, l10n.navCommands, l10n.navEspSetup, l10n.navSettings];
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(bottom: BorderSide(color: colorScheme.outlineVariant.withOpacity(0.3))),
      ),
      child: Row(
        children: [
          // Page Title with animation
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(
              titles[_currentIndex],
              key: ValueKey(_currentIndex),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          
          const Spacer(),
          
          // Connection Status
          _ConnectionBadge(comState: comState, l10n: l10n, colorScheme: colorScheme),
          
          const SizedBox(width: 16),
          
          // Connect/Disconnect Button
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: _buildConnectButton(context, comState, config, l10n, colorScheme),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectButton(
    BuildContext context,
    ComPortState comState,
    AppConfig config,
    AppLocalizations l10n,
    ColorScheme colorScheme,
  ) {
    final isConnected = comState.connectionState == ComConnectionState.connected;
    final isConnecting = comState.connectionState == ComConnectionState.connecting;
    final key = ValueKey(isConnected);

    return FilledButton.icon(
      key: key,
      onPressed: isConnecting ? null : () {
        if (isConnected) {
          ref.read(comPortProvider.notifier).disconnect();
        } else {
          ref.read(comPortProvider.notifier).connect(config.comPortName, config.baudRate);
        }
      },
      icon: isConnecting
          ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: colorScheme.onPrimary))
          : Icon(isConnected ? Icons.link_off : Icons.link, size: 18),
      label: Text(isConnecting ? l10n.connecting : (isConnected ? l10n.disconnect : l10n.connect)),
      style: FilledButton.styleFrom(
        backgroundColor: isConnected ? colorScheme.error : colorScheme.primary,
        foregroundColor: isConnected ? colorScheme.onError : colorScheme.onPrimary,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  _NavItem({required this.icon, required this.selectedIcon, required this.label});
}

class _NavButton extends StatefulWidget {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool isSelected;
  final ColorScheme colorScheme;
  final VoidCallback onTap;

  const _NavButton({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.isSelected,
    required this.colorScheme,
    required this.onTap,
  });

  @override
  State<_NavButton> createState() => _NavButtonState();
}

class _NavButtonState extends State<_NavButton> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: const Duration(milliseconds: 150), vsync: this);
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap();
      },
      onTapCancel: () => _controller.reverse(),
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) => Transform.scale(
          scale: _scaleAnimation.value,
          child: child,
        ),
        child: _AnimatedNavIcon(
          isSelected: widget.isSelected,
          colorScheme: widget.colorScheme,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.isSelected ? widget.selectedIcon : widget.icon,
                color: widget.isSelected ? widget.colorScheme.primary : widget.colorScheme.onSurfaceVariant,
                size: 24,
              ),
              const SizedBox(height: 4),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: widget.isSelected ? FontWeight.w600 : FontWeight.normal,
                  color: widget.isSelected ? widget.colorScheme.primary : widget.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedNavIcon extends StatelessWidget {
  final bool isSelected;
  final ColorScheme colorScheme;
  final Widget child;

  const _AnimatedNavIcon({required this.isSelected, required this.colorScheme, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isSelected ? colorScheme.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}

class _ConnectionBadge extends StatelessWidget {
  final ComPortState comState;
  final AppLocalizations l10n;
  final ColorScheme colorScheme;

  const _ConnectionBadge({required this.comState, required this.l10n, required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    Color bgColor, textColor;
    IconData icon;
    String text;

    switch (comState.connectionState) {
      case ComConnectionState.connected:
        bgColor = colorScheme.primaryContainer;
        textColor = colorScheme.onPrimaryContainer;
        icon = Icons.check_circle;
        text = l10n.statusConnected;
        break;
      case ComConnectionState.connecting:
        bgColor = colorScheme.tertiaryContainer;
        textColor = colorScheme.onTertiaryContainer;
        icon = Icons.sync;
        text = l10n.connecting;
        break;
      case ComConnectionState.error:
        bgColor = colorScheme.errorContainer;
        textColor = colorScheme.onErrorContainer;
        icon = Icons.error;
        text = l10n.connectionError;
        break;
      case ComConnectionState.disconnected:
      default:
        bgColor = colorScheme.surfaceContainerHighest;
        textColor = colorScheme.onSurfaceVariant;
        icon = Icons.circle_outlined;
        text = l10n.statusDisconnected;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (comState.connectionState == ComConnectionState.connecting)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: textColor)),
            )
          else
            Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 6),
          Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: textColor)),
        ],
      ),
    );
  }
}
