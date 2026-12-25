import 'package:double_back_to_close_app/double_back_to_close_app.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Double back to close',
      builder: (context, child) => DoubleBackToCloseApp(
        onFirstBack: (context, timeout) => ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: const Text('Press back again to close'),
              duration: timeout,
            ),
          ),
        child: child!,
      ),
      home: const HomePage(),
    );
  }
}

/// A page with things that use a Back before the app closes: a drawer, a
/// dialog, another page, and a second tab that goes back to the first.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  var _tab = 0;

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _tab = 0);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(_tab == 0 ? 'Home' : 'Search')),
        drawer: const Drawer(child: Center(child: Text('Back closes this'))),
        body: Center(
          child: _tab == 0
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 16,
                  children: [
                    const Text('Press Back twice to close the app'),
                    FilledButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => Scaffold(
                            appBar: AppBar(title: const Text('Another page')),
                            body: const Center(
                              child: Text('Back goes to the home page'),
                            ),
                          ),
                        ),
                      ),
                      child: const Text('Open a page'),
                    ),
                    FilledButton(
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (_) =>
                            const AlertDialog(title: Text('Back closes this')),
                      ),
                      child: const Text('Open a dialog'),
                    ),
                  ],
                )
              : const Text('Back goes to the Home tab'),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (tab) => setState(() => _tab = tab),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
          ],
        ),
      ),
    );
  }
}
