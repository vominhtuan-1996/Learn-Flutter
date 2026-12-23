import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// go_router inside one page of the app: tabs that keep their own stack, a guarded page and typed
/// path parameters. Opens at [initialLocation], which may come from a deep link:
///
///     adb shell am start -a android.intent.action.VIEW -d "learnflutter://open/router/product/3"
class RouterDemoScreen extends StatefulWidget {
  const RouterDemoScreen({super.key, this.initialLocation = '/'});

  final String initialLocation;

  @override
  State<RouterDemoScreen> createState() => _RouterDemoScreenState();
}

class _RouterDemoScreenState extends State<RouterDemoScreen> {
  final _isLoggedIn = ValueNotifier(false);
  late final _router = GoRouter(
    initialLocation: widget.initialLocation,
    // Otherwise the link that started the app wins, on every later visit as well.
    overridePlatformDefaultLocation: true,
    refreshListenable: _isLoggedIn,
    redirect: (_, state) {
      final isAtLogin = state.matchedLocation == '/login';
      if (state.matchedLocation == '/account' && !_isLoggedIn.value) return '/login';
      if (isAtLogin && _isLoggedIn.value) return '/account';
      return null;
    },
    errorBuilder: (context, state) => _Page(
      title: 'Không có trang này',
      children: [
        Text('${state.uri}'),
        FilledButton(onPressed: () => context.go('/'), child: const Text('Về danh sách')),
      ],
    ),
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => Scaffold(
          body: shell,
          bottomNavigationBar: NavigationBar(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: (index) =>
                shell.goBranch(index, initialLocation: index == shell.currentIndex),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.list), label: 'Sản phẩm'),
              NavigationDestination(icon: Icon(Icons.person), label: 'Tài khoản'),
            ],
          ),
        ),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/',
              builder: (context, _) => _Page(
                title: 'go_router',
                children: [
                  for (var id = 1; id <= 5; id++)
                    ListTile(
                      title: Text('Sản phẩm $id'),
                      subtitle: Text('/product/$id'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.go('/product/$id'),
                    ),
                  TextButton(
                    onPressed: () => context.go('/khong-co'),
                    child: const Text('Mở đường dẫn sai'),
                  ),
                ],
              ),
              routes: [
                GoRoute(
                  path: 'product/:id',
                  // A link can carry anything: only numbers get in.
                  redirect: (_, state) =>
                      int.tryParse(state.pathParameters['id']!) == null ? '/' : null,
                  builder: (_, state) => _Page(
                    title: 'Sản phẩm ${state.pathParameters['id']}',
                    children: [Text('Đường dẫn: ${state.uri}')],
                  ),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/account',
              builder: (_, __) => _Page(
                title: 'Tài khoản',
                children: [
                  const Text('Trang này chỉ mở khi đã đăng nhập.'),
                  FilledButton(
                    onPressed: () => _isLoggedIn.value = false,
                    child: const Text('Đăng xuất'),
                  ),
                ],
              ),
            ),
            GoRoute(
              path: '/login',
              builder: (_, __) => _Page(
                title: 'Đăng nhập',
                children: [
                  const Text('Bị chuyển hướng tới đây vì chưa đăng nhập.'),
                  FilledButton(
                    onPressed: () => _isLoggedIn.value = true,
                    child: const Text('Đăng nhập thử'),
                  ),
                ],
              ),
            ),
          ]),
        ],
      ),
    ],
  );

  @override
  void dispose() {
    _router.dispose();
    _isLoggedIn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        // The app's own navigator gets the back button: hand it to the inner router first.
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          _router.canPop() ? _router.pop() : Navigator.of(context).pop();
        },
        child: Router.withConfig(config: _router),
      );
}

class _Page extends StatelessWidget {
  const _Page({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(title),
          leading: BackButton(onPressed: () => Navigator.of(context, rootNavigator: true).maybePop()),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final child in children)
              Padding(padding: const EdgeInsets.only(bottom: 12), child: child),
          ],
        ),
      );
}
