// lib/apps/zorkut_app.dart
import 'package:material_ui/material_ui.dart';
import 'package:sd_dos_dart/services/lang_service.dart';
import 'package:sd_dos_dart/widgets/zorkut_profile_overlay.dart';
import 'package:sd_dos_dart/widgets/zorkut_sidebar.dart';

import '../models/log_token.dart';
import '../models/jogador_status.dart';

class ZorkutApp extends StatefulWidget {
  final List<LogToken> todosOsLogs;
  final List<JogadorStatus> jogadoresZorkut;
  final List<JogadorStatus> historicoJogadores;
  final String nomeBot;
  final Function(String) onAlterarNomeBot;
  final Function(String) onEnviarMensagem;
  final Function(JogadorStatus)? onPlayerClicado;

  const ZorkutApp({
    super.key,
    required this.todosOsLogs,
    required this.jogadoresZorkut,
    required this.historicoJogadores,
    required this.nomeBot,
    required this.onAlterarNomeBot,
    required this.onEnviarMensagem,
    this.onPlayerClicado,
  });

  @override
  State<ZorkutApp> createState() => _ZorkutAppState();
}

class _ZorkutAppState extends State<ZorkutApp> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _inputController = TextEditingController();

  bool _autoScroll = true;
  bool _rolandoAutomaticamente = false;
  int _novasMensagensNaoLidas = 0;
  int _totalMensagensAnterior = 0;
  bool _modoVanilla = false;

  bool _exibirInativos = false;
  bool _perfilAberto = false;
  bool _ehPerfilBot = false;
  JogadorStatus? _jogadorSelecionado;

  static const Color _corFundo = Color(0xFF12081F);
  static const Color _corDestaque = Color(0xFFD580FF);
  static const Color _corInputFundo = Color(0xFF1E0E33);

  @override
  void initState() {
    super.initState();
    _totalMensagensAnterior = _mensagensFiltradas.length;
    _scrollController.addListener(_verificarPosicaoRolagem);
  }

  List<LogToken> get _mensagensFiltradas {
    final tagsDeChat = ['[MSG]', '[CHAT]', '[PM]'];
    return widget.todosOsLogs
        .where((log) => tagsDeChat.contains(log.tag.toUpperCase().trim()))
        .toList();
  }

  List<JogadorStatus> get _jogadoresInativosOrdenados {
    final idsOnline = widget.jogadoresZorkut.map((j) => j.id).toSet();
    final inativos = widget.historicoJogadores
        .where((j) => !idsOnline.contains(j.id))
        .toList();
    inativos.sort((a, b) => b.ultimoLogin.compareTo(a.ultimoLogin));
    return inativos;
  }

  void _verificarPosicaoRolagem() {
    if (_rolandoAutomaticamente || !_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final atual = _scrollController.position.pixels;
    final estaNoFundo = (maxScroll - atual) <= 15.0;

    if (estaNoFundo && !_autoScroll) {
      setState(() {
        _autoScroll = true;
        _novasMensagensNaoLidas = 0;
      });
    } else if (!estaNoFundo && _autoScroll) {
      setState(() => _autoScroll = false);
    }
  }

  @override
  void didUpdateWidget(covariant ZorkutApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    final totalAtual = _mensagensFiltradas.length;

    if (totalAtual > _totalMensagensAnterior) {
      final diferenca = totalAtual - _totalMensagensAnterior;
      _totalMensagensAnterior = totalAtual;

      if (_autoScroll && _scrollController.hasClients) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollController.hasClients) {
            _rolandoAutomaticamente = true;
            _scrollController.jumpTo(
              _scrollController.position.maxScrollExtent,
            );
            _rolandoAutomaticamente = false;
          }
        });
      } else if (!_autoScroll) {
        setState(() => _novasMensagensNaoLidas += diferenca);
      }
    } else {
      _totalMensagensAnterior = totalAtual;
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_verificarPosicaoRolagem);
    _scrollController.dispose();
    _inputController.dispose();
    super.dispose();
  }

  void _irParaOFinal() {
    setState(() {
      _autoScroll = true;
      _novasMensagensNaoLidas = 0;
    });

    if (_scrollController.hasClients) {
      _rolandoAutomaticamente = true;
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      _rolandoAutomaticamente = false;
    }
  }

  void _dispararMensagem() {
    final texto = _inputController.text.trim();
    if (texto.isEmpty) return;

    if (_modoVanilla) {
      widget.onEnviarMensagem('say "$texto"');
    } else {
      widget.onEnviarMensagem(texto);
    }

    _inputController.clear();
    _irParaOFinal();
  }

  void _abrirPerfilBot() {
    setState(() {
      _perfilAberto = true;
      _ehPerfilBot = true;
      _jogadorSelecionado = null;
    });
  }

  void _abrirPerfilJogador(JogadorStatus player) {
    setState(() {
      _perfilAberto = true;
      _ehPerfilBot = false;
      _jogadorSelecionado = player;
    });
    if (widget.onPlayerClicado != null) {
      widget.onPlayerClicado!(player);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mensagens = _mensagensFiltradas;
    final inativos = _jogadoresInativosOrdenados;

    return Container(
      color: _corFundo,
      child: Row(
        children: [
          // COLUNA ESQUERDA: Chat Global + Janela de Perfil Sobreposta
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final alturaPerfil = constraints.maxHeight * (2 / 3);

                      return Stack(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: ListView.builder(
                              controller: _scrollController,
                              itemCount: mensagens.length,
                              itemBuilder: (context, index) {
                                final msg = mensagens[index];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          top: 2,
                                          right: 6,
                                        ),
                                        child: Icon(
                                          msg.icone,
                                          color: _corDestaque,
                                          size: 13,
                                        ),
                                      ),
                                      Expanded(
                                        child: SelectableText.rich(
                                          TextSpan(
                                            style: const TextStyle(
                                              fontFamily: 'CustomFontA',
                                              fontSize: 12,
                                            ),
                                            children: [
                                              if (msg.tag.isNotEmpty)
                                                TextSpan(
                                                  text: "${msg.tag} ",
                                                  style: const TextStyle(
                                                    color: _corDestaque,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              TextSpan(
                                                text: msg.mensagemLimpa,
                                                style: const TextStyle(
                                                  color: Color(0xFFF3E5F5),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                          if (!_autoScroll && _novasMensagensNaoLidas > 0)
                            Positioned(
                              bottom: 8,
                              right: 12,
                              child: GestureDetector(
                                onTap: _irParaOFinal,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _corInputFundo,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: _corDestaque,
                                      width: 1,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.6,
                                        ),
                                        blurRadius: 6,
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.arrow_downward,
                                        color: _corDestaque,
                                        size: 12,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        _novasMensagensNaoLidas == 1
                                            ? tr('zorkut.new_msg_single')
                                            : tr(
                                                'zorkut.new_msg_plural',
                                                args: {
                                                  'count':
                                                      '$_novasMensagensNaoLidas',
                                                },
                                              ),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          fontFamily: 'CustomFontA',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          if (_perfilAberto)
                            ZorkutProfileOverlay(
                              altura: alturaPerfil,
                              ehPerfilBot: _ehPerfilBot,
                              nomeBot: widget.nomeBot,
                              jogador: _jogadorSelecionado,
                              onAlterarNomeBot: widget.onAlterarNomeBot,
                              onFechar: () =>
                                  setState(() => _perfilAberto = false),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                // Barra de Digitação Inferior
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _corInputFundo,
                    border: Border(
                      top: BorderSide(
                        color: _corDestaque.withValues(alpha: 0.2),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Tooltip(
                        message: _modoVanilla
                            ? tr('zorkut.tooltip_mode_vanilla')
                            : tr('zorkut.tooltip_mode_prisma'),
                        child: InkWell(
                          onTap: () =>
                              setState(() => _modoVanilla = !_modoVanilla),
                          borderRadius: BorderRadius.circular(4),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _modoVanilla
                                  ? const Color(0xFF39FF14)
                                        .withValues(alpha: 0.15)
                                  : _corDestaque.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: _modoVanilla
                                    ? const Color(0xFF39FF14)
                                    : _corDestaque,
                                width: 1,
                              ),
                            ),
                            child: Text(
                              _modoVanilla ? 'VANILLA' : 'PRISMA',
                              style: TextStyle(
                                color: _modoVanilla
                                    ? const Color(0xFF39FF14)
                                    : _corDestaque,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'CustomFontA',
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: TextField(
                          controller: _inputController,
                          onSubmitted: (_) => _dispararMensagem(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'CustomFontA',
                            fontSize: 12,
                          ),
                          decoration: InputDecoration(
                            hintText: _modoVanilla
                                ? tr('zorkut.hint_vanilla')
                                : tr('zorkut.hint_prisma'),
                            hintStyle: TextStyle(
                              color: _corDestaque.withValues(alpha: 0.4),
                              fontSize: 11,
                            ),
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 8,
                            ),
                            filled: true,
                            fillColor: _corFundo,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(4),
                              borderSide: BorderSide(
                                color: _corDestaque.withValues(alpha: 0.3),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(4),
                              borderSide: BorderSide(
                                color: _corDestaque.withValues(alpha: 0.2),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(4),
                              borderSide: BorderSide(
                                color: _modoVanilla
                                    ? const Color(0xFF39FF14)
                                    : _corDestaque,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        onPressed: _dispararMensagem,
                        icon: Icon(
                          Icons.send,
                          color: _modoVanilla
                              ? const Color(0xFF39FF14)
                              : _corDestaque,
                          size: 18,
                        ),
                        tooltip: tr('zorkut.tooltip_send'),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // COLUNA DIREITA: Lista Lateral
          ZorkutSidebar(
            nomeBot: widget.nomeBot,
            jogadoresOnline: widget.jogadoresZorkut,
            jogadoresInativos: inativos,
            exibirInativos: _exibirInativos,
            onAlternarInativos: () =>
                setState(() => _exibirInativos = !_exibirInativos),
            onAbrirPerfilBot: _abrirPerfilBot,
            onAbrirPerfilJogador: _abrirPerfilJogador,
          ),
        ],
      ),
    );
  }
}
