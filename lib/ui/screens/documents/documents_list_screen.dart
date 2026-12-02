import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../providers/vault_provider.dart';
import '../../widgets/vault_document_tile.dart';
import 'document_detail_screen.dart';
import 'document_form_screen.dart';

/// Halaman daftar Dokumen Arsip (Document Vault) dengan filter kategori & pencarian OCR.
class DocumentsListScreen extends StatelessWidget {
  const DocumentsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VaultProvider>();
    final categories = ['Semua', ...AppConstants.documentCategories];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Arsip Dokumen'),
        actions: [
          IconButton(
            tooltip: provider.showArchived
                ? 'Sembunyikan Arsip Lama'
                : 'Tampilkan Arsip Lama',
            icon: Icon(
              provider.showArchived
                  ? Icons.inventory_2
                  : Icons.inventory_2_outlined,
            ),
            onPressed: () => provider.setDocumentFilter(
              showArchived: !provider.showArchived,
            ),
          ),
          IconButton(
            tooltip: 'Tambah Dokumen Manual',
            icon: const Icon(Icons.note_add_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const DocumentFormScreen()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Cari judul, nomor dokumen, isi teks OCR...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) => provider.setDocumentFilter(query: value),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = categories[index];
                final isSelected = provider.docCategory == cat;
                return ChoiceChip(
                  label: Text(cat),
                  selected: isSelected,
                  onSelected: (_) => provider.setDocumentFilter(category: cat),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : provider.documents.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(
                                Icons.folder_copy_outlined,
                                size: 64,
                                color: Color(0xFF94A3B8),
                              ),
                              SizedBox(height: 12),
                              Text(
                                'Belum ada dokumen di brankas',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(height: 6),
                              Text(
                                'Pindai dokumen KTP, invoice, kontrak, atau catatan menggunakan Flutter Vision.',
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
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                          itemCount: provider.documents.length,
                          itemBuilder: (context, index) {
                            final doc = provider.documents[index];
                            return VaultDocumentTile(
                              document: doc,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => DocumentDetailScreen(
                                      documentId: doc.id,
                                    ),
                                  ),
                                );
                              },
                              onTogglePin: () =>
                                  provider.togglePinDocument(doc),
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
