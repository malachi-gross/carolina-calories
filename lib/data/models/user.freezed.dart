// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Goals {

 String? get mode; double? get calories; double? get proteinG; double? get carbsG; double? get fatG; double? get weightKg; double? get rateKgPerWeek;
/// Create a copy of Goals
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GoalsCopyWith<Goals> get copyWith => _$GoalsCopyWithImpl<Goals>(this as Goals, _$identity);

  /// Serializes this Goals to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Goals&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.calories, calories) || other.calories == calories)&&(identical(other.proteinG, proteinG) || other.proteinG == proteinG)&&(identical(other.carbsG, carbsG) || other.carbsG == carbsG)&&(identical(other.fatG, fatG) || other.fatG == fatG)&&(identical(other.weightKg, weightKg) || other.weightKg == weightKg)&&(identical(other.rateKgPerWeek, rateKgPerWeek) || other.rateKgPerWeek == rateKgPerWeek));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,mode,calories,proteinG,carbsG,fatG,weightKg,rateKgPerWeek);

@override
String toString() {
  return 'Goals(mode: $mode, calories: $calories, proteinG: $proteinG, carbsG: $carbsG, fatG: $fatG, weightKg: $weightKg, rateKgPerWeek: $rateKgPerWeek)';
}


}

/// @nodoc
abstract mixin class $GoalsCopyWith<$Res>  {
  factory $GoalsCopyWith(Goals value, $Res Function(Goals) _then) = _$GoalsCopyWithImpl;
@useResult
$Res call({
 String? mode, double? calories, double? proteinG, double? carbsG, double? fatG, double? weightKg, double? rateKgPerWeek
});




}
/// @nodoc
class _$GoalsCopyWithImpl<$Res>
    implements $GoalsCopyWith<$Res> {
  _$GoalsCopyWithImpl(this._self, this._then);

  final Goals _self;
  final $Res Function(Goals) _then;

/// Create a copy of Goals
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? mode = freezed,Object? calories = freezed,Object? proteinG = freezed,Object? carbsG = freezed,Object? fatG = freezed,Object? weightKg = freezed,Object? rateKgPerWeek = freezed,}) {
  return _then(_self.copyWith(
mode: freezed == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as String?,calories: freezed == calories ? _self.calories : calories // ignore: cast_nullable_to_non_nullable
as double?,proteinG: freezed == proteinG ? _self.proteinG : proteinG // ignore: cast_nullable_to_non_nullable
as double?,carbsG: freezed == carbsG ? _self.carbsG : carbsG // ignore: cast_nullable_to_non_nullable
as double?,fatG: freezed == fatG ? _self.fatG : fatG // ignore: cast_nullable_to_non_nullable
as double?,weightKg: freezed == weightKg ? _self.weightKg : weightKg // ignore: cast_nullable_to_non_nullable
as double?,rateKgPerWeek: freezed == rateKgPerWeek ? _self.rateKgPerWeek : rateKgPerWeek // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}

}


/// Adds pattern-matching-related methods to [Goals].
extension GoalsPatterns on Goals {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Goals value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Goals() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Goals value)  $default,){
final _that = this;
switch (_that) {
case _Goals():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Goals value)?  $default,){
final _that = this;
switch (_that) {
case _Goals() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? mode,  double? calories,  double? proteinG,  double? carbsG,  double? fatG,  double? weightKg,  double? rateKgPerWeek)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Goals() when $default != null:
return $default(_that.mode,_that.calories,_that.proteinG,_that.carbsG,_that.fatG,_that.weightKg,_that.rateKgPerWeek);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? mode,  double? calories,  double? proteinG,  double? carbsG,  double? fatG,  double? weightKg,  double? rateKgPerWeek)  $default,) {final _that = this;
switch (_that) {
case _Goals():
return $default(_that.mode,_that.calories,_that.proteinG,_that.carbsG,_that.fatG,_that.weightKg,_that.rateKgPerWeek);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? mode,  double? calories,  double? proteinG,  double? carbsG,  double? fatG,  double? weightKg,  double? rateKgPerWeek)?  $default,) {final _that = this;
switch (_that) {
case _Goals() when $default != null:
return $default(_that.mode,_that.calories,_that.proteinG,_that.carbsG,_that.fatG,_that.weightKg,_that.rateKgPerWeek);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Goals extends Goals {
  const _Goals({this.mode, this.calories, this.proteinG, this.carbsG, this.fatG, this.weightKg, this.rateKgPerWeek}): super._();
  factory _Goals.fromJson(Map<String, dynamic> json) => _$GoalsFromJson(json);

@override final  String? mode;
@override final  double? calories;
@override final  double? proteinG;
@override final  double? carbsG;
@override final  double? fatG;
@override final  double? weightKg;
@override final  double? rateKgPerWeek;

/// Create a copy of Goals
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GoalsCopyWith<_Goals> get copyWith => __$GoalsCopyWithImpl<_Goals>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GoalsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Goals&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.calories, calories) || other.calories == calories)&&(identical(other.proteinG, proteinG) || other.proteinG == proteinG)&&(identical(other.carbsG, carbsG) || other.carbsG == carbsG)&&(identical(other.fatG, fatG) || other.fatG == fatG)&&(identical(other.weightKg, weightKg) || other.weightKg == weightKg)&&(identical(other.rateKgPerWeek, rateKgPerWeek) || other.rateKgPerWeek == rateKgPerWeek));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,mode,calories,proteinG,carbsG,fatG,weightKg,rateKgPerWeek);

@override
String toString() {
  return 'Goals(mode: $mode, calories: $calories, proteinG: $proteinG, carbsG: $carbsG, fatG: $fatG, weightKg: $weightKg, rateKgPerWeek: $rateKgPerWeek)';
}


}

/// @nodoc
abstract mixin class _$GoalsCopyWith<$Res> implements $GoalsCopyWith<$Res> {
  factory _$GoalsCopyWith(_Goals value, $Res Function(_Goals) _then) = __$GoalsCopyWithImpl;
@override @useResult
$Res call({
 String? mode, double? calories, double? proteinG, double? carbsG, double? fatG, double? weightKg, double? rateKgPerWeek
});




}
/// @nodoc
class __$GoalsCopyWithImpl<$Res>
    implements _$GoalsCopyWith<$Res> {
  __$GoalsCopyWithImpl(this._self, this._then);

  final _Goals _self;
  final $Res Function(_Goals) _then;

/// Create a copy of Goals
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? mode = freezed,Object? calories = freezed,Object? proteinG = freezed,Object? carbsG = freezed,Object? fatG = freezed,Object? weightKg = freezed,Object? rateKgPerWeek = freezed,}) {
  return _then(_Goals(
mode: freezed == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as String?,calories: freezed == calories ? _self.calories : calories // ignore: cast_nullable_to_non_nullable
as double?,proteinG: freezed == proteinG ? _self.proteinG : proteinG // ignore: cast_nullable_to_non_nullable
as double?,carbsG: freezed == carbsG ? _self.carbsG : carbsG // ignore: cast_nullable_to_non_nullable
as double?,fatG: freezed == fatG ? _self.fatG : fatG // ignore: cast_nullable_to_non_nullable
as double?,weightKg: freezed == weightKg ? _self.weightKg : weightKg // ignore: cast_nullable_to_non_nullable
as double?,rateKgPerWeek: freezed == rateKgPerWeek ? _self.rateKgPerWeek : rateKgPerWeek // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}


}


/// @nodoc
mixin _$Prefs {

 String get units; bool get hideCalories; bool get hideWeight; bool get hideGoals;@StringListConverter() List<String> get diet;@StringListConverter() List<String> get allergens;/// [Emphasis] keys: what picks lean toward.
@StringListConverter() List<String> get emphasis; bool get notifyFavorites; bool get locationHints;
/// Create a copy of Prefs
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PrefsCopyWith<Prefs> get copyWith => _$PrefsCopyWithImpl<Prefs>(this as Prefs, _$identity);

  /// Serializes this Prefs to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Prefs&&(identical(other.units, units) || other.units == units)&&(identical(other.hideCalories, hideCalories) || other.hideCalories == hideCalories)&&(identical(other.hideWeight, hideWeight) || other.hideWeight == hideWeight)&&(identical(other.hideGoals, hideGoals) || other.hideGoals == hideGoals)&&const DeepCollectionEquality().equals(other.diet, diet)&&const DeepCollectionEquality().equals(other.allergens, allergens)&&const DeepCollectionEquality().equals(other.emphasis, emphasis)&&(identical(other.notifyFavorites, notifyFavorites) || other.notifyFavorites == notifyFavorites)&&(identical(other.locationHints, locationHints) || other.locationHints == locationHints));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,units,hideCalories,hideWeight,hideGoals,const DeepCollectionEquality().hash(diet),const DeepCollectionEquality().hash(allergens),const DeepCollectionEquality().hash(emphasis),notifyFavorites,locationHints);

@override
String toString() {
  return 'Prefs(units: $units, hideCalories: $hideCalories, hideWeight: $hideWeight, hideGoals: $hideGoals, diet: $diet, allergens: $allergens, emphasis: $emphasis, notifyFavorites: $notifyFavorites, locationHints: $locationHints)';
}


}

/// @nodoc
abstract mixin class $PrefsCopyWith<$Res>  {
  factory $PrefsCopyWith(Prefs value, $Res Function(Prefs) _then) = _$PrefsCopyWithImpl;
@useResult
$Res call({
 String units, bool hideCalories, bool hideWeight, bool hideGoals,@StringListConverter() List<String> diet,@StringListConverter() List<String> allergens,@StringListConverter() List<String> emphasis, bool notifyFavorites, bool locationHints
});




}
/// @nodoc
class _$PrefsCopyWithImpl<$Res>
    implements $PrefsCopyWith<$Res> {
  _$PrefsCopyWithImpl(this._self, this._then);

  final Prefs _self;
  final $Res Function(Prefs) _then;

/// Create a copy of Prefs
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? units = null,Object? hideCalories = null,Object? hideWeight = null,Object? hideGoals = null,Object? diet = null,Object? allergens = null,Object? emphasis = null,Object? notifyFavorites = null,Object? locationHints = null,}) {
  return _then(_self.copyWith(
units: null == units ? _self.units : units // ignore: cast_nullable_to_non_nullable
as String,hideCalories: null == hideCalories ? _self.hideCalories : hideCalories // ignore: cast_nullable_to_non_nullable
as bool,hideWeight: null == hideWeight ? _self.hideWeight : hideWeight // ignore: cast_nullable_to_non_nullable
as bool,hideGoals: null == hideGoals ? _self.hideGoals : hideGoals // ignore: cast_nullable_to_non_nullable
as bool,diet: null == diet ? _self.diet : diet // ignore: cast_nullable_to_non_nullable
as List<String>,allergens: null == allergens ? _self.allergens : allergens // ignore: cast_nullable_to_non_nullable
as List<String>,emphasis: null == emphasis ? _self.emphasis : emphasis // ignore: cast_nullable_to_non_nullable
as List<String>,notifyFavorites: null == notifyFavorites ? _self.notifyFavorites : notifyFavorites // ignore: cast_nullable_to_non_nullable
as bool,locationHints: null == locationHints ? _self.locationHints : locationHints // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [Prefs].
extension PrefsPatterns on Prefs {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Prefs value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Prefs() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Prefs value)  $default,){
final _that = this;
switch (_that) {
case _Prefs():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Prefs value)?  $default,){
final _that = this;
switch (_that) {
case _Prefs() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String units,  bool hideCalories,  bool hideWeight,  bool hideGoals, @StringListConverter()  List<String> diet, @StringListConverter()  List<String> allergens, @StringListConverter()  List<String> emphasis,  bool notifyFavorites,  bool locationHints)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Prefs() when $default != null:
return $default(_that.units,_that.hideCalories,_that.hideWeight,_that.hideGoals,_that.diet,_that.allergens,_that.emphasis,_that.notifyFavorites,_that.locationHints);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String units,  bool hideCalories,  bool hideWeight,  bool hideGoals, @StringListConverter()  List<String> diet, @StringListConverter()  List<String> allergens, @StringListConverter()  List<String> emphasis,  bool notifyFavorites,  bool locationHints)  $default,) {final _that = this;
switch (_that) {
case _Prefs():
return $default(_that.units,_that.hideCalories,_that.hideWeight,_that.hideGoals,_that.diet,_that.allergens,_that.emphasis,_that.notifyFavorites,_that.locationHints);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String units,  bool hideCalories,  bool hideWeight,  bool hideGoals, @StringListConverter()  List<String> diet, @StringListConverter()  List<String> allergens, @StringListConverter()  List<String> emphasis,  bool notifyFavorites,  bool locationHints)?  $default,) {final _that = this;
switch (_that) {
case _Prefs() when $default != null:
return $default(_that.units,_that.hideCalories,_that.hideWeight,_that.hideGoals,_that.diet,_that.allergens,_that.emphasis,_that.notifyFavorites,_that.locationHints);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Prefs extends Prefs {
  const _Prefs({this.units = 'imperial', this.hideCalories = false, this.hideWeight = false, this.hideGoals = false, @StringListConverter() final  List<String> diet = const [], @StringListConverter() final  List<String> allergens = const [], @StringListConverter() final  List<String> emphasis = const [], this.notifyFavorites = false, this.locationHints = false}): _diet = diet,_allergens = allergens,_emphasis = emphasis,super._();
  factory _Prefs.fromJson(Map<String, dynamic> json) => _$PrefsFromJson(json);

@override@JsonKey() final  String units;
@override@JsonKey() final  bool hideCalories;
@override@JsonKey() final  bool hideWeight;
@override@JsonKey() final  bool hideGoals;
 final  List<String> _diet;
@override@JsonKey()@StringListConverter() List<String> get diet {
  if (_diet is EqualUnmodifiableListView) return _diet;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_diet);
}

 final  List<String> _allergens;
@override@JsonKey()@StringListConverter() List<String> get allergens {
  if (_allergens is EqualUnmodifiableListView) return _allergens;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_allergens);
}

/// [Emphasis] keys: what picks lean toward.
 final  List<String> _emphasis;
/// [Emphasis] keys: what picks lean toward.
@override@JsonKey()@StringListConverter() List<String> get emphasis {
  if (_emphasis is EqualUnmodifiableListView) return _emphasis;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_emphasis);
}

@override@JsonKey() final  bool notifyFavorites;
@override@JsonKey() final  bool locationHints;

/// Create a copy of Prefs
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PrefsCopyWith<_Prefs> get copyWith => __$PrefsCopyWithImpl<_Prefs>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PrefsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Prefs&&(identical(other.units, units) || other.units == units)&&(identical(other.hideCalories, hideCalories) || other.hideCalories == hideCalories)&&(identical(other.hideWeight, hideWeight) || other.hideWeight == hideWeight)&&(identical(other.hideGoals, hideGoals) || other.hideGoals == hideGoals)&&const DeepCollectionEquality().equals(other._diet, _diet)&&const DeepCollectionEquality().equals(other._allergens, _allergens)&&const DeepCollectionEquality().equals(other._emphasis, _emphasis)&&(identical(other.notifyFavorites, notifyFavorites) || other.notifyFavorites == notifyFavorites)&&(identical(other.locationHints, locationHints) || other.locationHints == locationHints));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,units,hideCalories,hideWeight,hideGoals,const DeepCollectionEquality().hash(_diet),const DeepCollectionEquality().hash(_allergens),const DeepCollectionEquality().hash(_emphasis),notifyFavorites,locationHints);

@override
String toString() {
  return 'Prefs(units: $units, hideCalories: $hideCalories, hideWeight: $hideWeight, hideGoals: $hideGoals, diet: $diet, allergens: $allergens, emphasis: $emphasis, notifyFavorites: $notifyFavorites, locationHints: $locationHints)';
}


}

/// @nodoc
abstract mixin class _$PrefsCopyWith<$Res> implements $PrefsCopyWith<$Res> {
  factory _$PrefsCopyWith(_Prefs value, $Res Function(_Prefs) _then) = __$PrefsCopyWithImpl;
@override @useResult
$Res call({
 String units, bool hideCalories, bool hideWeight, bool hideGoals,@StringListConverter() List<String> diet,@StringListConverter() List<String> allergens,@StringListConverter() List<String> emphasis, bool notifyFavorites, bool locationHints
});




}
/// @nodoc
class __$PrefsCopyWithImpl<$Res>
    implements _$PrefsCopyWith<$Res> {
  __$PrefsCopyWithImpl(this._self, this._then);

  final _Prefs _self;
  final $Res Function(_Prefs) _then;

/// Create a copy of Prefs
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? units = null,Object? hideCalories = null,Object? hideWeight = null,Object? hideGoals = null,Object? diet = null,Object? allergens = null,Object? emphasis = null,Object? notifyFavorites = null,Object? locationHints = null,}) {
  return _then(_Prefs(
units: null == units ? _self.units : units // ignore: cast_nullable_to_non_nullable
as String,hideCalories: null == hideCalories ? _self.hideCalories : hideCalories // ignore: cast_nullable_to_non_nullable
as bool,hideWeight: null == hideWeight ? _self.hideWeight : hideWeight // ignore: cast_nullable_to_non_nullable
as bool,hideGoals: null == hideGoals ? _self.hideGoals : hideGoals // ignore: cast_nullable_to_non_nullable
as bool,diet: null == diet ? _self._diet : diet // ignore: cast_nullable_to_non_nullable
as List<String>,allergens: null == allergens ? _self._allergens : allergens // ignore: cast_nullable_to_non_nullable
as List<String>,emphasis: null == emphasis ? _self._emphasis : emphasis // ignore: cast_nullable_to_non_nullable
as List<String>,notifyFavorites: null == notifyFavorites ? _self.notifyFavorites : notifyFavorites // ignore: cast_nullable_to_non_nullable
as bool,locationHints: null == locationHints ? _self.locationHints : locationHints // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$Tdee {

 double get estimate; String get source;@TimestampConverter() DateTime? get updatedAt;
/// Create a copy of Tdee
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TdeeCopyWith<Tdee> get copyWith => _$TdeeCopyWithImpl<Tdee>(this as Tdee, _$identity);

  /// Serializes this Tdee to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Tdee&&(identical(other.estimate, estimate) || other.estimate == estimate)&&(identical(other.source, source) || other.source == source)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,estimate,source,updatedAt);

@override
String toString() {
  return 'Tdee(estimate: $estimate, source: $source, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class $TdeeCopyWith<$Res>  {
  factory $TdeeCopyWith(Tdee value, $Res Function(Tdee) _then) = _$TdeeCopyWithImpl;
@useResult
$Res call({
 double estimate, String source,@TimestampConverter() DateTime? updatedAt
});




}
/// @nodoc
class _$TdeeCopyWithImpl<$Res>
    implements $TdeeCopyWith<$Res> {
  _$TdeeCopyWithImpl(this._self, this._then);

  final Tdee _self;
  final $Res Function(Tdee) _then;

/// Create a copy of Tdee
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? estimate = null,Object? source = null,Object? updatedAt = freezed,}) {
  return _then(_self.copyWith(
estimate: null == estimate ? _self.estimate : estimate // ignore: cast_nullable_to_non_nullable
as double,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [Tdee].
extension TdeePatterns on Tdee {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Tdee value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Tdee() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Tdee value)  $default,){
final _that = this;
switch (_that) {
case _Tdee():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Tdee value)?  $default,){
final _that = this;
switch (_that) {
case _Tdee() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( double estimate,  String source, @TimestampConverter()  DateTime? updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Tdee() when $default != null:
return $default(_that.estimate,_that.source,_that.updatedAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( double estimate,  String source, @TimestampConverter()  DateTime? updatedAt)  $default,) {final _that = this;
switch (_that) {
case _Tdee():
return $default(_that.estimate,_that.source,_that.updatedAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( double estimate,  String source, @TimestampConverter()  DateTime? updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _Tdee() when $default != null:
return $default(_that.estimate,_that.source,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Tdee implements Tdee {
  const _Tdee({required this.estimate, this.source = 'formula', @TimestampConverter() this.updatedAt});
  factory _Tdee.fromJson(Map<String, dynamic> json) => _$TdeeFromJson(json);

@override final  double estimate;
@override@JsonKey() final  String source;
@override@TimestampConverter() final  DateTime? updatedAt;

/// Create a copy of Tdee
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TdeeCopyWith<_Tdee> get copyWith => __$TdeeCopyWithImpl<_Tdee>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TdeeToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Tdee&&(identical(other.estimate, estimate) || other.estimate == estimate)&&(identical(other.source, source) || other.source == source)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,estimate,source,updatedAt);

@override
String toString() {
  return 'Tdee(estimate: $estimate, source: $source, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$TdeeCopyWith<$Res> implements $TdeeCopyWith<$Res> {
  factory _$TdeeCopyWith(_Tdee value, $Res Function(_Tdee) _then) = __$TdeeCopyWithImpl;
@override @useResult
$Res call({
 double estimate, String source,@TimestampConverter() DateTime? updatedAt
});




}
/// @nodoc
class __$TdeeCopyWithImpl<$Res>
    implements _$TdeeCopyWith<$Res> {
  __$TdeeCopyWithImpl(this._self, this._then);

  final _Tdee _self;
  final $Res Function(_Tdee) _then;

/// Create a copy of Tdee
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? estimate = null,Object? source = null,Object? updatedAt = freezed,}) {
  return _then(_Tdee(
estimate: null == estimate ? _self.estimate : estimate // ignore: cast_nullable_to_non_nullable
as double,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$UserProfile {

 String? get displayName; int? get birthYear; double? get heightCm; String? get sex; String? get activityLevel; String? get intent; bool get onboarded; Goals? get goals; Prefs get prefs; Tdee? get tdee;
/// Create a copy of UserProfile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserProfileCopyWith<UserProfile> get copyWith => _$UserProfileCopyWithImpl<UserProfile>(this as UserProfile, _$identity);

  /// Serializes this UserProfile to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UserProfile&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.birthYear, birthYear) || other.birthYear == birthYear)&&(identical(other.heightCm, heightCm) || other.heightCm == heightCm)&&(identical(other.sex, sex) || other.sex == sex)&&(identical(other.activityLevel, activityLevel) || other.activityLevel == activityLevel)&&(identical(other.intent, intent) || other.intent == intent)&&(identical(other.onboarded, onboarded) || other.onboarded == onboarded)&&(identical(other.goals, goals) || other.goals == goals)&&(identical(other.prefs, prefs) || other.prefs == prefs)&&(identical(other.tdee, tdee) || other.tdee == tdee));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,displayName,birthYear,heightCm,sex,activityLevel,intent,onboarded,goals,prefs,tdee);

@override
String toString() {
  return 'UserProfile(displayName: $displayName, birthYear: $birthYear, heightCm: $heightCm, sex: $sex, activityLevel: $activityLevel, intent: $intent, onboarded: $onboarded, goals: $goals, prefs: $prefs, tdee: $tdee)';
}


}

/// @nodoc
abstract mixin class $UserProfileCopyWith<$Res>  {
  factory $UserProfileCopyWith(UserProfile value, $Res Function(UserProfile) _then) = _$UserProfileCopyWithImpl;
@useResult
$Res call({
 String? displayName, int? birthYear, double? heightCm, String? sex, String? activityLevel, String? intent, bool onboarded, Goals? goals, Prefs prefs, Tdee? tdee
});


$GoalsCopyWith<$Res>? get goals;$PrefsCopyWith<$Res> get prefs;$TdeeCopyWith<$Res>? get tdee;

}
/// @nodoc
class _$UserProfileCopyWithImpl<$Res>
    implements $UserProfileCopyWith<$Res> {
  _$UserProfileCopyWithImpl(this._self, this._then);

  final UserProfile _self;
  final $Res Function(UserProfile) _then;

/// Create a copy of UserProfile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? displayName = freezed,Object? birthYear = freezed,Object? heightCm = freezed,Object? sex = freezed,Object? activityLevel = freezed,Object? intent = freezed,Object? onboarded = null,Object? goals = freezed,Object? prefs = null,Object? tdee = freezed,}) {
  return _then(_self.copyWith(
displayName: freezed == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String?,birthYear: freezed == birthYear ? _self.birthYear : birthYear // ignore: cast_nullable_to_non_nullable
as int?,heightCm: freezed == heightCm ? _self.heightCm : heightCm // ignore: cast_nullable_to_non_nullable
as double?,sex: freezed == sex ? _self.sex : sex // ignore: cast_nullable_to_non_nullable
as String?,activityLevel: freezed == activityLevel ? _self.activityLevel : activityLevel // ignore: cast_nullable_to_non_nullable
as String?,intent: freezed == intent ? _self.intent : intent // ignore: cast_nullable_to_non_nullable
as String?,onboarded: null == onboarded ? _self.onboarded : onboarded // ignore: cast_nullable_to_non_nullable
as bool,goals: freezed == goals ? _self.goals : goals // ignore: cast_nullable_to_non_nullable
as Goals?,prefs: null == prefs ? _self.prefs : prefs // ignore: cast_nullable_to_non_nullable
as Prefs,tdee: freezed == tdee ? _self.tdee : tdee // ignore: cast_nullable_to_non_nullable
as Tdee?,
  ));
}
/// Create a copy of UserProfile
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GoalsCopyWith<$Res>? get goals {
    if (_self.goals == null) {
    return null;
  }

  return $GoalsCopyWith<$Res>(_self.goals!, (value) {
    return _then(_self.copyWith(goals: value));
  });
}/// Create a copy of UserProfile
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PrefsCopyWith<$Res> get prefs {
  
  return $PrefsCopyWith<$Res>(_self.prefs, (value) {
    return _then(_self.copyWith(prefs: value));
  });
}/// Create a copy of UserProfile
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TdeeCopyWith<$Res>? get tdee {
    if (_self.tdee == null) {
    return null;
  }

  return $TdeeCopyWith<$Res>(_self.tdee!, (value) {
    return _then(_self.copyWith(tdee: value));
  });
}
}


/// Adds pattern-matching-related methods to [UserProfile].
extension UserProfilePatterns on UserProfile {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UserProfile value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UserProfile() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UserProfile value)  $default,){
final _that = this;
switch (_that) {
case _UserProfile():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UserProfile value)?  $default,){
final _that = this;
switch (_that) {
case _UserProfile() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? displayName,  int? birthYear,  double? heightCm,  String? sex,  String? activityLevel,  String? intent,  bool onboarded,  Goals? goals,  Prefs prefs,  Tdee? tdee)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UserProfile() when $default != null:
return $default(_that.displayName,_that.birthYear,_that.heightCm,_that.sex,_that.activityLevel,_that.intent,_that.onboarded,_that.goals,_that.prefs,_that.tdee);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? displayName,  int? birthYear,  double? heightCm,  String? sex,  String? activityLevel,  String? intent,  bool onboarded,  Goals? goals,  Prefs prefs,  Tdee? tdee)  $default,) {final _that = this;
switch (_that) {
case _UserProfile():
return $default(_that.displayName,_that.birthYear,_that.heightCm,_that.sex,_that.activityLevel,_that.intent,_that.onboarded,_that.goals,_that.prefs,_that.tdee);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? displayName,  int? birthYear,  double? heightCm,  String? sex,  String? activityLevel,  String? intent,  bool onboarded,  Goals? goals,  Prefs prefs,  Tdee? tdee)?  $default,) {final _that = this;
switch (_that) {
case _UserProfile() when $default != null:
return $default(_that.displayName,_that.birthYear,_that.heightCm,_that.sex,_that.activityLevel,_that.intent,_that.onboarded,_that.goals,_that.prefs,_that.tdee);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UserProfile extends UserProfile {
  const _UserProfile({this.displayName, this.birthYear, this.heightCm, this.sex, this.activityLevel, this.intent, this.onboarded = false, this.goals, this.prefs = const Prefs(), this.tdee}): super._();
  factory _UserProfile.fromJson(Map<String, dynamic> json) => _$UserProfileFromJson(json);

@override final  String? displayName;
@override final  int? birthYear;
@override final  double? heightCm;
@override final  String? sex;
@override final  String? activityLevel;
@override final  String? intent;
@override@JsonKey() final  bool onboarded;
@override final  Goals? goals;
@override@JsonKey() final  Prefs prefs;
@override final  Tdee? tdee;

/// Create a copy of UserProfile
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserProfileCopyWith<_UserProfile> get copyWith => __$UserProfileCopyWithImpl<_UserProfile>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UserProfileToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _UserProfile&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.birthYear, birthYear) || other.birthYear == birthYear)&&(identical(other.heightCm, heightCm) || other.heightCm == heightCm)&&(identical(other.sex, sex) || other.sex == sex)&&(identical(other.activityLevel, activityLevel) || other.activityLevel == activityLevel)&&(identical(other.intent, intent) || other.intent == intent)&&(identical(other.onboarded, onboarded) || other.onboarded == onboarded)&&(identical(other.goals, goals) || other.goals == goals)&&(identical(other.prefs, prefs) || other.prefs == prefs)&&(identical(other.tdee, tdee) || other.tdee == tdee));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,displayName,birthYear,heightCm,sex,activityLevel,intent,onboarded,goals,prefs,tdee);

@override
String toString() {
  return 'UserProfile(displayName: $displayName, birthYear: $birthYear, heightCm: $heightCm, sex: $sex, activityLevel: $activityLevel, intent: $intent, onboarded: $onboarded, goals: $goals, prefs: $prefs, tdee: $tdee)';
}


}

/// @nodoc
abstract mixin class _$UserProfileCopyWith<$Res> implements $UserProfileCopyWith<$Res> {
  factory _$UserProfileCopyWith(_UserProfile value, $Res Function(_UserProfile) _then) = __$UserProfileCopyWithImpl;
@override @useResult
$Res call({
 String? displayName, int? birthYear, double? heightCm, String? sex, String? activityLevel, String? intent, bool onboarded, Goals? goals, Prefs prefs, Tdee? tdee
});


@override $GoalsCopyWith<$Res>? get goals;@override $PrefsCopyWith<$Res> get prefs;@override $TdeeCopyWith<$Res>? get tdee;

}
/// @nodoc
class __$UserProfileCopyWithImpl<$Res>
    implements _$UserProfileCopyWith<$Res> {
  __$UserProfileCopyWithImpl(this._self, this._then);

  final _UserProfile _self;
  final $Res Function(_UserProfile) _then;

/// Create a copy of UserProfile
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? displayName = freezed,Object? birthYear = freezed,Object? heightCm = freezed,Object? sex = freezed,Object? activityLevel = freezed,Object? intent = freezed,Object? onboarded = null,Object? goals = freezed,Object? prefs = null,Object? tdee = freezed,}) {
  return _then(_UserProfile(
displayName: freezed == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String?,birthYear: freezed == birthYear ? _self.birthYear : birthYear // ignore: cast_nullable_to_non_nullable
as int?,heightCm: freezed == heightCm ? _self.heightCm : heightCm // ignore: cast_nullable_to_non_nullable
as double?,sex: freezed == sex ? _self.sex : sex // ignore: cast_nullable_to_non_nullable
as String?,activityLevel: freezed == activityLevel ? _self.activityLevel : activityLevel // ignore: cast_nullable_to_non_nullable
as String?,intent: freezed == intent ? _self.intent : intent // ignore: cast_nullable_to_non_nullable
as String?,onboarded: null == onboarded ? _self.onboarded : onboarded // ignore: cast_nullable_to_non_nullable
as bool,goals: freezed == goals ? _self.goals : goals // ignore: cast_nullable_to_non_nullable
as Goals?,prefs: null == prefs ? _self.prefs : prefs // ignore: cast_nullable_to_non_nullable
as Prefs,tdee: freezed == tdee ? _self.tdee : tdee // ignore: cast_nullable_to_non_nullable
as Tdee?,
  ));
}

/// Create a copy of UserProfile
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GoalsCopyWith<$Res>? get goals {
    if (_self.goals == null) {
    return null;
  }

  return $GoalsCopyWith<$Res>(_self.goals!, (value) {
    return _then(_self.copyWith(goals: value));
  });
}/// Create a copy of UserProfile
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PrefsCopyWith<$Res> get prefs {
  
  return $PrefsCopyWith<$Res>(_self.prefs, (value) {
    return _then(_self.copyWith(prefs: value));
  });
}/// Create a copy of UserProfile
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TdeeCopyWith<$Res>? get tdee {
    if (_self.tdee == null) {
    return null;
  }

  return $TdeeCopyWith<$Res>(_self.tdee!, (value) {
    return _then(_self.copyWith(tdee: value));
  });
}
}


/// @nodoc
mixin _$Entry {

@JsonKey(includeToJson: false) String get id; String get date; String get meal; String get name; double get servings; double get calories;@NutrientsConverter() Map<String, double> get nutrients; String? get recipeId; String? get location; String? get servingSize; bool get planned; String? get source;@TimestampConverter() DateTime? get loggedAt;
/// Create a copy of Entry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EntryCopyWith<Entry> get copyWith => _$EntryCopyWithImpl<Entry>(this as Entry, _$identity);

  /// Serializes this Entry to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Entry&&(identical(other.id, id) || other.id == id)&&(identical(other.date, date) || other.date == date)&&(identical(other.meal, meal) || other.meal == meal)&&(identical(other.name, name) || other.name == name)&&(identical(other.servings, servings) || other.servings == servings)&&(identical(other.calories, calories) || other.calories == calories)&&const DeepCollectionEquality().equals(other.nutrients, nutrients)&&(identical(other.recipeId, recipeId) || other.recipeId == recipeId)&&(identical(other.location, location) || other.location == location)&&(identical(other.servingSize, servingSize) || other.servingSize == servingSize)&&(identical(other.planned, planned) || other.planned == planned)&&(identical(other.source, source) || other.source == source)&&(identical(other.loggedAt, loggedAt) || other.loggedAt == loggedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,date,meal,name,servings,calories,const DeepCollectionEquality().hash(nutrients),recipeId,location,servingSize,planned,source,loggedAt);

@override
String toString() {
  return 'Entry(id: $id, date: $date, meal: $meal, name: $name, servings: $servings, calories: $calories, nutrients: $nutrients, recipeId: $recipeId, location: $location, servingSize: $servingSize, planned: $planned, source: $source, loggedAt: $loggedAt)';
}


}

/// @nodoc
abstract mixin class $EntryCopyWith<$Res>  {
  factory $EntryCopyWith(Entry value, $Res Function(Entry) _then) = _$EntryCopyWithImpl;
@useResult
$Res call({
@JsonKey(includeToJson: false) String id, String date, String meal, String name, double servings, double calories,@NutrientsConverter() Map<String, double> nutrients, String? recipeId, String? location, String? servingSize, bool planned, String? source,@TimestampConverter() DateTime? loggedAt
});




}
/// @nodoc
class _$EntryCopyWithImpl<$Res>
    implements $EntryCopyWith<$Res> {
  _$EntryCopyWithImpl(this._self, this._then);

  final Entry _self;
  final $Res Function(Entry) _then;

/// Create a copy of Entry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? date = null,Object? meal = null,Object? name = null,Object? servings = null,Object? calories = null,Object? nutrients = null,Object? recipeId = freezed,Object? location = freezed,Object? servingSize = freezed,Object? planned = null,Object? source = freezed,Object? loggedAt = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as String,meal: null == meal ? _self.meal : meal // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,servings: null == servings ? _self.servings : servings // ignore: cast_nullable_to_non_nullable
as double,calories: null == calories ? _self.calories : calories // ignore: cast_nullable_to_non_nullable
as double,nutrients: null == nutrients ? _self.nutrients : nutrients // ignore: cast_nullable_to_non_nullable
as Map<String, double>,recipeId: freezed == recipeId ? _self.recipeId : recipeId // ignore: cast_nullable_to_non_nullable
as String?,location: freezed == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String?,servingSize: freezed == servingSize ? _self.servingSize : servingSize // ignore: cast_nullable_to_non_nullable
as String?,planned: null == planned ? _self.planned : planned // ignore: cast_nullable_to_non_nullable
as bool,source: freezed == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String?,loggedAt: freezed == loggedAt ? _self.loggedAt : loggedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [Entry].
extension EntryPatterns on Entry {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Entry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Entry() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Entry value)  $default,){
final _that = this;
switch (_that) {
case _Entry():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Entry value)?  $default,){
final _that = this;
switch (_that) {
case _Entry() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(includeToJson: false)  String id,  String date,  String meal,  String name,  double servings,  double calories, @NutrientsConverter()  Map<String, double> nutrients,  String? recipeId,  String? location,  String? servingSize,  bool planned,  String? source, @TimestampConverter()  DateTime? loggedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Entry() when $default != null:
return $default(_that.id,_that.date,_that.meal,_that.name,_that.servings,_that.calories,_that.nutrients,_that.recipeId,_that.location,_that.servingSize,_that.planned,_that.source,_that.loggedAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(includeToJson: false)  String id,  String date,  String meal,  String name,  double servings,  double calories, @NutrientsConverter()  Map<String, double> nutrients,  String? recipeId,  String? location,  String? servingSize,  bool planned,  String? source, @TimestampConverter()  DateTime? loggedAt)  $default,) {final _that = this;
switch (_that) {
case _Entry():
return $default(_that.id,_that.date,_that.meal,_that.name,_that.servings,_that.calories,_that.nutrients,_that.recipeId,_that.location,_that.servingSize,_that.planned,_that.source,_that.loggedAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(includeToJson: false)  String id,  String date,  String meal,  String name,  double servings,  double calories, @NutrientsConverter()  Map<String, double> nutrients,  String? recipeId,  String? location,  String? servingSize,  bool planned,  String? source, @TimestampConverter()  DateTime? loggedAt)?  $default,) {final _that = this;
switch (_that) {
case _Entry() when $default != null:
return $default(_that.id,_that.date,_that.meal,_that.name,_that.servings,_that.calories,_that.nutrients,_that.recipeId,_that.location,_that.servingSize,_that.planned,_that.source,_that.loggedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Entry extends Entry {
  const _Entry({@JsonKey(includeToJson: false) this.id = '', required this.date, required this.meal, required this.name, this.servings = 1, this.calories = 0, @NutrientsConverter() final  Map<String, double> nutrients = const {}, this.recipeId, this.location, this.servingSize, this.planned = false, this.source, @TimestampConverter() this.loggedAt}): _nutrients = nutrients,super._();
  factory _Entry.fromJson(Map<String, dynamic> json) => _$EntryFromJson(json);

@override@JsonKey(includeToJson: false) final  String id;
@override final  String date;
@override final  String meal;
@override final  String name;
@override@JsonKey() final  double servings;
@override@JsonKey() final  double calories;
 final  Map<String, double> _nutrients;
@override@JsonKey()@NutrientsConverter() Map<String, double> get nutrients {
  if (_nutrients is EqualUnmodifiableMapView) return _nutrients;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_nutrients);
}

@override final  String? recipeId;
@override final  String? location;
@override final  String? servingSize;
@override@JsonKey() final  bool planned;
@override final  String? source;
@override@TimestampConverter() final  DateTime? loggedAt;

/// Create a copy of Entry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EntryCopyWith<_Entry> get copyWith => __$EntryCopyWithImpl<_Entry>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EntryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Entry&&(identical(other.id, id) || other.id == id)&&(identical(other.date, date) || other.date == date)&&(identical(other.meal, meal) || other.meal == meal)&&(identical(other.name, name) || other.name == name)&&(identical(other.servings, servings) || other.servings == servings)&&(identical(other.calories, calories) || other.calories == calories)&&const DeepCollectionEquality().equals(other._nutrients, _nutrients)&&(identical(other.recipeId, recipeId) || other.recipeId == recipeId)&&(identical(other.location, location) || other.location == location)&&(identical(other.servingSize, servingSize) || other.servingSize == servingSize)&&(identical(other.planned, planned) || other.planned == planned)&&(identical(other.source, source) || other.source == source)&&(identical(other.loggedAt, loggedAt) || other.loggedAt == loggedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,date,meal,name,servings,calories,const DeepCollectionEquality().hash(_nutrients),recipeId,location,servingSize,planned,source,loggedAt);

@override
String toString() {
  return 'Entry(id: $id, date: $date, meal: $meal, name: $name, servings: $servings, calories: $calories, nutrients: $nutrients, recipeId: $recipeId, location: $location, servingSize: $servingSize, planned: $planned, source: $source, loggedAt: $loggedAt)';
}


}

/// @nodoc
abstract mixin class _$EntryCopyWith<$Res> implements $EntryCopyWith<$Res> {
  factory _$EntryCopyWith(_Entry value, $Res Function(_Entry) _then) = __$EntryCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(includeToJson: false) String id, String date, String meal, String name, double servings, double calories,@NutrientsConverter() Map<String, double> nutrients, String? recipeId, String? location, String? servingSize, bool planned, String? source,@TimestampConverter() DateTime? loggedAt
});




}
/// @nodoc
class __$EntryCopyWithImpl<$Res>
    implements _$EntryCopyWith<$Res> {
  __$EntryCopyWithImpl(this._self, this._then);

  final _Entry _self;
  final $Res Function(_Entry) _then;

/// Create a copy of Entry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? date = null,Object? meal = null,Object? name = null,Object? servings = null,Object? calories = null,Object? nutrients = null,Object? recipeId = freezed,Object? location = freezed,Object? servingSize = freezed,Object? planned = null,Object? source = freezed,Object? loggedAt = freezed,}) {
  return _then(_Entry(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as String,meal: null == meal ? _self.meal : meal // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,servings: null == servings ? _self.servings : servings // ignore: cast_nullable_to_non_nullable
as double,calories: null == calories ? _self.calories : calories // ignore: cast_nullable_to_non_nullable
as double,nutrients: null == nutrients ? _self._nutrients : nutrients // ignore: cast_nullable_to_non_nullable
as Map<String, double>,recipeId: freezed == recipeId ? _self.recipeId : recipeId // ignore: cast_nullable_to_non_nullable
as String?,location: freezed == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String?,servingSize: freezed == servingSize ? _self.servingSize : servingSize // ignore: cast_nullable_to_non_nullable
as String?,planned: null == planned ? _self.planned : planned // ignore: cast_nullable_to_non_nullable
as bool,source: freezed == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String?,loggedAt: freezed == loggedAt ? _self.loggedAt : loggedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$DayTotals {

@JsonKey(includeToJson: false) String get id; double get calories;@NutrientsConverter() Map<String, double> get nutrients;@StringListConverter() List<String> get partial;@NutrientsConverter() Map<String, double> get meals; int get entries; int get planned;
/// Create a copy of DayTotals
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DayTotalsCopyWith<DayTotals> get copyWith => _$DayTotalsCopyWithImpl<DayTotals>(this as DayTotals, _$identity);

  /// Serializes this DayTotals to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DayTotals&&(identical(other.id, id) || other.id == id)&&(identical(other.calories, calories) || other.calories == calories)&&const DeepCollectionEquality().equals(other.nutrients, nutrients)&&const DeepCollectionEquality().equals(other.partial, partial)&&const DeepCollectionEquality().equals(other.meals, meals)&&(identical(other.entries, entries) || other.entries == entries)&&(identical(other.planned, planned) || other.planned == planned));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,calories,const DeepCollectionEquality().hash(nutrients),const DeepCollectionEquality().hash(partial),const DeepCollectionEquality().hash(meals),entries,planned);

@override
String toString() {
  return 'DayTotals(id: $id, calories: $calories, nutrients: $nutrients, partial: $partial, meals: $meals, entries: $entries, planned: $planned)';
}


}

/// @nodoc
abstract mixin class $DayTotalsCopyWith<$Res>  {
  factory $DayTotalsCopyWith(DayTotals value, $Res Function(DayTotals) _then) = _$DayTotalsCopyWithImpl;
@useResult
$Res call({
@JsonKey(includeToJson: false) String id, double calories,@NutrientsConverter() Map<String, double> nutrients,@StringListConverter() List<String> partial,@NutrientsConverter() Map<String, double> meals, int entries, int planned
});




}
/// @nodoc
class _$DayTotalsCopyWithImpl<$Res>
    implements $DayTotalsCopyWith<$Res> {
  _$DayTotalsCopyWithImpl(this._self, this._then);

  final DayTotals _self;
  final $Res Function(DayTotals) _then;

/// Create a copy of DayTotals
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? calories = null,Object? nutrients = null,Object? partial = null,Object? meals = null,Object? entries = null,Object? planned = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,calories: null == calories ? _self.calories : calories // ignore: cast_nullable_to_non_nullable
as double,nutrients: null == nutrients ? _self.nutrients : nutrients // ignore: cast_nullable_to_non_nullable
as Map<String, double>,partial: null == partial ? _self.partial : partial // ignore: cast_nullable_to_non_nullable
as List<String>,meals: null == meals ? _self.meals : meals // ignore: cast_nullable_to_non_nullable
as Map<String, double>,entries: null == entries ? _self.entries : entries // ignore: cast_nullable_to_non_nullable
as int,planned: null == planned ? _self.planned : planned // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [DayTotals].
extension DayTotalsPatterns on DayTotals {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DayTotals value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DayTotals() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DayTotals value)  $default,){
final _that = this;
switch (_that) {
case _DayTotals():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DayTotals value)?  $default,){
final _that = this;
switch (_that) {
case _DayTotals() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(includeToJson: false)  String id,  double calories, @NutrientsConverter()  Map<String, double> nutrients, @StringListConverter()  List<String> partial, @NutrientsConverter()  Map<String, double> meals,  int entries,  int planned)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DayTotals() when $default != null:
return $default(_that.id,_that.calories,_that.nutrients,_that.partial,_that.meals,_that.entries,_that.planned);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(includeToJson: false)  String id,  double calories, @NutrientsConverter()  Map<String, double> nutrients, @StringListConverter()  List<String> partial, @NutrientsConverter()  Map<String, double> meals,  int entries,  int planned)  $default,) {final _that = this;
switch (_that) {
case _DayTotals():
return $default(_that.id,_that.calories,_that.nutrients,_that.partial,_that.meals,_that.entries,_that.planned);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(includeToJson: false)  String id,  double calories, @NutrientsConverter()  Map<String, double> nutrients, @StringListConverter()  List<String> partial, @NutrientsConverter()  Map<String, double> meals,  int entries,  int planned)?  $default,) {final _that = this;
switch (_that) {
case _DayTotals() when $default != null:
return $default(_that.id,_that.calories,_that.nutrients,_that.partial,_that.meals,_that.entries,_that.planned);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DayTotals extends DayTotals {
  const _DayTotals({@JsonKey(includeToJson: false) this.id = '', this.calories = 0, @NutrientsConverter() final  Map<String, double> nutrients = const {}, @StringListConverter() final  List<String> partial = const [], @NutrientsConverter() final  Map<String, double> meals = const {}, this.entries = 0, this.planned = 0}): _nutrients = nutrients,_partial = partial,_meals = meals,super._();
  factory _DayTotals.fromJson(Map<String, dynamic> json) => _$DayTotalsFromJson(json);

@override@JsonKey(includeToJson: false) final  String id;
@override@JsonKey() final  double calories;
 final  Map<String, double> _nutrients;
@override@JsonKey()@NutrientsConverter() Map<String, double> get nutrients {
  if (_nutrients is EqualUnmodifiableMapView) return _nutrients;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_nutrients);
}

 final  List<String> _partial;
@override@JsonKey()@StringListConverter() List<String> get partial {
  if (_partial is EqualUnmodifiableListView) return _partial;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_partial);
}

 final  Map<String, double> _meals;
@override@JsonKey()@NutrientsConverter() Map<String, double> get meals {
  if (_meals is EqualUnmodifiableMapView) return _meals;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_meals);
}

@override@JsonKey() final  int entries;
@override@JsonKey() final  int planned;

/// Create a copy of DayTotals
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DayTotalsCopyWith<_DayTotals> get copyWith => __$DayTotalsCopyWithImpl<_DayTotals>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DayTotalsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DayTotals&&(identical(other.id, id) || other.id == id)&&(identical(other.calories, calories) || other.calories == calories)&&const DeepCollectionEquality().equals(other._nutrients, _nutrients)&&const DeepCollectionEquality().equals(other._partial, _partial)&&const DeepCollectionEquality().equals(other._meals, _meals)&&(identical(other.entries, entries) || other.entries == entries)&&(identical(other.planned, planned) || other.planned == planned));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,calories,const DeepCollectionEquality().hash(_nutrients),const DeepCollectionEquality().hash(_partial),const DeepCollectionEquality().hash(_meals),entries,planned);

@override
String toString() {
  return 'DayTotals(id: $id, calories: $calories, nutrients: $nutrients, partial: $partial, meals: $meals, entries: $entries, planned: $planned)';
}


}

/// @nodoc
abstract mixin class _$DayTotalsCopyWith<$Res> implements $DayTotalsCopyWith<$Res> {
  factory _$DayTotalsCopyWith(_DayTotals value, $Res Function(_DayTotals) _then) = __$DayTotalsCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(includeToJson: false) String id, double calories,@NutrientsConverter() Map<String, double> nutrients,@StringListConverter() List<String> partial,@NutrientsConverter() Map<String, double> meals, int entries, int planned
});




}
/// @nodoc
class __$DayTotalsCopyWithImpl<$Res>
    implements _$DayTotalsCopyWith<$Res> {
  __$DayTotalsCopyWithImpl(this._self, this._then);

  final _DayTotals _self;
  final $Res Function(_DayTotals) _then;

/// Create a copy of DayTotals
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? calories = null,Object? nutrients = null,Object? partial = null,Object? meals = null,Object? entries = null,Object? planned = null,}) {
  return _then(_DayTotals(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,calories: null == calories ? _self.calories : calories // ignore: cast_nullable_to_non_nullable
as double,nutrients: null == nutrients ? _self._nutrients : nutrients // ignore: cast_nullable_to_non_nullable
as Map<String, double>,partial: null == partial ? _self._partial : partial // ignore: cast_nullable_to_non_nullable
as List<String>,meals: null == meals ? _self._meals : meals // ignore: cast_nullable_to_non_nullable
as Map<String, double>,entries: null == entries ? _self.entries : entries // ignore: cast_nullable_to_non_nullable
as int,planned: null == planned ? _self.planned : planned // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$Favorite {

@JsonKey(includeToJson: false) String get id; String get name; String? get recipeId; String? get location; String? get source;@TimestampConverter() DateTime? get addedAt;
/// Create a copy of Favorite
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FavoriteCopyWith<Favorite> get copyWith => _$FavoriteCopyWithImpl<Favorite>(this as Favorite, _$identity);

  /// Serializes this Favorite to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Favorite&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.recipeId, recipeId) || other.recipeId == recipeId)&&(identical(other.location, location) || other.location == location)&&(identical(other.source, source) || other.source == source)&&(identical(other.addedAt, addedAt) || other.addedAt == addedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,recipeId,location,source,addedAt);

@override
String toString() {
  return 'Favorite(id: $id, name: $name, recipeId: $recipeId, location: $location, source: $source, addedAt: $addedAt)';
}


}

/// @nodoc
abstract mixin class $FavoriteCopyWith<$Res>  {
  factory $FavoriteCopyWith(Favorite value, $Res Function(Favorite) _then) = _$FavoriteCopyWithImpl;
@useResult
$Res call({
@JsonKey(includeToJson: false) String id, String name, String? recipeId, String? location, String? source,@TimestampConverter() DateTime? addedAt
});




}
/// @nodoc
class _$FavoriteCopyWithImpl<$Res>
    implements $FavoriteCopyWith<$Res> {
  _$FavoriteCopyWithImpl(this._self, this._then);

  final Favorite _self;
  final $Res Function(Favorite) _then;

/// Create a copy of Favorite
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? recipeId = freezed,Object? location = freezed,Object? source = freezed,Object? addedAt = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,recipeId: freezed == recipeId ? _self.recipeId : recipeId // ignore: cast_nullable_to_non_nullable
as String?,location: freezed == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String?,source: freezed == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String?,addedAt: freezed == addedAt ? _self.addedAt : addedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [Favorite].
extension FavoritePatterns on Favorite {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Favorite value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Favorite() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Favorite value)  $default,){
final _that = this;
switch (_that) {
case _Favorite():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Favorite value)?  $default,){
final _that = this;
switch (_that) {
case _Favorite() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(includeToJson: false)  String id,  String name,  String? recipeId,  String? location,  String? source, @TimestampConverter()  DateTime? addedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Favorite() when $default != null:
return $default(_that.id,_that.name,_that.recipeId,_that.location,_that.source,_that.addedAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(includeToJson: false)  String id,  String name,  String? recipeId,  String? location,  String? source, @TimestampConverter()  DateTime? addedAt)  $default,) {final _that = this;
switch (_that) {
case _Favorite():
return $default(_that.id,_that.name,_that.recipeId,_that.location,_that.source,_that.addedAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(includeToJson: false)  String id,  String name,  String? recipeId,  String? location,  String? source, @TimestampConverter()  DateTime? addedAt)?  $default,) {final _that = this;
switch (_that) {
case _Favorite() when $default != null:
return $default(_that.id,_that.name,_that.recipeId,_that.location,_that.source,_that.addedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Favorite implements Favorite {
  const _Favorite({@JsonKey(includeToJson: false) this.id = '', required this.name, this.recipeId, this.location, this.source, @TimestampConverter() this.addedAt});
  factory _Favorite.fromJson(Map<String, dynamic> json) => _$FavoriteFromJson(json);

@override@JsonKey(includeToJson: false) final  String id;
@override final  String name;
@override final  String? recipeId;
@override final  String? location;
@override final  String? source;
@override@TimestampConverter() final  DateTime? addedAt;

/// Create a copy of Favorite
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FavoriteCopyWith<_Favorite> get copyWith => __$FavoriteCopyWithImpl<_Favorite>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FavoriteToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Favorite&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.recipeId, recipeId) || other.recipeId == recipeId)&&(identical(other.location, location) || other.location == location)&&(identical(other.source, source) || other.source == source)&&(identical(other.addedAt, addedAt) || other.addedAt == addedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,recipeId,location,source,addedAt);

@override
String toString() {
  return 'Favorite(id: $id, name: $name, recipeId: $recipeId, location: $location, source: $source, addedAt: $addedAt)';
}


}

/// @nodoc
abstract mixin class _$FavoriteCopyWith<$Res> implements $FavoriteCopyWith<$Res> {
  factory _$FavoriteCopyWith(_Favorite value, $Res Function(_Favorite) _then) = __$FavoriteCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(includeToJson: false) String id, String name, String? recipeId, String? location, String? source,@TimestampConverter() DateTime? addedAt
});




}
/// @nodoc
class __$FavoriteCopyWithImpl<$Res>
    implements _$FavoriteCopyWith<$Res> {
  __$FavoriteCopyWithImpl(this._self, this._then);

  final _Favorite _self;
  final $Res Function(_Favorite) _then;

/// Create a copy of Favorite
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? recipeId = freezed,Object? location = freezed,Object? source = freezed,Object? addedAt = freezed,}) {
  return _then(_Favorite(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,recipeId: freezed == recipeId ? _self.recipeId : recipeId // ignore: cast_nullable_to_non_nullable
as String?,location: freezed == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String?,source: freezed == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String?,addedAt: freezed == addedAt ? _self.addedAt : addedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$WeighIn {

@JsonKey(includeToJson: false) String get id; double get kg;@TimestampConverter() DateTime? get loggedAt;
/// Create a copy of WeighIn
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WeighInCopyWith<WeighIn> get copyWith => _$WeighInCopyWithImpl<WeighIn>(this as WeighIn, _$identity);

  /// Serializes this WeighIn to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WeighIn&&(identical(other.id, id) || other.id == id)&&(identical(other.kg, kg) || other.kg == kg)&&(identical(other.loggedAt, loggedAt) || other.loggedAt == loggedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,kg,loggedAt);

@override
String toString() {
  return 'WeighIn(id: $id, kg: $kg, loggedAt: $loggedAt)';
}


}

/// @nodoc
abstract mixin class $WeighInCopyWith<$Res>  {
  factory $WeighInCopyWith(WeighIn value, $Res Function(WeighIn) _then) = _$WeighInCopyWithImpl;
@useResult
$Res call({
@JsonKey(includeToJson: false) String id, double kg,@TimestampConverter() DateTime? loggedAt
});




}
/// @nodoc
class _$WeighInCopyWithImpl<$Res>
    implements $WeighInCopyWith<$Res> {
  _$WeighInCopyWithImpl(this._self, this._then);

  final WeighIn _self;
  final $Res Function(WeighIn) _then;

/// Create a copy of WeighIn
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? kg = null,Object? loggedAt = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,kg: null == kg ? _self.kg : kg // ignore: cast_nullable_to_non_nullable
as double,loggedAt: freezed == loggedAt ? _self.loggedAt : loggedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [WeighIn].
extension WeighInPatterns on WeighIn {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WeighIn value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WeighIn() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WeighIn value)  $default,){
final _that = this;
switch (_that) {
case _WeighIn():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WeighIn value)?  $default,){
final _that = this;
switch (_that) {
case _WeighIn() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(includeToJson: false)  String id,  double kg, @TimestampConverter()  DateTime? loggedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WeighIn() when $default != null:
return $default(_that.id,_that.kg,_that.loggedAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(includeToJson: false)  String id,  double kg, @TimestampConverter()  DateTime? loggedAt)  $default,) {final _that = this;
switch (_that) {
case _WeighIn():
return $default(_that.id,_that.kg,_that.loggedAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(includeToJson: false)  String id,  double kg, @TimestampConverter()  DateTime? loggedAt)?  $default,) {final _that = this;
switch (_that) {
case _WeighIn() when $default != null:
return $default(_that.id,_that.kg,_that.loggedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _WeighIn extends WeighIn {
  const _WeighIn({@JsonKey(includeToJson: false) this.id = '', required this.kg, @TimestampConverter() this.loggedAt}): super._();
  factory _WeighIn.fromJson(Map<String, dynamic> json) => _$WeighInFromJson(json);

@override@JsonKey(includeToJson: false) final  String id;
@override final  double kg;
@override@TimestampConverter() final  DateTime? loggedAt;

/// Create a copy of WeighIn
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WeighInCopyWith<_WeighIn> get copyWith => __$WeighInCopyWithImpl<_WeighIn>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WeighInToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _WeighIn&&(identical(other.id, id) || other.id == id)&&(identical(other.kg, kg) || other.kg == kg)&&(identical(other.loggedAt, loggedAt) || other.loggedAt == loggedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,kg,loggedAt);

@override
String toString() {
  return 'WeighIn(id: $id, kg: $kg, loggedAt: $loggedAt)';
}


}

/// @nodoc
abstract mixin class _$WeighInCopyWith<$Res> implements $WeighInCopyWith<$Res> {
  factory _$WeighInCopyWith(_WeighIn value, $Res Function(_WeighIn) _then) = __$WeighInCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(includeToJson: false) String id, double kg,@TimestampConverter() DateTime? loggedAt
});




}
/// @nodoc
class __$WeighInCopyWithImpl<$Res>
    implements _$WeighInCopyWith<$Res> {
  __$WeighInCopyWithImpl(this._self, this._then);

  final _WeighIn _self;
  final $Res Function(_WeighIn) _then;

/// Create a copy of WeighIn
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? kg = null,Object? loggedAt = freezed,}) {
  return _then(_WeighIn(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,kg: null == kg ? _self.kg : kg // ignore: cast_nullable_to_non_nullable
as double,loggedAt: freezed == loggedAt ? _self.loggedAt : loggedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$CustomFood {

@JsonKey(includeToJson: false) String get id; String get name; double get calories;@NutrientsConverter() Map<String, double> get nutrients; String? get servingSize;
/// Create a copy of CustomFood
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CustomFoodCopyWith<CustomFood> get copyWith => _$CustomFoodCopyWithImpl<CustomFood>(this as CustomFood, _$identity);

  /// Serializes this CustomFood to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CustomFood&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.calories, calories) || other.calories == calories)&&const DeepCollectionEquality().equals(other.nutrients, nutrients)&&(identical(other.servingSize, servingSize) || other.servingSize == servingSize));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,calories,const DeepCollectionEquality().hash(nutrients),servingSize);

@override
String toString() {
  return 'CustomFood(id: $id, name: $name, calories: $calories, nutrients: $nutrients, servingSize: $servingSize)';
}


}

/// @nodoc
abstract mixin class $CustomFoodCopyWith<$Res>  {
  factory $CustomFoodCopyWith(CustomFood value, $Res Function(CustomFood) _then) = _$CustomFoodCopyWithImpl;
@useResult
$Res call({
@JsonKey(includeToJson: false) String id, String name, double calories,@NutrientsConverter() Map<String, double> nutrients, String? servingSize
});




}
/// @nodoc
class _$CustomFoodCopyWithImpl<$Res>
    implements $CustomFoodCopyWith<$Res> {
  _$CustomFoodCopyWithImpl(this._self, this._then);

  final CustomFood _self;
  final $Res Function(CustomFood) _then;

/// Create a copy of CustomFood
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? calories = null,Object? nutrients = null,Object? servingSize = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,calories: null == calories ? _self.calories : calories // ignore: cast_nullable_to_non_nullable
as double,nutrients: null == nutrients ? _self.nutrients : nutrients // ignore: cast_nullable_to_non_nullable
as Map<String, double>,servingSize: freezed == servingSize ? _self.servingSize : servingSize // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [CustomFood].
extension CustomFoodPatterns on CustomFood {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CustomFood value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CustomFood() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CustomFood value)  $default,){
final _that = this;
switch (_that) {
case _CustomFood():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CustomFood value)?  $default,){
final _that = this;
switch (_that) {
case _CustomFood() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(includeToJson: false)  String id,  String name,  double calories, @NutrientsConverter()  Map<String, double> nutrients,  String? servingSize)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CustomFood() when $default != null:
return $default(_that.id,_that.name,_that.calories,_that.nutrients,_that.servingSize);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(includeToJson: false)  String id,  String name,  double calories, @NutrientsConverter()  Map<String, double> nutrients,  String? servingSize)  $default,) {final _that = this;
switch (_that) {
case _CustomFood():
return $default(_that.id,_that.name,_that.calories,_that.nutrients,_that.servingSize);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(includeToJson: false)  String id,  String name,  double calories, @NutrientsConverter()  Map<String, double> nutrients,  String? servingSize)?  $default,) {final _that = this;
switch (_that) {
case _CustomFood() when $default != null:
return $default(_that.id,_that.name,_that.calories,_that.nutrients,_that.servingSize);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CustomFood implements CustomFood {
  const _CustomFood({@JsonKey(includeToJson: false) this.id = '', required this.name, required this.calories, @NutrientsConverter() final  Map<String, double> nutrients = const {}, this.servingSize}): _nutrients = nutrients;
  factory _CustomFood.fromJson(Map<String, dynamic> json) => _$CustomFoodFromJson(json);

@override@JsonKey(includeToJson: false) final  String id;
@override final  String name;
@override final  double calories;
 final  Map<String, double> _nutrients;
@override@JsonKey()@NutrientsConverter() Map<String, double> get nutrients {
  if (_nutrients is EqualUnmodifiableMapView) return _nutrients;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_nutrients);
}

@override final  String? servingSize;

/// Create a copy of CustomFood
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CustomFoodCopyWith<_CustomFood> get copyWith => __$CustomFoodCopyWithImpl<_CustomFood>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CustomFoodToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CustomFood&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.calories, calories) || other.calories == calories)&&const DeepCollectionEquality().equals(other._nutrients, _nutrients)&&(identical(other.servingSize, servingSize) || other.servingSize == servingSize));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,calories,const DeepCollectionEquality().hash(_nutrients),servingSize);

@override
String toString() {
  return 'CustomFood(id: $id, name: $name, calories: $calories, nutrients: $nutrients, servingSize: $servingSize)';
}


}

/// @nodoc
abstract mixin class _$CustomFoodCopyWith<$Res> implements $CustomFoodCopyWith<$Res> {
  factory _$CustomFoodCopyWith(_CustomFood value, $Res Function(_CustomFood) _then) = __$CustomFoodCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(includeToJson: false) String id, String name, double calories,@NutrientsConverter() Map<String, double> nutrients, String? servingSize
});




}
/// @nodoc
class __$CustomFoodCopyWithImpl<$Res>
    implements _$CustomFoodCopyWith<$Res> {
  __$CustomFoodCopyWithImpl(this._self, this._then);

  final _CustomFood _self;
  final $Res Function(_CustomFood) _then;

/// Create a copy of CustomFood
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? calories = null,Object? nutrients = null,Object? servingSize = freezed,}) {
  return _then(_CustomFood(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,calories: null == calories ? _self.calories : calories // ignore: cast_nullable_to_non_nullable
as double,nutrients: null == nutrients ? _self._nutrients : nutrients // ignore: cast_nullable_to_non_nullable
as Map<String, double>,servingSize: freezed == servingSize ? _self.servingSize : servingSize // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
