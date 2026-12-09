import 'package:material_ui/material_ui.dart';
import 'package:sd_dos_dart/models/jogador_status.dart';
import 'package:sd_dos_dart/services/lang_service.dart';

class ZorkutProfileOverlay extends StatefulWidget {
  final double altura;
  final bool ehPerfilBot;
  final String nomeBot;
  final JogadorStatus? jogador;
  final ValueChanged<String> onAlterarNomeBot;
  final VoidCallback onFechar;

  const ZorkutProfileOverlay({
    super.key,
    required this.altura,
    required this.ehPerfilBot,
    required this.nomeBot,
    required this.jogador,
    required this.onAlterarNomeBot,
    required this.onFechar,
  });

  @override
  State<ZorkutProfileOverlay> createState() => _ZorkutProfileOverlayState();
}

class _ZorkutProfileOverlayState extends State<ZorkutProfileOverlay> {
  static const Color _corFundo = Color(0xFF12081F);
  static const Color _corDestaque = Color(0xFFD580FF);
  static const Color _corInputFundo = Color(0xFF1E0E33);

  late TextEditingController _botNameController;
  bool _editandoNomeBot = false;

  @override
  void initState() {
    super.initState();
    _botNameController = TextEditingController(text: widget.nomeBot);
  }

  @override
  void didUpdateWidget(covariant ZorkutProfileOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ehPerfilBot != widget.ehPerfilBot ||
        oldWidget.jogador?.id != widget.jogador?.id) {
      _editandoNomeBot = false;
      _botNameController.text = widget.nomeBot;
    }
  }

  @override
  void dispose() {
    _botNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: widget.altura,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1A0C2E).withValues(alpha: 0.97),
          border: Border(
            bottom: BorderSide(
              color: _corDestaque.withValues(alpha: 0.6),
              width: 1.5,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.7),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              color: _corInputFundo,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        widget.ehPerfilBot ? Icons.smart_toy : Icons.person,
                        color: _corDestaque,
                        size: 13,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        widget.ehPerfilBot
                            ? tr('zorkut.profile_bot_title')
                            : tr('zorkut.profile_player_title'),
                        style: const TextStyle(
                          color: _corDestaque,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                  InkWell(
                    onTap: widget.onFechar,
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: _corDestaque.withValues(alpha: 0.4),
                        ),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.keyboard_arrow_up,
                            color: _corDestaque,
                            size: 14,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            tr('zorkut.btn_collapse'),
                            style: const TextStyle(
                              color: _corDestaque,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: widget.ehPerfilBot
                    ? _construirConteudoPerfilBot()
                    : _construirConteudoPerfilJogador(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirConteudoPerfilBot() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('zorkut.bot_id_label'),
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 9.5,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        if (!_editandoNomeBot)
          Row(
            children: [
              Text(
                widget.nomeBot,
                style: const TextStyle(
                  color: Color(0xFF39FF14),
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'CustomFontA',
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () => setState(() => _editandoNomeBot = true),
                icon: const Icon(Icons.edit, color: _corDestaque, size: 15),
                tooltip: tr('zorkut.tooltip_edit_bot'),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          )
        else
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _botNameController,
                  autofocus: true,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    filled: true,
                    fillColor: _corFundo,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: const BorderSide(color: _corDestaque),
                    ),
                  ),
                  onSubmitted: (val) {
                    widget.onAlterarNomeBot(val);
                    setState(() => _editandoNomeBot = false);
                  },
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: () {
                  widget.onAlterarNomeBot(_botNameController.text);
                  setState(() => _editandoNomeBot = false);
                },
                icon: const Icon(
                  Icons.check,
                  color: Color(0xFF39FF14),
                  size: 18,
                ),
                tooltip: tr('zorkut.tooltip_save_bot'),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        const SizedBox(height: 12),
        Text(
          tr('zorkut.bot_profile_hint'),
          style: const TextStyle(color: Colors.white60, fontSize: 10.5),
        ),
      ],
    );
  }

  Widget _construirConteudoPerfilJogador() {
    final p = widget.jogador;
    if (p == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              p.nome,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: p.zonaAtual == "PVP"
                    ? Colors.red.withValues(alpha: 0.2)
                    : Colors.green.withValues(alpha: 0.2),
                border: Border.all(
                  color: p.zonaAtual == "PVP"
                      ? Colors.redAccent
                      : Colors.greenAccent,
                ),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                tr('zorkut.zone_badge', args: {'zone': p.zonaAtual}),
                style: TextStyle(
                  color: p.zonaAtual == "PVP"
                      ? Colors.redAccent
                      : Colors.greenAccent,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          tr(
            'zorkut.player_profile_stats',
            args: {'id': p.id, 'level': '${p.level}', 'deaths': '${p.deaths}'},
          ),
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
        const SizedBox(height: 4),
        Text(
          tr(
            'zorkut.player_last_pos',
            args: {'x': p.x.toStringAsFixed(0), 'z': p.z.toStringAsFixed(0)},
          ),
          style: const TextStyle(color: Colors.white54, fontSize: 10.5),
        ),
        const Spacer(),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _corFundo,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: _corDestaque.withValues(alpha: 0.2)),
          ),
          child: Text(
            tr('zorkut.player_infractions_placeholder'),
            style: const TextStyle(color: Colors.white38, fontSize: 10),
          ),
        ),
      ],
    );
  }
}
