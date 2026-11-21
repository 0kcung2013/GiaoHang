/// The original delivery stage is the first photo in a delivery proof set.
int? deliveryProofPhotoNumber(String? stage) => switch (stage) {
  'delivery' => 1,
  'delivery_2' => 2,
  'delivery_3' => 3,
  'delivery_4' => 4,
  'delivery_5' => 5,
  _ => null,
};
