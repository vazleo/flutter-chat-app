import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:async';
import 'dart:math' as math;

const String baseUrl = 'https://barra.cos.ufrj.br:443/rest';

void main() => runApp(const MyApp());

// Modelos para o Chat
class Message {
  final String role;
  final String content;
  Message({required this.role, required this.content});

  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      role: json['papel'] ?? 'usuario',
      content: json['conteudo'] ?? '',
    );
  }
}

class Conversation {
  final String id;
  final List<Message> messages;
  Conversation({required this.id, required this.messages});

  factory Conversation.fromJson(Map<String, dynamic> json) {
    var messagesFromJson = json['mensagens'] as List? ?? [];
    List<Message> messageList =
        messagesFromJson.map((i) => Message.fromJson(i)).toList();
    return Conversation(
      id: json['id'],
      messages: messageList,
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lista de Tarefas com Login',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.blue, useMaterial3: true),
      home: const AuthPage(),
    );
  }
}

// ATUALIZADO: Adicionado 'chat' ao enum de visualização
enum ViewState { login, signup, tasks, chat }

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  // ATUALIZADO: A visualização inicial agora será o chat após o login
  ViewState _view = ViewState.login;
  String token = '', userEmail = '', userName = '';
  String? currentConversationId;

  void switchToSignup() => setState(() => _view = ViewState.signup);
  void switchToLogin() => setState(() {
        _view = ViewState.login;
        token = '';
        userEmail = '';
        userName = '';
        currentConversationId = null;
      });
  void switchToTasks() => setState(() => _view = ViewState.tasks);
  // ATUALIZADO: Função para mudar para a visualização do chat
  void switchToChat() => setState(() => _view = ViewState.chat);

  void showMsg(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> doSignup(String nome, String email, String celular, String senha,
      String confirmSenha) async {
    if (senha != confirmSenha) {
      showMsg('Senhas não coincidem');
      return;
    }
    try {
      final resp = await http.post(
        Uri.parse('$baseUrl/rpc/registra_usuario'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nome': nome,
          'email': email,
          'celular': celular,
          'senha': senha,
        }),
      );
      if (resp.statusCode == 200) {
        showMsg('Usuário criado com sucesso!');
        switchToLogin();
      } else {
        final e = jsonDecode(resp.body);
        showMsg(
            e is Map && e['message'] != null ? e['message'] : 'Erro ${resp.statusCode}');
      }
    } catch (e) {
      showMsg('Erro de conexão. Verifique sua internet.');
    }
  }

  Future<void> doLogin(String email, String senha) async {
    try {
      final resp = await http.post(
        Uri.parse('$baseUrl/rpc/fazer_login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'senha': senha}),
      );
      if (resp.statusCode == 200) {
        final d = jsonDecode(resp.body);
        setState(() {
          token = d['token'];
          userEmail = email;
          userName = d['nome'];
          // ATUALIZADO: Após o login, vai para a tela de chat
          _view = ViewState.chat;
        });
      } else {
        showMsg('Falha no login: verifique usuário/senha.');
      }
    } catch (e) {
      showMsg('Erro de conexão. Verifique sua internet.');
    }
  }

  // NOVO: Função para criar uma nova conversa
  Future<void> _createNewConversation() async {
    if (token.isEmpty) return;
    try {
      final resp = await http.post(
        Uri.parse('$baseUrl/rpc/cria_conversa'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (resp.statusCode == 200) {
        final newId = jsonDecode(resp.body);
        setState(() {
          currentConversationId = newId;
          _view = ViewState.chat; // Muda para a tela de chat com a nova conversa
        });
        showMsg('Nova conversa iniciada!');
      } else {
        showMsg('Erro ao criar conversa: ${resp.body}');
      }
    } catch (e) {
      showMsg('Erro de conexão ao criar conversa.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_view == ViewState.login) {
      return LoginView(onLogin: doLogin, onSignup: switchToSignup);
    }
    if (_view == ViewState.signup) {
      return SignupView(onSignup: doSignup, onCancel: switchToLogin);
    }

    // Estrutura principal com Scaffold e Drawer para telas pós-login
    return Scaffold(
      appBar: AppBar(
        title: Text(_view == ViewState.tasks ? 'Lista de Tarefas' : 'Chat'),
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UserAccountsDrawerHeader(
              accountName: Text(userName),
              accountEmail: Text(userEmail),
              currentAccountPicture: const CircleAvatar(
                child: Icon(Icons.person),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.list_alt),
              title: const Text('Lista de Tarefas'),
              onTap: () {
                Navigator.pop(context);
                switchToTasks();
              },
            ),
            ListTile(
              leading: const Icon(Icons.chat),
              title: const Text('Chat'),
              onTap: () {
                Navigator.pop(context);
                switchToChat();
              },
            ),
            ListTile(
              leading: const Icon(Icons.add_comment),
              title: const Text('Iniciar outra conversa'),
              onTap: () {
                Navigator.pop(context); // Fecha o drawer
                _createNewConversation();
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () {
                Navigator.pop(context); // Fecha o drawer
                switchToLogin();
              },
            ),
          ],
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    switch (_view) {
      case ViewState.tasks:
        return TasksView(
            token: token,
            email: userEmail,
            nome: userName,
            onLogout: switchToLogin);
      case ViewState.chat:
        return ChatView(
          token: token,
          // Força a recriação do ChatView quando o ID da conversa muda
          key: ValueKey(currentConversationId),
          conversationId: currentConversationId,
          onNewConversationId: (id) {
             if (mounted) {
              setState(() {
                currentConversationId = id;
              });
            }
          },
          // NOVO: Passa a função para navegar para a tela de tarefas
          onNavigateToTasks: switchToTasks,
        );
      default:
        return Container(); // Não deve acontecer
    }
  }
}

// NOVO: Widget para a tela de Chat
class ChatView extends StatefulWidget {
  final String token;
  final String? conversationId;
  final ValueChanged<String> onNewConversationId;
  // NOVO: Callback para navegar para tarefas
  final VoidCallback onNavigateToTasks;

  const ChatView({
    super.key,
    required this.token,
    this.conversationId,
    required this.onNewConversationId,
    required this.onNavigateToTasks,
  });

  @override
  State<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<ChatView> {
  final List<Message> _messages = [];
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  bool _isLoading = false;
  String? _currentId;

  @override
  void initState() {
    super.initState();
    _currentId = widget.conversationId;
    _loadConversations();
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.red));
    }
  }

  Future<void> _loadConversations() async {
    if (widget.token.isEmpty) return;
    setState(() => _isLoading = true);
    try {
      final resp = await http.get(
        Uri.parse('$baseUrl/conversas'),
        headers: {'Authorization': 'Bearer ${widget.token}'},
      );

      if (resp.statusCode == 200) {
        final List<dynamic> conversationsJson = jsonDecode(resp.body);
        if (conversationsJson.isNotEmpty) {
          final conversationData = _currentId == null
              ? conversationsJson.first
              : conversationsJson
                  .firstWhere((c) => c['id'] == _currentId, orElse: () => conversationsJson.first);

          final conversation = Conversation.fromJson(conversationData);
          if (mounted) {
            setState(() {
              _messages.clear();
              _messages.addAll(conversation.messages);
              _currentId = conversation.id;
              widget.onNewConversationId(_currentId!);
            });
            _scrollToBottom();
          }
        } else {
          await _createNewConversation();
        }
      } else {
        _showError('Erro ao carregar conversas: ${resp.body}');
      }
    } catch (e) {
      _showError('Erro de conexão ao carregar conversas.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
  
  Future<void> _createNewConversation() async {
    if (widget.token.isEmpty) return;
    try {
      final resp = await http.post(
        Uri.parse('$baseUrl/rpc/cria_conversa'),
        headers: {'Authorization': 'Bearer ${widget.token}'},
      );
      if (resp.statusCode == 200) {
        final newId = jsonDecode(resp.body);
        _currentId = newId;
        widget.onNewConversationId(newId);
        await _loadConversations();
      } else {
        _showError('Erro ao criar conversa: ${resp.body}');
      }
    } catch (e) {
      _showError('Erro de conexão ao criar conversa.');
    }
  }

  Future<void> _sendMessage() async {
    final text = _textController.text.trim();
    if (text.isEmpty || _isLoading || _currentId == null) return;

    setState(() {
      _isLoading = true;
      _messages.add(Message(role: 'usuario', content: text));
      _textController.clear();
    });
     _scrollToBottom();

    try {
      final resp = await http.post(
        Uri.parse('$baseUrl/rpc/envia_resposta'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
        body: jsonEncode({'conversa_id': _currentId, 'resposta': text}),
      );

      if (resp.statusCode == 200) {
        // ATUALIZADO: Verifica se a resposta contém uma lista de tarefas
        final decodedBody = jsonDecode(resp.body);
        if (decodedBody is Map && decodedBody.containsKey('tarefas')) {
           final List<dynamic> taskList = decodedBody['tarefas'];
           final List<String> newTasks = taskList.map((e) => e.toString()).toList();
           await _showTaskDialog(newTasks);
        } else {
          // Se não for uma lista de tarefas, apenas recarrega a conversa
          await _loadConversations();
        }
      } else {
        _showError('Erro ao enviar mensagem: ${resp.body}');
         if (mounted) {
          setState(() {
            _messages.removeLast();
          });
        }
      }
    } catch (e) {
      _showError('Erro de conexão ao enviar mensagem.');
       if (mounted) {
          setState(() {
            _messages.removeLast();
          });
        }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // NOVO: Diálogo para escolher a ação com a lista de tarefas
  Future<void> _showTaskDialog(List<String> newTasks) async {
    // Primeiro, recarrega o chat para mostrar a mensagem da AI com a lista
    await _loadConversations();

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Lista de Tarefas Sugerida'),
          content: const Text('O que você gostaria de fazer com as tarefas sugeridas pelo assistente?'),
          actions: <Widget>[
            TextButton(
              child: const Text('Continuar no chat'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('Criar nova lista'),
              onPressed: () {
                Navigator.of(context).pop();
                _replaceTasksOnBackend(newTasks);
              },
            ),
            TextButton(
              child: const Text('Adicionar à lista'),
              onPressed: () {
                Navigator.of(context).pop();
                _addTasksToBackend(newTasks);
              },
            ),
          ],
        );
      },
    );
  }

  // NOVO: Função para substituir a lista de tarefas no backend
  Future<void> _replaceTasksOnBackend(List<String> newTasks) async {
      final valor = [
      for (int i = 0; i < newTasks.length; i++)
        {'titulo': newTasks[i], 'concluida': false, 'ordem': i + 1}
    ];

    try {
      final resp = await http.patch(
        Uri.parse('$baseUrl/tarefas'), // A API deve saber o usuário pelo token
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}'
        },
        body: jsonEncode({'valor': valor}),
      );
      if (resp.statusCode == 204) { // 204 No Content é sucesso para PATCH
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nova lista de tarefas criada!')));
        widget.onNavigateToTasks();
      } else {
        _showError('Erro ao criar lista: ${resp.body}');
      }
    } catch(e) {
      _showError('Erro de conexão ao criar lista.');
    }
  }

  // NOVO: Função para adicionar tarefas à lista existente no backend
  Future<void> _addTasksToBackend(List<String> tasksToAdd) async {
    try {
      // 1. Obter tarefas atuais
      final getResp = await http.get(
        Uri.parse('$baseUrl/tarefas?select=valor'),
        headers: {'Authorization': 'Bearer ${widget.token}'},
      );

      if (getResp.statusCode != 200) {
        _showError('Não foi possível buscar tarefas existentes.');
        return;
      }

      List<dynamic> existingTasksRaw = [];
      final r = jsonDecode(getResp.body);
      if (r is List && r.isNotEmpty && r.first['valor'] != null) {
        existingTasksRaw = r.first['valor'] as List;
      }
      
      // Converte para o formato correto e adiciona as novas
      List<Map<String, dynamic>> combinedTasks = List<Map<String, dynamic>>.from(existingTasksRaw);
      for(var newTaskText in tasksToAdd) {
        combinedTasks.add({'titulo': newTaskText, 'concluida': false});
      }

      // Reordena
      final valor = [
        for (int i = 0; i < combinedTasks.length; i++)
          {
            'titulo': combinedTasks[i]['titulo'],
            'concluida': combinedTasks[i]['concluida'],
            'ordem': i + 1,
          }
      ];

      // 2. Enviar lista combinada
      final patchResp = await http.patch(
        Uri.parse('$baseUrl/tarefas'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}'
        },
        body: jsonEncode({'valor': valor}),
      );

      if (patchResp.statusCode == 204) {
         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tarefas adicionadas à lista!')));
         widget.onNavigateToTasks();
      } else {
        _showError('Erro ao adicionar tarefas: ${patchResp.body}');
      }

    } catch(e) {
      _showError('Erro de conexão ao adicionar tarefas.');
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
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
    return Column(
      children: [
        Expanded(
          child: _isLoading && _messages.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(8.0),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final message = _messages[index];
                    final isUser = message.role == 'usuario';
                    return Align(
                      alignment: isUser
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(
                            vertical: 4.0, horizontal: 8.0),
                        padding: const EdgeInsets.all(12.0),
                        decoration: BoxDecoration(
                          color: isUser
                              ? Colors.blue[100]
                              : Colors.grey[300],
                          borderRadius: BorderRadius.circular(16.0),
                        ),
                        child: Text(message.content),
                      ),
                    );
                  },
                ),
        ),
        if (_isLoading && _messages.isNotEmpty)
          const Padding(
            padding: EdgeInsets.all(8.0),
            child: Center(child: LinearProgressIndicator()),
          ),
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _textController,
                  decoration: InputDecoration(
                    hintText: 'Digite sua mensagem...',
                    border: const OutlineInputBorder(),
                    enabled: !_isLoading,
                  ),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
              const SizedBox(width: 8.0),
              IconButton(
                icon: const Icon(Icons.send),
                onPressed: _isLoading ? null : _sendMessage,
              ),
            ],
          ),
        ),
      ],
    );
  }
}


// O restante do código de Login, Signup e TasksView permanece o mesmo

class LoginView extends StatefulWidget {
  final Future<void> Function(String email, String senha) onLogin;
  final VoidCallback onSignup;
  const LoginView({required this.onLogin, required this.onSignup, super.key});
  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final tEmail = TextEditingController();
  final tSenha = TextEditingController();
  bool escondendoSenha = true;
  @override
  Widget build(BuildContext c) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          TextField(
              controller: tEmail,
              decoration: const InputDecoration(labelText: 'Email')),
          const SizedBox(height: 8),
          TextField(
            controller: tSenha,
            decoration: InputDecoration(
              labelText: 'Senha',
              suffixIcon: IconButton(
                icon: Icon(
                    escondendoSenha ? Icons.visibility : Icons.visibility_off),
                onPressed: () =>
                    setState(() => escondendoSenha = !escondendoSenha),
              ),
            ),
            obscureText: escondendoSenha,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => widget.onLogin(tEmail.text.trim(), tSenha.text),
            child: const Text('Entrar'),
          ),
          TextButton(
              onPressed: widget.onSignup, child: const Text('Cadastrar')),
        ]),
      ),
    );
  }
}

class SignupView extends StatefulWidget {
  final Future<void> Function(String, String, String, String, String) onSignup;
  final VoidCallback onCancel;
  const SignupView(
      {required this.onSignup, required this.onCancel, super.key});
  @override
  State<SignupView> createState() => _SignupViewState();
}

class _SignupViewState extends State<SignupView> {
  final tNome = TextEditingController();
  final tEmail = TextEditingController();
  final tCel = TextEditingController();
  final tSenha = TextEditingController();
  final tConf = TextEditingController();
  bool escondendoSenha = true;
  @override
  Widget build(BuildContext c) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cadastrar')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(children: [
          TextField(
              controller: tNome,
              decoration: const InputDecoration(labelText: 'Nome')),
          const SizedBox(height: 8),
          TextField(
              controller: tEmail,
              decoration: const InputDecoration(labelText: 'Email')),
          const SizedBox(height: 8),
          TextField(
              controller: tCel,
              decoration:
                  const InputDecoration(labelText: 'Celular (opcional)')),
          const SizedBox(height: 8),
          TextField(
            controller: tSenha,
            decoration: const InputDecoration(labelText: 'Senha'),
            obscureText: escondendoSenha,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: tConf,
            decoration: const InputDecoration(labelText: 'Confirma Senha'),
            obscureText: escondendoSenha,
          ),
          Row(children: [
            ElevatedButton(
              onPressed: () => widget.onSignup(
                tNome.text.trim(),
                tEmail.text.trim(),
                tCel.text.trim(),
                tSenha.text,
                tConf.text,
              ),
              child: const Text('Enviar'),
            ),
            const SizedBox(width: 16),
            TextButton(onPressed: widget.onCancel, child: const Text('Cancelar')),
          ])
        ]),
      ),
    );
  }
}

class Task {
  String text;
  bool completed;
  bool pendingDelete;
  Timer? timer;
  bool isAnimating;

  Task(this.text,
      {this.completed = false,
      this.pendingDelete = false,
      this.isAnimating = false});
}

class TasksView extends StatefulWidget {
  final String token, email, nome;
  final VoidCallback onLogout;
  const TasksView(
      {required this.token,
      required this.email,
      required this.nome,
      required this.onLogout,
      super.key});
  @override
  State<TasksView> createState() => _TasksViewState();
}

class _TasksViewState extends State<TasksView>
    with SingleTickerProviderStateMixin {
  final List<Task> tasks = [];
  final textController = TextEditingController();
  final GlobalKey _listKey = GlobalKey();
  final Map<Task, GlobalKey> _taskItemKeys = {};

  late AnimationController _animationController;
  OverlayEntry? _overlayEntry;

  @override
  void initState() {
    super.initState();
    loadTasks();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> loadTasks() async {
    final resp = await http.get(
      Uri.parse('$baseUrl/tarefas?select=valor'),
      headers: {'Authorization': 'Bearer ${widget.token}'},
    );
    if (resp.statusCode == 200) {
      final r = jsonDecode(resp.body);
      if (r is List && r.isNotEmpty && r.first['valor'] != null) {
        final arr = r.first['valor'] as List;
        setState(() {
          tasks.clear();
          for (var item in arr) {
            tasks.add(Task(item['titulo'], completed: item['concluida']));
          }
        });
      }
    } else if (resp.statusCode == 401) widget.onLogout();
  }

  Future<void> saveTasks() async {
    final valor = [
      for (int i = 0; i < tasks.length; i++)
        if (!tasks[i].isAnimating)
          {
            'titulo': tasks[i].text,
            'concluida': tasks[i].completed,
            'ordem': i + 1,
          }
    ];
    final uri = Uri.parse('$baseUrl/tarefas?email=eq.${widget.email}');
    final resp = await http.patch(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${widget.token}'
      },
      body: jsonEncode({'valor': valor}),
    );
    if (resp.statusCode == 401) widget.onLogout();
  }

  void _addTask(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty || tasks.any((t) => t.text == trimmed)) return;
    setState(() {
      tasks.insert(0, Task(trimmed));
      textController.clear();
    });
    saveTasks();
  }

  void _toggleComplete(Task task) {
    if (task.completed) {
      setState(() {
        task.completed = false;
        tasks.remove(task);
        tasks.insert(0, task);
      });
      saveTasks();
    } else {
      _runCompleteAnimation(task);
    }
  }

  void _runCompleteAnimation(Task task) {
    final itemKey = _taskItemKeys[task];
    if (itemKey?.currentContext == null || _listKey.currentContext == null)
      return;

    final itemRenderBox =
        itemKey!.currentContext!.findRenderObject() as RenderBox;
    final listRenderBox =
        _listKey.currentContext!.findRenderObject() as RenderBox;

    final startPosition = itemRenderBox.localToGlobal(Offset.zero);
    final itemSize = itemRenderBox.size;

    final listTopLeft = listRenderBox.localToGlobal(Offset.zero);
    final newIndex = tasks.where((t) => !t.completed && t != task).length;

    final endPosition =
        Offset(startPosition.dx, listTopLeft.dy + (newIndex * itemSize.height));

    final positionTween = Tween(begin: startPosition, end: endPosition);
    final tiltTween = TweenSequence([
      TweenSequenceItem(
          tween: Tween(begin: 0.0, end: -math.pi / 30), weight: 1),
      TweenSequenceItem(
          tween: Tween(begin: -math.pi / 30, end: 0.0), weight: 4),
    ]);

    _overlayEntry = OverlayEntry(builder: (context) {
      return AnimatedBuilder(
        animation: _animationController,
        builder: (context, child) {
          final position = positionTween.transform(_animationController.value);
          final tilt = tiltTween.transform(_animationController.value);
          return Positioned(
            top: position.dy,
            left: position.dx,
            width: itemSize.width,
            height: itemSize.height,
            child: Transform.rotate(
              angle: tilt,
              child: _buildTaskItem(task, isOverlay: true),
            ),
          );
        },
      );
    });

    Overlay.of(context).insert(_overlayEntry!);
    setState(() => task.isAnimating = true);

    _animationController.forward(from: 0).whenComplete(() {
      _overlayEntry?.remove();
      _overlayEntry = null;

      setState(() {
        task.isAnimating = false;
        task.completed = true;
        tasks.remove(task);
        final finalIndex = tasks.lastIndexWhere((t) => !t.completed) + 1;
        tasks.insert(finalIndex, task);
      });
      saveTasks();
    });
  }

  void _confirmDelete(Task task) {
    if (task.pendingDelete) return;
    setState(() => task.pendingDelete = true);
    task.timer = Timer(const Duration(seconds: 3), () {
      if (task.pendingDelete) {
        setState(() => tasks.remove(task));
        saveTasks();
      }
    });
  }

  void _undoDelete(Task task) {
    setState(() {
      task.pendingDelete = false;
      task.timer?.cancel();
    });
  }

  void _handleSwipe(DismissDirection dir, Task task) {
    if (dir == DismissDirection.endToStart) {
      _confirmDelete(task);
    } else if (dir == DismissDirection.startToEnd) {
      if (!task.completed) {
        _toggleComplete(task);
      }
    }
  }

  Widget _buildTaskItem(Task t, {bool isOverlay = false}) {
    final bg = tasks.indexOf(t) % 2 == 0 ? Colors.white : Colors.grey[200];
    return Material(
      color: Colors.transparent,
      child: Container(
        margin: isOverlay
            ? EdgeInsets.zero
            : const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        padding: const EdgeInsets.all(12),
        color: t.pendingDelete ? Colors.red[200] : bg,
        child: Opacity(
          opacity: t.isAnimating ? 0.0 : 1.0,
          child: Row(children: [
            if (!isOverlay)
              Checkbox(value: t.completed, onChanged: (_) => _toggleComplete(t)),
            Expanded(
                child: Text(t.text,
                    style: TextStyle(
                        decoration:
                            t.completed ? TextDecoration.lineThrough : null))),
            if (!isOverlay)
              t.pendingDelete
                  ? TextButton(
                      onPressed: () => _undoDelete(t),
                      child: const Text('Desfazer'))
                  : IconButton(
                      onPressed: () => _confirmDelete(t),
                      icon: const Icon(Icons.delete)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext c) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(children: [
        Row(children: [
          Expanded(
              child: TextField(
                  controller: textController,
                  onSubmitted: _addTask,
                  decoration: const InputDecoration(
                      border: OutlineInputBorder(), hintText: 'Nova tarefa'))),
          const SizedBox(width: 8),
          ElevatedButton(
              onPressed: () => _addTask(textController.text),
              child: const Text('Incluir')),
        ]),
        const SizedBox(height: 12),
        Expanded(
          child: Container(
            key: _listKey,
            decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(8)),
            child: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: tasks.length,
              itemBuilder: (_, i) {
                final t = tasks[i];
                _taskItemKeys.putIfAbsent(t, () => GlobalKey());

                return Dismissible(
                  key: _taskItemKeys[t]!,
                  background: Container(
                      color: Colors.green,
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.only(left: 20),
                      child: const Icon(Icons.check, color: Colors.white)),
                  secondaryBackground: Container(
                      color: Colors.red,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      child: const Icon(Icons.delete, color: Colors.white)),
                  onDismissed: (d) => _handleSwipe(d, t),
                  confirmDismiss: (dir) async {
                    _handleSwipe(dir, t);
                    return false;
                  },
                  child: _buildTaskItem(t),
                );
              },
            ),
          ),
        )
      ]),
    );
  }
}
