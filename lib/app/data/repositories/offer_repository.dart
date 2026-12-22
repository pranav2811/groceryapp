import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import 'catalog_repository.dart';

class Offer {
  const Offer({required this.id, required this.imageUrl});

  final String id;
  final String imageUrl;
}

/// Banner images shown in the home screen carousel.
class OfferRepository {
  final _offers = FirebaseFirestore.instance.collection('offers');

  Stream<List<Offer>> watch() => _offers
      .orderBy('timestamp', descending: true)
      .snapshots()
      .map(
        (snapshot) => [
          for (final doc in snapshot.docs)
            if ((doc.data()['imageUrl'] ?? '').toString() case final url
                when url.isNotEmpty)
              Offer(id: doc.id, imageUrl: url),
        ],
      );

  Future<void> add(File image) async {
    final url = await uploadImage(image, 'offers');
    await _offers.add({
      'imageUrl': url,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Future<void> delete(Offer offer) async {
    await _offers.doc(offer.id).delete();
    try {
      await FirebaseStorage.instance.refFromURL(offer.imageUrl).delete();
    } catch (e) {
      // The banner is already gone from the app; a leftover file is harmless.
      debugPrint('Could not delete offer image: $e');
    }
  }
}
