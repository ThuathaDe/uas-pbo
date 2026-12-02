import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/vault_provider.dart';
import '../../widgets/business_card_tile.dart';
import 'card_detail_screen.dart';
import 'card_form_screen.dart';

/// Halaman daftar seluruh Kartu Bisnis dengan pencarian dan filter favorit.
class CardsListScreen extends StatelessWidget {
  const CardsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VaultProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kartu Bisnis'),
        actions: [
          IconButton(
            tooltip: 'Tambah Manual',
            icon: const Icon(Icons.person_add_alt_1_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CardFormScreen()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Cari nama, perusahaan, nomor...',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (value) =>
                        provider.setCardFilter(query: value),
                  ),
                ),
                const SizedBox(width: 10),
                FilterChip(
                  label: const Text('Favorit'),
                  selected: provider.favoritesOnly,
                  onSelected: (selected) =>
                      provider.setCardFilter(favoritesOnly: selected),
                ),
              ],
            ),
          ),
          Expanded(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : provider.cards.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.contact_page_outlined,
                                size: 64,
                                color: Color(0xFF94A3B8),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Belum ada kartu bisnis tersimpan',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Gunakan tombol Pindai Vision untuk memindai kartu nama secara otomatis atau tambah manual.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Color(0xFF64748B)),
                              ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: provider.syncNow,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 90),
                          itemCount: provider.cards.length,
                          itemBuilder: (context, index) {
                            final card = provider.cards[index];
                            return BusinessCardTile(
                              card: card,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        CardDetailScreen(cardId: card.id),
                                  ),
                                );
                              },
                              onToggleFavorite: () =>
                                  provider.toggleFavoriteCard(card),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
