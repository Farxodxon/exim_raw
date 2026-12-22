// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../core/app_shell_controller.dart';
import '../core/theme_controller.dart';
import '../i18n/app_lang.dart';
import '../i18n/translate.dart';
import '../theme/app_palette.dart';

class NavItem {
  final String id;
  final String label;
  final IconData icon;
  final WidgetBuilder builder;
  final String? group;

  const NavItem({
    required this.id,
    required this.label,
    required this.icon,
    required this.builder,
    this.group,
  });
}

class AppShell extends StatefulWidget {
  final List<NavItem> navItems;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final AppShellController controller;
  final String profileTooltip;
  final VoidCallback onLogout;
  final String legacyTitle;
  final ThemeController? themeController;

  const AppShell({
    super.key,
    required this.navItems,
    required this.selectedIndex,
    required this.onSelected,
    required this.controller,
    required this.profileTooltip,
    required this.onLogout,
    this.legacyTitle = 'Exim Raw Control',
    this.themeController,
  });

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell>
    with SingleTickerProviderStateMixin {
  bool _collapsed = false;
  bool _pendingPageTransition = false;
  int _transitionGeneration = 0;
  late final AnimationController _pageTransition;
  late final ThemeController _themeController;
  bool _ownsThemeController = false;

  @override
  void initState() {
    super.initState();
    _themeController = ThemeController.instance;
    _ownsThemeController = false;
    _pageTransition = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      value: 1,
    );
    _activateSelectedPage();
  }

  @override
  void didUpdateWidget(covariant AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex ||
        oldWidget.controller != widget.controller) {
      _activateSelectedPage();
      if (oldWidget.selectedIndex != widget.selectedIndex) {
        _queuePageTransition();
      }
    }
  }

  void _queuePageTransition() {
    _pendingPageTransition = true;
    final generation = ++_transitionGeneration;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || generation != _transitionGeneration) return;
      _pendingPageTransition = false;
      if (MediaQuery.of(context).disableAnimations) {
        _pageTransition.value = 1;
      } else {
        _pageTransition.forward(from: 0);
      }
    });
  }

  @override
  void dispose() {
    _transitionGeneration++;
    _pageTransition.dispose();
    if (_ownsThemeController) {
      _themeController.dispose();
    }
    super.dispose();
  }

  void _activateSelectedPage() {
    if (widget.selectedIndex >= 0 && widget.selectedIndex < widget.navItems.length) {
      widget.controller.activate(widget.navItems[widget.selectedIndex].id);
    }
  }

  Widget _themeToggleButton() {
    final (IconData icon, String tooltipKey) = switch (_themeController.themeMode) {
      ThemeMode.system => (Icons.auto_mode, 'header.theme.auto'),
      ThemeMode.light => (Icons.light_mode, 'header.theme.light'),
      ThemeMode.dark => (Icons.dark_mode, 'header.theme.dark'),
    };
    return Tooltip(
      message: context.t(tooltipKey),
      child: IconButton(
        icon: Icon(icon, color: context.palette.accent),
        onPressed: _themeController.toggleTheme,
      ),
    );
  }

  PopupMenuItem<AppLang> _langMenuItem(AppLang lang, String title) {
    return PopupMenuItem<AppLang>(
      value: lang,
      enabled: lang != LangController.instance.lang,
      child: Row(
        children: [
          if (lang == LangController.instance.lang)
            const Icon(Icons.check, size: 18),
          const SizedBox(width: 8),
          Text(title),
        ],
      ),
    );
  }

  Widget _languageButton() {
    return PopupMenuButton<AppLang>(
      tooltip: context.t('header.lang'),
      initialValue: LangController.instance.lang,
      onSelected: (AppLang value) => LangController.instance.saveLang(value),
      itemBuilder: (BuildContext _) => [
        _langMenuItem(AppLang.uzLatn, "O'zbekcha"),
        _langMenuItem(AppLang.uzCyrl, '\u040E\u0437\u0431\u0435\u043A\u0447\u0430'),
        _langMenuItem(AppLang.ru, '\u0420\u0443\u0441\u0441\u043a\u0438\u0439'),
        _langMenuItem(AppLang.en, 'English'),
      ],
    );
  }

  Widget _legacyHeader() => AppBar(
        toolbarHeight: 64,
        automaticallyImplyLeading: false,
        title: Text(widget.legacyTitle),
        actions: [
          Tooltip(
            message: widget.profileTooltip.isEmpty
                ? context.t('header.profile')
                : widget.profileTooltip,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Icon(Icons.person_outline),
            ),
          ),
          _themeToggleButton(),
          const SizedBox(width: 4),
          _languageButton(),
          const SizedBox(width: 4),
          IconButton(
            tooltip: context.t('header.logout'),
            icon: const Icon(Icons.logout),
            onPressed: widget.onLogout,
          ),
          const SizedBox(width: 8),
        ],
        backgroundColor: context.palette.surface,
      );

  Widget _pageHeader(PageChrome chrome) => Material(
        color: context.palette.surface,
        child: SizedBox(
          height: 64,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          chrome.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      if (chrome.count != null) ...[
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: context.palette.surfaceVariant,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${chrome.count}',
                            style: TextStyle(
                              color: context.palette.accent,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                ...chrome.extraActions,
                if (chrome.primaryLabel != null) ...[
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: chrome.onPrimary,
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(
                      chrome.primaryLabel!.replaceFirst(RegExp(r'^\+\s*'), ''),
                    ),
                  ),
                ],
                const SizedBox(width: 8),
                IconButton(
                  tooltip: context.t('header.refresh'),
                  onPressed: chrome.onRefresh,
                  icon: const Icon(Icons.refresh),
                ),
                const SizedBox(width: 4),
                Tooltip(
                  message: widget.profileTooltip.isEmpty
                      ? context.t('header.profile')
                      : widget.profileTooltip,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(
                      Icons.person_outline,
                      color: context.palette.secondaryText,
                    ),
                  ),
                ),
                _themeToggleButton(),
                const SizedBox(width: 4),
                _languageButton(),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: context.t('header.logout'),
                  icon: const Icon(Icons.logout),
                  onPressed: widget.onLogout,
                ),
              ],
            ),
          ),
        ),
      );

  Widget _navButton(NavItem item, int index, bool collapsed) {
    final selected = widget.selectedIndex == index;
    return _NavButton(
      item: item,
      selected: selected,
      collapsed: collapsed,
      onTap: () {
        widget.controller.activate(item.id);
        widget.onSelected(index);
      },
    );
  }

  List<Widget> _navChildren(bool collapsed) {
    final children = <Widget>[];
    String? currentGroup;
    for (var i = 0; i < widget.navItems.length; i++) {
      final item = widget.navItems[i];
      final group = item.group;
      if (group != null && group != currentGroup) {
        currentGroup = group;
        children.add(_navGroupHeader(group, collapsed));
      }
      children.add(_navButton(item, i, collapsed));
    }
    return children;
  }

  Widget _navGroupHeader(String label, bool collapsed) {
    if (collapsed) {
      return Padding(
        padding: EdgeInsets.fromLTRB(8, 10, 8, 10),
        child: Divider(height: 1, color: context.palette.border),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 6),
      child: Text(
        context.t(label).toUpperCase(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: context.palette.secondaryText,
          fontSize: 10,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LangController.instance,
      builder: (context, _) => _buildShell(context),
    );
  }

  Widget _buildShell(BuildContext context) {
    final disableAnimations = MediaQuery.of(context).disableAnimations;
    return LayoutBuilder(
      builder: (context, constraints) {
        final collapsed = _collapsed || constraints.maxWidth < 1000;
        final sidebarWidth = collapsed ? 80.0 : 256.0;
        return Scaffold(
          backgroundColor: context.palette.background,
          body: Row(
            children: [
              AnimatedContainer(
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                width: sidebarWidth,
                child: _Sidebar(
                  collapsed: collapsed,
                  onToggle: () => setState(() => _collapsed = !_collapsed),
                  children: _navChildren(collapsed),
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    ValueListenableBuilder<PageChrome?>(
                      valueListenable: widget.controller.chrome,
                      builder: (context, chrome, _) => chrome == null
                          ? _legacyHeader()
                          : _pageHeader(chrome),
                    ),
                    Divider(height: 1, color: context.palette.border),
                    Expanded(
                      child: ClipRect(
                        child: AppShellControllerScope(
                          controller: widget.controller,
                          child: _buildPage(disableAnimations),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPage(bool disableAnimations) {
    if (widget.selectedIndex < 0 || widget.selectedIndex >= widget.navItems.length) {
      return const SizedBox.shrink();
    }
    final item = widget.navItems[widget.selectedIndex];
    final page = item.builder(context);
    return AnimatedBuilder(
      animation: _pageTransition,
      child: KeyedSubtree(key: ValueKey(item.id), child: page),
      builder: (context, child) {
        final progress = disableAnimations
            ? 1.0
            : _pendingPageTransition
                ? 0.0
                : _pageTransition.value;
        return Opacity(
          opacity: progress,
          child: Transform.translate(
            offset: Offset(0, 8 * (1 - progress)),
            child: child,
          ),
        );
      },
    );
  }
}

class _Sidebar extends StatelessWidget {
  final bool collapsed;
  final VoidCallback onToggle;
  final List<Widget> children;

  const _Sidebar({
    required this.collapsed,
    required this.onToggle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.palette.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(right: BorderSide(color: context.palette.border)),
        ),
        child: Column(
          children: [
            SizedBox(
              height: 64,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    left: collapsed ? 4 : 18,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: Icon(Icons.inventory_2_outlined, color: context.palette.accent),
                    ),
                  ),
                  if (!collapsed)
                    const Positioned(
                      left: 52,
                      right: 56,
                      top: 0,
                      bottom: 0,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Exim Raw Control',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                      ),
                    ),
                  Positioned(
                    right: collapsed ? 0 : 8,
                    top: 8,
                    bottom: 8,
                    child: SizedBox(
                      width: 40,
                      child: IconButton(
                        tooltip: collapsed ? 'Yon panelni yoyish' : 'Yon panelni yig\u0027ish',
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(width: 40, height: 40),
                        onPressed: onToggle,
                        icon: Icon(collapsed ? Icons.menu_open : Icons.menu),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: context.palette.border),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                padding: EdgeInsets.symmetric(horizontal: collapsed ? 10 : 12),
                children: children,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavButton extends StatefulWidget {
  final NavItem item;
  final bool selected;
  final bool collapsed;
  final VoidCallback onTap;

  const _NavButton({
    required this.item,
    required this.selected,
    required this.collapsed,
    required this.onTap,
  });

  @override
  State<_NavButton> createState() => _NavButtonState();
}

class _NavButtonState extends State<_NavButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final foreground = widget.selected ? context.palette.accent : context.palette.secondaryText;
    final background = widget.selected
        ? context.palette.surfaceVariant
        : _hovered
            ? context.palette.border.withOpacity(0.06)
            : Colors.transparent; // keep: shaffof (fon rangi yo'q)
    final button = MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: MediaQuery.of(context).disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 150),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Material(
          color: Colors.transparent, // keep: shaffof Material (fon Container da)
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 44,
              child: Row(
                children: [
                  SizedBox(
                    width: widget.collapsed ? 58 : 44,
                    child: Icon(widget.item.icon, size: 20, color: foreground),
                  ),
                  if (!widget.collapsed)
                    Expanded(
                      child: Text(
                        context.t(widget.item.label),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: foreground,
                          fontWeight: widget.selected ? FontWeight.w600 : FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  if (widget.selected && !widget.collapsed)
                    Container(
                      width: 3,
                      height: 22,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: context.palette.accent,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return widget.collapsed
        ? Tooltip(message: context.t(widget.item.label), child: button)
        : button;
  }
}
