// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'calendar_import_record.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetCalendarImportRecordCollection on Isar {
  IsarCollection<CalendarImportRecord> get calendarImportRecords =>
      this.collection();
}

const CalendarImportRecordSchema = CollectionSchema(
  name: r'CalendarImportRecord',
  id: -7846538024142730958,
  properties: {
    r'calendarId': PropertySchema(
      id: 0,
      name: r'calendarId',
      type: IsarType.string,
    ),
    r'contentFingerprint': PropertySchema(
      id: 1,
      name: r'contentFingerprint',
      type: IsarType.string,
    ),
    r'deferredPayloadJson': PropertySchema(
      id: 2,
      name: r'deferredPayloadJson',
      type: IsarType.string,
    ),
    r'deferredUntilDate': PropertySchema(
      id: 3,
      name: r'deferredUntilDate',
      type: IsarType.dateTime,
    ),
    r'externalKey': PropertySchema(
      id: 4,
      name: r'externalKey',
      type: IsarType.string,
    ),
    r'importedAt': PropertySchema(
      id: 5,
      name: r'importedAt',
      type: IsarType.dateTime,
    ),
    r'linkedHabitId': PropertySchema(
      id: 6,
      name: r'linkedHabitId',
      type: IsarType.string,
    ),
    r'linkedRootId': PropertySchema(
      id: 7,
      name: r'linkedRootId',
      type: IsarType.string,
    ),
    r'locallyModified': PropertySchema(
      id: 8,
      name: r'locallyModified',
      type: IsarType.bool,
    ),
    r'updatedAt': PropertySchema(
      id: 9,
      name: r'updatedAt',
      type: IsarType.dateTime,
    ),
    r'userDeleted': PropertySchema(
      id: 10,
      name: r'userDeleted',
      type: IsarType.bool,
    )
  },
  estimateSize: _calendarImportRecordEstimateSize,
  serialize: _calendarImportRecordSerialize,
  deserialize: _calendarImportRecordDeserialize,
  deserializeProp: _calendarImportRecordDeserializeProp,
  idName: r'id',
  indexes: {
    r'externalKey': IndexSchema(
      id: 4573241076244886543,
      name: r'externalKey',
      unique: true,
      replace: true,
      properties: [
        IndexPropertySchema(
          name: r'externalKey',
          type: IndexType.hash,
          caseSensitive: true,
        )
      ],
    ),
    r'linkedRootId': IndexSchema(
      id: 4581002802096291604,
      name: r'linkedRootId',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'linkedRootId',
          type: IndexType.hash,
          caseSensitive: true,
        )
      ],
    ),
    r'linkedHabitId': IndexSchema(
      id: 3522079779966837450,
      name: r'linkedHabitId',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'linkedHabitId',
          type: IndexType.hash,
          caseSensitive: true,
        )
      ],
    ),
    r'userDeleted': IndexSchema(
      id: -231498007485526658,
      name: r'userDeleted',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'userDeleted',
          type: IndexType.value,
          caseSensitive: false,
        )
      ],
    ),
    r'deferredUntilDate': IndexSchema(
      id: -1544743170983293797,
      name: r'deferredUntilDate',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'deferredUntilDate',
          type: IndexType.value,
          caseSensitive: false,
        )
      ],
    )
  },
  links: {},
  embeddedSchemas: {},
  getId: _calendarImportRecordGetId,
  getLinks: _calendarImportRecordGetLinks,
  attach: _calendarImportRecordAttach,
  version: '3.1.0+1',
);

int _calendarImportRecordEstimateSize(
  CalendarImportRecord object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.calendarId.length * 3;
  bytesCount += 3 + object.contentFingerprint.length * 3;
  {
    final value = object.deferredPayloadJson;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.externalKey.length * 3;
  {
    final value = object.linkedHabitId;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.linkedRootId;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  return bytesCount;
}

void _calendarImportRecordSerialize(
  CalendarImportRecord object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeString(offsets[0], object.calendarId);
  writer.writeString(offsets[1], object.contentFingerprint);
  writer.writeString(offsets[2], object.deferredPayloadJson);
  writer.writeDateTime(offsets[3], object.deferredUntilDate);
  writer.writeString(offsets[4], object.externalKey);
  writer.writeDateTime(offsets[5], object.importedAt);
  writer.writeString(offsets[6], object.linkedHabitId);
  writer.writeString(offsets[7], object.linkedRootId);
  writer.writeBool(offsets[8], object.locallyModified);
  writer.writeDateTime(offsets[9], object.updatedAt);
  writer.writeBool(offsets[10], object.userDeleted);
}

CalendarImportRecord _calendarImportRecordDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = CalendarImportRecord();
  object.calendarId = reader.readString(offsets[0]);
  object.contentFingerprint = reader.readString(offsets[1]);
  object.deferredPayloadJson = reader.readStringOrNull(offsets[2]);
  object.deferredUntilDate = reader.readDateTimeOrNull(offsets[3]);
  object.externalKey = reader.readString(offsets[4]);
  object.id = id;
  object.importedAt = reader.readDateTime(offsets[5]);
  object.linkedHabitId = reader.readStringOrNull(offsets[6]);
  object.linkedRootId = reader.readStringOrNull(offsets[7]);
  object.locallyModified = reader.readBool(offsets[8]);
  object.updatedAt = reader.readDateTime(offsets[9]);
  object.userDeleted = reader.readBool(offsets[10]);
  return object;
}

P _calendarImportRecordDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readString(offset)) as P;
    case 1:
      return (reader.readString(offset)) as P;
    case 2:
      return (reader.readStringOrNull(offset)) as P;
    case 3:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 4:
      return (reader.readString(offset)) as P;
    case 5:
      return (reader.readDateTime(offset)) as P;
    case 6:
      return (reader.readStringOrNull(offset)) as P;
    case 7:
      return (reader.readStringOrNull(offset)) as P;
    case 8:
      return (reader.readBool(offset)) as P;
    case 9:
      return (reader.readDateTime(offset)) as P;
    case 10:
      return (reader.readBool(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _calendarImportRecordGetId(CalendarImportRecord object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _calendarImportRecordGetLinks(
    CalendarImportRecord object) {
  return [];
}

void _calendarImportRecordAttach(
    IsarCollection<dynamic> col, Id id, CalendarImportRecord object) {
  object.id = id;
}

extension CalendarImportRecordByIndex on IsarCollection<CalendarImportRecord> {
  Future<CalendarImportRecord?> getByExternalKey(String externalKey) {
    return getByIndex(r'externalKey', [externalKey]);
  }

  CalendarImportRecord? getByExternalKeySync(String externalKey) {
    return getByIndexSync(r'externalKey', [externalKey]);
  }

  Future<bool> deleteByExternalKey(String externalKey) {
    return deleteByIndex(r'externalKey', [externalKey]);
  }

  bool deleteByExternalKeySync(String externalKey) {
    return deleteByIndexSync(r'externalKey', [externalKey]);
  }

  Future<List<CalendarImportRecord?>> getAllByExternalKey(
      List<String> externalKeyValues) {
    final values = externalKeyValues.map((e) => [e]).toList();
    return getAllByIndex(r'externalKey', values);
  }

  List<CalendarImportRecord?> getAllByExternalKeySync(
      List<String> externalKeyValues) {
    final values = externalKeyValues.map((e) => [e]).toList();
    return getAllByIndexSync(r'externalKey', values);
  }

  Future<int> deleteAllByExternalKey(List<String> externalKeyValues) {
    final values = externalKeyValues.map((e) => [e]).toList();
    return deleteAllByIndex(r'externalKey', values);
  }

  int deleteAllByExternalKeySync(List<String> externalKeyValues) {
    final values = externalKeyValues.map((e) => [e]).toList();
    return deleteAllByIndexSync(r'externalKey', values);
  }

  Future<Id> putByExternalKey(CalendarImportRecord object) {
    return putByIndex(r'externalKey', object);
  }

  Id putByExternalKeySync(CalendarImportRecord object,
      {bool saveLinks = true}) {
    return putByIndexSync(r'externalKey', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByExternalKey(List<CalendarImportRecord> objects) {
    return putAllByIndex(r'externalKey', objects);
  }

  List<Id> putAllByExternalKeySync(List<CalendarImportRecord> objects,
      {bool saveLinks = true}) {
    return putAllByIndexSync(r'externalKey', objects, saveLinks: saveLinks);
  }
}

extension CalendarImportRecordQueryWhereSort
    on QueryBuilder<CalendarImportRecord, CalendarImportRecord, QWhere> {
  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhere>
      anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhere>
      anyUserDeleted() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'userDeleted'),
      );
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhere>
      anyDeferredUntilDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'deferredUntilDate'),
      );
    });
  }
}

extension CalendarImportRecordQueryWhere
    on QueryBuilder<CalendarImportRecord, CalendarImportRecord, QWhereClause> {
  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: id,
        upper: id,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      idNotEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            )
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            );
      } else {
        return query
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            )
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            );
      }
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      idGreaterThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      idLessThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      idBetween(
    Id lowerId,
    Id upperId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: lowerId,
        includeLower: includeLower,
        upper: upperId,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      externalKeyEqualTo(String externalKey) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'externalKey',
        value: [externalKey],
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      externalKeyNotEqualTo(String externalKey) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'externalKey',
              lower: [],
              upper: [externalKey],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'externalKey',
              lower: [externalKey],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'externalKey',
              lower: [externalKey],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'externalKey',
              lower: [],
              upper: [externalKey],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      linkedRootIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'linkedRootId',
        value: [null],
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      linkedRootIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'linkedRootId',
        lower: [null],
        includeLower: false,
        upper: [],
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      linkedRootIdEqualTo(String? linkedRootId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'linkedRootId',
        value: [linkedRootId],
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      linkedRootIdNotEqualTo(String? linkedRootId) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'linkedRootId',
              lower: [],
              upper: [linkedRootId],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'linkedRootId',
              lower: [linkedRootId],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'linkedRootId',
              lower: [linkedRootId],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'linkedRootId',
              lower: [],
              upper: [linkedRootId],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      linkedHabitIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'linkedHabitId',
        value: [null],
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      linkedHabitIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'linkedHabitId',
        lower: [null],
        includeLower: false,
        upper: [],
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      linkedHabitIdEqualTo(String? linkedHabitId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'linkedHabitId',
        value: [linkedHabitId],
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      linkedHabitIdNotEqualTo(String? linkedHabitId) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'linkedHabitId',
              lower: [],
              upper: [linkedHabitId],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'linkedHabitId',
              lower: [linkedHabitId],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'linkedHabitId',
              lower: [linkedHabitId],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'linkedHabitId',
              lower: [],
              upper: [linkedHabitId],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      userDeletedEqualTo(bool userDeleted) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'userDeleted',
        value: [userDeleted],
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      userDeletedNotEqualTo(bool userDeleted) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'userDeleted',
              lower: [],
              upper: [userDeleted],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'userDeleted',
              lower: [userDeleted],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'userDeleted',
              lower: [userDeleted],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'userDeleted',
              lower: [],
              upper: [userDeleted],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      deferredUntilDateIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'deferredUntilDate',
        value: [null],
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      deferredUntilDateIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'deferredUntilDate',
        lower: [null],
        includeLower: false,
        upper: [],
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      deferredUntilDateEqualTo(DateTime? deferredUntilDate) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'deferredUntilDate',
        value: [deferredUntilDate],
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      deferredUntilDateNotEqualTo(DateTime? deferredUntilDate) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'deferredUntilDate',
              lower: [],
              upper: [deferredUntilDate],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'deferredUntilDate',
              lower: [deferredUntilDate],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'deferredUntilDate',
              lower: [deferredUntilDate],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'deferredUntilDate',
              lower: [],
              upper: [deferredUntilDate],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      deferredUntilDateGreaterThan(
    DateTime? deferredUntilDate, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'deferredUntilDate',
        lower: [deferredUntilDate],
        includeLower: include,
        upper: [],
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      deferredUntilDateLessThan(
    DateTime? deferredUntilDate, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'deferredUntilDate',
        lower: [],
        upper: [deferredUntilDate],
        includeUpper: include,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterWhereClause>
      deferredUntilDateBetween(
    DateTime? lowerDeferredUntilDate,
    DateTime? upperDeferredUntilDate, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'deferredUntilDate',
        lower: [lowerDeferredUntilDate],
        includeLower: includeLower,
        upper: [upperDeferredUntilDate],
        includeUpper: includeUpper,
      ));
    });
  }
}

extension CalendarImportRecordQueryFilter on QueryBuilder<CalendarImportRecord,
    CalendarImportRecord, QFilterCondition> {
  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> calendarIdEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'calendarId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> calendarIdGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'calendarId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> calendarIdLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'calendarId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> calendarIdBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'calendarId',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> calendarIdStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'calendarId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> calendarIdEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'calendarId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
          QAfterFilterCondition>
      calendarIdContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'calendarId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
          QAfterFilterCondition>
      calendarIdMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'calendarId',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> calendarIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'calendarId',
        value: '',
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> calendarIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'calendarId',
        value: '',
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> contentFingerprintEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'contentFingerprint',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> contentFingerprintGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'contentFingerprint',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> contentFingerprintLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'contentFingerprint',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> contentFingerprintBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'contentFingerprint',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> contentFingerprintStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'contentFingerprint',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> contentFingerprintEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'contentFingerprint',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
          QAfterFilterCondition>
      contentFingerprintContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'contentFingerprint',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
          QAfterFilterCondition>
      contentFingerprintMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'contentFingerprint',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> contentFingerprintIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'contentFingerprint',
        value: '',
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> contentFingerprintIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'contentFingerprint',
        value: '',
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> deferredPayloadJsonIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'deferredPayloadJson',
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> deferredPayloadJsonIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'deferredPayloadJson',
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> deferredPayloadJsonEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'deferredPayloadJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> deferredPayloadJsonGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'deferredPayloadJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> deferredPayloadJsonLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'deferredPayloadJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> deferredPayloadJsonBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'deferredPayloadJson',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> deferredPayloadJsonStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'deferredPayloadJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> deferredPayloadJsonEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'deferredPayloadJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
          QAfterFilterCondition>
      deferredPayloadJsonContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'deferredPayloadJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
          QAfterFilterCondition>
      deferredPayloadJsonMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'deferredPayloadJson',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> deferredPayloadJsonIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'deferredPayloadJson',
        value: '',
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> deferredPayloadJsonIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'deferredPayloadJson',
        value: '',
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> deferredUntilDateIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'deferredUntilDate',
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> deferredUntilDateIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'deferredUntilDate',
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> deferredUntilDateEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'deferredUntilDate',
        value: value,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> deferredUntilDateGreaterThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'deferredUntilDate',
        value: value,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> deferredUntilDateLessThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'deferredUntilDate',
        value: value,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> deferredUntilDateBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'deferredUntilDate',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> externalKeyEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'externalKey',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> externalKeyGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'externalKey',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> externalKeyLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'externalKey',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> externalKeyBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'externalKey',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> externalKeyStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'externalKey',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> externalKeyEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'externalKey',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
          QAfterFilterCondition>
      externalKeyContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'externalKey',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
          QAfterFilterCondition>
      externalKeyMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'externalKey',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> externalKeyIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'externalKey',
        value: '',
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> externalKeyIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'externalKey',
        value: '',
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> idEqualTo(Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> idGreaterThan(
    Id value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> idLessThan(
    Id value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> idBetween(
    Id lower,
    Id upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'id',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> importedAtEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'importedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> importedAtGreaterThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'importedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> importedAtLessThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'importedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> importedAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'importedAt',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> linkedHabitIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'linkedHabitId',
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> linkedHabitIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'linkedHabitId',
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> linkedHabitIdEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'linkedHabitId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> linkedHabitIdGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'linkedHabitId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> linkedHabitIdLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'linkedHabitId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> linkedHabitIdBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'linkedHabitId',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> linkedHabitIdStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'linkedHabitId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> linkedHabitIdEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'linkedHabitId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
          QAfterFilterCondition>
      linkedHabitIdContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'linkedHabitId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
          QAfterFilterCondition>
      linkedHabitIdMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'linkedHabitId',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> linkedHabitIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'linkedHabitId',
        value: '',
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> linkedHabitIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'linkedHabitId',
        value: '',
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> linkedRootIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'linkedRootId',
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> linkedRootIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'linkedRootId',
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> linkedRootIdEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'linkedRootId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> linkedRootIdGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'linkedRootId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> linkedRootIdLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'linkedRootId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> linkedRootIdBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'linkedRootId',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> linkedRootIdStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'linkedRootId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> linkedRootIdEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'linkedRootId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
          QAfterFilterCondition>
      linkedRootIdContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'linkedRootId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
          QAfterFilterCondition>
      linkedRootIdMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'linkedRootId',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> linkedRootIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'linkedRootId',
        value: '',
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> linkedRootIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'linkedRootId',
        value: '',
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> locallyModifiedEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'locallyModified',
        value: value,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> updatedAtEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'updatedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> updatedAtGreaterThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'updatedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> updatedAtLessThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'updatedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> updatedAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'updatedAt',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord,
      QAfterFilterCondition> userDeletedEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'userDeleted',
        value: value,
      ));
    });
  }
}

extension CalendarImportRecordQueryObject on QueryBuilder<CalendarImportRecord,
    CalendarImportRecord, QFilterCondition> {}

extension CalendarImportRecordQueryLinks on QueryBuilder<CalendarImportRecord,
    CalendarImportRecord, QFilterCondition> {}

extension CalendarImportRecordQuerySortBy
    on QueryBuilder<CalendarImportRecord, CalendarImportRecord, QSortBy> {
  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      sortByCalendarId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'calendarId', Sort.asc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      sortByCalendarIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'calendarId', Sort.desc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      sortByContentFingerprint() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'contentFingerprint', Sort.asc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      sortByContentFingerprintDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'contentFingerprint', Sort.desc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      sortByDeferredPayloadJson() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'deferredPayloadJson', Sort.asc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      sortByDeferredPayloadJsonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'deferredPayloadJson', Sort.desc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      sortByDeferredUntilDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'deferredUntilDate', Sort.asc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      sortByDeferredUntilDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'deferredUntilDate', Sort.desc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      sortByExternalKey() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'externalKey', Sort.asc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      sortByExternalKeyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'externalKey', Sort.desc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      sortByImportedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'importedAt', Sort.asc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      sortByImportedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'importedAt', Sort.desc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      sortByLinkedHabitId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'linkedHabitId', Sort.asc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      sortByLinkedHabitIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'linkedHabitId', Sort.desc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      sortByLinkedRootId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'linkedRootId', Sort.asc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      sortByLinkedRootIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'linkedRootId', Sort.desc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      sortByLocallyModified() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'locallyModified', Sort.asc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      sortByLocallyModifiedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'locallyModified', Sort.desc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      sortByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.asc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      sortByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.desc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      sortByUserDeleted() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userDeleted', Sort.asc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      sortByUserDeletedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userDeleted', Sort.desc);
    });
  }
}

extension CalendarImportRecordQuerySortThenBy
    on QueryBuilder<CalendarImportRecord, CalendarImportRecord, QSortThenBy> {
  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenByCalendarId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'calendarId', Sort.asc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenByCalendarIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'calendarId', Sort.desc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenByContentFingerprint() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'contentFingerprint', Sort.asc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenByContentFingerprintDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'contentFingerprint', Sort.desc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenByDeferredPayloadJson() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'deferredPayloadJson', Sort.asc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenByDeferredPayloadJsonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'deferredPayloadJson', Sort.desc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenByDeferredUntilDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'deferredUntilDate', Sort.asc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenByDeferredUntilDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'deferredUntilDate', Sort.desc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenByExternalKey() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'externalKey', Sort.asc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenByExternalKeyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'externalKey', Sort.desc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenByImportedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'importedAt', Sort.asc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenByImportedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'importedAt', Sort.desc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenByLinkedHabitId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'linkedHabitId', Sort.asc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenByLinkedHabitIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'linkedHabitId', Sort.desc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenByLinkedRootId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'linkedRootId', Sort.asc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenByLinkedRootIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'linkedRootId', Sort.desc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenByLocallyModified() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'locallyModified', Sort.asc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenByLocallyModifiedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'locallyModified', Sort.desc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.asc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.desc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenByUserDeleted() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userDeleted', Sort.asc);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QAfterSortBy>
      thenByUserDeletedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userDeleted', Sort.desc);
    });
  }
}

extension CalendarImportRecordQueryWhereDistinct
    on QueryBuilder<CalendarImportRecord, CalendarImportRecord, QDistinct> {
  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QDistinct>
      distinctByCalendarId({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'calendarId', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QDistinct>
      distinctByContentFingerprint({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'contentFingerprint',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QDistinct>
      distinctByDeferredPayloadJson({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'deferredPayloadJson',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QDistinct>
      distinctByDeferredUntilDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'deferredUntilDate');
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QDistinct>
      distinctByExternalKey({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'externalKey', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QDistinct>
      distinctByImportedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'importedAt');
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QDistinct>
      distinctByLinkedHabitId({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'linkedHabitId',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QDistinct>
      distinctByLinkedRootId({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'linkedRootId', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QDistinct>
      distinctByLocallyModified() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'locallyModified');
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QDistinct>
      distinctByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'updatedAt');
    });
  }

  QueryBuilder<CalendarImportRecord, CalendarImportRecord, QDistinct>
      distinctByUserDeleted() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'userDeleted');
    });
  }
}

extension CalendarImportRecordQueryProperty on QueryBuilder<
    CalendarImportRecord, CalendarImportRecord, QQueryProperty> {
  QueryBuilder<CalendarImportRecord, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<CalendarImportRecord, String, QQueryOperations>
      calendarIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'calendarId');
    });
  }

  QueryBuilder<CalendarImportRecord, String, QQueryOperations>
      contentFingerprintProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'contentFingerprint');
    });
  }

  QueryBuilder<CalendarImportRecord, String?, QQueryOperations>
      deferredPayloadJsonProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'deferredPayloadJson');
    });
  }

  QueryBuilder<CalendarImportRecord, DateTime?, QQueryOperations>
      deferredUntilDateProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'deferredUntilDate');
    });
  }

  QueryBuilder<CalendarImportRecord, String, QQueryOperations>
      externalKeyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'externalKey');
    });
  }

  QueryBuilder<CalendarImportRecord, DateTime, QQueryOperations>
      importedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'importedAt');
    });
  }

  QueryBuilder<CalendarImportRecord, String?, QQueryOperations>
      linkedHabitIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'linkedHabitId');
    });
  }

  QueryBuilder<CalendarImportRecord, String?, QQueryOperations>
      linkedRootIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'linkedRootId');
    });
  }

  QueryBuilder<CalendarImportRecord, bool, QQueryOperations>
      locallyModifiedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'locallyModified');
    });
  }

  QueryBuilder<CalendarImportRecord, DateTime, QQueryOperations>
      updatedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'updatedAt');
    });
  }

  QueryBuilder<CalendarImportRecord, bool, QQueryOperations>
      userDeletedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'userDeleted');
    });
  }
}
