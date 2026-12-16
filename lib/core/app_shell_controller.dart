// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

class PageChrome {
  final String title;
  final int? count;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final VoidCallback? onRefresh;
  final List<Widget> extraActions;

  const PageChrome({
    required this.title,
    this.count,
    this.primaryLabel,
    this.onPrimary,
    this.onRefresh,
    this.extraActions = const [],
  });
}

class AppShellController {
  final ValueNotifier<PageChrome?> chrome = ValueNotifier<PageChrome?>(null);
  final Map<String, PageChrome> _pages = {};
  String? _activePageId;
  bool _disposed = false;

  void register(String pageId, PageChrome pageChrome) {
    _pages[pageId] = pageChrome;
    _publish();
  }

  void update(String pageId, PageChrome pageChrome) {
    register(pageId, pageChrome);
  }

  void unregister(String pageId) {
    _pages.remove(pageId);
    _publish();
  }

  void activate(String pageId) {
    _activePageId = pageId;
    _publish();
  }

  void _publish() {
    if (_disposed) return;
    final next = _pages[_activePageId];
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_disposed) chrome.value = next;
      });
    } else {
      chrome.value = next;
    }
  }

  void dispose() {
    _disposed = true;
    chrome.dispose();
    _pages.clear();
  }
}

class AppShellControllerScope extends InheritedWidget {
  final AppShellController controller;

  const AppShellControllerScope({
    super.key,
    required this.controller,
    required super.child,
  });

  static AppShellController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppShellControllerScope>()?.controller;

  @override
  bool updateShouldNotify(AppShellControllerScope oldWidget) =>
      controller != oldWidget.controller;
}
