import 'package:flutter/material.dart';

import '../../data/models/ocr_scan_result.dart';
import 'cards/cards_list_screen.dart';
import 'cloud_sync_screen.dart';
import 'dashboard_screen.dart';
import 'documents/documents_list_screen.dart';
import 'vision_scanner_screen.dart';

/// Kerangka navigasi utama dengan Bottom Navigation Bar & tombol Pindai Vision.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  void _setTab(int index) {
    setState(() => _selectedIndex = index);
  }

  void _openScanner() {
    final defaultMode =
        _selectedIndex == 2 ? ScanMode.document : ScanMode.businessCard;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VisionScannerScreen(initialMode: defaultMode),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      DashboardScreen(onNavigateTab: _setTab),
      const CardsListScreen(),
      const DocumentsListScreen(),
      const CloudSyncScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: screens,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openScanner,
        icon: const Icon(Icons.document_scanner_outlined),
        label: const Text('Pindai Vision'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _setTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.contact_mail_outlined),
            selectedIcon: Icon(Icons.contact_mail),
            label: 'Kartu',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_copy_outlined),
            selectedIcon: Icon(Icons.folder_copy),
            label: 'Arsip',
          ),
          NavigationDestination(
            icon: Icon(Icons.cloud_sync_outlined),
            selectedIcon: Icon(Icons.cloud_sync),
            label: 'Cloud',
          ),
        ],
      ),
    );
  }
}
