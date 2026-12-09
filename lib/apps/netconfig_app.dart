// lib/apps/netconfig_app.dart

import 'package:material_ui/material_ui.dart';
import 'package:sd_dos_dart/services/lang_service.dart';
import 'package:sd_dos_dart/services/proxy_script_generator_service.dart';
import 'package:sd_dos_dart/services/web_sync_service.dart';
import 'package:sd_dos_dart/widgets/netconfig_ui_helpers.dart';

class NetConfigApp extends StatefulWidget {
  final String ipInicial;
  final String portaInicial;
  final String tokenInicial;
  final bool conectado;
  final int totalJogadoresOnline;
  final Future<void> Function({
    required String novoIp,
    required String novaPorta,
    required String novoToken,
  })
  onSalvarEConectar;

  const NetConfigApp({
    super.key,
    required this.ipInicial,
    required this.portaInicial,
    required this.tokenInicial,
    required this.conectado,
    this.totalJogadoresOnline = 0,
    required this.onSalvarEConectar,
  });

  @override
  State<NetConfigApp> createState() => _NetConfigAppState();
}

class _NetConfigAppState extends State<NetConfigApp> {
  static const Color _corFundo = Color(0xFF060D14);
  static const Color _corDestaque = NetConfigUiHelpers.corDestaque;
  static const Color _corInputFundo = NetConfigUiHelpers.corInputFundo;

  int _abaAtual = 0; // 0 = Painel | 1 = Scripts (.py/.bat) | 2 = Web Sync
  String _mensagemStatus = "";
  bool _erroStatus = false;
  bool _salvando = false;

  // Controladores da Aba 1 (Conexão do Painel)
  late TextEditingController _ipProxyController;
  late TextEditingController _portaProxyController;
  late TextEditingController _tokenProxyController;
  bool _ocultarIpProxy = true;
  bool _ocultarTokenProxy = true;

  // Controladores da Aba 2 (Gerador de Script Python e .BAT)
  final TextEditingController _sdtdHostController = TextEditingController(
    text: "127.0.0.1",
  );
  final TextEditingController _sdtdPortController = TextEditingController(
    text: "8081",
  );
  final TextEditingController _sdtdPassController = TextEditingController();
  final TextEditingController _wsHostController = TextEditingController(
    text: "0.0.0.0",
  );
  final TextEditingController _wsPortController = TextEditingController(
    text: "8082",
  );
  final TextEditingController _wsTokenController = TextEditingController();
  final TextEditingController _caminhoPastaBatController =
      TextEditingController(text: r"C:\SD-DOS-Proxy");
  final TextEditingController _nomeArquivoPyController = TextEditingController(
    text: "WebsocketsExample.py",
  );

  bool _usarCaminhoManualBat = false;
  bool _ocultarSdtdHost = true;
  bool _ocultarSdtdPass = true;
  bool _ocultarWsToken = true;

  // Controladores da Aba 3 (Web Sync / Contador Site)
  late TextEditingController _webSyncUrlController;
  late TextEditingController _webSyncTokenController;
  bool _webSyncAtivo = false;
  bool _ocultarWebSyncToken = true;
  bool _testandoWebSync = false;

  @override
  void initState() {
    super.initState();
    _ipProxyController = TextEditingController(text: widget.ipInicial);
    _portaProxyController = TextEditingController(text: widget.portaInicial);
    _tokenProxyController = TextEditingController(text: widget.tokenInicial);

    _wsPortController.text = widget.portaInicial.isNotEmpty
        ? widget.portaInicial
        : "8082";
    _wsTokenController.text = widget.tokenInicial;

    _webSyncAtivo = WebSyncService.instance.syncAtivo;
    _webSyncUrlController = TextEditingController(
      text: WebSyncService.instance.endpointUrl,
    );
    _webSyncTokenController = TextEditingController(
      text: WebSyncService.instance.apiKeyOuSecret,
    );
  }

  @override
  void dispose() {
    _ipProxyController.dispose();
    _portaProxyController.dispose();
    _tokenProxyController.dispose();
    _sdtdHostController.dispose();
    _sdtdPortController.dispose();
    _sdtdPassController.dispose();
    _wsHostController.dispose();
    _wsPortController.dispose();
    _wsTokenController.dispose();
    _caminhoPastaBatController.dispose();
    _nomeArquivoPyController.dispose();
    _webSyncUrlController.dispose();
    _webSyncTokenController.dispose();
    super.dispose();
  }

  void _exibirFeedback(String texto, {bool erro = false}) {
    setState(() {
      _mensagemStatus = texto;
      _erroStatus = erro;
    });
  }

  Future<void> _salvarConfiguracaoPainel() async {
    if (_salvando) return;

    final ip = _ipProxyController.text.trim();
    final porta = _portaProxyController.text.trim();
    final token = _tokenProxyController.text.trim();

    if (ip.isEmpty || porta.isEmpty || token.isEmpty) {
      _exibirFeedback(tr('netconfig.feedback_fill_panel'), erro: true);
      return;
    }

    setState(() => _salvando = true);

    try {
      await widget.onSalvarEConectar(
        novoIp: ip,
        novaPorta: porta,
        novoToken: token,
      );
      _exibirFeedback(tr('netconfig.feedback_connecting'));
    } finally {
      await Future.delayed(const Duration(milliseconds: 800));
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _salvarWebSync({bool testarAgora = false}) async {
    final url = _webSyncUrlController.text.trim();
    final token = _webSyncTokenController.text.trim();

    if ((_webSyncAtivo || testarAgora) && url.isEmpty) {
      _exibirFeedback(tr('netconfig.feedback_websync_url_missing'), erro: true);
      return;
    }

    await WebSyncService.instance.salvarConfiguracoes(
      ativo: _webSyncAtivo,
      url: url,
      token: token,
    );

    if (!testarAgora) {
      _exibirFeedback(
        _webSyncAtivo
            ? tr('netconfig.feedback_websync_saved_on')
            : tr('netconfig.feedback_websync_saved_off'),
      );
      return;
    }

    setState(() => _testandoWebSync = true);
    try {
      final bool estadoAnterior = WebSyncService.instance.syncAtivo;
      WebSyncService.instance.syncAtivo = true;

      final sucesso = await WebSyncService.instance.enviarDadosAgora(
        jogadoresOnlineAgora: widget.totalJogadoresOnline,
      );

      WebSyncService.instance.syncAtivo = estadoAnterior;

      _exibirFeedback(
        sucesso
            ? tr('netconfig.feedback_websync_test_ok')
            : tr('netconfig.feedback_websync_test_err'),
        erro: !sucesso,
      );
    } finally {
      if (mounted) setState(() => _testandoWebSync = false);
    }
  }

  Future<void> _gerarArquivoPython() async {
    final sdtdHost = _sdtdHostController.text.trim();
    final sdtdPass = _sdtdPassController.text.trim();
    final wsToken = _wsTokenController.text.trim();

    if (sdtdHost.isEmpty || sdtdPass.isEmpty || wsToken.isEmpty) {
      _exibirFeedback(tr('netconfig.feedback_fill_script'), erro: true);
      return;
    }

    final salvo = await ProxyScriptGeneratorService.gerarArquivoPython(
      sdtdHost: sdtdHost,
      sdtdPort: int.tryParse(_sdtdPortController.text.trim()) ?? 8081,
      sdtdPass: sdtdPass,
      wsHost: _wsHostController.text.trim(),
      wsPort: int.tryParse(_wsPortController.text.trim()) ?? 8082,
      wsToken: wsToken,
      nomeArquivo: _nomeArquivoPyController.text,
    );

    if (salvo) _exibirFeedback(tr('netconfig.feedback_py_saved'));
  }

  Future<void> _gerarArquivoBat() async {
    if (_usarCaminhoManualBat &&
        _caminhoPastaBatController.text.trim().isEmpty) {
      _exibirFeedback(tr('netconfig.feedback_bat_folder_missing'), erro: true);
      return;
    }

    final salvo = await ProxyScriptGeneratorService.gerarArquivoBat(
      nomeArquivoPy: _nomeArquivoPyController.text,
      usarCaminhoManual: _usarCaminhoManualBat,
      caminhoPastaManual: _caminhoPastaBatController.text,
    );

    if (salvo) _exibirFeedback(tr('netconfig.feedback_bat_saved'));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _corFundo,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: _corInputFundo,
              border: Border(
                bottom: BorderSide(color: _corDestaque.withValues(alpha: 0.25)),
              ),
            ),
            child: Row(
              children: [
                NetConfigUiHelpers.buildBotaoAba(
                  ativo: _abaAtual == 0,
                  icone: Icons.settings_ethernet,
                  titulo: tr('netconfig.tab_connection'),
                  onTap: () => setState(() {
                    _abaAtual = 0;
                    _mensagemStatus = "";
                  }),
                ),
                const SizedBox(width: 6),
                NetConfigUiHelpers.buildBotaoAba(
                  ativo: _abaAtual == 1,
                  icone: Icons.build_circle_outlined,
                  titulo: tr('netconfig.tab_generator'),
                  onTap: () => setState(() {
                    _abaAtual = 1;
                    _mensagemStatus = "";
                  }),
                ),
                const SizedBox(width: 6),
                NetConfigUiHelpers.buildBotaoAba(
                  ativo: _abaAtual == 2,
                  icone: Icons.cloud_upload_outlined,
                  titulo: tr('netconfig.tab_websync'),
                  onTap: () => setState(() {
                    _abaAtual = 2;
                    _mensagemStatus = "";
                  }),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: widget.conectado
                        ? Colors.greenAccent.withValues(alpha: 0.15)
                        : Colors.redAccent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: widget.conectado
                          ? Colors.greenAccent
                          : Colors.redAccent,
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    widget.conectado
                        ? tr('netconfig.status_online')
                        : tr('netconfig.status_offline'),
                    style: TextStyle(
                      color: widget.conectado
                          ? Colors.greenAccent
                          : Colors.redAccent,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: _abaAtual == 0
                  ? _buildAbaConexaoPainel()
                  : _abaAtual == 1
                  ? _buildAbaGeradorScripts()
                  : _buildAbaWebSync(),
            ),
          ),
          if (_mensagemStatus.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              color: _erroStatus
                  ? Colors.redAccent.withValues(alpha: 0.2)
                  : Colors.greenAccent.withValues(alpha: 0.15),
              child: Text(
                _mensagemStatus,
                style: TextStyle(
                  color: _erroStatus ? Colors.redAccent : Colors.greenAccent,
                  fontSize: 11,
                  fontFamily: 'CustomFontA',
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAbaConexaoPainel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              tr('netconfig.sec_panel_title'),
              style: const TextStyle(
                color: _corDestaque,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(width: 4),
            NetConfigUiHelpers.buildIconeAjuda(
              context,
              titulo: tr('netconfig.help_panel_title'),
              mensagem: tr('netconfig.help_panel_body'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: NetConfigUiHelpers.buildCampoTexto(
                controller: _ipProxyController,
                label: tr('netconfig.label_proxy_ip'),
                oculto: _ocultarIpProxy,
                onAlternarVisibilidade: () =>
                    setState(() => _ocultarIpProxy = !_ocultarIpProxy),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 1,
              child: NetConfigUiHelpers.buildCampoTexto(
                controller: _portaProxyController,
                label: tr('netconfig.label_ws_port'),
                tecladoNumerico: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        NetConfigUiHelpers.buildCampoTexto(
          controller: _tokenProxyController,
          label: tr('netconfig.label_ws_token'),
          oculto: _ocultarTokenProxy,
          onAlternarVisibilidade: () =>
              setState(() => _ocultarTokenProxy = !_ocultarTokenProxy),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: _corDestaque,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            onPressed: _salvando ? null : _salvarConfiguracaoPainel,
            icon: _salvando
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.save_alt, size: 16),
            label: Text(
              _salvando
                  ? tr('netconfig.btn_connecting')
                  : tr('netconfig.btn_save_connect'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAbaGeradorScripts() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              tr('netconfig.sec_telnet_title'),
              style: const TextStyle(
                color: _corDestaque,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 6),
            NetConfigUiHelpers.buildIconeAjuda(
              context,
              titulo: tr('netconfig.help_telnet_title'),
              mensagem: tr('netconfig.help_telnet_body'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: NetConfigUiHelpers.buildCampoTexto(
                controller: _sdtdHostController,
                label: tr('netconfig.label_sdtd_ip'),
                oculto: _ocultarSdtdHost,
                onAlternarVisibilidade: () =>
                    setState(() => _ocultarSdtdHost = !_ocultarSdtdHost),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 1,
              child: NetConfigUiHelpers.buildCampoTexto(
                controller: _sdtdPortController,
                label: tr('netconfig.label_telnet_port'),
                tecladoNumerico: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        NetConfigUiHelpers.buildCampoTexto(
          controller: _sdtdPassController,
          label: tr('netconfig.label_telnet_pass'),
          oculto: _ocultarSdtdPass,
          onAlternarVisibilidade: () =>
              setState(() => _ocultarSdtdPass = !_ocultarSdtdPass),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Text(
              tr('netconfig.sec_ws_title'),
              style: const TextStyle(
                color: _corDestaque,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 6),
            NetConfigUiHelpers.buildIconeAjuda(
              context,
              titulo: tr('netconfig.help_ws_title'),
              mensagem: tr('netconfig.help_ws_body'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: NetConfigUiHelpers.buildCampoTexto(
                controller: _wsHostController,
                label: tr('netconfig.label_ws_listen'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 1,
              child: NetConfigUiHelpers.buildCampoTexto(
                controller: _wsPortController,
                label: tr('netconfig.label_ws_port'),
                tecladoNumerico: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        NetConfigUiHelpers.buildCampoTexto(
          controller: _wsTokenController,
          label: tr('netconfig.label_create_token'),
          oculto: _ocultarWsToken,
          onAlternarVisibilidade: () =>
              setState(() => _ocultarWsToken = !_ocultarWsToken),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Text(
              tr('netconfig.sec_bat_title'),
              style: const TextStyle(
                color: _corDestaque,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 6),
            NetConfigUiHelpers.buildIconeAjuda(
              context,
              titulo: tr('netconfig.help_bat_title'),
              mensagem: tr('netconfig.help_bat_body'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        NetConfigUiHelpers.buildCampoTexto(
          controller: _nomeArquivoPyController,
          label: tr('netconfig.label_py_filename'),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: () =>
              setState(() => _usarCaminhoManualBat = !_usarCaminhoManualBat),
          borderRadius: BorderRadius.circular(4),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: Checkbox(
                    value: _usarCaminhoManualBat,
                    activeColor: _corDestaque,
                    checkColor: Colors.black,
                    side: BorderSide(
                      color: _corDestaque.withValues(alpha: 0.6),
                    ),
                    onChanged: (valor) =>
                        setState(() => _usarCaminhoManualBat = valor ?? false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _usarCaminhoManualBat
                        ? tr('netconfig.checkbox_manual_folder_on')
                        : tr('netconfig.checkbox_manual_folder_off'),
                    style: TextStyle(
                      color: _usarCaminhoManualBat
                          ? Colors.amberAccent
                          : Colors.white70,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_usarCaminhoManualBat) ...[
          const SizedBox(height: 8),
          NetConfigUiHelpers.buildCampoTexto(
            controller: _caminhoPastaBatController,
            label: tr('netconfig.label_py_folder'),
          ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _corDestaque,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                ),
                onPressed: _gerarArquivoPython,
                icon: const Icon(Icons.code, size: 16),
                label: Text(
                  tr('netconfig.btn_download_py'),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.amberAccent,
                  side: const BorderSide(color: Colors.amberAccent),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                ),
                onPressed: _gerarArquivoBat,
                icon: const Icon(Icons.play_arrow, size: 16),
                label: Text(
                  tr('netconfig.btn_download_bat'),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAbaWebSync() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              tr('netconfig.sec_websync_title'),
              style: const TextStyle(
                color: _corDestaque,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(width: 4),
            NetConfigUiHelpers.buildIconeAjuda(
              context,
              titulo: tr('netconfig.help_websync_title'),
              mensagem: tr('netconfig.help_websync_body'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: _corInputFundo,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: _webSyncAtivo
                  ? const Color(0xFF39FF14).withValues(alpha: 0.5)
                  : Colors.white24,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _webSyncAtivo
                    ? tr('netconfig.websync_active')
                    : tr('netconfig.websync_inactive'),
                style: TextStyle(
                  color: _webSyncAtivo
                      ? const Color(0xFF39FF14)
                      : Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Switch(
                value: _webSyncAtivo,
                activeThumbColor: const Color(0xFF39FF14),
                onChanged: (valor) => setState(() => _webSyncAtivo = valor),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        NetConfigUiHelpers.buildCampoTexto(
          controller: _webSyncUrlController,
          label: tr('netconfig.label_websync_url'),
        ),
        const SizedBox(height: 12),
        NetConfigUiHelpers.buildCampoTexto(
          controller: _webSyncTokenController,
          label: tr('netconfig.label_websync_token'),
          oculto: _ocultarWebSyncToken,
          onAlternarVisibilidade: () =>
              setState(() => _ocultarWebSyncToken = !_ocultarWebSyncToken),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _corDestaque,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                ),
                onPressed: () => _salvarWebSync(testarAgora: false),
                icon: const Icon(Icons.save_alt, size: 16),
                label: Text(
                  tr('netconfig.btn_save_websync'),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF39FF14),
                  side: const BorderSide(color: Color(0xFF39FF14)),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                ),
                onPressed: _testandoWebSync
                    ? null
                    : () => _salvarWebSync(testarAgora: true),
                icon: _testandoWebSync
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF39FF14),
                        ),
                      )
                    : const Icon(Icons.cloud_upload, size: 16),
                label: Text(
                  _testandoWebSync
                      ? tr('netconfig.btn_testing_websync')
                      : tr('netconfig.btn_test_websync'),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
