import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:sd_dos_dart/models/jogador_status.dart';
import 'package:sd_dos_dart/models/log_token.dart';
import 'package:sd_dos_dart/services/lang_service.dart';
import 'package:sd_dos_dart/services/player_storage_service.dart';
import 'package:sd_dos_dart/models/base_protecao.dart';
import 'package:sd_dos_dart/services/base_storage_service.dart';
import 'package:sd_dos_dart/services/infracao_storage_service.dart';

class ServerConnectionService extends ChangeNotifier {
  static final ServerConnectionService instance = ServerConnectionService._();
  ServerConnectionService._();

  // Credenciais e Identidade
  String ipProxy = "";
  String portaProxy = "8082";
  String token = "";
  String nomeBot = "BotAdm";

  // Estado da Conexão
  WebSocketChannel? _channel;
  bool conectado = false;
  bool scriptConectado = false;
  Timer? _timerReconexao;
  Timer? _timerLp;
  int _idTentativaConexao = 0;

  // Dados e Logs
  final List<String> logs = [];
  final List<LogToken> logsTratadosLogSplit = [];
  static const int _limiteMaximoLogs = 1000;
  final List<JogadorStatus> jogadoresOnline = [];
  final List<JogadorStatus> jogadoresHistorico = [];
  int _contadorCiclosLp = 0;

  // Estado temporário para leitura multi-linha do comando 'llp'
  String? _llpProprietarioNomeAtual;
  String? _llpProprietarioIdAtual;
  bool _llpProtegidaAtual = false;
  double _llpMultiplicadorAtual = 1.0;
  int _llpCoordenadasRestantes = 0;

  final RegExp _llpHeaderRegex = RegExp(
    r'Player\s+"(.*?)\s*\(([^)]+)\)"\s+owns\s+(\d+)\s+keystones\s+\(protected:\s+(True|False),\s+current hardness multiplier:\s+([\d.]+)\)',
    caseSensitive: false,
  );

  final RegExp _llpCoordRegex = RegExp(
    r'^\s*\(([-\d.]+),\s*([-\d.]+),\s*([-\d.]+)\)\s*$',
  );

  // Callback opcional para avisar a UI quando novos logs chegarem (ex: auto-scroll)
  VoidCallback? onNovoLogRecebido;

  // Listas de Zonas: [MinX, MaxX, MinZ, MaxZ]
  final List<List<double>> retangulosPve = [
    [-3000.0, -2480.0, -190.0, 1660.0],
    [-2480.0, -1790.0, -360.0, 1610.0],
    [-1790.0, -1340.0, -340.0, 1500.0],
    [-1340.0, -990.0, -330.0, 1380.0],
    [-990.0, -740.0, -710.0, 1270.0],
    [-740.0, -640.0, -390.0, 1190.0],
    [-640.0, -540.0, 50.0, 1160.0],
    [-540.0, -320.0, 70.0, 1120.0],
    [-320.0, -90.0, 250.0, 1080.0],
    [-90.0, 80.0, 270.0, 1220.0],
    [80.0, 480.0, 140.0, 1230.0],
    [480.0, 670.0, 220.0, 1130.0],
    [670.0, 1410.0, 290.0, 1070.0],
    [1410.0, 1660.0, 270.0, 950.0],
  ];

  final _random = Random();

  final RegExp _lpRegex = RegExp(
    r'id=(\d+),\s+([^,]+),\s+pos=\(([-\d.]+),\s+([-\d.]+),\s+([-\d.]+)\).*health=(\d+).*deaths=(\d+).*level=(\d+).*pltfmid=([^,]+)(?:,\s+crossid=([^,]+))?.*ping=(\d+)',
  );

  /// Carrega configurações salvas. Retorna `true` se já houver credenciais de rede.
  Future<bool> inicializar() async {
    final prefs = await SharedPreferences.getInstance();
    ipProxy = prefs.getString('proxy_ip') ?? "";
    portaProxy = prefs.getString('proxy_porta') ?? "8082";
    token = prefs.getString('proxy_token') ?? "";
    nomeBot = prefs.getString('bot_name') ?? "BotAdm";

    jogadoresHistorico.clear();
    jogadoresHistorico.addAll(PlayerStorageService.instance.todosJogadores);

    if (ipProxy.isEmpty || token.isEmpty) {
      logs.add(tr('system_logs.no_network_config'));
      logs.add(tr('system_logs.open_netconfig_hint'));
      notifyListeners();
      return false;
    }

    conectarAoProxy();
    return true;
  }

  Future<void> alterarNomeBot(String novoNome) async {
    final limpo = novoNome.trim();
    if (limpo.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('bot_name', limpo);
    nomeBot = limpo;
    notifyListeners();
  }

  Future<void> salvarEReconectarProxy({
    required String novoIp,
    required String novaPorta,
    required String novoToken,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('proxy_ip', novoIp.trim());
    await prefs.setString('proxy_porta', novaPorta.trim());
    await prefs.setString('proxy_token', novoToken.trim());

    ipProxy = novoIp.trim();
    portaProxy = novaPorta.trim();
    token = novoToken.trim();
    _adicionarLogBruto(tr('system_logs.config_saved'));
    notifyListeners();

    conectarAoProxy();
  }

  void _iniciarLoopRastreamentoAleatorio() {
    _timerLp?.cancel();
    _timerLp = null;
    _executarCicloLp();
  }

  void _executarCicloLp() {
    final canal = _channel;
    if (!conectado || canal == null) return;

    try {
      canal.sink.add('lp');
    } catch (_) {
      return;
    }

    final intervalo = Duration(milliseconds: 10000 + _random.nextInt(20000));
    _timerLp = Timer(intervalo, () {
      if (!conectado || !identical(_channel, canal)) return;
      _executarCicloLp();
    });
  }

  void _verificarInvasaoBasePve(JogadorStatus jogador) {
    if (jogador.zonaAtual != "PVE") return;

    final raio = BaseStorageService.instance.raioClaim;
    final basesPve = BaseStorageService.instance.basesPveAtivas;

    for (final base in basesPve) {
      final dentroDaArea =
          (jogador.x - base.x).abs() <= raio &&
          (jogador.z - base.z).abs() <= raio;

      if (dentroDaArea) {
        // Cruzamento direto e único com a lista de permitidos (usando o platformId / número Steam)
        if (!base.ehPermitido(jogador.platformId)) {
          final infracao = InfracaoStorageService.instance
              .registrarOuElevarNivel(
                infratorId: jogador.platformId,
                infratorNome: jogador.nome,
                baseId: base.id,
                proprietarioBaseId: base.proprietarioId,
                proprietarioBaseNome: base.proprietarioNome,
                tipo: "INVASAO",
                x: jogador.x,
                y: jogador.y,
                z: jogador.z,
              );

          final textoAlerta =
              '🚨 [INVASÃO NÍVEL ${infracao.nivel}] ${jogador.nome} na base de ${base.proprietarioNome} (${base.x.toInt()}, ${base.z.toInt()})';

          final tokenInfracao = LogToken(
            linhaPura: textoAlerta,
            tag: "[INF]",
            mensagemLimpa: textoAlerta,
            corTag: Colors.redAccent,
            icone: Icons.gpp_bad,
          );

          _adicionarLogSplit(tokenInfracao);
          notifyListeners();
          onNovoLogRecebido?.call();
        }
      }
    }
  }

  void conectarAoProxy() async {
    final int tentativaAtual = ++_idTentativaConexao;

    _timerLp?.cancel();
    _timerLp = null;
    _timerReconexao?.cancel();
    _timerReconexao = null;

    final canalAntigo = _channel;
    _channel = null;
    if (canalAntigo != null) {
      try {
        canalAntigo.sink.close();
      } catch (_) {}
    }

    if (ipProxy.isEmpty || token.isEmpty) return;

    conectado = false;
    scriptConectado = false;
    _adicionarLogBruto(tr('system_logs.connecting'));
    notifyListeners();

    try {
      final url = 'ws://$ipProxy:$portaProxy/?token=$token';
      final channel = WebSocketChannel.connect(Uri.parse(url));

      await channel.ready;

      if (tentativaAtual != _idTentativaConexao) {
        try {
          channel.sink.close();
        } catch (_) {}
        return;
      }

      _channel = channel;
      conectado = true;
      _adicionarLogBruto(tr('system_logs.connected'));
      notifyListeners();

      _iniciarLoopRastreamentoAleatorio();
      final canalAtual = channel;

      canalAtual.stream.listen(
        (mensagem) {
          if (_channel != canalAtual || tentativaAtual != _idTentativaConexao) {
            return;
          }
          _processarMensagemRecebida(mensagem.toString());
        },
        onDone: () {
          if (_channel != canalAtual) return;
          _tratarDesconexao("Conexão encerrada pelo servidor");
        },
        onError: (erro) {
          if (_channel != canalAtual) return;
          _tratarDesconexao("Erro de rede: $erro");
        },
      );
    } catch (e) {
      if (tentativaAtual != _idTentativaConexao) return;
      _tratarDesconexao("[⚠️ Erro] Não foi possível alcançar o servidor: $e");
    }
  }

  void _tratarDesconexao(String mensagemErro) {
    if (ipProxy.isEmpty || token.isEmpty) return;
    if (_timerReconexao != null && _timerReconexao!.isActive) return;

    _timerLp?.cancel();
    _timerLp = null;

    conectado = false;
    scriptConectado = false;
    _adicionarLogBruto(
      tr('system_logs.disconnected', args: {'reason': mensagemErro}),
    );
    notifyListeners();

    _timerReconexao = Timer(const Duration(seconds: 5), () {
      conectarAoProxy();
    });
  }

  // === REGRAS DE TRATAMENTO DE LOGS ===
  void _processarMensagemRecebida(String linhaBruta) {
    if (!scriptConectado) {
      scriptConectado = true;
    }

    // REGRA 1: Início do comando 'lp'
    if (linhaBruta.contains("Executing command 'lp'")) {
      jogadoresOnline.clear();
      _contadorCiclosLp++;
    }

    // DESCARTE SILENCIOSO: Eco do comando 'say'
    if (linhaBruta.contains("INF Chat (") &&
        linhaBruta.contains("from '-non-player-'")) {
      _adicionarLogBruto(linhaBruta);
      notifyListeners();
      onNovoLogRecebido?.call();
      return;
    }

    // REGRA 2: Dados de jogador via 'lp'
    if (_lpRegex.hasMatch(linhaBruta)) {
      final match = _lpRegex.firstMatch(linhaBruta)!;
      final nomeJogador = match.group(2)!;
      final double posX = double.parse(match.group(3)!);
      final double posZ = double.parse(match.group(5)!);

      String zonaCalculada = "PVP";
      for (var limites in retangulosPve) {
        if (posX >= limites[0] &&
            posX <= limites[1] &&
            posZ >= limites[2] &&
            posZ <= limites[3]) {
          zonaCalculada = "PVE";
          break;
        }
      }

      final pltfmId = match.group(9)!.trim();
      final crossId = match.group(10)?.trim();
      final idUnificado = (crossId != null && crossId.isNotEmpty)
          ? crossId
          : pltfmId;

      final novoJogador = JogadorStatus(
        id: match.group(1)!,
        nome: nomeJogador,
        x: posX,
        y: double.parse(match.group(4)!),
        z: posZ,
        health: int.parse(match.group(6)!),
        deaths: int.parse(match.group(7)!),
        level: int.parse(match.group(8)!),
        platformId: idUnificado,
        ping: int.parse(match.group(11)!),
        zonaAtual: zonaCalculada,
      );
      PlayerStorageService.instance.registrarOuAtualizar(novoJogador);

      _verificarInvasaoBasePve(novoJogador);

      final jogadorAntigo =
          jogadoresHistorico.any((j) => j.id == novoJogador.id)
          ? jogadoresHistorico.firstWhere((j) => j.id == novoJogador.id)
          : null;

      if (jogadorAntigo == null || jogadorAntigo.zonaAtual != zonaCalculada) {
        if (zonaCalculada == "PVP") {
          enviarMensagemHub(
            comandoBruto:
                'pm "${novoJogador.nome}" "${tr('automation.pvp_warning_pm', args: {'bot': nomeBot})}"',
            tagExibicao: "[PM]",
            textoLimpo: tr(
              'automation.pvp_log_sent',
              args: {'bot': nomeBot, 'player': novoJogador.nome},
            ),
            corLabel: Colors.purpleAccent,
          );
        } else if (jogadorAntigo != null &&
            jogadorAntigo.zonaAtual == "PVP" &&
            zonaCalculada == "PVE") {
          enviarMensagemHub(
            comandoBruto:
                'pm "${novoJogador.nome}" "${tr('automation.pve_warning_pm', args: {'bot': nomeBot})}"',
            tagExibicao: "[PM]",
            textoLimpo: tr(
              'automation.pve_log_sent',
              args: {'bot': nomeBot, 'player': novoJogador.nome},
            ),
            corLabel: Colors.greenAccent,
          );
        }
      }

      jogadoresOnline.removeWhere((j) => j.id == novoJogador.id);
      jogadoresOnline.add(novoJogador);

      jogadoresHistorico.removeWhere((j) => j.id == novoJogador.id);
      jogadoresHistorico.add(novoJogador);

      final tokenLP = LogToken(
        linhaPura: linhaBruta,
        tag: "[LP]",
        mensagemLimpa:
            "📍 ${novoJogador.nome} (Nv.${novoJogador.level}) pos: (${novoJogador.x.toStringAsFixed(1)}, ${novoJogador.z.toStringAsFixed(1)}) Ping: ${novoJogador.ping}ms",
        corTag: Colors.deepPurpleAccent,
        icone: Icons.location_searching,
      );
      _adicionarLogSplit(tokenLP);
      notifyListeners();
      onNovoLogRecebido?.call();
      return;
    }
    LogToken tokenTratado;

    // REGRA 2.1: Cabeçalho do comando 'llp'
    if (_llpHeaderRegex.hasMatch(linhaBruta)) {
      final match = _llpHeaderRegex.firstMatch(linhaBruta)!;
      final nomeBruto = match.group(1)!.trim();
      final eosId = match.group(2)!.trim();
      final qtdBases = int.tryParse(match.group(3)!) ?? 0;
      final protegida = match.group(4)!.toLowerCase() == 'true';
      final multiplicador = double.tryParse(match.group(5)!) ?? 1.0;

      _llpProprietarioNomeAtual = nomeBruto.isEmpty ? eosId : nomeBruto;
      _llpProprietarioIdAtual = eosId;
      _llpProtegidaAtual = protegida;
      _llpMultiplicadorAtual = multiplicador;
      _llpCoordenadasRestantes = qtdBases;

      _adicionarLogBruto(linhaBruta);
      notifyListeners();
      onNovoLogRecebido?.call();
      return;
    }

    // REGRA 2.2: Coordenadas de cada base do jogador atual no 'llp'
    if (_llpCoordenadasRestantes > 0 &&
        _llpCoordRegex.hasMatch(linhaBruta.trim())) {
      final match = _llpCoordRegex.firstMatch(linhaBruta.trim())!;
      final bx = double.parse(match.group(1)!);
      final by = double.parse(match.group(2)!);
      final bz = double.parse(match.group(3)!);

      final baseId = BaseProtecao.gerarId(_llpProprietarioIdAtual!, bx, by, bz);
      final ehPve = BaseStorageService.verificarSeEhZonaPve(
        bx,
        bz,
        retangulosPve,
      );

      final base = BaseProtecao(
        id: baseId,
        proprietarioId: _llpProprietarioIdAtual!,
        proprietarioNome: _llpProprietarioNomeAtual!,
        x: bx,
        y: by,
        z: bz,
        protegida: _llpProtegidaAtual,
        multiplicador: _llpMultiplicadorAtual,
        ehZonaPve: ehPve,
      );

      BaseStorageService.instance.registrarOuAtualizar(base);
      _llpCoordenadasRestantes--;

      final zonaLabel = ehPve ? 'PVE' : 'PVP';
      final statusTexto = _llpProtegidaAtual
          ? 'Ativa (${_llpMultiplicadorAtual}x)'
          : 'Inativa';
      final tokenLLP = LogToken(
        linhaPura: linhaBruta,
        tag: "[LLP]",
        mensagemLimpa:
            "🛡️ Base [$zonaLabel] de $_llpProprietarioNomeAtual em (${bx.toInt()}, ${by.toInt()}, ${bz.toInt()}) | Proteção: $statusTexto",
        corTag: ehPve ? Colors.greenAccent : Colors.tealAccent,
        icone: Icons.security,
      );

      _adicionarLogBruto(linhaBruta);
      _adicionarLogSplit(tokenLLP);
      notifyListeners();
      onNovoLogRecebido?.call();
      return;
    }

    // REGRA 3: Conexão e Desconexão de Jogadores
    if (linhaBruta.contains("joined the game") ||
        linhaBruta.contains("left the game")) {
      tokenTratado = LogToken(
        linhaPura: linhaBruta,
        tag: "[PC]",
        mensagemLimpa: linhaBruta.trim(),
        corTag: Colors.green,
        icone: Icons.person_add,
      );
    }
    // REGRA 4: Total de Players Online
    else if (linhaBruta.contains("Total of ") &&
        linhaBruta.contains(" in the game")) {
      final idxInicio = linhaBruta.indexOf("Total of ");
      final resumoTotal = linhaBruta.substring(idxInicio).trim();
      final agora = DateTime.now();
      final horaFormatada =
          "${agora.hour.toString().padLeft(2, '0')}:${agora.minute.toString().padLeft(2, '0')}:${agora.second.toString().padLeft(2, '0')}";
      tokenTratado = LogToken(
        linhaPura: linhaBruta,
        tag: "[LP]",
        mensagemLimpa: tr(
          'tray_and_logs.lp_cycle_summary',
          args: {
            'summary': resumoTotal,
            'cycle': '$_contadorCiclosLp',
            'time': horaFormatada,
          },
        ),
        corTag: Colors.deepPurpleAccent,
        icone: Icons.groups,
      );
    }
    // REGRA 5: Chat Nativo dos Jogadores
    else if (linhaBruta.contains("INF Chat (")) {
      final idxFechamento = linhaBruta.indexOf("): ");
      final mensagemExtraida = idxFechamento != -1
          ? linhaBruta.substring(idxFechamento + 3).trim()
          : linhaBruta;
      tokenTratado = LogToken(
        linhaPura: linhaBruta,
        tag: "[CHAT]",
        mensagemLimpa: mensagemExtraida,
        corTag: Colors.cyanAccent,
        icone: Icons.chat_bubble,
      );
    }
    // REGRA 6: Comando sayadmin externo
    else if (linhaBruta.contains("Executing command 'sayadmin ") &&
        !linhaBruta.contains("sayadmin [39FF14]$nomeBot[-] 99")) {
      final inicioCmd = linhaBruta.indexOf("Executing command 'sayadmin ") + 27;
      final fimCmd = linhaBruta.lastIndexOf("' by ");
      final argsBrutos = (fimCmd > inicioCmd)
          ? linhaBruta.substring(inicioCmd, fimCmd)
          : "";
      String remetente = "Admin";
      String textoMensagem = argsBrutos;
      final primeiraAspa = argsBrutos.indexOf('"');
      final ultimaAspa = argsBrutos.lastIndexOf('"');
      if (primeiraAspa != -1 && ultimaAspa > primeiraAspa) {
        textoMensagem = argsBrutos.substring(primeiraAspa + 1, ultimaAspa);
        final prefixo = argsBrutos.substring(0, primeiraAspa).trim();
        final partesPrefixo = prefixo.split(' ');
        if (partesPrefixo.length > 1) {
          partesPrefixo.removeLast();
        }
        remetente = partesPrefixo
            .join(' ')
            .replaceAll(RegExp(r'\([0-9a-fA-F]6\)|\(-\)'), '')
            .replaceAll('"', '')
            .trim();
      }
      tokenTratado = LogToken(
        linhaPura: linhaBruta,
        tag: "[MSG]",
        mensagemLimpa: "$remetente: $textoMensagem",
        corTag: const Color(0xFFD580FF),
        icone: Icons.campaign,
      );
    }
    // REGRA 7: Comandos Executados via Telnet/Console
    else if (linhaBruta.contains("INF Executing command '")) {
      final inicioCmd = linhaBruta.indexOf("INF Executing command '") + 23;
      final fimCmd = linhaBruta.lastIndexOf("' by ");
      final comandoPuro = (fimCmd > inicioCmd)
          ? linhaBruta.substring(inicioCmd, fimCmd)
          : "Comando desconhecido";
      String ipLimpo = "Console";
      final idxFrom = linhaBruta.lastIndexOf(" from ");
      if (idxFrom != -1) {
        final ipComPorta = linhaBruta.substring(idxFrom + 6).trim();
        ipLimpo = ipComPorta.contains(':')
            ? ipComPorta.split(':').first
            : ipComPorta;
      }
      tokenTratado = LogToken(
        linhaPura: linhaBruta,
        tag: "[CMD]",
        mensagemLimpa: "$comandoPuro  |  IP: $ipLimpo",
        corTag: Colors.amberAccent,
        icone: Icons.terminal,
      );
    }
    // REGRA FINAL: Não tratado
    else {
      tokenTratado = LogToken(
        linhaPura: linhaBruta,
        tag: "[NT]",
        mensagemLimpa: linhaBruta.trim(),
        corTag: Colors.red,
        icone: Icons.gpp_maybe,
      );
    }
    _adicionarLogBruto(linhaBruta);
    _adicionarLogSplit(tokenTratado);
    notifyListeners();
    onNovoLogRecebido?.call();
  }

  // === ENVIO DE COMANDOS E MENSAGENS ===
  void enviarComando(String comando) {
    final comandoLimpo = comando.trim();
    if (comandoLimpo.isNotEmpty && _channel != null && conectado) {
      _adicionarLogBruto(
        tr('tray_and_logs.cmd_prefix', args: {'cmd': comandoLimpo}),
      );
      _channel!.sink.add(comandoLimpo);
      notifyListeners();
    }
  }

  void enviarChatGlobalZorkut(String msg) {
    if (msg.isEmpty) return;
    if (msg.startsWith('say "') && msg.endsWith('"')) {
      final textoPuro = msg.substring(5, msg.length - 1);
      enviarMensagemHub(
        comandoBruto: msg,
        tagExibicao: "[CHAT]",
        textoLimpo: "Server: $textoPuro",
        corLabel: const Color(0xFF39FF14),
      );
    } else {
      enviarMensagemHub(
        comandoBruto: 'sayadmin [39FF14]$nomeBot[-] 99 "$msg"',
        tagExibicao: "[MSG]",
        textoLimpo: "$nomeBot: $msg",
        corLabel: Colors.cyanAccent,
      );
    }
  }

  void enviarMensagemHub({
    required String comandoBruto,
    required String tagExibicao,
    required String textoLimpo,
    required Color corLabel,
  }) {
    if (_channel != null && conectado) {
      _channel!.sink.add(comandoBruto);
      final novoToken = LogToken(
        linhaPura: comandoBruto,
        tag: tagExibicao,
        mensagemLimpa: textoLimpo,
        corTag: corLabel,
        icone: tagExibicao == "[PM]"
            ? Icons.lock_outline
            : Icons.chat_bubble_outline,
      );
      _adicionarLogSplit(novoToken);
      notifyListeners();
      onNovoLogRecebido?.call();
    }
  }

  void limparLogsBrutos() {
    logs.clear();
    notifyListeners();
  }

  void limparLogsSplit() {
    logsTratadosLogSplit.clear();
    notifyListeners();
  }

  void _adicionarLogBruto(String linha) {
    logs.add(linha);
    if (logs.length > _limiteMaximoLogs) {
      logs.removeRange(0, logs.length - _limiteMaximoLogs);
    }
  }

  void _adicionarLogSplit(LogToken token) {
    logsTratadosLogSplit.add(token);
    if (logsTratadosLogSplit.length > _limiteMaximoLogs) {
      logsTratadosLogSplit.removeRange(
        0,
        logsTratadosLogSplit.length - _limiteMaximoLogs,
      );
    }
  }

  void encerrar() {
    _timerReconexao?.cancel();
    _timerLp?.cancel();
    _channel?.sink.close();
    _channel = null;
  }
}
