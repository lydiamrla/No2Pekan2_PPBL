import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/favorit_cubit.dart';
import '../cubits/theme_cubit.dart';
import '../navigation/app_routes.dart';
import 'book_form_page.dart';
import 'categories_page.dart';
import 'login_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil', style: TextStyle(fontWeight: FontWeight.bold))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: BlocBuilder<AuthCubit, AuthState>(
          builder: (context, authState) {
            final isLoggedIn = authState is AuthAuthenticated;
            final displayName = isLoggedIn ? authState.name : 'Pengunjung (Guest)';
            final displayEmail = isLoggedIn ? authState.email : 'Silakan login untuk mengelola buku & kategori';

            return Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [Color(0xFF0984E3), Color(0xFF6C5CE7)]),
                  ),
                  child: CircleAvatar(
                    radius: 46,
                    backgroundColor: Theme.of(context).colorScheme.surface,
                    child: const Icon(Icons.person, size: 50, color: Color(0xFF6C5CE7)),
                  ),
                ),
                const SizedBox(height: 12),
                Text(displayName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                Text(displayEmail, style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 16),

                if (isLoggedIn)
                  OutlinedButton.icon(
                    onPressed: () => context.read<AuthCubit>().logout(),
                    icon: const Icon(Icons.logout, color: Colors.red),
                    label: const Text('Logout', style: TextStyle(color: Colors.red)),
                  )
                else
                  ElevatedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginPage()),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6C5CE7),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.login),
                    label: const Text('Login / Register Akun'),
                  ),
                const Divider(height: 30),

                // ===== MENU KELOLA BUKU & KATEGORI (LARAVEL API) =====
                if (isLoggedIn) ...[
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.add_circle, color: Color(0xFF6C5CE7)),
                      title: const Text('Tambah Buku Baru'),
                      subtitle: const Text('Upload ke API Laravel + Sampul'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const BookFormPage()),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.category, color: Color(0xFF0984E3)),
                    title: const Text('Kategori Buku IKAPI'),
                    subtitle: Text(isLoggedIn ? 'Lihat, Tambah, Edit & Hapus Kategori' : 'Lihat Daftar Kategori'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const CategoriesPage()),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // ===== SAKELAR MODE GELAP =====
                Card(
                  child: BlocBuilder<ThemeCubit, ThemeMode>(
                    builder: (context, themeMode) {
                      final isDarkMode = themeMode == ThemeMode.dark;
                      return SwitchListTile(
                        title: const Text('Mode Gelap (Dark Theme)'),
                        subtitle: Text(isDarkMode ? 'Mode gelap aktif' : 'Mode terang aktif'),
                        secondary: Icon(isDarkMode ? Icons.dark_mode : Icons.light_mode),
                        value: isDarkMode,
                        onChanged: (_) => context.read<ThemeCubit>().toggleTheme(),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),

                BlocBuilder<FavoriteCubit, Set<String>>(
                  builder: (context, favoritSet) {
                    return ListTile(
                      leading: const Icon(Icons.star, color: Colors.amber),
                      title: const Text('Buku Favorit Saya'),
                      trailing: Chip(label: Text('${favoritSet.length} Item')),
                    );
                  },
                ),
                const SizedBox(height: 10),

                Card(
                  child: ListTile(
                    leading: const Icon(Icons.account_balance_wallet, color: Color(0xFF0984E3)),
                    title: const Text('Riwayat Pencairan Dana'),
                    subtitle: const Text('Panel Admin IKAPI (SQLite)'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pushNamed(context, AppRoutes.riwayatPencairan),
                  ),
                ),
                const SizedBox(height: 10),

                Card(
                  child: ListTile(
                    leading: const Icon(Icons.gavel, color: Color(0xFF6C5CE7)),
                    title: const Text('Moderasi Ulasan Buku'),
                    subtitle: const Text('Panel Admin IKAPI (Hive)'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pushNamed(context, AppRoutes.moderasiUlasan),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}