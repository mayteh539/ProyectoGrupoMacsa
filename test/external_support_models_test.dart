import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/features/external_support/domain/entities/external_support_models.dart';

ExternalEscalation _escalacion({
  String inicio = '2026-12-18T09:00:00.000',
  String? retorno,
}) {
  return ExternalEscalation(
    id: 'esc_1',
    idTicket: 42,
    folioTicket: 'TCK-0042',
    idProveedorSistema: 'prov_1',
    nombreSistema: 'ERP',
    proveedor: 'Proveedor Delta',
    folioExterno: 'CASE-778',
    estado: retorno == null
        ? ExternalEscalationStatus.escalado
        : ExternalEscalationStatus.cerrado,
    fechaEscalacionIso: inicio,
    fechaRetornoIso: retorno,
    notas: [
      EscalationNote(
        id: 'nota_1',
        texto: 'Caso enviado al proveedor',
        fechaHoraIso: inicio,
        autor: 'Técnico',
      ),
    ],
    fechaCreacionIso: inicio,
    fechaActualizacionIso: inicio,
  );
}

void main() {
  group('Soporte externo · modelos', () {
    test('acepta estados por nombre interno y por etiqueta visible', () {
      expect(
        ExternalEscalationStatus.fromName('enRevisionExterna'),
        ExternalEscalationStatus.enRevisionExterna,
      );
      expect(
        ExternalEscalationStatus.fromName('Respondido'),
        ExternalEscalationStatus.respondido,
      );
      expect(
        ExternalEscalationStatus.fromName('Cerrado'),
        ExternalEscalationStatus.cerrado,
      );
      expect(
        ExternalEscalationStatus.fromName('desconocido'),
        ExternalEscalationStatus.escalado,
      );
    });

    test('el tiempo externo usa horas de Honduras sin desplazar la fecha', () {
      final escalacion = _escalacion(retorno: '2026-12-18T11:30:00.000');
      expect(escalacion.minutosExternos, 150);
      expect(
        escalacion.copyWith(fechaEscalacionIso: '2026-12-18T11:45:00.000')
            .minutosExternos,
        0,
      );
      expect(_escalacion().minutosExternos, isNull);
    });

    test('el almacén local conserva proveedores, notas y bitácora', () {
      final store = ExternalSupportStoreData(
        providers: [
          ExternalProviderSystem(
            id: 'prov_1',
            nombreSistema: 'ERP',
            proveedor: 'Proveedor Delta',
            contacto: 'Ana',
            telefono: '504 9999 0000',
            correo: 'soporte@delta.example',
            horarioUtc6: 'Lun-Vie 8:00 a. m. - 5:00 p. m.',
            fechaRegistro: '2026-12-18T09:00:00.000',
          ),
        ],
        escalations: [_escalacion(retorno: '2026-12-18T11:30:00.000')],
      );

      final restaurado = ExternalSupportStoreData.decode(store.encode());
      expect(restaurado.providers.single.proveedor, 'Proveedor Delta');
      expect(restaurado.escalations.single.notas.single.autor, 'Técnico');
      expect(restaurado.escalations.single.minutosExternos, 150);

      final audit = ExternalSupportAuditEntry(
        id: 'aud_1',
        accion: 'CERRAR',
        entidad: 'ESCALACION',
        detalle: 'Se cerró TCK-0042',
        motivo: 'Proveedor respondió',
        actor: 'Técnico',
        fechaIso: '2026-12-18T11:30:00.000',
      );
      final auditRestaurado = ExternalSupportAuditEntry.fromJson(audit.toJson());
      expect(auditRestaurado.motivo, 'Proveedor respondió');
      expect(auditRestaurado.fechaIso.endsWith('Z'), isFalse);
    });

    test('el estado de baja del proveedor sobrevive al JSON local', () {
      final proveedor = ExternalProviderSystem(
        id: 'prov_1',
        nombreSistema: 'CRM',
        proveedor: 'Proveedor Épsilon',
        fechaRegistro: '2026-12-18T09:00:00.000',
        estado: ExternalProviderStatus.inactivo,
        fechaBajaIso: '2026-12-20T10:15:00.000',
        motivoBaja: 'Cambio de contrato',
      );

      final restaurado = ExternalProviderSystem.fromJson(proveedor.toJson());
      expect(restaurado.estado, ExternalProviderStatus.inactivo);
      expect(restaurado.activo, isFalse);
      expect(restaurado.fechaBajaIso, '2026-12-20T10:15:00.000');
      expect(restaurado.motivoBaja, 'Cambio de contrato');
      expect(
        proveedor.copyWith(clearFechaBaja: true).fechaBajaIso,
        isNull,
      );
    });

    test('decodifica el contrato de la API con claves en español', () {
      final proveedor = ExternalProviderSystem(
        id: 'prov_1',
        nombreSistema: 'ERP',
        proveedor: 'Proveedor Delta',
        fechaRegistro: '2026-12-18T09:00:00.000',
        estado: ExternalProviderStatus.inactivo,
        motivoBaja: 'Sin soporte',
      );
      final remoto = ExternalSupportStoreData.fromApiPayload({
        'data': {
          'proveedores': [proveedor.toJson()],
          'escalaciones': [_escalacion(retorno: '2026-12-18T11:30:00.000').toJson()],
        },
      });

      expect(remoto.providers.single.estado, ExternalProviderStatus.inactivo);
      expect(remoto.providers.single.motivoBaja, 'Sin soporte');
      expect(remoto.escalations.single.minutosExternos, 150);

      final auditoria = ExternalSupportAuditEntry(
        id: 'aud_1',
        accion: 'BAJA',
        entidad: 'PROVEEDOR',
        detalle: 'Se dio de baja CRM',
        motivo: 'Sin soporte',
        actor: 'Técnico',
        fechaIso: '2026-12-20T10:15:00.000',
      );
      final entradas = ExternalSupportAuditEntry.decodeList({
        'data': [auditoria.toJson()],
      });
      expect(entradas.single.accion, 'BAJA');
      expect(entradas.single.motivo, 'Sin soporte');
    });
  });
}
