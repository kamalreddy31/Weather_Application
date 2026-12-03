import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import '../models/weather_model.dart';

enum LocationFailure {
  servicesDisabled,
  permissionDenied,
  permissionPermanentlyDenied,
  permissionUnavailable,
  cityNameUnavailable,
  unsupportedPlatform,
}

class LocationServiceException implements Exception {
  final LocationFailure reason;

  const LocationServiceException(this.reason);
}

abstract interface class CurrentLocationProvider {
  Future<CityLocationModel> getCurrentCity();

  Future<bool> openAppSettings();

  Future<bool> openLocationSettings();
}

class GeolocatorLocationService implements CurrentLocationProvider {
  const GeolocatorLocationService();

  @override
  Future<CityLocationModel> getCurrentCity() async {
    if (kIsWeb) {
      throw const LocationServiceException(LocationFailure.unsupportedPlatform);
    }

    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationServiceException(LocationFailure.servicesDisabled);
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationServiceException(LocationFailure.permissionDenied);
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationServiceException(
        LocationFailure.permissionPermanentlyDenied,
      );
    }
    if (permission == LocationPermission.unableToDetermine) {
      throw const LocationServiceException(
        LocationFailure.permissionUnavailable,
      );
    }

    late final Position position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 20),
        ),
      );
    } on LocationServiceDisabledException {
      throw const LocationServiceException(LocationFailure.servicesDisabled);
    } on PermissionDeniedException {
      final currentPermission = await Geolocator.checkPermission();
      throw LocationServiceException(
        currentPermission == LocationPermission.deniedForever
            ? LocationFailure.permissionPermanentlyDenied
            : LocationFailure.permissionDenied,
      );
    }

    final List<Placemark> placemarks;
    try {
      placemarks = await Geocoding().placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
    } on MissingPluginException {
      throw const LocationServiceException(LocationFailure.unsupportedPlatform);
    } on PlatformException {
      throw const LocationServiceException(LocationFailure.cityNameUnavailable);
    }

    if (placemarks.isEmpty) {
      throw const LocationServiceException(LocationFailure.cityNameUnavailable);
    }

    final placemark = placemarks.first;
    final city =
        placemark.locality ??
        placemark.subLocality ??
        placemark.subAdministrativeArea;
    if (city == null || city.trim().isEmpty) {
      throw const LocationServiceException(LocationFailure.cityNameUnavailable);
    }

    final region = placemark.administrativeArea;
    return CityLocationModel(
      name: city,
      region: region == city ? null : region,
      country: placemark.country,
      latitude: position.latitude,
      longitude: position.longitude,
    );
  }

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}
