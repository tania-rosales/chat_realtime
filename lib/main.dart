import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'chat_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://aqvjikioeullinmusopt.supabase.co',
    anonKey: 'sb_publishable_ntkUZyPeeKwnWikZzopXOA_jky5gjaC',
  );

  runApp(const ChatApp());
}

class ChatApp extends StatelessWidget {
  const ChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chat UCAD',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const NombreScreen(),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// Pantalla inicial: pedir nombre del usuario
// ══════════════════════════════════════════════════════════════
// No usamos Auth — solo pedimos un nombre para identificar
// quién envía cada mensaje. Simple y sin complicaciones.

class NombreScreen extends StatefulWidget {
  const NombreScreen({super.key});

  @override
  State<NombreScreen> createState() => _NombreScreenState();
}

class _NombreScreenState extends State<NombreScreen> {
  final _nombreController = TextEditingController();

  @override
  void dispose() {
    _nombreController.dispose();
    super.dispose();
  }

  void _entrar() {
    final nombre = _nombreController.text.trim();
    if (nombre.isEmpty) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(usuario: nombre),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.chat_rounded, size: 80, color: Colors.deepPurple),
              const SizedBox(height: 16),
              Text('Chat UCAD',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold, color: Colors.deepPurple)),
              const SizedBox(height: 8),
              Text('Supabase + Flutter',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Colors.grey)),
              const SizedBox(height: 48),
              TextField(
                controller: _nombreController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.go,
                onSubmitted: (_) => _entrar(),
                decoration: const InputDecoration(
                  labelText: '¿Cómo te llamas?',
                  hintText: 'Ej: Hannah Montana',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity, height: 48,
                child: FilledButton(
                  onPressed: _entrar,
                  child: const Text('Entrar al Chat', style: TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}