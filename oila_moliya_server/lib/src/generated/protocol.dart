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
import 'package:oila_moliya_server/src/generated/budget/category_spent.dart'
    as _iypq6fl2;
import 'package:oila_moliya_server/src/generated/report/report_total.dart'
    as _inlrt0uh;
import 'package:oila_moliya_server/src/generated/sync/sync_change.dart'
    as _ivc8oj7k;
import 'package:serverpod/protocol.dart' as _isp;
import 'package:serverpod/serverpod.dart' as _is;
import 'package:serverpod_auth_core_server/serverpod_auth_core_server.dart'
    as _iacs;
import 'package:serverpod_auth_idp_server/serverpod_auth_idp_server.dart'
    as _iais;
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

class Protocol extends _is.DatabaseSerializationManager
    implements _is.DatabaseProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._().._registerHostProtocols();

  @override
  _is.ProtocolDeserialization get deserializationMetadata =>
      _is.ProtocolDeserialization.cached(
        this,
        types: const [
          _is.getType<_ibuqxau7.CategorySpent>,
          _is.getType<_iwkfezpu.ChequeSeen>,
          _is.getType<_i9qlrgss.AccountAccess>,
          _is.getType<_iptkoovr.Family>,
          _is.getType<_i0x6ayrc.FamilyException>,
          _is.getType<_ise9ctz2.FamilyMember>,
          _is.getType<_i6qs6pdr.FamilyState>,
          _is.getType<_iqvro5k9.ReportTotal>,
          _is.getType<_i3ego6bv.ServerStatus>,
          _is.getType<_i2duglvw.PullResult>,
          _is.getType<_ipo6ddpn.PushResult>,
          _is.getType<_ieydannz.SyncChange>,
          _is.getType<_iaziycyd.SyncRecord>,
          _is.getType<_iecz2w2c.TelegramAlert>,
          _is.getType<_ih5bcmj4.TelegramLink>,
          _is.getType<_ixogse6f.TelegramLinkCode>,
          _is.getType<_i12b46h1.TelegramPending>,
          _is.getType<_iyripcwj.TelegramState>,
          _is.getType<_ib3xtwzo.TelegramWord>,
          _is.getType<_ibuqxau7.CategorySpent?>,
          _is.getType<_iwkfezpu.ChequeSeen?>,
          _is.getType<_i9qlrgss.AccountAccess?>,
          _is.getType<_iptkoovr.Family?>,
          _is.getType<_i0x6ayrc.FamilyException?>,
          _is.getType<_ise9ctz2.FamilyMember?>,
          _is.getType<_i6qs6pdr.FamilyState?>,
          _is.getType<_iqvro5k9.ReportTotal?>,
          _is.getType<_i3ego6bv.ServerStatus?>,
          _is.getType<_i2duglvw.PullResult?>,
          _is.getType<_ipo6ddpn.PushResult?>,
          _is.getType<_ieydannz.SyncChange?>,
          _is.getType<_iaziycyd.SyncRecord?>,
          _is.getType<_iecz2w2c.TelegramAlert?>,
          _is.getType<_ih5bcmj4.TelegramLink?>,
          _is.getType<_ixogse6f.TelegramLinkCode?>,
          _is.getType<_i12b46h1.TelegramPending?>,
          _is.getType<_iyripcwj.TelegramState?>,
          _is.getType<_ib3xtwzo.TelegramWord?>,
          _is.getType<List<_ise9ctz2.FamilyMember>>,
          _is.getType<List<_i9qlrgss.AccountAccess>>,
          _is.getType<List<_ieydannz.SyncChange>>,
          _is.getType<List<String>>,
          _is.getType<List<_iypq6fl2.CategorySpent>>,
          _is.getType<List<_inlrt0uh.ReportTotal>>,
          _is.getType<List<int>>,
          _is.getType<List<_ivc8oj7k.SyncChange>>,
        ],
        modules: const [
          _iais.Protocol.new,
          _iacs.Protocol.new,
          _isp.Protocol.new,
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

  static List<_isp.TableDefinition> get targetTableDefinitions => [
    ..._ownTableDefinitions,
    ..._iais.Protocol().getOwnTableDefinitions(),
    ..._iacs.Protocol().getOwnTableDefinitions(),
    ..._isp.Protocol.targetTableDefinitions,
  ];

  static List<_isp.TableDefinition> get _ownTableDefinitions => [
    _isp.TableDefinition(
      name: 'account_access',
      dartName: 'AccountAccess',
      schema: 'public',
      module: 'oila_moliya',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'familyId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'memberId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'accountId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'level',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'account_access_member_account_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'memberId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'accountId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'cheque_seen',
      dartName: 'ChequeSeen',
      schema: 'public',
      module: 'oila_moliya',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'familyId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'key',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'userId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'cheque_seen_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'familyId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'key',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'family',
      dartName: 'Family',
      schema: 'public',
      module: 'oila_moliya',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'ownerUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'inviteCode',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'mainCurrencyId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'changeCounter',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
          columnDefault: '0',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'family_invite_code_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'inviteCode',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'family_member',
      dartName: 'FamilyMember',
      schema: 'public',
      module: 'oila_moliya',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'familyId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'userId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'displayName',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'preset',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'seesAllAccounts',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'sharedAccountsLevel',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'canAddEntries',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'canEditOthers',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'canManageSetup',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'canManageMembers',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'canManageBudgets',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'canSeeFullReport',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'permissionsVersion',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
          columnDefault: '1',
        ),
        _isp.ColumnDefinition(
          name: 'joinedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
        _isp.ColumnDefinition(
          name: 'telegramOnly',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'false',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'family_member_user_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'userId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'family_member_family_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'familyId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'sync_record',
      dartName: 'SyncRecord',
      schema: 'public',
      module: 'oila_moliya',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'familyId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'recordId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'data',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'seq',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'deleted',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'createdBy',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'accountId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'toAccountId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'ownerUserId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'sync_record_key_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'familyId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'kind',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'recordId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'sync_record_seq_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'familyId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'seq',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'telegram_alert',
      dartName: 'TelegramAlert',
      schema: 'public',
      module: 'oila_moliya',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'userId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'key',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'dueDay',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'sentAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'telegram_alert_key_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'userId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'key',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'telegram_link',
      dartName: 'TelegramLink',
      schema: 'public',
      module: 'oila_moliya',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'telegramUserId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'chatId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'userId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'familyId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'telegramName',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'defaultAccountId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'linkedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'telegram_link_tg_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'telegramUserId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'telegram_link_user_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'userId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'telegram_link_code',
      dartName: 'TelegramLinkCode',
      schema: 'public',
      module: 'oila_moliya',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'code',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'userId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'expiresAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'telegram_link_code_code_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'code',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'telegram_link_code_user_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'userId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'telegram_pending',
      dartName: 'TelegramPending',
      schema: 'public',
      module: 'oila_moliya',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'telegramUserId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'data',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'telegram_pending_user_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'telegramUserId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'telegram_word',
      dartName: 'TelegramWord',
      schema: 'public',
      module: 'oila_moliya',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'familyId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'word',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'categoryId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'telegram_word_family_word_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'familyId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'word',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
  ];

  static String? getClassNameFromObjectJson(dynamic data) =>
      _is.ProtocolDeserialization.readClassName(data);

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _is.ProtocolDeserialization.readClassName(data);
    final dataClassName = rawDataClassName;
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _is.DeserializationClassNameNotFoundException catch (_) {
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
    if (t == _is.getType<_ibuqxau7.CategorySpent?>()) {
      return (data != null ? _ibuqxau7.CategorySpent.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iwkfezpu.ChequeSeen?>()) {
      return (data != null ? _iwkfezpu.ChequeSeen.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i9qlrgss.AccountAccess?>()) {
      return (data != null ? _i9qlrgss.AccountAccess.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iptkoovr.Family?>()) {
      return (data != null ? _iptkoovr.Family.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i0x6ayrc.FamilyException?>()) {
      return (data != null ? _i0x6ayrc.FamilyException.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ise9ctz2.FamilyMember?>()) {
      return (data != null ? _ise9ctz2.FamilyMember.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i6qs6pdr.FamilyState?>()) {
      return (data != null ? _i6qs6pdr.FamilyState.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iqvro5k9.ReportTotal?>()) {
      return (data != null ? _iqvro5k9.ReportTotal.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i3ego6bv.ServerStatus?>()) {
      return (data != null ? _i3ego6bv.ServerStatus.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i2duglvw.PullResult?>()) {
      return (data != null ? _i2duglvw.PullResult.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ipo6ddpn.PushResult?>()) {
      return (data != null ? _ipo6ddpn.PushResult.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ieydannz.SyncChange?>()) {
      return (data != null ? _ieydannz.SyncChange.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iaziycyd.SyncRecord?>()) {
      return (data != null ? _iaziycyd.SyncRecord.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iecz2w2c.TelegramAlert?>()) {
      return (data != null ? _iecz2w2c.TelegramAlert.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ih5bcmj4.TelegramLink?>()) {
      return (data != null ? _ih5bcmj4.TelegramLink.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ixogse6f.TelegramLinkCode?>()) {
      return (data != null ? _ixogse6f.TelegramLinkCode.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i12b46h1.TelegramPending?>()) {
      return (data != null ? _i12b46h1.TelegramPending.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iyripcwj.TelegramState?>()) {
      return (data != null ? _iyripcwj.TelegramState.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ib3xtwzo.TelegramWord?>()) {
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
    if (t == List<_iypq6fl2.CategorySpent>) {
      return (data as List)
              .map((e) => deserialize<_iypq6fl2.CategorySpent>(e))
              .toList()
          as T;
    }
    if (t == List<_inlrt0uh.ReportTotal>) {
      return (data as List)
              .map((e) => deserialize<_inlrt0uh.ReportTotal>(e))
              .toList()
          as T;
    }
    if (t == List<int>) {
      return (data as List).map((e) => deserialize<int>(e)).toList() as T;
    }
    if (t == List<_ivc8oj7k.SyncChange>) {
      return (data as List)
              .map((e) => deserialize<_ivc8oj7k.SyncChange>(e))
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
      } on _is.DeserializationTypeNotFoundException catch (_) {}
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
    className = _iais.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_idp.$className';
    }
    className = _iacs.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_core.$className';
    }
    className = _isp.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.') ? className : 'serverpod.$className';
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
      return _iais.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(19),
      });
    }
    if (dataClassName.startsWith('serverpod_auth_core.')) {
      return _iacs.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(20),
      });
    }
    if (dataClassName.startsWith('serverpod.')) {
      return _isp.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(10),
      });
    }
    return super.deserializeByClassName(data);
  }

  void _registerHostProtocols() {
    _iais.Protocol().registerHostProtocol('oila_moliya', this);
    _iacs.Protocol().registerHostProtocol('oila_moliya', this);
  }

  @override
  _is.Table? getTableForType(Type t) {
    {
      var table = _iais.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    {
      var table = _iacs.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    {
      var table = _isp.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    switch (t) {
      case _iwkfezpu.ChequeSeen:
        return _iwkfezpu.ChequeSeen.t;
      case _i9qlrgss.AccountAccess:
        return _i9qlrgss.AccountAccess.t;
      case _iptkoovr.Family:
        return _iptkoovr.Family.t;
      case _ise9ctz2.FamilyMember:
        return _ise9ctz2.FamilyMember.t;
      case _iaziycyd.SyncRecord:
        return _iaziycyd.SyncRecord.t;
      case _iecz2w2c.TelegramAlert:
        return _iecz2w2c.TelegramAlert.t;
      case _ih5bcmj4.TelegramLink:
        return _ih5bcmj4.TelegramLink.t;
      case _ixogse6f.TelegramLinkCode:
        return _ixogse6f.TelegramLinkCode.t;
      case _i12b46h1.TelegramPending:
        return _i12b46h1.TelegramPending.t;
      case _ib3xtwzo.TelegramWord:
        return _ib3xtwzo.TelegramWord.t;
    }
    return null;
  }

  @override
  List<_isp.TableDefinition> getTargetTableDefinitions() =>
      targetTableDefinitions;

  @override
  List<_isp.TableDefinition> getOwnTableDefinitions() => _ownTableDefinitions;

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
      return _iais.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _iacs.Protocol().mapRecordToJson(record);
    } catch (_) {}
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
