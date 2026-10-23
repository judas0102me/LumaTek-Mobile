// Los elementos bloqueados por el plan (plan_restricted) se leen en cada modelo.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumatek_mobile/core/json.dart';
import 'package:lumatek_mobile/models/models.dart';

Json first(String fixture) {
  final json = jsonDecode(File('test/fixtures/$fixture.json').readAsStringSync()) as Json;
  return asList(json['data']).first;
}

Json restricted(String fixture) => {...first(fixture), 'plan_restricted': true};

void main() {
  test('invernadero', () {
    expect(Greenhouse.fromJson(first('greenhouses')).planRestricted, isFalse);
    expect(Greenhouse.fromJson(restricted('greenhouses')).planRestricted, isTrue);
  });

  test('zona', () {
    expect(Zone.fromJson(first('zones')).planRestricted, isFalse);
    expect(Zone.fromJson(restricted('zones')).planRestricted, isTrue);
  });

  test('sensor', () {
    expect(Sensor.fromJson(first('sensors')).planRestricted, isFalse);
    expect(Sensor.fromJson(restricted('sensors')).planRestricted, isTrue);
  });

  test('usuario', () {
    expect(CompanyUser.fromJson(first('users')).planRestricted, isFalse);
    expect(CompanyUser.fromJson(restricted('users')).planRestricted, isTrue);
  });
}
