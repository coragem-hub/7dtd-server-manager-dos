import 'package:material_ui/material_ui.dart';
import 'package:sd_dos_dart/apps/monitor_app.dart';
import 'package:sd_dos_dart/apps/cmd_app.dart';
import 'package:sd_dos_dart/apps/logsplit_app.dart';
import 'package:sd_dos_dart/apps/zorkut_app.dart';
import 'package:sd_dos_dart/apps/maps_app.dart';
import 'package:sd_dos_dart/apps/netconfig_app.dart';
import 'package:sd_dos_dart/services/player_storage_service.dart';
import 'package:sd_dos_dart/services/lang_service.dart';
import 'package:sd_dos_dart/services/web_sync_service.dart';
import 'package:sd_dos_dart/services/server_connection_service.dart';
import 'package:sd_dos_dart/widgets/floating_window.dart';
import 'package:sd_dos_dart/widgets/taskbar_widget.dart';
import 'package:sd_dos_dart/services/base_storage_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LangService.instance.inicializar();
  runApp(const SdDOSManager());
}

class SdDOSManager extends StatelessWidget {
  const SdDOSManager({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LangService.instance,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'SD-DOS Server Manager',
          theme: ThemeData(
            brightness: Brightness.dark,
            fontFamily: 'CustomFontA',
            scaffoldBackgroundColor: const Color.fromARGB(255, 30, 30, 30),
            primaryColor: const Color(0xFF39FF14),
          ),
          home: const DashboardPage(),
        );
      },
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final _server = ServerConnectionService.instance;

  final TextEditingController _comandoController = TextEditingController();
  final ScrollController _scrollFundoController = ScrollController();

  final Map<String, bool> _appsAbertos = {
    /// Mantém o estado de quais aplicativos estão abertos (true) ou fechados (false) no desktop.
    'cmd': false,
    'monitor': false,
    'logsplit': false,
    'zorkut': false,
    'maps': false,
    'netconfig': false,
  };

  final List<String> _ordemFoco = [
    /// Mantém a ordem de foco das janelas abertas, para determinar qual janela deve estar em primeiro plano.
    'cmd',
    'monitor',
    'logsplit',
    'zorkut',
    'maps',
    'netconfig',
  ];

  final Map<String, bool> _appsMinimizados = {
    /// Mantém o estado de quais aplicativos estão minimizados (true) ou não (false) no desktop.
    'cmd': false,
    'monitor': false,
    'logsplit': false,
    'zorkut': false,
    'maps': false,
    'netconfig': false,
  };

  final Map<String, ValueNotifier<Offset>> _posicoesJanelas = {
    /// Mantém a posição de cada janela aberta no desktop, usando ValueNotifier para notificar mudanças de posição.
    'cmd': ValueNotifier(const Offset(0, 180)),
    'monitor': ValueNotifier(const Offset(50, 180)),
    'logsplit': ValueNotifier(const Offset(100, 180)),
    'zorkut': ValueNotifier(const Offset(150, 180)),
    'maps': ValueNotifier(const Offset(200, 180)),
    'netconfig': ValueNotifier(const Offset(250, 180)),
  };

  @override
  void initState() {
    super.initState();
    _server.onNovoLogRecebido = _scrollParaOFinal;
    _carregarConfiguracoesEConectar();
  }

  Future<void> _carregarConfiguracoesEConectar() async {
    await PlayerStorageService.instance.carregarDoDisco();
    await BaseStorageService.instance.carregarDoDisco(_server.retangulosPve);
    await WebSyncService.instance.carregarConfiguracoes();
    final temConfig = await _server.inicializar();

    if (!temConfig && mounted) {
      _abrirApp('netconfig');
    }
  }

  @override
  void dispose() {
    _server.onNovoLogRecebido = null;
    _server.encerrar();
    _comandoController.dispose();
    _scrollFundoController.dispose();
    PlayerStorageService.instance.salvarImediatamente();
    BaseStorageService.instance.salvarImediatamente();
    WebSyncService.instance.pararSincronizacao();
    super.dispose();
  }

  void _enviarComandoDoPrompt() {
    final comando = _comandoController.text.trim();
    if (comando.isNotEmpty) {
      _server.enviarComando(comando);
      _comandoController.clear();
    }
  }

  void _abrirApp(String id) {
    setState(() {
      _appsAbertos[id] = true;
      _appsMinimizados[id] = false;
    });
    _trazerParaFrente(id);
  }

  void _alternarAppBarraTarefas(String id) {
    final aberto = _appsAbertos[id] == true;
    setState(() {
      if (aberto && _appsMinimizados[id] == false) {
        _appsMinimizados[id] = true;
      } else {
        _appsAbertos[id] = true;
        _appsMinimizados[id] = false;
        _trazerParaFrente(id);
      }
    });
  }

  void _trazerParaFrente(String id) {
    if (_ordemFoco.last != id) {
      setState(() {
        _ordemFoco.remove(
          id,
        ); // Remove o ID do aplicativo da lista _ordemFoco, se estiver presente.
        _ordemFoco.add(
          id,
        ); // Adiciona o ID do aplicativo ao final da lista _ordemFoco, tornando-o o aplicativo em primeiro plano.
      });
    }
  }

  void _scrollParaOFinal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollFundoController.hasClients) {
        _scrollFundoController.animateTo(
          _scrollFundoController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Widget _construirJanela({
    required String id,
    required String titulo,
    required Widget conteudo,
    Color corTema = const Color(0xFF39FF14),
    double larguraJanela = 500.0,
    double alturaJanela = 350.0,
  }) {
    if (_appsAbertos[id] != true || _appsMinimizados[id] == true) {
      return const SizedBox.shrink();
    }

    return FloatingWindow(
      id: id,
      titulo: titulo,
      conteudo: conteudo,
      notifierPosicao: _posicoesJanelas[id]!,
      corTema: corTema,
      larguraJanela: larguraJanela,
      alturaJanela: alturaJanela,
      onFocar: () => _trazerParaFrente(id),
      onMinimizar: () => setState(() => _appsMinimizados[id] = true),
      onFechar: () {
        setState(() {
          _appsAbertos[id] = false;
          _appsMinimizados[id] = false;
        });
      },
    );
  }

  Widget _buildIconeDesktop({
    required String id,
    required String titulo,
    required IconData icone,
    required Color cor,
    bool tamanhoFixo = false,
  }) {
    return GestureDetector(
      onTap: () => _abrirApp(id),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: tamanhoFixo ? 72 : null,
            height: tamanhoFixo ? 72 : null,
            alignment: tamanhoFixo ? Alignment.center : null,
            padding: tamanhoFixo ? null : const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              border: Border.all(color: cor.withValues(alpha: 0.5)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icone, color: cor, size: 32),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: 72,
            child: Text(
              titulo,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _server,
      builder: (context, _) {
        return Scaffold(
          body: Stack(
            children: [
              //== CAMADA 1 (FUNDO): Console de logs ocupando a tela inteira ==//
              Container(
                color: Colors.black,
                padding: const EdgeInsets.all(8.0),
                child: ListView.builder(
                  controller: _scrollFundoController,
                  scrollCacheExtent: const .pixels(200),
                  addAutomaticKeepAlives: false,
                  itemCount: _server.logs.length,
                  itemBuilder: (context, index) {
                    return Text(
                      _server.logs[index],
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0x808cffb2),
                        fontFamily: 'CustomFontA',
                        fontSize: 12,
                      ),
                    );
                  },
                ),
              ),

              //== CAMADA 2: Área de Trabalho (Grid de Ícones) ==//
              Positioned(
                top: 45,
                bottom: 50,
                left: 0,
                right: 0,
                child: Container(
                  color: Colors.black.withValues(alpha: 0.60),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Wrap(
                      spacing: 20,
                      runSpacing: 20,
                      children: [
                        _buildIconeDesktop(
                          id: 'cmd',
                          titulo: 'Prompt (CMD)',
                          icone: Icons.terminal,
                          cor: Colors.grey,
                        ),
                        _buildIconeDesktop(
                          id: 'monitor',
                          titulo: tr('desktop.monitor'),
                          icone: Icons.monitor,
                          cor: const Color(0xFF39FF14),
                          tamanhoFixo: true,
                        ),
                        _buildIconeDesktop(
                          id: 'logsplit',
                          titulo: 'Log Splitter',
                          icone: Icons.filter_alt_outlined,
                          cor: Colors.amberAccent,
                        ),
                        _buildIconeDesktop(
                          id: 'zorkut',
                          titulo: 'Zorkut Chat',
                          icone: Icons.chat_bubble,
                          cor: const Color(0xFFD580FF),
                        ),
                        _buildIconeDesktop(
                          id: 'maps',
                          titulo: 'Maps',
                          icone: Icons.map,
                          cor: const Color(0xFF00FFCC),
                        ),
                        _buildIconeDesktop(
                          id: 'netconfig',
                          titulo: 'NetConfig',
                          icone: Icons.settings_ethernet,
                          cor: const Color(0xFF38BDF8),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              //== CAMADA 3: JANELAS FLUTUANTES DINÂMICAS (POR FOCO) ==//
              ..._ordemFoco.map((id) {
                if (id == 'cmd') {
                  return _construirJanela(
                    id: 'cmd',
                    titulo: r'Z:\Dukes\System16\cmd.exe',
                    corTema: Colors.grey,
                    larguraJanela: 520,
                    alturaJanela: 180,
                    conteudo: CmdApp(
                      comandoController: _comandoController,
                      onEnviarComando: _enviarComandoDoPrompt,
                    ),
                  );
                } else if (id == 'monitor') {
                  return _construirJanela(
                    id: 'monitor',
                    titulo: tr('windows.monitor_title'),
                    conteudo: MonitorApp(
                      logs: _server.logs,
                      onLimparTela: _server.limparLogsBrutos,
                    ),
                  );
                } else if (id == 'logsplit') {
                  return _construirJanela(
                    id: 'logsplit',
                    titulo: tr('windows.logsplit_title'),
                    corTema: Colors.amberAccent,
                    larguraJanela: 550,
                    alturaJanela: 350,
                    conteudo: LogSplitApp(
                      logsSplit: _server.logsTratadosLogSplit,
                      onLimparTela: _server.limparLogsSplit,
                    ),
                  );
                } else if (id == 'zorkut') {
                  return _construirJanela(
                    id: 'zorkut',
                    titulo: tr('windows.zorkut_title'),
                    corTema: const Color(0xFFD580FF),
                    larguraJanela: 595,
                    alturaJanela: 360,
                    conteudo: ZorkutApp(
                      todosOsLogs: _server.logsTratadosLogSplit,
                      jogadoresZorkut: _server.jogadoresOnline,
                      historicoJogadores: _server.jogadoresHistorico,
                      nomeBot: _server.nomeBot,
                      onAlterarNomeBot: _server.alterarNomeBot,
                      onEnviarMensagem: _server.enviarChatGlobalZorkut,
                    ),
                  );
                } else if (id == 'maps') {
                  return _construirJanela(
                    id: 'maps',
                    titulo: tr('windows.maps_title'),
                    corTema: const Color(0xFF00FFCC),
                    larguraJanela: 640,
                    alturaJanela: 440,
                    conteudo: MapsApp(
                      playersOnline: _server.jogadoresOnline,
                      retangulosPve: _server.retangulosPve,
                      tamanhoMundoInicial: 6144.0,
                      onPlayerClicado: (jogador) {
                        debugPrint("Focar no jogador: ${jogador.nome}");
                      },
                    ),
                  );
                } else if (id == 'netconfig') {
                  return _construirJanela(
                    id: 'netconfig',
                    titulo: tr('windows.netconfig_title'),
                    corTema: const Color(0xFF38BDF8),
                    larguraJanela: 520,
                    alturaJanela: 520,
                    conteudo: NetConfigApp(
                      totalJogadoresOnline: _server.jogadoresOnline.length,
                      ipInicial: _server.ipProxy,
                      portaInicial: _server.portaProxy,
                      tokenInicial: _server.token,
                      conectado: _server.conectado,
                      onSalvarEConectar: _server.salvarEReconectarProxy,
                    ),
                  );
                }
                return const SizedBox.shrink();
              }),
              //== CAMADA 4: Barra Superior ==//
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.75),
                    border: Border.all(
                      color: const Color(0xFF39FF14).withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        tr('topbar.title'),
                        style: const TextStyle(
                          color: Color(0xFF39FF14),
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _server.conectado ? "PROXY ONLINE" : "PROXY OFFLINE",
                        style: TextStyle(
                          color: _server.conectado ? Colors.green : Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              //== CAMADA 5 (RODAPÉ): Barra de Tarefas ==//
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: TaskbarWidget(
                  appsAbertos: _appsAbertos,
                  scriptConectado: _server.scriptConectado,
                  proxyConectado: _server.conectado,
                  onAlternarApp: _alternarAppBarraTarefas,
                  onIdiomaAlterado: () => setState(() {}),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
