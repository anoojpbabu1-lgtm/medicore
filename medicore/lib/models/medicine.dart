import 'package:flutter/material.dart';

class Medicine {
  final String name;
  final String detail;
  final double price;
  final bool requiresRx;
  final IconData icon;

  const Medicine({
    required this.name,
    required this.detail,
    required this.price,
    this.requiresRx = false,
    this.icon = Icons.medication_rounded,
  });
}

class PharmacyOffer {
  final String name;
  final double distanceKm;
  final int etaMin;
  final double rating;
  final double price;
  final bool open247;

  const PharmacyOffer({
    required this.name,
    required this.distanceKm,
    required this.etaMin,
    required this.rating,
    required this.price,
    this.open247 = false,
  });
}

// Fake data for now. Later this comes from your Django API.
const mockMedicines = [
  Medicine(name: 'Paracetamol', detail: '500 mg · 15 tablets', price: 35),
  Medicine(name: 'Amoxicillin', detail: '500 mg · Rx Required', price: 115,
      requiresRx: true, icon: Icons.vaccines_rounded),
  Medicine(name: 'Vitamin D3', detail: '2000 IU · 60 softgels', price: 340,
      icon: Icons.science_rounded),
  Medicine(name: 'Albuterol HFA', detail: '90 mcg · Rx Required', price: 245,
      requiresRx: true, icon: Icons.air_rounded),
];

const mockOffers = [
  PharmacyOffer(name: 'CarePlus Pharmacy', distanceKm: 0.8, etaMin: 15,
      rating: 4.9, price: 115, open247: true),
  PharmacyOffer(name: 'MediLife Chemist', distanceKm: 1.4, etaMin: 20,
      rating: 4.8, price: 124),
  PharmacyOffer(name: 'Health Care Medicals', distanceKm: 3.0, etaMin: 30,
      rating: 4.5, price: 128),
];