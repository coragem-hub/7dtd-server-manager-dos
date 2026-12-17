import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import '../models/base_protecao.dart';

class BaseStorageService {
  static final BaseStorageService instance = BaseStorageService._();
  BaseStorageService._();

  final Map<String, BaseProtecao> _cacheBases = {};
  List<BaseProtecao> _basesPveAtivas = [];
  List<BaseProtecao> _basesPvpAtivas = [];
  Timer? _debounceTimer;

  /// Tamanho total da Land Claim (padrão 7DTD: 41 -> raio 20.0)
  int tamanhoClaim = 41;

  /// Raio calculado a partir do tamanho total ((41 - 1) / 2 = 20.0)
  double get raioClaim => (tamanhoClaim - 1) / 2.0;

  File get _arquivoDb => File('sd_dos_bases_db.json');

  List<BaseProtecao> get todasBases => _cacheBases.values.toList();

  /// Lista exclusiva em memória com bases PVE ativas (usada no ciclo 'lp' e no Maps)
  List<BaseProtecao> get basesPveAtivas => List.unmodifiable(_basesPveAtivas);

  /// Lista exclusiva em memória com bases PVP ativas (usada no Maps)
  List<BaseProtecao> get basesPvpAtivas => List.unmodifiable(_basesPvpAtivas);

  /// Retorna todas as bases ativas (PVE + PVP) para renderização no MapsApp
  List<BaseProtecao> get todasBasesAtivas =>
      List.unmodifiable([..._basesPveAtivas, ..._basesPvpAtivas]);

  /// Retorna os retângulos [minX, maxX, minZ, maxZ] das bases PVE ativas
  List<List<double>> get retangulosBasesPve =>
      _basesPveAtivas.map((b) => b.obterRetangulo(raioClaim)).toList();

  void _reconstruirCachesMemoria() {
    _basesPveAtivas = _cacheBases.values
        .where((b) => b.ehZonaPve && b.protegida)
        .toList();
    _basesPvpAtivas = _cacheBases.values
        .where((b) => !b.ehZonaPve && b.protegida)
        .toList();
  }

  /// Lê o arquivo do disco ao iniciar o app (sem precisar rodar 'llp')
  Future<void> carregarDoDisco(List<List<double>> retangulosPve) async {
    try {
      if (await _arquivoDb.exists()) {
        final conteudo = await _arquivoDb.readAsString();
        final Map<String, dynamic> dados = jsonDecode(conteudo);

        tamanhoClaim = (dados['claim_size'] as num?)?.toInt() ?? 41;
        final Map<String, dynamic> basesMap = dados['bases'] ?? {};

        _cacheBases.clear();
        bool houveAlteracaoZona = false;

        basesMap.forEach((id, jsonBase) {
          final base = BaseProtecao.fromJson(jsonBase);
          final pveAtual = verificarSeEhZonaPve(base.x, base.z, retangulosPve);
          if (base.ehZonaPve != pveAtual) {
            _cacheBases[id] = base.copyWith(ehZonaPve: pveAtual);
            houveAlteracaoZona = true;
          } else {
            _cacheBases[id] = base;
          }
        });

        _reconstruirCachesMemoria();

        if (houveAlteracaoZona) {
          _agendarGravacao();
        }
      }
    } catch (e) {
      debugPrint('Erro ao carregar banco de bases: $e');
    }
  }

  /// Verifica se a coordenada (x, z) cai dentro de algum retângulo PVE
  static bool verificarSeEhZonaPve(
    double x,
    double z,
    List<List<double>> retangulosPve,
  ) {
    for (final limites in retangulosPve) {
      if (x >= limites[0] &&
          x <= limites[1] &&
          z >= limites[2] &&
          z <= limites[3]) {
        return true;
      }
    }
    return false;
  }

  /// Permite alterar o tamanho da Land Claim futuramente e atualiza o JSON
  Future<void> alterarTamanhoClaim(int novoTamanho) async {
    if (novoTamanho < 3) return;
    tamanhoClaim = novoTamanho;
    await salvarImediatamente();
  }

  /// Registra uma base nova ou atualiza status/multiplicador preservando `permitidos`
  void registrarOuAtualizar(BaseProtecao novaBase) {
    final existente = _cacheBases[novaBase.id];
    if (existente != null) {
      _cacheBases[novaBase.id] = existente.copyWith(
        proprietarioNome: novaBase.proprietarioNome.isNotEmpty
            ? novaBase.proprietarioNome
            : existente.proprietarioNome,
        protegida: novaBase.protegida,
        multiplicador: novaBase.multiplicador,
        ehZonaPve: novaBase.ehZonaPve,
        ultimaAtualizacao: DateTime.now(),
      );
    } else {
      _cacheBases[novaBase.id] = novaBase;
    }

    _reconstruirCachesMemoria();
    _agendarGravacao();
  }

  void atualizarPermitidos(String baseId, List<String> novosPermitidos) {
    final existente = _cacheBases[baseId];
    if (existente != null) {
      _cacheBases[baseId] = existente.copyWith(
        permitidos: novosPermitidos,
        ultimaAtualizacao: DateTime.now(),
      );
      _reconstruirCachesMemoria();
      _agendarGravacao();
    }
  }

  void _agendarGravacao() {
    if (_debounceTimer != null && _debounceTimer!.isActive) return;

    _debounceTimer = Timer(const Duration(seconds: 30), () async {
      await salvarImediatamente();
    });
  }

  Future<void> salvarImediatamente() async {
    _debounceTimer?.cancel();
    try {
      final payload = {
        'updated_at': DateTime.now().toUtc().toIso8601String(),
        'claim_size': tamanhoClaim,
        'total_bases': _cacheBases.length,
        'total_pve_active': _basesPveAtivas.length,
        'total_pvp_active': _basesPvpAtivas.length,
        'bases': _cacheBases.map((k, v) => MapEntry(k, v.toJson())),
      };
      await _arquivoDb.writeAsString(jsonEncode(payload));
    } catch (e) {
      debugPrint('Erro ao salvar banco de bases: $e');
    }
  }
}
