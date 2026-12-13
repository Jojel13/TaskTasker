// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'blue_habit.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetBlueHabitCollection on Isar {
  IsarCollection<BlueHabit> get blueHabits => this.collection();
}

const BlueHabitSchema = CollectionSchema(
  name: r'BlueHabit',
  id: 1215310930073584272,
  properties: {
    r'alarmFullScreen': PropertySchema(
      id: 0,
      name: r'alarmFullScreen',
      type: IsarType.bool,
    ),
    r'alarmRepeat': PropertySchema(
      id: 1,
      name: r'alarmRepeat',
      type: IsarType.bool,
    ),
    r'alarmTime': PropertySchema(
      id: 2,
      name: r'alarmTime',
      type: IsarType.dateTime,
    ),
    r'cadenceAnchor': PropertySchema(
      id: 3,
      name: r'cadenceAnchor',
      type: IsarType.dateTime,
    ),
    r'createdAt': PropertySchema(
      id: 4,
      name: r'createdAt',
      type: IsarType.dateTime,
    ),
    r'frequency': PropertySchema(
      id: 5,
      name: r'frequency',
      type: IsarType.string,
      enumMap: _BlueHabitfrequencyEnumValueMap,
    ),
    r'frequencyDays': PropertySchema(
      id: 6,
      name: r'frequencyDays',
      type: IsarType.longList,
    ),
    r'habitId': PropertySchema(
      id: 7,
      name: r'habitId',
      type: IsarType.string,
    ),
    r'isActive': PropertySchema(
      id: 8,
      name: r'isActive',
      type: IsarType.bool,
    ),
    r'lastCompletedDate': PropertySchema(
      id: 9,
      name: r'lastCompletedDate',
      type: IsarType.dateTime,
    ),
    r'recurrenceEndDate': PropertySchema(
      id: 10,
      name: r'recurrenceEndDate',
      type: IsarType.dateTime,
    ),
    r'targetDivision': PropertySchema(
      id: 11,
      name: r'targetDivision',
      type: IsarType.string,
      enumMap: _BlueHabittargetDivisionEnumValueMap,
    ),
    r'text': PropertySchema(
      id: 12,
      name: r'text',
      type: IsarType.string,
    ),
    r'updatedAt': PropertySchema(
      id: 13,
      name: r'updatedAt',
      type: IsarType.dateTime,
    )
  },
  estimateSize: _blueHabitEstimateSize,
  serialize: _blueHabitSerialize,
  deserialize: _blueHabitDeserialize,
  deserializeProp: _blueHabitDeserializeProp,
  idName: r'id',
  indexes: {
    r'habitId': IndexSchema(
      id: 1000409552522198739,
      name: r'habitId',
      unique: true,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'habitId',
          type: IndexType.hash,
          caseSensitive: true,
        )
      ],
    ),
    r'isActive': IndexSchema(
      id: 8092228061260947457,
      name: r'isActive',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'isActive',
          type: IndexType.value,
          caseSensitive: false,
        )
      ],
    )
  },
  links: {},
  embeddedSchemas: {},
  getId: _blueHabitGetId,
  getLinks: _blueHabitGetLinks,
  attach: _blueHabitAttach,
  version: '3.1.0+1',
);

int _blueHabitEstimateSize(
  BlueHabit object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.frequency.name.length * 3;
  bytesCount += 3 + object.frequencyDays.length * 8;
  bytesCount += 3 + object.habitId.length * 3;
  bytesCount += 3 + object.targetDivision.name.length * 3;
  bytesCount += 3 + object.text.length * 3;
  return bytesCount;
}

void _blueHabitSerialize(
  BlueHabit object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeBool(offsets[0], object.alarmFullScreen);
  writer.writeBool(offsets[1], object.alarmRepeat);
  writer.writeDateTime(offsets[2], object.alarmTime);
  writer.writeDateTime(offsets[3], object.cadenceAnchor);
  writer.writeDateTime(offsets[4], object.createdAt);
  writer.writeString(offsets[5], object.frequency.name);
  writer.writeLongList(offsets[6], object.frequencyDays);
  writer.writeString(offsets[7], object.habitId);
  writer.writeBool(offsets[8], object.isActive);
  writer.writeDateTime(offsets[9], object.lastCompletedDate);
  writer.writeDateTime(offsets[10], object.recurrenceEndDate);
  writer.writeString(offsets[11], object.targetDivision.name);
  writer.writeString(offsets[12], object.text);
  writer.writeDateTime(offsets[13], object.updatedAt);
}

BlueHabit _blueHabitDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = BlueHabit();
  object.alarmFullScreen = reader.readBool(offsets[0]);
  object.alarmRepeat = reader.readBool(offsets[1]);
  object.alarmTime = reader.readDateTimeOrNull(offsets[2]);
  object.cadenceAnchor = reader.readDateTimeOrNull(offsets[3]);
  object.createdAt = reader.readDateTime(offsets[4]);
  object.frequency =
      _BlueHabitfrequencyValueEnumMap[reader.readStringOrNull(offsets[5])] ??
          FrequencyType.daily;
  object.frequencyDays = reader.readLongList(offsets[6]) ?? [];
  object.habitId = reader.readString(offsets[7]);
  object.id = id;
  object.isActive = reader.readBool(offsets[8]);
  object.lastCompletedDate = reader.readDateTimeOrNull(offsets[9]);
  object.recurrenceEndDate = reader.readDateTimeOrNull(offsets[10]);
  object.targetDivision = _BlueHabittargetDivisionValueEnumMap[
          reader.readStringOrNull(offsets[11])] ??
      DivisionType.morning;
  object.text = reader.readString(offsets[12]);
  object.updatedAt = reader.readDateTime(offsets[13]);
  return object;
}

P _blueHabitDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readBool(offset)) as P;
    case 1:
      return (reader.readBool(offset)) as P;
    case 2:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 3:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 4:
      return (reader.readDateTime(offset)) as P;
    case 5:
      return (_BlueHabitfrequencyValueEnumMap[
              reader.readStringOrNull(offset)] ??
          FrequencyType.daily) as P;
    case 6:
      return (reader.readLongList(offset) ?? []) as P;
    case 7:
      return (reader.readString(offset)) as P;
    case 8:
      return (reader.readBool(offset)) as P;
    case 9:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 10:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 11:
      return (_BlueHabittargetDivisionValueEnumMap[
              reader.readStringOrNull(offset)] ??
          DivisionType.morning) as P;
    case 12:
      return (reader.readString(offset)) as P;
    case 13:
      return (reader.readDateTime(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

const _BlueHabitfrequencyEnumValueMap = {
  r'daily': r'daily',
  r'everyOtherDay': r'everyOtherDay',
  r'custom': r'custom',
};
const _BlueHabitfrequencyValueEnumMap = {
  r'daily': FrequencyType.daily,
  r'everyOtherDay': FrequencyType.everyOtherDay,
  r'custom': FrequencyType.custom,
};
const _BlueHabittargetDivisionEnumValueMap = {
  r'morning': r'morning',
  r'afternoon': r'afternoon',
  r'night': r'night',
  r'tomorrow': r'tomorrow',
};
const _BlueHabittargetDivisionValueEnumMap = {
  r'morning': DivisionType.morning,
  r'afternoon': DivisionType.afternoon,
  r'night': DivisionType.night,
  r'tomorrow': DivisionType.tomorrow,
};

Id _blueHabitGetId(BlueHabit object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _blueHabitGetLinks(BlueHabit object) {
  return [];
}

void _blueHabitAttach(IsarCollection<dynamic> col, Id id, BlueHabit object) {
  object.id = id;
}

extension BlueHabitByIndex on IsarCollection<BlueHabit> {
  Future<BlueHabit?> getByHabitId(String habitId) {
    return getByIndex(r'habitId', [habitId]);
  }

  BlueHabit? getByHabitIdSync(String habitId) {
    return getByIndexSync(r'habitId', [habitId]);
  }

  Future<bool> deleteByHabitId(String habitId) {
    return deleteByIndex(r'habitId', [habitId]);
  }

  bool deleteByHabitIdSync(String habitId) {
    return deleteByIndexSync(r'habitId', [habitId]);
  }

  Future<List<BlueHabit?>> getAllByHabitId(List<String> habitIdValues) {
    final values = habitIdValues.map((e) => [e]).toList();
    return getAllByIndex(r'habitId', values);
  }

  List<BlueHabit?> getAllByHabitIdSync(List<String> habitIdValues) {
    final values = habitIdValues.map((e) => [e]).toList();
    return getAllByIndexSync(r'habitId', values);
  }

  Future<int> deleteAllByHabitId(List<String> habitIdValues) {
    final values = habitIdValues.map((e) => [e]).toList();
    return deleteAllByIndex(r'habitId', values);
  }

  int deleteAllByHabitIdSync(List<String> habitIdValues) {
    final values = habitIdValues.map((e) => [e]).toList();
    return deleteAllByIndexSync(r'habitId', values);
  }

  Future<Id> putByHabitId(BlueHabit object) {
    return putByIndex(r'habitId', object);
  }

  Id putByHabitIdSync(BlueHabit object, {bool saveLinks = true}) {
    return putByIndexSync(r'habitId', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByHabitId(List<BlueHabit> objects) {
    return putAllByIndex(r'habitId', objects);
  }

  List<Id> putAllByHabitIdSync(List<BlueHabit> objects,
      {bool saveLinks = true}) {
    return putAllByIndexSync(r'habitId', objects, saveLinks: saveLinks);
  }
}

extension BlueHabitQueryWhereSort
    on QueryBuilder<BlueHabit, BlueHabit, QWhere> {
  QueryBuilder<BlueHabit, BlueHabit, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterWhere> anyIsActive() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'isActive'),
      );
    });
  }
}

extension BlueHabitQueryWhere
    on QueryBuilder<BlueHabit, BlueHabit, QWhereClause> {
  QueryBuilder<BlueHabit, BlueHabit, QAfterWhereClause> idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: id,
        upper: id,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterWhereClause> idNotEqualTo(Id id) {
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

  QueryBuilder<BlueHabit, BlueHabit, QAfterWhereClause> idGreaterThan(Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterWhereClause> idLessThan(Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterWhereClause> idBetween(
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

  QueryBuilder<BlueHabit, BlueHabit, QAfterWhereClause> habitIdEqualTo(
      String habitId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'habitId',
        value: [habitId],
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterWhereClause> habitIdNotEqualTo(
      String habitId) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'habitId',
              lower: [],
              upper: [habitId],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'habitId',
              lower: [habitId],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'habitId',
              lower: [habitId],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'habitId',
              lower: [],
              upper: [habitId],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterWhereClause> isActiveEqualTo(
      bool isActive) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'isActive',
        value: [isActive],
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterWhereClause> isActiveNotEqualTo(
      bool isActive) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'isActive',
              lower: [],
              upper: [isActive],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'isActive',
              lower: [isActive],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'isActive',
              lower: [isActive],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'isActive',
              lower: [],
              upper: [isActive],
              includeUpper: false,
            ));
      }
    });
  }
}

extension BlueHabitQueryFilter
    on QueryBuilder<BlueHabit, BlueHabit, QFilterCondition> {
  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      alarmFullScreenEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'alarmFullScreen',
        value: value,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> alarmRepeatEqualTo(
      bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'alarmRepeat',
        value: value,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> alarmTimeIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'alarmTime',
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      alarmTimeIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'alarmTime',
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> alarmTimeEqualTo(
      DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'alarmTime',
        value: value,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      alarmTimeGreaterThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'alarmTime',
        value: value,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> alarmTimeLessThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'alarmTime',
        value: value,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> alarmTimeBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'alarmTime',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      cadenceAnchorIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'cadenceAnchor',
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      cadenceAnchorIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'cadenceAnchor',
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      cadenceAnchorEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'cadenceAnchor',
        value: value,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      cadenceAnchorGreaterThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'cadenceAnchor',
        value: value,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      cadenceAnchorLessThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'cadenceAnchor',
        value: value,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      cadenceAnchorBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'cadenceAnchor',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> createdAtEqualTo(
      DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'createdAt',
        value: value,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      createdAtGreaterThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'createdAt',
        value: value,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> createdAtLessThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'createdAt',
        value: value,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> createdAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'createdAt',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> frequencyEqualTo(
    FrequencyType value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'frequency',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      frequencyGreaterThan(
    FrequencyType value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'frequency',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> frequencyLessThan(
    FrequencyType value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'frequency',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> frequencyBetween(
    FrequencyType lower,
    FrequencyType upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'frequency',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> frequencyStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'frequency',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> frequencyEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'frequency',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> frequencyContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'frequency',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> frequencyMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'frequency',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> frequencyIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'frequency',
        value: '',
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      frequencyIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'frequency',
        value: '',
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      frequencyDaysElementEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'frequencyDays',
        value: value,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      frequencyDaysElementGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'frequencyDays',
        value: value,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      frequencyDaysElementLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'frequencyDays',
        value: value,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      frequencyDaysElementBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'frequencyDays',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      frequencyDaysLengthEqualTo(int length) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'frequencyDays',
        length,
        true,
        length,
        true,
      );
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      frequencyDaysIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'frequencyDays',
        0,
        true,
        0,
        true,
      );
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      frequencyDaysIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'frequencyDays',
        0,
        false,
        999999,
        true,
      );
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      frequencyDaysLengthLessThan(
    int length, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'frequencyDays',
        0,
        true,
        length,
        include,
      );
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      frequencyDaysLengthGreaterThan(
    int length, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'frequencyDays',
        length,
        include,
        999999,
        true,
      );
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      frequencyDaysLengthBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'frequencyDays',
        lower,
        includeLower,
        upper,
        includeUpper,
      );
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> habitIdEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'habitId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> habitIdGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'habitId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> habitIdLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'habitId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> habitIdBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'habitId',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> habitIdStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'habitId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> habitIdEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'habitId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> habitIdContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'habitId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> habitIdMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'habitId',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> habitIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'habitId',
        value: '',
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      habitIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'habitId',
        value: '',
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> idEqualTo(
      Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> idGreaterThan(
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

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> idLessThan(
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

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> idBetween(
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

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> isActiveEqualTo(
      bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'isActive',
        value: value,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      lastCompletedDateIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'lastCompletedDate',
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      lastCompletedDateIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'lastCompletedDate',
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      lastCompletedDateEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'lastCompletedDate',
        value: value,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      lastCompletedDateGreaterThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'lastCompletedDate',
        value: value,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      lastCompletedDateLessThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'lastCompletedDate',
        value: value,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      lastCompletedDateBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'lastCompletedDate',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      recurrenceEndDateIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'recurrenceEndDate',
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      recurrenceEndDateIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'recurrenceEndDate',
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      recurrenceEndDateEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'recurrenceEndDate',
        value: value,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      recurrenceEndDateGreaterThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'recurrenceEndDate',
        value: value,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      recurrenceEndDateLessThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'recurrenceEndDate',
        value: value,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      recurrenceEndDateBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'recurrenceEndDate',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      targetDivisionEqualTo(
    DivisionType value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'targetDivision',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      targetDivisionGreaterThan(
    DivisionType value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'targetDivision',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      targetDivisionLessThan(
    DivisionType value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'targetDivision',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      targetDivisionBetween(
    DivisionType lower,
    DivisionType upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'targetDivision',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      targetDivisionStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'targetDivision',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      targetDivisionEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'targetDivision',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      targetDivisionContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'targetDivision',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      targetDivisionMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'targetDivision',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      targetDivisionIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'targetDivision',
        value: '',
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      targetDivisionIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'targetDivision',
        value: '',
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> textEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'text',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> textGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'text',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> textLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'text',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> textBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'text',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> textStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'text',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> textEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'text',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> textContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'text',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> textMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'text',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> textIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'text',
        value: '',
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> textIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'text',
        value: '',
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> updatedAtEqualTo(
      DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'updatedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition>
      updatedAtGreaterThan(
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

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> updatedAtLessThan(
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

  QueryBuilder<BlueHabit, BlueHabit, QAfterFilterCondition> updatedAtBetween(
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
}

extension BlueHabitQueryObject
    on QueryBuilder<BlueHabit, BlueHabit, QFilterCondition> {}

extension BlueHabitQueryLinks
    on QueryBuilder<BlueHabit, BlueHabit, QFilterCondition> {}

extension BlueHabitQuerySortBy on QueryBuilder<BlueHabit, BlueHabit, QSortBy> {
  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByAlarmFullScreen() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'alarmFullScreen', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByAlarmFullScreenDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'alarmFullScreen', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByAlarmRepeat() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'alarmRepeat', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByAlarmRepeatDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'alarmRepeat', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByAlarmTime() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'alarmTime', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByAlarmTimeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'alarmTime', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByCadenceAnchor() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cadenceAnchor', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByCadenceAnchorDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cadenceAnchor', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'createdAt', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByCreatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'createdAt', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByFrequency() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'frequency', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByFrequencyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'frequency', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByHabitId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'habitId', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByHabitIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'habitId', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByIsActive() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isActive', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByIsActiveDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isActive', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByLastCompletedDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastCompletedDate', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy>
      sortByLastCompletedDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastCompletedDate', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByRecurrenceEndDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'recurrenceEndDate', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy>
      sortByRecurrenceEndDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'recurrenceEndDate', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByTargetDivision() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'targetDivision', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByTargetDivisionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'targetDivision', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByText() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'text', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByTextDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'text', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> sortByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.desc);
    });
  }
}

extension BlueHabitQuerySortThenBy
    on QueryBuilder<BlueHabit, BlueHabit, QSortThenBy> {
  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByAlarmFullScreen() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'alarmFullScreen', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByAlarmFullScreenDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'alarmFullScreen', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByAlarmRepeat() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'alarmRepeat', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByAlarmRepeatDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'alarmRepeat', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByAlarmTime() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'alarmTime', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByAlarmTimeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'alarmTime', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByCadenceAnchor() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cadenceAnchor', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByCadenceAnchorDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cadenceAnchor', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'createdAt', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByCreatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'createdAt', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByFrequency() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'frequency', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByFrequencyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'frequency', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByHabitId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'habitId', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByHabitIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'habitId', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByIsActive() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isActive', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByIsActiveDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isActive', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByLastCompletedDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastCompletedDate', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy>
      thenByLastCompletedDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastCompletedDate', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByRecurrenceEndDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'recurrenceEndDate', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy>
      thenByRecurrenceEndDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'recurrenceEndDate', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByTargetDivision() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'targetDivision', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByTargetDivisionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'targetDivision', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByText() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'text', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByTextDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'text', Sort.desc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.asc);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QAfterSortBy> thenByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.desc);
    });
  }
}

extension BlueHabitQueryWhereDistinct
    on QueryBuilder<BlueHabit, BlueHabit, QDistinct> {
  QueryBuilder<BlueHabit, BlueHabit, QDistinct> distinctByAlarmFullScreen() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'alarmFullScreen');
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QDistinct> distinctByAlarmRepeat() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'alarmRepeat');
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QDistinct> distinctByAlarmTime() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'alarmTime');
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QDistinct> distinctByCadenceAnchor() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'cadenceAnchor');
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QDistinct> distinctByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'createdAt');
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QDistinct> distinctByFrequency(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'frequency', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QDistinct> distinctByFrequencyDays() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'frequencyDays');
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QDistinct> distinctByHabitId(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'habitId', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QDistinct> distinctByIsActive() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'isActive');
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QDistinct> distinctByLastCompletedDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lastCompletedDate');
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QDistinct> distinctByRecurrenceEndDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'recurrenceEndDate');
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QDistinct> distinctByTargetDivision(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'targetDivision',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QDistinct> distinctByText(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'text', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<BlueHabit, BlueHabit, QDistinct> distinctByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'updatedAt');
    });
  }
}

extension BlueHabitQueryProperty
    on QueryBuilder<BlueHabit, BlueHabit, QQueryProperty> {
  QueryBuilder<BlueHabit, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<BlueHabit, bool, QQueryOperations> alarmFullScreenProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'alarmFullScreen');
    });
  }

  QueryBuilder<BlueHabit, bool, QQueryOperations> alarmRepeatProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'alarmRepeat');
    });
  }

  QueryBuilder<BlueHabit, DateTime?, QQueryOperations> alarmTimeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'alarmTime');
    });
  }

  QueryBuilder<BlueHabit, DateTime?, QQueryOperations> cadenceAnchorProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'cadenceAnchor');
    });
  }

  QueryBuilder<BlueHabit, DateTime, QQueryOperations> createdAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'createdAt');
    });
  }

  QueryBuilder<BlueHabit, FrequencyType, QQueryOperations> frequencyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'frequency');
    });
  }

  QueryBuilder<BlueHabit, List<int>, QQueryOperations> frequencyDaysProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'frequencyDays');
    });
  }

  QueryBuilder<BlueHabit, String, QQueryOperations> habitIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'habitId');
    });
  }

  QueryBuilder<BlueHabit, bool, QQueryOperations> isActiveProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'isActive');
    });
  }

  QueryBuilder<BlueHabit, DateTime?, QQueryOperations>
      lastCompletedDateProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lastCompletedDate');
    });
  }

  QueryBuilder<BlueHabit, DateTime?, QQueryOperations>
      recurrenceEndDateProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'recurrenceEndDate');
    });
  }

  QueryBuilder<BlueHabit, DivisionType, QQueryOperations>
      targetDivisionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'targetDivision');
    });
  }

  QueryBuilder<BlueHabit, String, QQueryOperations> textProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'text');
    });
  }

  QueryBuilder<BlueHabit, DateTime, QQueryOperations> updatedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'updatedAt');
    });
  }
}
