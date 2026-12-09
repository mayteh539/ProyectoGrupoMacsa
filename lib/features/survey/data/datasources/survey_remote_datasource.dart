import '../../../../core/models/upload_file.dart';
import '../../../../core/network/api_client.dart';
import '../models/encuesta_model.dart';

class SurveyRemoteDataSource {
  SurveyRemoteDataSource(this._client);

  final ApiClient _client;

  Future<EncuestaModel?> getByTicket(int idTicket) async {
    try {
      final response = await _client.get('/encuestas/$idTicket');
      final data = Map<String, dynamic>.from(response as Map);
      return EncuestaModel.fromJson(
        Map<String, dynamic>.from(data['survey'] as Map),
      );
    } catch (_) {
      return null;
    }
  }

  Future<EncuestaModel> submit({
    required int idTicket,
    required bool solucionoProblema,
    required int nivelSatisfaccion,
    String? comentarios,
    String? categoria,
    UploadFile? imagen,
  }) async {
    final response = await _client.upload(
      '/encuestas/$idTicket',
      fields: {
        'soluciono_problema': solucionoProblema.toString(),
        'nivel_satisfaccion': nivelSatisfaccion.toString(),
        if (comentarios != null && comentarios.trim().isNotEmpty)
          'comentarios': comentarios.trim(),
        if (categoria != null && categoria.trim().isNotEmpty)
          'categoria': categoria.trim(),
      },
      image: imagen,
    );
    final data = Map<String, dynamic>.from(response as Map);
    return EncuestaModel.fromJson(
      Map<String, dynamic>.from(data['survey'] as Map),
    );
  }
}
