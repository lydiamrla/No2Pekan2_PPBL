import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'cubits/auth_cubit.dart';
import 'cubits/book_cubit.dart';
import 'cubits/category_cubit.dart';
import 'cubits/connectivity_cubit.dart';
import 'cubits/favorit_cubit.dart';
import 'cubits/cart_cubit.dart';
import 'cubits/review_cubit.dart';
import 'cubits/theme_cubit.dart';
import 'db/hive_helper.dart';
import 'navigation/app_routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HiveHelper.instance.init();
  final savedTheme = await ThemeCubit.loadSavedTheme();

  runApp(IkapiApp(initialTheme: savedTheme));
}

class IkapiApp extends StatelessWidget {
  final ThemeMode initialTheme;

  const IkapiApp({super.key, required this.initialTheme});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>(create: (_) => ThemeCubit(initialTheme)),
        BlocProvider<ConnectivityCubit>(
          create: (_) => ConnectivityCubit()..startMonitoring(),
        ),
        BlocProvider<AuthCubit>(create: (_) => AuthCubit()..checkSession()),
        BlocProvider<BookCubit>(create: (_) => BookCubit()..loadBooks()),
        BlocProvider<CategoryCubit>(
          create: (_) => CategoryCubit()..loadCategories(),
        ),
        BlocProvider<FavoriteCubit>(create: (_) => FavoriteCubit()),
        BlocProvider<CartCubit>(create: (_) => CartCubit()),
        BlocProvider<ReviewCubit>(create: (_) => ReviewCubit()),
      ],
      child: BlocListener<ConnectivityCubit, bool>(
        listenWhen: (previous, current) => previous != current,
        listener: (context, isOnline) {
          if (isOnline) {
            // Internet kembali tersambung -> sinkronisasi otomatis
            context.read<AuthCubit>().checkSession();
            context.read<BookCubit>().loadBooks();
            context.read<CategoryCubit>().loadCategories();
          }
        },
        child: BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, themeMode) {
            return MaterialApp(
              title: 'IKAPI Bookstore',
              theme: ThemeData(
                useMaterial3: true,
                colorScheme: ColorScheme.fromSeed(
                  seedColor: const Color(0xFF6C5CE7),
                  brightness: Brightness.light,
                ),
              ),
              darkTheme: ThemeData(
                useMaterial3: true,
                colorScheme: ColorScheme.fromSeed(
                  seedColor: const Color(0xFF6C5CE7),
                  brightness: Brightness.dark,
                ),
              ),
              themeMode: themeMode,
              initialRoute: AppRoutes.root,
              routes: AppRoutes.routes,
              onGenerateRoute: AppRoutes.onGenerateRoute,
              onUnknownRoute: AppRoutes.onUnknownRoute,
              debugShowCheckedModeBanner: false,
            );
          },
        ),
      ),
    );
  }
}