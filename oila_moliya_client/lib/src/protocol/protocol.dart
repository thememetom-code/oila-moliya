/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member
// ignore_for_file: dead_code, unnecessary_type_check

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:oila_moliya_client/src/protocol/budget/category_spent.dart'
    as _ioxeaz1q;
import 'package:oila_moliya_client/src/protocol/report/report_total.dart'
    as _ixr9ux05;
import 'package:oila_moliya_client/src/protocol/sync/sync_change.dart'
    as _i3nm42wy;
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart'
    as _iacc;
import 'package:serverpod_auth_idp_client/serverpod_auth_idp_client.dart'
    as _iaic;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'budget/category_spent.dart' as _ibuqxau7;
import 'cheque/cheque_seen.dart' as _iwkfezpu;
import 'family/account_access.dart' as _i9qlrgss;
import 'family/family.dart' as _iptkoovr;
import 'family/family_exception.dart' as _i0x6ayrc;
import 'family/family_member.dart' as _ise9ctz2;
import 'family/family_state.dart' as _i6qs6pdr;
import 'report/report_total.dart' as _iqvro5k9;
import 'status/server_status.dart' as _i3ego6bv;
import 'sync/pull_result.dart' as _i2duglvw;
import 'sync/push_result.dart' as _ipo6ddpn;
import 'sync/sync_change.dart' as _ieydannz;
import 'sync/sync_record.dart' as _iaziycyd;
import 'telegram/telegram_alert.dart' as _iecz2w2c;
import 'telegram/telegram_link.dart' as _ih5bcmj4;
import 'telegram/telegram_link_code.dart' as _ixogse6f;
import 'telegram/telegram_pending.dart' as _i12b46h1;
import 'telegram/telegram_state.dart' as _iyripcwj;
import 'telegram/telegram_word.dart' as _ib3xtwzo;
export 'budget/category_spent.dart';
export 'cheque/cheque_seen.dart';
export 'family/account_access.dart';
export 'family/family.dart';
export 'family/family_exception.dart';
export 'family/family_member.dart';
export 'family/family_state.dart';
export 'report/report_total.dart';
export 'status/server_status.dart';
export 'sync/pull_result.dart';
export 'sync/push_result.dart';
export 'sync/sync_change.dart';
export 'sync/sync_record.dart';
export 'telegram/telegram_alert.dart';
export 'telegram/telegram_link.dart';
export 'telegram/telegram_link_code.dart';
export 'telegram/telegram_pending.dart';
export 'telegram/telegram_state.dart';
export 'telegram/telegram_word.dart';
export 'client.dart';

class Protocol extends _isc.SerializationManager
    implements _isc.ProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._().._registerHostProtocols();

  @override
  _isc.ProtocolDeserialization get deserializationMetadata =>
      _isc.ProtocolDeserialization.cached(
        this,
        types: const [
          _isc.getType<_ibuqxau7.CategorySpent>,
          _isc.getType<_iwkfezpu.ChequeSeen>,
          _isc.getType<_i9qlrgss.AccountAccess>,
          _isc.getType<_iptkoovr.Family>,
          _isc.getType<_i0x6ayrc.FamilyException>,
          _isc.getType<_ise9ctz2.FamilyMember>,
          _isc.getType<_i6qs6pdr.FamilyState>,
          _isc.getType<_iqvro5k9.ReportTotal>,
          _isc.getType<_i3ego6bv.ServerStatus>,
          _isc.getType<_i2duglvw.PullResult>,
          _isc.getType<_ipo6ddpn.PushResult>,
          _isc.getType<_ieydannz.SyncChange>,
          _isc.getType<_iaziycyd.SyncRecord>,
          _isc.getType<_iecz2w2c.TelegramAlert>,
          _isc.getType<_ih5bcmj4.TelegramLink>,
          _isc.getType<_ixogse6f.TelegramLinkCode>,
          _isc.getType<_i12b46h1.TelegramPending>,
          _isc.getType<_iyripcwj.TelegramState>,
          _isc.getType<_ib3xtwzo.TelegramWord>,
          _isc.getType<_ibuqxau7.CategorySpent?>,
          _isc.getType<_iwkfezpu.ChequeSeen?>,
          _isc.getType<_i9qlrgss.AccountAccess?>,
          _isc.getType<_iptkoovr.Family?>,
          _isc.getType<_i0x6ayrc.FamilyException?>,
          _isc.getType<_ise9ctz2.FamilyMember?>,
          _isc.getType<_i6qs6pdr.FamilyState?>,
          _isc.getType<_iqvro5k9.ReportTotal?>,
          _isc.getType<_i3ego6bv.ServerStatus?>,
          _isc.getType<_i2duglvw.PullResult?>,
          _isc.getType<_ipo6ddpn.PushResult?>,
          _isc.getType<_ieydannz.SyncChange?>,
          _isc.getType<_iaziycyd.SyncRecord?>,
          _isc.getType<_iecz2w2c.TelegramAlert?>,
          _isc.getType<_ih5bcmj4.TelegramLink?>,
          _isc.getType<_ixogse6f.TelegramLinkCode?>,
          _isc.getType<_i12b46h1.TelegramPending?>,
          _isc.getType<_iyripcwj.TelegramState?>,
          _isc.getType<_ib3xtwzo.TelegramWord?>,
          _isc.getType<List<_ise9ctz2.FamilyMember>>,
          _isc.getType<List<_i9qlrgss.AccountAccess>>,
          _isc.getType<List<_ieydannz.SyncChange>>,
          _isc.getType<List<String>>,
          _isc.getType<List<_ioxeaz1q.CategorySpent>>,
          _isc.getType<List<_ixr9ux05.ReportTotal>>,
          _isc.getType<List<int>>,
          _isc.getType<List<_i3nm42wy.SyncChange>>,
        ],
        modules: const [
          _iaic.Protocol.new,
          _iacc.Protocol.new,
        ],
        classNames: const [
          'CategorySpent',
          'ChequeSeen',
          'AccountAccess',
          'Family',
          'FamilyException',
          'FamilyMember',
          'FamilyState',
          'ReportTotal',
          'ServerStatus',
          'PullResult',
          'PushResult',
          'SyncChange',
          'SyncRecord',
          'TelegramAlert',
          'TelegramLink',
          'TelegramLinkCode',
          'TelegramPending',
          'TelegramState',
          'TelegramWord',
        ],
      );

  static String? getClassNameFromObjectJson(dynamic data) =>
      _isc.ProtocolDeserialization.readClassName(data);

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _isc.ProtocolDeserialization.readClassName(data);
    final dataClassName = rawDataClassName;
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _isc.DeserializationClassNameNotFoundException catch (_) {
        // If the className is not recognized (e.g., older client receiving
        // data with a new subtype), fall back to deserializing without the
        // className, using the expected type T.
      }
    }

    if (t == _ibuqxau7.CategorySpent) {
      return _ibuqxau7.CategorySpent.fromJson(data) as T;
    }
    if (t == _iwkfezpu.ChequeSeen) {
      return _iwkfezpu.ChequeSeen.fromJson(data) as T;
    }
    if (t == _i9qlrgss.AccountAccess) {
      return _i9qlrgss.AccountAccess.fromJson(data) as T;
    }
    if (t == _iptkoovr.Family) {
      return _iptkoovr.Family.fromJson(data) as T;
    }
    if (t == _i0x6ayrc.FamilyException) {
      return _i0x6ayrc.FamilyException.fromJson(data) as T;
    }
    if (t == _ise9ctz2.FamilyMember) {
      return _ise9ctz2.FamilyMember.fromJson(data) as T;
    }
    if (t == _i6qs6pdr.FamilyState) {
      return _i6qs6pdr.FamilyState.fromJson(data) as T;
    }
    if (t == _iqvro5k9.ReportTotal) {
      return _iqvro5k9.ReportTotal.fromJson(data) as T;
    }
    if (t == _i3ego6bv.ServerStatus) {
      return _i3ego6bv.ServerStatus.fromJson(data) as T;
    }
    if (t == _i2duglvw.PullResult) {
      return _i2duglvw.PullResult.fromJson(data) as T;
    }
    if (t == _ipo6ddpn.PushResult) {
      return _ipo6ddpn.PushResult.fromJson(data) as T;
    }
    if (t == _ieydannz.SyncChange) {
      return _ieydannz.SyncChange.fromJson(data) as T;
    }
    if (t == _iaziycyd.SyncRecord) {
      return _iaziycyd.SyncRecord.fromJson(data) as T;
    }
    if (t == _iecz2w2c.TelegramAlert) {
      return _iecz2w2c.TelegramAlert.fromJson(data) as T;
    }
    if (t == _ih5bcmj4.TelegramLink) {
      return _ih5bcmj4.TelegramLink.fromJson(data) as T;
    }
    if (t == _ixogse6f.TelegramLinkCode) {
      return _ixogse6f.TelegramLinkCode.fromJson(data) as T;
    }
    if (t == _i12b46h1.TelegramPending) {
      return _i12b46h1.TelegramPending.fromJson(data) as T;
    }
    if (t == _iyripcwj.TelegramState) {
      return _iyripcwj.TelegramState.fromJson(data) as T;
    }
    if (t == _ib3xtwzo.TelegramWord) {
      return _ib3xtwzo.TelegramWord.fromJson(data) as T;
    }
    if (t == _isc.getType<_ibuqxau7.CategorySpent?>()) {
      return (data != null ? _ibuqxau7.CategorySpent.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iwkfezpu.ChequeSeen?>()) {
      return (data != null ? _iwkfezpu.ChequeSeen.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i9qlrgss.AccountAccess?>()) {
      return (data != null ? _i9qlrgss.AccountAccess.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iptkoovr.Family?>()) {
      return (data != null ? _iptkoovr.Family.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i0x6ayrc.FamilyException?>()) {
      return (data != null ? _i0x6ayrc.FamilyException.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ise9ctz2.FamilyMember?>()) {
      return (data != null ? _ise9ctz2.FamilyMember.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i6qs6pdr.FamilyState?>()) {
      return (data != null ? _i6qs6pdr.FamilyState.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iqvro5k9.ReportTotal?>()) {
      return (data != null ? _iqvro5k9.ReportTotal.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i3ego6bv.ServerStatus?>()) {
      return (data != null ? _i3ego6bv.ServerStatus.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i2duglvw.PullResult?>()) {
      return (data != null ? _i2duglvw.PullResult.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ipo6ddpn.PushResult?>()) {
      return (data != null ? _ipo6ddpn.PushResult.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ieydannz.SyncChange?>()) {
      return (data != null ? _ieydannz.SyncChange.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iaziycyd.SyncRecord?>()) {
      return (data != null ? _iaziycyd.SyncRecord.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iecz2w2c.TelegramAlert?>()) {
      return (data != null ? _iecz2w2c.TelegramAlert.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ih5bcmj4.TelegramLink?>()) {
      return (data != null ? _ih5bcmj4.TelegramLink.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ixogse6f.TelegramLinkCode?>()) {
      return (data != null ? _ixogse6f.TelegramLinkCode.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i12b46h1.TelegramPending?>()) {
      return (data != null ? _i12b46h1.TelegramPending.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iyripcwj.TelegramState?>()) {
      return (data != null ? _iyripcwj.TelegramState.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ib3xtwzo.TelegramWord?>()) {
      return (data != null ? _ib3xtwzo.TelegramWord.fromJson(data) : null) as T;
    }
    if (t == List<_ise9ctz2.FamilyMember>) {
      return (data as List)
              .map((e) => deserialize<_ise9ctz2.FamilyMember>(e))
              .toList()
          as T;
    }
    if (t == List<_i9qlrgss.AccountAccess>) {
      return (data as List)
              .map((e) => deserialize<_i9qlrgss.AccountAccess>(e))
              .toList()
          as T;
    }
    if (t == List<_ieydannz.SyncChange>) {
      return (data as List)
              .map((e) => deserialize<_ieydannz.SyncChange>(e))
              .toList()
          as T;
    }
    if (t == List<String>) {
      return (data as List).map((e) => deserialize<String>(e)).toList() as T;
    }
    if (t == List<_ioxeaz1q.CategorySpent>) {
      return (data as List)
              .map((e) => deserialize<_ioxeaz1q.CategorySpent>(e))
              .toList()
          as T;
    }
    if (t == List<_ixr9ux05.ReportTotal>) {
      return (data as List)
              .map((e) => deserialize<_ixr9ux05.ReportTotal>(e))
              .toList()
          as T;
    }
    if (t == List<int>) {
      return (data as List).map((e) => deserialize<int>(e)).toList() as T;
    }
    if (t == List<_i3nm42wy.SyncChange>) {
      return (data as List)
              .map((e) => deserialize<_i3nm42wy.SyncChange>(e))
              .toList()
          as T;
    }
    final modules = deserializationMetadata.modulesForDeserialization(
      t,
      className: rawDataClassName,
    );
    for (final module in modules) {
      try {
        return module.deserialize<T>(data, t);
      } on _isc.DeserializationTypeNotFoundException catch (_) {}
    }

    return super.deserialize<T>(data, t);
  }

  static String? getClassNameForType(Type type) {
    return switch (type) {
      _ibuqxau7.CategorySpent => 'CategorySpent',
      _iwkfezpu.ChequeSeen => 'ChequeSeen',
      _i9qlrgss.AccountAccess => 'AccountAccess',
      _iptkoovr.Family => 'Family',
      _i0x6ayrc.FamilyException => 'FamilyException',
      _ise9ctz2.FamilyMember => 'FamilyMember',
      _i6qs6pdr.FamilyState => 'FamilyState',
      _iqvro5k9.ReportTotal => 'ReportTotal',
      _i3ego6bv.ServerStatus => 'ServerStatus',
      _i2duglvw.PullResult => 'PullResult',
      _ipo6ddpn.PushResult => 'PushResult',
      _ieydannz.SyncChange => 'SyncChange',
      _iaziycyd.SyncRecord => 'SyncRecord',
      _iecz2w2c.TelegramAlert => 'TelegramAlert',
      _ih5bcmj4.TelegramLink => 'TelegramLink',
      _ixogse6f.TelegramLinkCode => 'TelegramLinkCode',
      _i12b46h1.TelegramPending => 'TelegramPending',
      _iyripcwj.TelegramState => 'TelegramState',
      _ib3xtwzo.TelegramWord => 'TelegramWord',
      _ => null,
    };
  }

  @override
  String? getClassNameForObject(Object? data) {
    String? className = super.getClassNameForObject(data);
    if (className != null) return className;

    if (data is Map<String, dynamic> && data['__className__'] is String) {
      return (data['__className__'] as String).replaceFirst('oila_moliya.', '');
    }

    switch (data) {
      case _ibuqxau7.CategorySpent():
        return 'CategorySpent';
      case _iwkfezpu.ChequeSeen():
        return 'ChequeSeen';
      case _i9qlrgss.AccountAccess():
        return 'AccountAccess';
      case _iptkoovr.Family():
        return 'Family';
      case _i0x6ayrc.FamilyException():
        return 'FamilyException';
      case _ise9ctz2.FamilyMember():
        return 'FamilyMember';
      case _i6qs6pdr.FamilyState():
        return 'FamilyState';
      case _iqvro5k9.ReportTotal():
        return 'ReportTotal';
      case _i3ego6bv.ServerStatus():
        return 'ServerStatus';
      case _i2duglvw.PullResult():
        return 'PullResult';
      case _ipo6ddpn.PushResult():
        return 'PushResult';
      case _ieydannz.SyncChange():
        return 'SyncChange';
      case _iaziycyd.SyncRecord():
        return 'SyncRecord';
      case _iecz2w2c.TelegramAlert():
        return 'TelegramAlert';
      case _ih5bcmj4.TelegramLink():
        return 'TelegramLink';
      case _ixogse6f.TelegramLinkCode():
        return 'TelegramLinkCode';
      case _i12b46h1.TelegramPending():
        return 'TelegramPending';
      case _iyripcwj.TelegramState():
        return 'TelegramState';
      case _ib3xtwzo.TelegramWord():
        return 'TelegramWord';
    }
    className = _iaic.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_idp.$className';
    }
    className = _iacc.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_core.$className';
    }
    return null;
  }

  @override
  dynamic deserializeByClassName(Map<String, dynamic> data) {
    var dataClassName = data['className'];
    if (dataClassName is! String) {
      return super.deserializeByClassName(data);
    }
    if (dataClassName == 'CategorySpent') {
      return deserialize<_ibuqxau7.CategorySpent>(data['data']);
    }
    if (dataClassName == 'ChequeSeen') {
      return deserialize<_iwkfezpu.ChequeSeen>(data['data']);
    }
    if (dataClassName == 'AccountAccess') {
      return deserialize<_i9qlrgss.AccountAccess>(data['data']);
    }
    if (dataClassName == 'Family') {
      return deserialize<_iptkoovr.Family>(data['data']);
    }
    if (dataClassName == 'FamilyException') {
      return deserialize<_i0x6ayrc.FamilyException>(data['data']);
    }
    if (dataClassName == 'FamilyMember') {
      return deserialize<_ise9ctz2.FamilyMember>(data['data']);
    }
    if (dataClassName == 'FamilyState') {
      return deserialize<_i6qs6pdr.FamilyState>(data['data']);
    }
    if (dataClassName == 'ReportTotal') {
      return deserialize<_iqvro5k9.ReportTotal>(data['data']);
    }
    if (dataClassName == 'ServerStatus') {
      return deserialize<_i3ego6bv.ServerStatus>(data['data']);
    }
    if (dataClassName == 'PullResult') {
      return deserialize<_i2duglvw.PullResult>(data['data']);
    }
    if (dataClassName == 'PushResult') {
      return deserialize<_ipo6ddpn.PushResult>(data['data']);
    }
    if (dataClassName == 'SyncChange') {
      return deserialize<_ieydannz.SyncChange>(data['data']);
    }
    if (dataClassName == 'SyncRecord') {
      return deserialize<_iaziycyd.SyncRecord>(data['data']);
    }
    if (dataClassName == 'TelegramAlert') {
      return deserialize<_iecz2w2c.TelegramAlert>(data['data']);
    }
    if (dataClassName == 'TelegramLink') {
      return deserialize<_ih5bcmj4.TelegramLink>(data['data']);
    }
    if (dataClassName == 'TelegramLinkCode') {
      return deserialize<_ixogse6f.TelegramLinkCode>(data['data']);
    }
    if (dataClassName == 'TelegramPending') {
      return deserialize<_i12b46h1.TelegramPending>(data['data']);
    }
    if (dataClassName == 'TelegramState') {
      return deserialize<_iyripcwj.TelegramState>(data['data']);
    }
    if (dataClassName == 'TelegramWord') {
      return deserialize<_ib3xtwzo.TelegramWord>(data['data']);
    }
    if (dataClassName.startsWith('serverpod_auth_idp.')) {
      return _iaic.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(19),
      });
    }
    if (dataClassName.startsWith('serverpod_auth_core.')) {
      return _iacc.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(20),
      });
    }
    return super.deserializeByClassName(data);
  }

  void _registerHostProtocols() {
    _iaic.Protocol().registerHostProtocol('oila_moliya', this);
    _iacc.Protocol().registerHostProtocol('oila_moliya', this);
  }

  @override
  String getModuleName() => 'oila_moliya';

  /// Maps any `Record`s known to this [Protocol] to their JSON representation
  ///
  /// Throws in case the record type is not known.
  ///
  /// This method will return `null` (only) for `null` inputs.
  Map<String, dynamic>? mapRecordToJson(Record? record) {
    if (record == null) {
      return null;
    }
    try {
      return _iaic.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _iacc.Protocol().mapRecordToJson(record);
    } catch (_) {}
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
