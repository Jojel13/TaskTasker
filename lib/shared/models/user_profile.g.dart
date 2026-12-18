// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_profile.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetUserProfileCollection on Isar {
  IsarCollection<UserProfile> get userProfiles => this.collection();
}

const UserProfileSchema = CollectionSchema(
  name: r'UserProfile',
  id: 4738427352541298891,
  properties: {
    r'alarmSoundEnabled': PropertySchema(
      id: 0,
      name: r'alarmSoundEnabled',
      type: IsarType.bool,
    ),
    r'appTheme': PropertySchema(
      id: 1,
      name: r'appTheme',
      type: IsarType.byte,
      enumMap: _UserProfileappThemeEnumValueMap,
    ),
    r'brightnessOverride': PropertySchema(
      id: 2,
      name: r'brightnessOverride',
      type: IsarType.bool,
    ),
    r'currentLevel': PropertySchema(
      id: 3,
      name: r'currentLevel',
      type: IsarType.long,
    ),
    r'defaultSnoozeMinutes': PropertySchema(
      id: 4,
      name: r'defaultSnoozeMinutes',
      type: IsarType.long,
    ),
    r'divisionAfternoonName': PropertySchema(
      id: 5,
      name: r'divisionAfternoonName',
      type: IsarType.string,
    ),
    r'divisionMorningName': PropertySchema(
      id: 6,
      name: r'divisionMorningName',
      type: IsarType.string,
    ),
    r'divisionNightName': PropertySchema(
      id: 7,
      name: r'divisionNightName',
      type: IsarType.string,
    ),
    r'divisionTomorrowName': PropertySchema(
      id: 8,
      name: r'divisionTomorrowName',
      type: IsarType.string,
    ),
    r'eveningReviewEnabled': PropertySchema(
      id: 9,
      name: r'eveningReviewEnabled',
      type: IsarType.bool,
    ),
    r'eveningReviewHour': PropertySchema(
      id: 10,
      name: r'eveningReviewHour',
      type: IsarType.long,
    ),
    r'eveningReviewMinute': PropertySchema(
      id: 11,
      name: r'eveningReviewMinute',
      type: IsarType.long,
    ),
    r'lastOpenedDate': PropertySchema(
      id: 12,
      name: r'lastOpenedDate',
      type: IsarType.dateTime,
    ),
    r'lastRoutineDate': PropertySchema(
      id: 13,
      name: r'lastRoutineDate',
      type: IsarType.dateTime,
    ),
    r'lastWeekendInjection': PropertySchema(
      id: 14,
      name: r'lastWeekendInjection',
      type: IsarType.dateTime,
    ),
    r'mascotMotionModeIndex': PropertySchema(
      id: 15,
      name: r'mascotMotionModeIndex',
      type: IsarType.long,
    ),
    r'mascotSpontaneityIndex': PropertySchema(
      id: 16,
      name: r'mascotSpontaneityIndex',
      type: IsarType.long,
    ),
    r'mascotTouchEnabled': PropertySchema(
      id: 17,
      name: r'mascotTouchEnabled',
      type: IsarType.bool,
    ),
    r'notifAfternoonOffsetMin': PropertySchema(
      id: 18,
      name: r'notifAfternoonOffsetMin',
      type: IsarType.long,
    ),
    r'notifEnabled': PropertySchema(
      id: 19,
      name: r'notifEnabled',
      type: IsarType.bool,
    ),
    r'notifMorningOffsetMin': PropertySchema(
      id: 20,
      name: r'notifMorningOffsetMin',
      type: IsarType.long,
    ),
    r'notifNightOffsetMin': PropertySchema(
      id: 21,
      name: r'notifNightOffsetMin',
      type: IsarType.long,
    ),
    r'notificationFrequencyHours': PropertySchema(
      id: 22,
      name: r'notificationFrequencyHours',
      type: IsarType.long,
    ),
    r'planningReminderDays': PropertySchema(
      id: 23,
      name: r'planningReminderDays',
      type: IsarType.longList,
    ),
    r'planningReminderEnabled': PropertySchema(
      id: 24,
      name: r'planningReminderEnabled',
      type: IsarType.bool,
    ),
    r'planningReminderHour': PropertySchema(
      id: 25,
      name: r'planningReminderHour',
      type: IsarType.long,
    ),
    r'planningReminderMinute': PropertySchema(
      id: 26,
      name: r'planningReminderMinute',
      type: IsarType.long,
    ),
    r'planningReminderSound': PropertySchema(
      id: 27,
      name: r'planningReminderSound',
      type: IsarType.bool,
    ),
    r'quietHoursEnabled': PropertySchema(
      id: 28,
      name: r'quietHoursEnabled',
      type: IsarType.bool,
    ),
    r'quietHoursEndHour': PropertySchema(
      id: 29,
      name: r'quietHoursEndHour',
      type: IsarType.long,
    ),
    r'quietHoursStartHour': PropertySchema(
      id: 30,
      name: r'quietHoursStartHour',
      type: IsarType.long,
    ),
    r'routineName': PropertySchema(
      id: 31,
      name: r'routineName',
      type: IsarType.string,
    ),
    r'schemaVersion': PropertySchema(
      id: 32,
      name: r'schemaVersion',
      type: IsarType.long,
    ),
    r'streakDays': PropertySchema(
      id: 33,
      name: r'streakDays',
      type: IsarType.long,
    ),
    r'streakRecord': PropertySchema(
      id: 34,
      name: r'streakRecord',
      type: IsarType.long,
    ),
    r'totalXP': PropertySchema(
      id: 35,
      name: r'totalXP',
      type: IsarType.long,
    ),
    r'useBrightnessOverride': PropertySchema(
      id: 36,
      name: r'useBrightnessOverride',
      type: IsarType.bool,
    )
  },
  estimateSize: _userProfileEstimateSize,
  serialize: _userProfileSerialize,
  deserialize: _userProfileDeserialize,
  deserializeProp: _userProfileDeserializeProp,
  idName: r'id',
  indexes: {},
  links: {},
  embeddedSchemas: {},
  getId: _userProfileGetId,
  getLinks: _userProfileGetLinks,
  attach: _userProfileAttach,
  version: '3.1.0+1',
);

int _userProfileEstimateSize(
  UserProfile object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.divisionAfternoonName.length * 3;
  bytesCount += 3 + object.divisionMorningName.length * 3;
  bytesCount += 3 + object.divisionNightName.length * 3;
  bytesCount += 3 + object.divisionTomorrowName.length * 3;
  bytesCount += 3 + object.planningReminderDays.length * 8;
  bytesCount += 3 + object.routineName.length * 3;
  return bytesCount;
}

void _userProfileSerialize(
  UserProfile object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeBool(offsets[0], object.alarmSoundEnabled);
  writer.writeByte(offsets[1], object.appTheme.index);
  writer.writeBool(offsets[2], object.brightnessOverride);
  writer.writeLong(offsets[3], object.currentLevel);
  writer.writeLong(offsets[4], object.defaultSnoozeMinutes);
  writer.writeString(offsets[5], object.divisionAfternoonName);
  writer.writeString(offsets[6], object.divisionMorningName);
  writer.writeString(offsets[7], object.divisionNightName);
  writer.writeString(offsets[8], object.divisionTomorrowName);
  writer.writeBool(offsets[9], object.eveningReviewEnabled);
  writer.writeLong(offsets[10], object.eveningReviewHour);
  writer.writeLong(offsets[11], object.eveningReviewMinute);
  writer.writeDateTime(offsets[12], object.lastOpenedDate);
  writer.writeDateTime(offsets[13], object.lastRoutineDate);
  writer.writeDateTime(offsets[14], object.lastWeekendInjection);
  writer.writeLong(offsets[15], object.mascotMotionModeIndex);
  writer.writeLong(offsets[16], object.mascotSpontaneityIndex);
  writer.writeBool(offsets[17], object.mascotTouchEnabled);
  writer.writeLong(offsets[18], object.notifAfternoonOffsetMin);
  writer.writeBool(offsets[19], object.notifEnabled);
  writer.writeLong(offsets[20], object.notifMorningOffsetMin);
  writer.writeLong(offsets[21], object.notifNightOffsetMin);
  writer.writeLong(offsets[22], object.notificationFrequencyHours);
  writer.writeLongList(offsets[23], object.planningReminderDays);
  writer.writeBool(offsets[24], object.planningReminderEnabled);
  writer.writeLong(offsets[25], object.planningReminderHour);
  writer.writeLong(offsets[26], object.planningReminderMinute);
  writer.writeBool(offsets[27], object.planningReminderSound);
  writer.writeBool(offsets[28], object.quietHoursEnabled);
  writer.writeLong(offsets[29], object.quietHoursEndHour);
  writer.writeLong(offsets[30], object.quietHoursStartHour);
  writer.writeString(offsets[31], object.routineName);
  writer.writeLong(offsets[32], object.schemaVersion);
  writer.writeLong(offsets[33], object.streakDays);
  writer.writeLong(offsets[34], object.streakRecord);
  writer.writeLong(offsets[35], object.totalXP);
  writer.writeBool(offsets[36], object.useBrightnessOverride);
}

UserProfile _userProfileDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = UserProfile();
  object.alarmSoundEnabled = reader.readBool(offsets[0]);
  object.appTheme =
      _UserProfileappThemeValueEnumMap[reader.readByteOrNull(offsets[1])] ??
          AppThemeType.cyberpunkDark;
  object.brightnessOverride = reader.readBool(offsets[2]);
  object.currentLevel = reader.readLong(offsets[3]);
  object.defaultSnoozeMinutes = reader.readLong(offsets[4]);
  object.divisionAfternoonName = reader.readString(offsets[5]);
  object.divisionMorningName = reader.readString(offsets[6]);
  object.divisionNightName = reader.readString(offsets[7]);
  object.divisionTomorrowName = reader.readString(offsets[8]);
  object.eveningReviewEnabled = reader.readBool(offsets[9]);
  object.eveningReviewHour = reader.readLong(offsets[10]);
  object.eveningReviewMinute = reader.readLong(offsets[11]);
  object.id = id;
  object.lastOpenedDate = reader.readDateTimeOrNull(offsets[12]);
  object.lastRoutineDate = reader.readDateTimeOrNull(offsets[13]);
  object.lastWeekendInjection = reader.readDateTimeOrNull(offsets[14]);
  object.mascotMotionModeIndex = reader.readLong(offsets[15]);
  object.mascotSpontaneityIndex = reader.readLong(offsets[16]);
  object.mascotTouchEnabled = reader.readBool(offsets[17]);
  object.notifAfternoonOffsetMin = reader.readLong(offsets[18]);
  object.notifEnabled = reader.readBool(offsets[19]);
  object.notifMorningOffsetMin = reader.readLong(offsets[20]);
  object.notifNightOffsetMin = reader.readLong(offsets[21]);
  object.notificationFrequencyHours = reader.readLong(offsets[22]);
  object.planningReminderDays = reader.readLongList(offsets[23]) ?? [];
  object.planningReminderEnabled = reader.readBool(offsets[24]);
  object.planningReminderHour = reader.readLong(offsets[25]);
  object.planningReminderMinute = reader.readLong(offsets[26]);
  object.planningReminderSound = reader.readBool(offsets[27]);
  object.quietHoursEnabled = reader.readBool(offsets[28]);
  object.quietHoursEndHour = reader.readLong(offsets[29]);
  object.quietHoursStartHour = reader.readLong(offsets[30]);
  object.routineName = reader.readString(offsets[31]);
  object.schemaVersion = reader.readLong(offsets[32]);
  object.streakDays = reader.readLong(offsets[33]);
  object.streakRecord = reader.readLong(offsets[34]);
  object.totalXP = reader.readLong(offsets[35]);
  object.useBrightnessOverride = reader.readBool(offsets[36]);
  return object;
}

P _userProfileDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readBool(offset)) as P;
    case 1:
      return (_UserProfileappThemeValueEnumMap[reader.readByteOrNull(offset)] ??
          AppThemeType.cyberpunkDark) as P;
    case 2:
      return (reader.readBool(offset)) as P;
    case 3:
      return (reader.readLong(offset)) as P;
    case 4:
      return (reader.readLong(offset)) as P;
    case 5:
      return (reader.readString(offset)) as P;
    case 6:
      return (reader.readString(offset)) as P;
    case 7:
      return (reader.readString(offset)) as P;
    case 8:
      return (reader.readString(offset)) as P;
    case 9:
      return (reader.readBool(offset)) as P;
    case 10:
      return (reader.readLong(offset)) as P;
    case 11:
      return (reader.readLong(offset)) as P;
    case 12:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 13:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 14:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 15:
      return (reader.readLong(offset)) as P;
    case 16:
      return (reader.readLong(offset)) as P;
    case 17:
      return (reader.readBool(offset)) as P;
    case 18:
      return (reader.readLong(offset)) as P;
    case 19:
      return (reader.readBool(offset)) as P;
    case 20:
      return (reader.readLong(offset)) as P;
    case 21:
      return (reader.readLong(offset)) as P;
    case 22:
      return (reader.readLong(offset)) as P;
    case 23:
      return (reader.readLongList(offset) ?? []) as P;
    case 24:
      return (reader.readBool(offset)) as P;
    case 25:
      return (reader.readLong(offset)) as P;
    case 26:
      return (reader.readLong(offset)) as P;
    case 27:
      return (reader.readBool(offset)) as P;
    case 28:
      return (reader.readBool(offset)) as P;
    case 29:
      return (reader.readLong(offset)) as P;
    case 30:
      return (reader.readLong(offset)) as P;
    case 31:
      return (reader.readString(offset)) as P;
    case 32:
      return (reader.readLong(offset)) as P;
    case 33:
      return (reader.readLong(offset)) as P;
    case 34:
      return (reader.readLong(offset)) as P;
    case 35:
      return (reader.readLong(offset)) as P;
    case 36:
      return (reader.readBool(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

const _UserProfileappThemeEnumValueMap = {
  'cyberpunkDark': 0,
  'synthwave': 1,
  'matrix': 2,
  'minimalLight': 3,
  'solarizedOchre': 4,
  'glassmorphism': 5,
  'dracula': 6,
  'monochrome': 7,
  'steampunk': 8,
  'sakura': 9,
  'ocean': 10,
  'garden': 11,
};
const _UserProfileappThemeValueEnumMap = {
  0: AppThemeType.cyberpunkDark,
  1: AppThemeType.synthwave,
  2: AppThemeType.matrix,
  3: AppThemeType.minimalLight,
  4: AppThemeType.solarizedOchre,
  5: AppThemeType.glassmorphism,
  6: AppThemeType.dracula,
  7: AppThemeType.monochrome,
  8: AppThemeType.steampunk,
  9: AppThemeType.sakura,
  10: AppThemeType.ocean,
  11: AppThemeType.garden,
};

Id _userProfileGetId(UserProfile object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _userProfileGetLinks(UserProfile object) {
  return [];
}

void _userProfileAttach(
    IsarCollection<dynamic> col, Id id, UserProfile object) {
  object.id = id;
}

extension UserProfileQueryWhereSort
    on QueryBuilder<UserProfile, UserProfile, QWhere> {
  QueryBuilder<UserProfile, UserProfile, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }
}

extension UserProfileQueryWhere
    on QueryBuilder<UserProfile, UserProfile, QWhereClause> {
  QueryBuilder<UserProfile, UserProfile, QAfterWhereClause> idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: id,
        upper: id,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterWhereClause> idNotEqualTo(
      Id id) {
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

  QueryBuilder<UserProfile, UserProfile, QAfterWhereClause> idGreaterThan(Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterWhereClause> idLessThan(Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterWhereClause> idBetween(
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
}

extension UserProfileQueryFilter
    on QueryBuilder<UserProfile, UserProfile, QFilterCondition> {
  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      alarmSoundEnabledEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'alarmSoundEnabled',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition> appThemeEqualTo(
      AppThemeType value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'appTheme',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      appThemeGreaterThan(
    AppThemeType value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'appTheme',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      appThemeLessThan(
    AppThemeType value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'appTheme',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition> appThemeBetween(
    AppThemeType lower,
    AppThemeType upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'appTheme',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      brightnessOverrideEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'brightnessOverride',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      currentLevelEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'currentLevel',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      currentLevelGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'currentLevel',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      currentLevelLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'currentLevel',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      currentLevelBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'currentLevel',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      defaultSnoozeMinutesEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'defaultSnoozeMinutes',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      defaultSnoozeMinutesGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'defaultSnoozeMinutes',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      defaultSnoozeMinutesLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'defaultSnoozeMinutes',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      defaultSnoozeMinutesBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'defaultSnoozeMinutes',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionAfternoonNameEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'divisionAfternoonName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionAfternoonNameGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'divisionAfternoonName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionAfternoonNameLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'divisionAfternoonName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionAfternoonNameBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'divisionAfternoonName',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionAfternoonNameStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'divisionAfternoonName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionAfternoonNameEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'divisionAfternoonName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionAfternoonNameContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'divisionAfternoonName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionAfternoonNameMatches(String pattern,
          {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'divisionAfternoonName',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionAfternoonNameIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'divisionAfternoonName',
        value: '',
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionAfternoonNameIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'divisionAfternoonName',
        value: '',
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionMorningNameEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'divisionMorningName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionMorningNameGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'divisionMorningName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionMorningNameLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'divisionMorningName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionMorningNameBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'divisionMorningName',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionMorningNameStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'divisionMorningName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionMorningNameEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'divisionMorningName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionMorningNameContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'divisionMorningName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionMorningNameMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'divisionMorningName',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionMorningNameIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'divisionMorningName',
        value: '',
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionMorningNameIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'divisionMorningName',
        value: '',
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionNightNameEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'divisionNightName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionNightNameGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'divisionNightName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionNightNameLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'divisionNightName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionNightNameBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'divisionNightName',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionNightNameStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'divisionNightName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionNightNameEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'divisionNightName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionNightNameContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'divisionNightName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionNightNameMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'divisionNightName',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionNightNameIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'divisionNightName',
        value: '',
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionNightNameIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'divisionNightName',
        value: '',
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionTomorrowNameEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'divisionTomorrowName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionTomorrowNameGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'divisionTomorrowName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionTomorrowNameLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'divisionTomorrowName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionTomorrowNameBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'divisionTomorrowName',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionTomorrowNameStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'divisionTomorrowName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionTomorrowNameEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'divisionTomorrowName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionTomorrowNameContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'divisionTomorrowName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionTomorrowNameMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'divisionTomorrowName',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionTomorrowNameIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'divisionTomorrowName',
        value: '',
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      divisionTomorrowNameIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'divisionTomorrowName',
        value: '',
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      eveningReviewEnabledEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'eveningReviewEnabled',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      eveningReviewHourEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'eveningReviewHour',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      eveningReviewHourGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'eveningReviewHour',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      eveningReviewHourLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'eveningReviewHour',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      eveningReviewHourBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'eveningReviewHour',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      eveningReviewMinuteEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'eveningReviewMinute',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      eveningReviewMinuteGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'eveningReviewMinute',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      eveningReviewMinuteLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'eveningReviewMinute',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      eveningReviewMinuteBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'eveningReviewMinute',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition> idEqualTo(
      Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition> idGreaterThan(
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

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition> idLessThan(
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

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition> idBetween(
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

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      lastOpenedDateIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'lastOpenedDate',
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      lastOpenedDateIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'lastOpenedDate',
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      lastOpenedDateEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'lastOpenedDate',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      lastOpenedDateGreaterThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'lastOpenedDate',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      lastOpenedDateLessThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'lastOpenedDate',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      lastOpenedDateBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'lastOpenedDate',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      lastRoutineDateIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'lastRoutineDate',
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      lastRoutineDateIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'lastRoutineDate',
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      lastRoutineDateEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'lastRoutineDate',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      lastRoutineDateGreaterThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'lastRoutineDate',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      lastRoutineDateLessThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'lastRoutineDate',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      lastRoutineDateBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'lastRoutineDate',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      lastWeekendInjectionIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'lastWeekendInjection',
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      lastWeekendInjectionIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'lastWeekendInjection',
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      lastWeekendInjectionEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'lastWeekendInjection',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      lastWeekendInjectionGreaterThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'lastWeekendInjection',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      lastWeekendInjectionLessThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'lastWeekendInjection',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      lastWeekendInjectionBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'lastWeekendInjection',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      mascotMotionModeIndexEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'mascotMotionModeIndex',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      mascotMotionModeIndexGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'mascotMotionModeIndex',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      mascotMotionModeIndexLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'mascotMotionModeIndex',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      mascotMotionModeIndexBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'mascotMotionModeIndex',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      mascotSpontaneityIndexEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'mascotSpontaneityIndex',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      mascotSpontaneityIndexGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'mascotSpontaneityIndex',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      mascotSpontaneityIndexLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'mascotSpontaneityIndex',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      mascotSpontaneityIndexBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'mascotSpontaneityIndex',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      mascotTouchEnabledEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'mascotTouchEnabled',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      notifAfternoonOffsetMinEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'notifAfternoonOffsetMin',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      notifAfternoonOffsetMinGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'notifAfternoonOffsetMin',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      notifAfternoonOffsetMinLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'notifAfternoonOffsetMin',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      notifAfternoonOffsetMinBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'notifAfternoonOffsetMin',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      notifEnabledEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'notifEnabled',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      notifMorningOffsetMinEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'notifMorningOffsetMin',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      notifMorningOffsetMinGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'notifMorningOffsetMin',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      notifMorningOffsetMinLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'notifMorningOffsetMin',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      notifMorningOffsetMinBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'notifMorningOffsetMin',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      notifNightOffsetMinEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'notifNightOffsetMin',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      notifNightOffsetMinGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'notifNightOffsetMin',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      notifNightOffsetMinLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'notifNightOffsetMin',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      notifNightOffsetMinBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'notifNightOffsetMin',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      notificationFrequencyHoursEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'notificationFrequencyHours',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      notificationFrequencyHoursGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'notificationFrequencyHours',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      notificationFrequencyHoursLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'notificationFrequencyHours',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      notificationFrequencyHoursBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'notificationFrequencyHours',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      planningReminderDaysElementEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'planningReminderDays',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      planningReminderDaysElementGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'planningReminderDays',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      planningReminderDaysElementLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'planningReminderDays',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      planningReminderDaysElementBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'planningReminderDays',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      planningReminderDaysLengthEqualTo(int length) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'planningReminderDays',
        length,
        true,
        length,
        true,
      );
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      planningReminderDaysIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'planningReminderDays',
        0,
        true,
        0,
        true,
      );
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      planningReminderDaysIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'planningReminderDays',
        0,
        false,
        999999,
        true,
      );
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      planningReminderDaysLengthLessThan(
    int length, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'planningReminderDays',
        0,
        true,
        length,
        include,
      );
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      planningReminderDaysLengthGreaterThan(
    int length, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'planningReminderDays',
        length,
        include,
        999999,
        true,
      );
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      planningReminderDaysLengthBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'planningReminderDays',
        lower,
        includeLower,
        upper,
        includeUpper,
      );
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      planningReminderEnabledEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'planningReminderEnabled',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      planningReminderHourEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'planningReminderHour',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      planningReminderHourGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'planningReminderHour',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      planningReminderHourLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'planningReminderHour',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      planningReminderHourBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'planningReminderHour',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      planningReminderMinuteEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'planningReminderMinute',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      planningReminderMinuteGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'planningReminderMinute',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      planningReminderMinuteLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'planningReminderMinute',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      planningReminderMinuteBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'planningReminderMinute',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      planningReminderSoundEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'planningReminderSound',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      quietHoursEnabledEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'quietHoursEnabled',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      quietHoursEndHourEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'quietHoursEndHour',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      quietHoursEndHourGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'quietHoursEndHour',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      quietHoursEndHourLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'quietHoursEndHour',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      quietHoursEndHourBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'quietHoursEndHour',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      quietHoursStartHourEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'quietHoursStartHour',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      quietHoursStartHourGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'quietHoursStartHour',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      quietHoursStartHourLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'quietHoursStartHour',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      quietHoursStartHourBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'quietHoursStartHour',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      routineNameEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'routineName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      routineNameGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'routineName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      routineNameLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'routineName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      routineNameBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'routineName',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      routineNameStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'routineName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      routineNameEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'routineName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      routineNameContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'routineName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      routineNameMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'routineName',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      routineNameIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'routineName',
        value: '',
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      routineNameIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'routineName',
        value: '',
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      schemaVersionEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'schemaVersion',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      schemaVersionGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'schemaVersion',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      schemaVersionLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'schemaVersion',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      schemaVersionBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'schemaVersion',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      streakDaysEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'streakDays',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      streakDaysGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'streakDays',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      streakDaysLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'streakDays',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      streakDaysBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'streakDays',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      streakRecordEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'streakRecord',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      streakRecordGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'streakRecord',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      streakRecordLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'streakRecord',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      streakRecordBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'streakRecord',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition> totalXPEqualTo(
      int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'totalXP',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      totalXPGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'totalXP',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition> totalXPLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'totalXP',
        value: value,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition> totalXPBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'totalXP',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterFilterCondition>
      useBrightnessOverrideEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'useBrightnessOverride',
        value: value,
      ));
    });
  }
}

extension UserProfileQueryObject
    on QueryBuilder<UserProfile, UserProfile, QFilterCondition> {}

extension UserProfileQueryLinks
    on QueryBuilder<UserProfile, UserProfile, QFilterCondition> {}

extension UserProfileQuerySortBy
    on QueryBuilder<UserProfile, UserProfile, QSortBy> {
  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByAlarmSoundEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'alarmSoundEnabled', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByAlarmSoundEnabledDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'alarmSoundEnabled', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> sortByAppTheme() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'appTheme', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> sortByAppThemeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'appTheme', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByBrightnessOverride() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'brightnessOverride', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByBrightnessOverrideDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'brightnessOverride', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> sortByCurrentLevel() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'currentLevel', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByCurrentLevelDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'currentLevel', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByDefaultSnoozeMinutes() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'defaultSnoozeMinutes', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByDefaultSnoozeMinutesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'defaultSnoozeMinutes', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByDivisionAfternoonName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'divisionAfternoonName', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByDivisionAfternoonNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'divisionAfternoonName', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByDivisionMorningName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'divisionMorningName', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByDivisionMorningNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'divisionMorningName', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByDivisionNightName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'divisionNightName', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByDivisionNightNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'divisionNightName', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByDivisionTomorrowName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'divisionTomorrowName', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByDivisionTomorrowNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'divisionTomorrowName', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByEveningReviewEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'eveningReviewEnabled', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByEveningReviewEnabledDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'eveningReviewEnabled', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByEveningReviewHour() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'eveningReviewHour', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByEveningReviewHourDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'eveningReviewHour', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByEveningReviewMinute() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'eveningReviewMinute', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByEveningReviewMinuteDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'eveningReviewMinute', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> sortByLastOpenedDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastOpenedDate', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByLastOpenedDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastOpenedDate', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> sortByLastRoutineDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastRoutineDate', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByLastRoutineDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastRoutineDate', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByLastWeekendInjection() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastWeekendInjection', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByLastWeekendInjectionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastWeekendInjection', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByMascotMotionModeIndex() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mascotMotionModeIndex', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByMascotMotionModeIndexDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mascotMotionModeIndex', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByMascotSpontaneityIndex() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mascotSpontaneityIndex', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByMascotSpontaneityIndexDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mascotSpontaneityIndex', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByMascotTouchEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mascotTouchEnabled', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByMascotTouchEnabledDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mascotTouchEnabled', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByNotifAfternoonOffsetMin() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notifAfternoonOffsetMin', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByNotifAfternoonOffsetMinDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notifAfternoonOffsetMin', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> sortByNotifEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notifEnabled', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByNotifEnabledDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notifEnabled', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByNotifMorningOffsetMin() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notifMorningOffsetMin', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByNotifMorningOffsetMinDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notifMorningOffsetMin', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByNotifNightOffsetMin() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notifNightOffsetMin', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByNotifNightOffsetMinDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notifNightOffsetMin', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByNotificationFrequencyHours() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notificationFrequencyHours', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByNotificationFrequencyHoursDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notificationFrequencyHours', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByPlanningReminderEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'planningReminderEnabled', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByPlanningReminderEnabledDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'planningReminderEnabled', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByPlanningReminderHour() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'planningReminderHour', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByPlanningReminderHourDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'planningReminderHour', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByPlanningReminderMinute() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'planningReminderMinute', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByPlanningReminderMinuteDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'planningReminderMinute', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByPlanningReminderSound() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'planningReminderSound', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByPlanningReminderSoundDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'planningReminderSound', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByQuietHoursEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quietHoursEnabled', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByQuietHoursEnabledDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quietHoursEnabled', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByQuietHoursEndHour() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quietHoursEndHour', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByQuietHoursEndHourDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quietHoursEndHour', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByQuietHoursStartHour() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quietHoursStartHour', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByQuietHoursStartHourDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quietHoursStartHour', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> sortByRoutineName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'routineName', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> sortByRoutineNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'routineName', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> sortBySchemaVersion() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'schemaVersion', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortBySchemaVersionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'schemaVersion', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> sortByStreakDays() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'streakDays', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> sortByStreakDaysDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'streakDays', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> sortByStreakRecord() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'streakRecord', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByStreakRecordDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'streakRecord', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> sortByTotalXP() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalXP', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> sortByTotalXPDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalXP', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByUseBrightnessOverride() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'useBrightnessOverride', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      sortByUseBrightnessOverrideDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'useBrightnessOverride', Sort.desc);
    });
  }
}

extension UserProfileQuerySortThenBy
    on QueryBuilder<UserProfile, UserProfile, QSortThenBy> {
  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByAlarmSoundEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'alarmSoundEnabled', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByAlarmSoundEnabledDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'alarmSoundEnabled', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> thenByAppTheme() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'appTheme', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> thenByAppThemeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'appTheme', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByBrightnessOverride() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'brightnessOverride', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByBrightnessOverrideDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'brightnessOverride', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> thenByCurrentLevel() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'currentLevel', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByCurrentLevelDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'currentLevel', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByDefaultSnoozeMinutes() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'defaultSnoozeMinutes', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByDefaultSnoozeMinutesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'defaultSnoozeMinutes', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByDivisionAfternoonName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'divisionAfternoonName', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByDivisionAfternoonNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'divisionAfternoonName', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByDivisionMorningName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'divisionMorningName', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByDivisionMorningNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'divisionMorningName', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByDivisionNightName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'divisionNightName', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByDivisionNightNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'divisionNightName', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByDivisionTomorrowName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'divisionTomorrowName', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByDivisionTomorrowNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'divisionTomorrowName', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByEveningReviewEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'eveningReviewEnabled', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByEveningReviewEnabledDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'eveningReviewEnabled', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByEveningReviewHour() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'eveningReviewHour', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByEveningReviewHourDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'eveningReviewHour', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByEveningReviewMinute() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'eveningReviewMinute', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByEveningReviewMinuteDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'eveningReviewMinute', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> thenByLastOpenedDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastOpenedDate', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByLastOpenedDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastOpenedDate', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> thenByLastRoutineDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastRoutineDate', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByLastRoutineDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastRoutineDate', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByLastWeekendInjection() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastWeekendInjection', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByLastWeekendInjectionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastWeekendInjection', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByMascotMotionModeIndex() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mascotMotionModeIndex', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByMascotMotionModeIndexDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mascotMotionModeIndex', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByMascotSpontaneityIndex() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mascotSpontaneityIndex', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByMascotSpontaneityIndexDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mascotSpontaneityIndex', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByMascotTouchEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mascotTouchEnabled', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByMascotTouchEnabledDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mascotTouchEnabled', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByNotifAfternoonOffsetMin() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notifAfternoonOffsetMin', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByNotifAfternoonOffsetMinDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notifAfternoonOffsetMin', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> thenByNotifEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notifEnabled', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByNotifEnabledDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notifEnabled', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByNotifMorningOffsetMin() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notifMorningOffsetMin', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByNotifMorningOffsetMinDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notifMorningOffsetMin', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByNotifNightOffsetMin() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notifNightOffsetMin', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByNotifNightOffsetMinDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notifNightOffsetMin', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByNotificationFrequencyHours() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notificationFrequencyHours', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByNotificationFrequencyHoursDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notificationFrequencyHours', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByPlanningReminderEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'planningReminderEnabled', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByPlanningReminderEnabledDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'planningReminderEnabled', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByPlanningReminderHour() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'planningReminderHour', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByPlanningReminderHourDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'planningReminderHour', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByPlanningReminderMinute() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'planningReminderMinute', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByPlanningReminderMinuteDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'planningReminderMinute', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByPlanningReminderSound() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'planningReminderSound', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByPlanningReminderSoundDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'planningReminderSound', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByQuietHoursEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quietHoursEnabled', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByQuietHoursEnabledDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quietHoursEnabled', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByQuietHoursEndHour() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quietHoursEndHour', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByQuietHoursEndHourDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quietHoursEndHour', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByQuietHoursStartHour() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quietHoursStartHour', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByQuietHoursStartHourDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quietHoursStartHour', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> thenByRoutineName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'routineName', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> thenByRoutineNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'routineName', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> thenBySchemaVersion() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'schemaVersion', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenBySchemaVersionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'schemaVersion', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> thenByStreakDays() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'streakDays', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> thenByStreakDaysDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'streakDays', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> thenByStreakRecord() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'streakRecord', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByStreakRecordDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'streakRecord', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> thenByTotalXP() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalXP', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy> thenByTotalXPDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalXP', Sort.desc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByUseBrightnessOverride() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'useBrightnessOverride', Sort.asc);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QAfterSortBy>
      thenByUseBrightnessOverrideDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'useBrightnessOverride', Sort.desc);
    });
  }
}

extension UserProfileQueryWhereDistinct
    on QueryBuilder<UserProfile, UserProfile, QDistinct> {
  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByAlarmSoundEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'alarmSoundEnabled');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct> distinctByAppTheme() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'appTheme');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByBrightnessOverride() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'brightnessOverride');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct> distinctByCurrentLevel() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'currentLevel');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByDefaultSnoozeMinutes() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'defaultSnoozeMinutes');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByDivisionAfternoonName({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'divisionAfternoonName',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByDivisionMorningName({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'divisionMorningName',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct> distinctByDivisionNightName(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'divisionNightName',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByDivisionTomorrowName({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'divisionTomorrowName',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByEveningReviewEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'eveningReviewEnabled');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByEveningReviewHour() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'eveningReviewHour');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByEveningReviewMinute() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'eveningReviewMinute');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct> distinctByLastOpenedDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lastOpenedDate');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByLastRoutineDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lastRoutineDate');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByLastWeekendInjection() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lastWeekendInjection');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByMascotMotionModeIndex() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'mascotMotionModeIndex');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByMascotSpontaneityIndex() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'mascotSpontaneityIndex');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByMascotTouchEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'mascotTouchEnabled');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByNotifAfternoonOffsetMin() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'notifAfternoonOffsetMin');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct> distinctByNotifEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'notifEnabled');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByNotifMorningOffsetMin() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'notifMorningOffsetMin');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByNotifNightOffsetMin() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'notifNightOffsetMin');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByNotificationFrequencyHours() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'notificationFrequencyHours');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByPlanningReminderDays() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'planningReminderDays');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByPlanningReminderEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'planningReminderEnabled');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByPlanningReminderHour() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'planningReminderHour');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByPlanningReminderMinute() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'planningReminderMinute');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByPlanningReminderSound() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'planningReminderSound');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByQuietHoursEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'quietHoursEnabled');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByQuietHoursEndHour() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'quietHoursEndHour');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByQuietHoursStartHour() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'quietHoursStartHour');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct> distinctByRoutineName(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'routineName', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct> distinctBySchemaVersion() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'schemaVersion');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct> distinctByStreakDays() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'streakDays');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct> distinctByStreakRecord() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'streakRecord');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct> distinctByTotalXP() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'totalXP');
    });
  }

  QueryBuilder<UserProfile, UserProfile, QDistinct>
      distinctByUseBrightnessOverride() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'useBrightnessOverride');
    });
  }
}

extension UserProfileQueryProperty
    on QueryBuilder<UserProfile, UserProfile, QQueryProperty> {
  QueryBuilder<UserProfile, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<UserProfile, bool, QQueryOperations>
      alarmSoundEnabledProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'alarmSoundEnabled');
    });
  }

  QueryBuilder<UserProfile, AppThemeType, QQueryOperations> appThemeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'appTheme');
    });
  }

  QueryBuilder<UserProfile, bool, QQueryOperations>
      brightnessOverrideProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'brightnessOverride');
    });
  }

  QueryBuilder<UserProfile, int, QQueryOperations> currentLevelProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'currentLevel');
    });
  }

  QueryBuilder<UserProfile, int, QQueryOperations>
      defaultSnoozeMinutesProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'defaultSnoozeMinutes');
    });
  }

  QueryBuilder<UserProfile, String, QQueryOperations>
      divisionAfternoonNameProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'divisionAfternoonName');
    });
  }

  QueryBuilder<UserProfile, String, QQueryOperations>
      divisionMorningNameProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'divisionMorningName');
    });
  }

  QueryBuilder<UserProfile, String, QQueryOperations>
      divisionNightNameProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'divisionNightName');
    });
  }

  QueryBuilder<UserProfile, String, QQueryOperations>
      divisionTomorrowNameProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'divisionTomorrowName');
    });
  }

  QueryBuilder<UserProfile, bool, QQueryOperations>
      eveningReviewEnabledProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'eveningReviewEnabled');
    });
  }

  QueryBuilder<UserProfile, int, QQueryOperations> eveningReviewHourProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'eveningReviewHour');
    });
  }

  QueryBuilder<UserProfile, int, QQueryOperations>
      eveningReviewMinuteProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'eveningReviewMinute');
    });
  }

  QueryBuilder<UserProfile, DateTime?, QQueryOperations>
      lastOpenedDateProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lastOpenedDate');
    });
  }

  QueryBuilder<UserProfile, DateTime?, QQueryOperations>
      lastRoutineDateProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lastRoutineDate');
    });
  }

  QueryBuilder<UserProfile, DateTime?, QQueryOperations>
      lastWeekendInjectionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lastWeekendInjection');
    });
  }

  QueryBuilder<UserProfile, int, QQueryOperations>
      mascotMotionModeIndexProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'mascotMotionModeIndex');
    });
  }

  QueryBuilder<UserProfile, int, QQueryOperations>
      mascotSpontaneityIndexProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'mascotSpontaneityIndex');
    });
  }

  QueryBuilder<UserProfile, bool, QQueryOperations>
      mascotTouchEnabledProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'mascotTouchEnabled');
    });
  }

  QueryBuilder<UserProfile, int, QQueryOperations>
      notifAfternoonOffsetMinProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'notifAfternoonOffsetMin');
    });
  }

  QueryBuilder<UserProfile, bool, QQueryOperations> notifEnabledProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'notifEnabled');
    });
  }

  QueryBuilder<UserProfile, int, QQueryOperations>
      notifMorningOffsetMinProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'notifMorningOffsetMin');
    });
  }

  QueryBuilder<UserProfile, int, QQueryOperations>
      notifNightOffsetMinProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'notifNightOffsetMin');
    });
  }

  QueryBuilder<UserProfile, int, QQueryOperations>
      notificationFrequencyHoursProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'notificationFrequencyHours');
    });
  }

  QueryBuilder<UserProfile, List<int>, QQueryOperations>
      planningReminderDaysProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'planningReminderDays');
    });
  }

  QueryBuilder<UserProfile, bool, QQueryOperations>
      planningReminderEnabledProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'planningReminderEnabled');
    });
  }

  QueryBuilder<UserProfile, int, QQueryOperations>
      planningReminderHourProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'planningReminderHour');
    });
  }

  QueryBuilder<UserProfile, int, QQueryOperations>
      planningReminderMinuteProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'planningReminderMinute');
    });
  }

  QueryBuilder<UserProfile, bool, QQueryOperations>
      planningReminderSoundProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'planningReminderSound');
    });
  }

  QueryBuilder<UserProfile, bool, QQueryOperations>
      quietHoursEnabledProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'quietHoursEnabled');
    });
  }

  QueryBuilder<UserProfile, int, QQueryOperations> quietHoursEndHourProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'quietHoursEndHour');
    });
  }

  QueryBuilder<UserProfile, int, QQueryOperations>
      quietHoursStartHourProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'quietHoursStartHour');
    });
  }

  QueryBuilder<UserProfile, String, QQueryOperations> routineNameProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'routineName');
    });
  }

  QueryBuilder<UserProfile, int, QQueryOperations> schemaVersionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'schemaVersion');
    });
  }

  QueryBuilder<UserProfile, int, QQueryOperations> streakDaysProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'streakDays');
    });
  }

  QueryBuilder<UserProfile, int, QQueryOperations> streakRecordProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'streakRecord');
    });
  }

  QueryBuilder<UserProfile, int, QQueryOperations> totalXPProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'totalXP');
    });
  }

  QueryBuilder<UserProfile, bool, QQueryOperations>
      useBrightnessOverrideProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'useBrightnessOverride');
    });
  }
}
