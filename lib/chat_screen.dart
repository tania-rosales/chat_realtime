import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ChatScreen extends StatefulWidget {
  final String usuario;
  const ChatScreen({super.key, required this.usuario});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _supabase = Supabase.instance.client;
  final _mensajeController = TextEditingController();
  final _scrollController = ScrollController();

  // Lista de mensajes — se actualiza en tiempo real
  List<Map<String, dynamic>> _mensajes = [];
  bool _isLoading = true;

  // Canal de Realtime — lo guardamos para limpiarlo al salir
  RealtimeChannel? _channel;


  @override
  void initState() {
    super.initState();
    _cargarMensajes();
    _escucharMensajes();
  }

  @override
  void dispose() {
    _mensajeController.dispose();
    _scrollController.dispose();
    // Limpiar el canal de Realtime al salir de la pantalla
    if (_channel != null) {
      _supabase.removeChannel(_channel!);
    }
    super.dispose();
  }

  // ══════════════════════════════════════════════════════════
  // CARGAR MENSAJES EXISTENTES (READ)
  // ══════════════════════════════════════════════════════════
  // Al abrir el chat, primero cargamos los mensajes que ya existen.
  // Esto es un SELECT normal, igual que en GradeBook.

  Future<void> _cargarMensajes() async {
    try {
      final data = await _supabase
          .from('mensajes')
          .select()
          .order('created_at', ascending: true);

      setState(() {
        _mensajes = List<Map<String, dynamic>>.from(data);
        _isLoading = false;
      });
      _scrollAlFinal();
    } catch (e) {
      setState(() { _isLoading = false; });
    }
  }

  // ══════════════════════════════════════════════════════════
  // ESCUCHAR MENSAJES EN TIEMPO REAL (STREAM)
  // ══════════════════════════════════════════════════════════
  //
  // CONCEPTO CLAVE DE ESTA CLASE:
  //
  // Sin Realtime: cada vez que alguien envía un mensaje,
  // los demás tienen que RECARGAR manualmente para verlo.
  //
  // Con Realtime: Supabase AVISA automáticamente a todos
  // los dispositivos conectados cuando hay un mensaje nuevo.
  // El mensaje aparece instantáneamente sin tocar nada.
  //
  // ¿Cómo funciona?
  // 1. Flutter abre una conexión WebSocket con Supabase
  // 2. Se "suscribe" a los cambios de la tabla "mensajes"
  // 3. Cuando alguien hace INSERT, Supabase envía el nuevo
  //    registro por el WebSocket a TODOS los suscriptores
  // 4. Flutter recibe el dato y hace setState() para mostrar
  //    el mensaje nuevo en la lista

  void _escucharMensajes() {
    _channel = _supabase
        .channel('mensajes_realtime')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'mensajes',
          callback: (payload) {
            // payload.newRecord contiene el mensaje nuevo
            final nuevoMensaje = payload.newRecord;
            setState(() {
              _mensajes.add(nuevoMensaje);
            });
            _scrollAlFinal();
          },
        )
        .subscribe();
  }

  // ══════════════════════════════════════════════════════════
  // ENVIAR MENSAJE (CREATE)
  // ══════════════════════════════════════════════════════════
  // Un INSERT normal. Supabase Realtime se encarga de
  // notificar a todos los demás dispositivos.

  Future<void> _enviarMensaje() async {
    final texto = _mensajeController.text.trim();
    if (texto.isEmpty) return;

    _mensajeController.clear();

    try {
      await _supabase.from('mensajes').insert({
        'usuario': widget.usuario,
        'mensaje': texto,
      });
      // No necesitamos hacer setState aquí porque
      // el listener de Realtime ya va a agregar el mensaje
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al enviar: $e'),
            backgroundColor: Colors.red),
        );
      }
    }
  }

  // Scroll automático al último mensaje
  void _scrollAlFinal() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chat UCAD'),
        centerTitle: true,
        actions: [
          // Mostrar quién está logueado
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(widget.usuario,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),

      body: Column(
        children: [
          // ─── Lista de mensajes ───
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _mensajes.isEmpty
                    ? const Center(
                        child: Text('No hay mensajes aún.\n¡Sé el primero!',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey, fontSize: 16)),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                        itemCount: _mensajes.length,
                        itemBuilder: (context, index) {
                          final msg = _mensajes[index];
                          final esPropio =
                              msg['usuario'] == widget.usuario;

                          return Align(
                            alignment: esPropio
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.of(context).size.width * 0.75,
                              ),
                              decoration: BoxDecoration(
                                color: esPropio
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context)
                                        .colorScheme
                                        .surfaceContainerHighest,
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(16),
                                  topRight: const Radius.circular(16),
                                  bottomLeft: Radius.circular(
                                      esPropio ? 16 : 4),
                                  bottomRight: Radius.circular(
                                      esPropio ? 4 : 16),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: esPropio
                                    ? CrossAxisAlignment.end
                                    : CrossAxisAlignment.start,
                                children: [
                                  // Nombre del usuario
                                  if (!esPropio)
                                    Text(
                                      msg['usuario'] ?? 'Anónimo',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                      ),
                                    ),
                                  // Texto del mensaje
                                  Text(
                                    msg['mensaje'] ?? '',
                                    style: TextStyle(
                                      color: esPropio
                                          ? Colors.white
                                          : Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),

          // ─── Barra de escritura ───
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border(
                top: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant),
              ),
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _mensajeController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _enviarMensaje(),
                      decoration: InputDecoration(
                        hintText: 'Escribe un mensaje...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24)),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FloatingActionButton.small(
                    onPressed: _enviarMensaje,
                    child: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}