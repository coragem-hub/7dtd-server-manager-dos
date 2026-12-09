import 'package:material_ui/material_ui.dart';
import 'package:sd_dos_dart/services/lang_service.dart';

class TaskbarWidget extends StatelessWidget {
  final Map<String, bool> appsAbertos;
  final bool scriptConectado;
  final bool proxyConectado;
  final ValueChanged<String> onAlternarApp;
  final VoidCallback onIdiomaAlterado;

  const TaskbarWidget({
    super.key,
    required this.appsAbertos,
    required this.scriptConectado,
    required this.proxyConectado,
    required this.onAlternarApp,
    required this.onIdiomaAlterado,
  });

  Widget _buildBotaoBarraTarefas({
    required String id,
    required String tooltip,
    required IconData icone,
    required Color cor,
  }) {
    final aberto = appsAbertos[id] == true;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: () => onAlternarApp(id),
        borderRadius: BorderRadius.circular(4),
        child: Container(
          width: 38,
          height: 36,
          decoration: BoxDecoration(
            color: aberto ? cor.withValues(alpha: 0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: aberto ? cor : Colors.white24,
              width: aberto ? 1.2 : 0.8,
            ),
          ),
          child: Icon(icone, color: cor, size: 18),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.85),
        border: Border(
          top: BorderSide(
            color: const Color(0xFF39FF14).withValues(alpha: 0.3),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: 10),
          _buildBotaoBarraTarefas(
            id: 'cmd',
            tooltip: 'Prompt (CMD)',
            icone: Icons.terminal_outlined,
            cor: Colors.grey,
          ),
          const SizedBox(width: 10),
          _buildBotaoBarraTarefas(
            id: 'monitor',
            tooltip: 'Monitor',
            icone: Icons.monitor,
            cor: const Color(0xFF39FF14),
          ),
          const SizedBox(width: 10),
          _buildBotaoBarraTarefas(
            id: 'logsplit',
            tooltip: 'Log Splitter',
            icone: Icons.filter_alt_outlined,
            cor: Colors.amberAccent,
          ),
          const SizedBox(width: 10),
          _buildBotaoBarraTarefas(
            id: 'zorkut',
            tooltip: 'Zorkut Chat',
            icone: Icons.chat_bubble_outline,
            cor: const Color(0xFFD580FF),
          ),
          const SizedBox(width: 10),
          _buildBotaoBarraTarefas(
            id: 'maps',
            tooltip: 'Maps',
            icone: Icons.map_outlined,
            cor: const Color(0xFF00FFCC),
          ),
          const SizedBox(width: 10),
          _buildBotaoBarraTarefas(
            id: 'netconfig',
            tooltip: 'NetConfig',
            icone: Icons.settings_ethernet,
            cor: const Color(0xFF38BDF8),
          ),
          const Spacer(),

          // ÁREA DE STATUS DO SISTEMA (Canto Direito do Rodapé)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Seletor de Idioma estilo Bandeja do Windows
              PopupMenuButton<String>(
                tooltip: tr('tray_and_logs.tooltip_language'),
                color: const Color(0xFF141414),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                  side: BorderSide(
                    color: const Color(0xFF39FF14).withValues(alpha: 0.4),
                  ),
                ),
                offset: const Offset(0, -95),
                onSelected: (novoCodigo) async {
                  await LangService.instance.mudarIdioma(novoCodigo);
                  onIdiomaAlterado();
                },
                itemBuilder: (context) {
                  return LangService.idiomasDisponiveis.entries.map((entry) {
                    final selecionado =
                        entry.key == LangService.instance.idiomaAtual;
                    return PopupMenuItem<String>(
                      value: entry.key,
                      height: 34,
                      child: Row(
                        children: [
                          Icon(
                            selecionado
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            size: 14,
                            color: selecionado
                                ? const Color(0xFF39FF14)
                                : Colors.white54,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            entry.value,
                            style: TextStyle(
                              color: selecionado
                                  ? const Color(0xFF39FF14)
                                  : Colors.white,
                              fontSize: 12,
                              fontFamily: 'CustomFontA',
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        LangService.instance.siglaTopo,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          height: 1.1,
                          fontFamily: 'CustomFontA',
                        ),
                      ),
                      Text(
                        LangService.instance.siglaBase,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 10,
                          height: 1.1,
                          fontFamily: 'CustomFontA',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Ícone Status do Script / Telnet 7D2D
              Tooltip(
                message: scriptConectado
                    ? tr('tray_and_logs.tooltip_script_on')
                    : tr('tray_and_logs.tooltip_script_off'),
                child: Icon(
                  Icons.article_outlined,
                  size: 16,
                  color: scriptConectado
                      ? const Color(0xFF39FF14)
                      : Colors.amberAccent,
                ),
              ),
              const SizedBox(width: 14),

              // Ícone Status do Proxy (WebSocket)
              Tooltip(
                message: proxyConectado
                    ? tr('tray_and_logs.tooltip_proxy_on')
                    : tr('tray_and_logs.tooltip_proxy_off'),
                child: Icon(
                  Icons.account_tree_outlined,
                  size: 16,
                  color: proxyConectado
                      ? const Color(0xFF39FF14)
                      : Colors.redAccent,
                ),
              ),
              const SizedBox(width: 10),

              // Relógio Isolado
              StreamBuilder(
                stream: Stream.periodic(const Duration(seconds: 15)),
                builder: (context, _) {
                  final agora = DateTime.now();
                  final hora =
                      "${agora.hour.toString().padLeft(2, '0')}:${agora.minute.toString().padLeft(2, '0')}";
                  final data =
                      "${agora.day.toString().padLeft(2, '0')}/${agora.month.toString().padLeft(2, '0')}/${agora.year}";
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        hora,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'CustomFontA',
                        ),
                      ),
                      Text(
                        data,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 9,
                          fontFamily: 'CustomFontA',
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(width: 12),
            ],
          ),
        ],
      ),
    );
  }
}
