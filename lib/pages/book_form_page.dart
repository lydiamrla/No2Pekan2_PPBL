import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/book_cubit.dart';
import '../cubits/category_cubit.dart';
import '../models/book.dart';

class BookFormPage extends StatefulWidget {
  final Book? book;
  const BookFormPage({super.key, this.book});

  @override
  State<BookFormPage> createState() => _BookFormPageState();
}

class _BookFormPageState extends State<BookFormPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _judulCtrl;
  late TextEditingController _penulisCtrl;
  late TextEditingController _penerbitCtrl;
  late TextEditingController _hargaCtrl;
  late TextEditingController _stokCtrl;

  int? _selectedCategoryId;
  File? _pickedFile;
  bool _removeExistingCover = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final b = widget.book;
    _judulCtrl = TextEditingController(text: b?.title ?? '');
    _penulisCtrl = TextEditingController(text: b?.author ?? '');
    _penerbitCtrl = TextEditingController(text: b?.penerbit ?? '');
    _hargaCtrl = TextEditingController(text: b != null ? b.price.toInt().toString() : '');
    _stokCtrl = TextEditingController(text: b != null ? b.stok.toString() : '');
    _selectedCategoryId = b?.categoryId;
    context.read<CategoryCubit>().loadCategories();
  }

  Future<void> _pickCover() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png'],
    );
    if (result != null && result.files.single.path != null) {
      setState(() {
        _pickedFile = File(result.files.single.path!);
        _removeExistingCover = false;
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lengkapi semua field dan pilih kategori')),
      );
      return;
    }

    setState(() => _submitting = true);
    final cubit = context.read<BookCubit>();
    final err = widget.book == null
        ? await cubit.addBook(
            categoryId: _selectedCategoryId!,
            judul: _judulCtrl.text.trim(),
            penulis: _penulisCtrl.text.trim(),
            penerbit: _penerbitCtrl.text.trim(),
            harga: int.parse(_hargaCtrl.text.trim()),
            stok: int.parse(_stokCtrl.text.trim()),
            coverFile: _pickedFile,
          )
        : await cubit.editBook(
            id: widget.book!.id,
            categoryId: _selectedCategoryId!,
            judul: _judulCtrl.text.trim(),
            penulis: _penulisCtrl.text.trim(),
            penerbit: _penerbitCtrl.text.trim(),
            harga: int.parse(_hargaCtrl.text.trim()),
            stok: int.parse(_stokCtrl.text.trim()),
            coverFile: _pickedFile,
            removeCover: _removeExistingCover,
          );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: Colors.red),
      );
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.book != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Buku' : 'Tambah Buku IKAPI')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BlocBuilder<CategoryCubit, CategoryState>(
                builder: (context, state) {
                  if (state is CategoryLoading) return const LinearProgressIndicator();
                  if (state is CategoryLoaded) {
                    if (state.categories.isEmpty) {
                      return const Text('Belum ada kategori. Tambah kategori dulu di menu Profil > Kelola Kategori.',
                          style: TextStyle(color: Colors.red));
                    }
                    final validIds = state.categories.map((e) => e.id).toSet();
                    if (!validIds.contains(_selectedCategoryId)) {
                      _selectedCategoryId = state.categories.first.id;
                    }
                    return DropdownButtonFormField<int>(
                      value: _selectedCategoryId,
                      decoration: const InputDecoration(labelText: 'Kategori Buku', border: OutlineInputBorder()),
                      items: state.categories
                          .map((c) => DropdownMenuItem(value: c.id, child: Text(c.namaKategori)))
                          .toList(),
                      onChanged: (val) => setState(() => _selectedCategoryId = val),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _judulCtrl,
                decoration: const InputDecoration(labelText: 'Judul Buku', border: OutlineInputBorder()),
                validator: (v) => v == null || v.isEmpty ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _penulisCtrl,
                decoration: const InputDecoration(labelText: 'Penulis', border: OutlineInputBorder()),
                validator: (v) => v == null || v.isEmpty ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _penerbitCtrl,
                decoration: const InputDecoration(labelText: 'Penerbit (Anggota IKAPI)', border: OutlineInputBorder()),
                validator: (v) => v == null || v.isEmpty ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _hargaCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Harga (Rp)', border: OutlineInputBorder()),
                      validator: (v) => int.tryParse(v ?? '') == null ? 'Angka valid' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _stokCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Stok', border: OutlineInputBorder()),
                      validator: (v) => int.tryParse(v ?? '') == null ? 'Angka valid' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade400),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    if (_pickedFile != null) ...[
                      Image.file(_pickedFile!, height: 150, fit: BoxFit.cover),
                      const SizedBox(height: 8),
                    ] else if (isEdit && widget.book!.hasNetworkCover && !_removeExistingCover) ...[
                      Image.network(widget.book!.image, height: 150, fit: BoxFit.cover),
                      TextButton.icon(
                        onPressed: () => setState(() => _removeExistingCover = true),
                        icon: const Icon(Icons.delete, color: Colors.red),
                        label: const Text('Hapus Cover Lama', style: TextStyle(color: Colors.red)),
                      ),
                    ] else
                      const Text('Belum ada sampul dipilih (JPG/PNG maks 2MB)'),
                    OutlinedButton.icon(
                      onPressed: _pickCover,
                      icon: const Icon(Icons.image),
                      label: const Text('Pilih File Cover'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _submitting ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6C5CE7),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: _submitting
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(isEdit ? 'Simpan Perubahan' : 'Simpan Buku'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}