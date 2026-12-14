import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/category_cubit.dart';
import '../models/category.dart';

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  @override
  void initState() {
    super.initState();
    context.read<CategoryCubit>().loadCategories();
  }

  void _showForm({Category? category}) {
    final namaCtrl = TextEditingController(text: category?.namaKategori ?? '');
    final deskCtrl = TextEditingController(text: category?.deskripsi ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(category == null ? 'Tambah Kategori' : 'Edit Kategori'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: namaCtrl, decoration: const InputDecoration(labelText: 'Nama Kategori')),
            const SizedBox(height: 8),
            TextField(controller: deskCtrl, decoration: const InputDecoration(labelText: 'Deskripsi')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              final cubit = context.read<CategoryCubit>();
              final err = category == null
                  ? await cubit.addCategory(namaCtrl.text.trim(), deskCtrl.text.trim())
                  : await cubit.editCategory(category.id, namaCtrl.text.trim(), deskCtrl.text.trim());
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              if (err != null && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(err), backgroundColor: Colors.red),
                );
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = context.watch<AuthCubit>().state is AuthAuthenticated;
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Kategori Buku')),
      body: BlocBuilder<CategoryCubit, CategoryState>(
        builder: (context, state) {
          if (state is CategoryLoading) return const Center(child: CircularProgressIndicator());
          if (state is CategoryLoaded) {
            if (state.categories.isEmpty) return const Center(child: Text('Belum ada kategori.'));
            return RefreshIndicator(
              onRefresh: () => context.read<CategoryCubit>().loadCategories(),
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: state.categories.length,
                itemBuilder: (context, i) {
                  final cat = state.categories[i];
                  return Card(
                    child: ListTile(
                      title: Text(cat.namaKategori, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(cat.deskripsi ?? '-'),
                      trailing: isLoggedIn
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(icon: const Icon(Icons.edit), onPressed: () => _showForm(category: cat)),
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  onPressed: () async {
                                    final err = await context.read<CategoryCubit>().removeCategory(cat.id);
                                    if (err != null && mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(err), backgroundColor: Colors.red),
                                      );
                                    }
                                  },
                                ),
                              ],
                            )
                          : null,
                    ),
                  );
                },
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
      floatingActionButton: isLoggedIn
          ? FloatingActionButton(
              onPressed: () => _showForm(),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}