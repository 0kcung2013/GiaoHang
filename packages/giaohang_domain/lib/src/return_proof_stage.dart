int? returnProofPhotoNumber(String? stage) => switch (stage) {
  'return' => 1,
  'return_2' => 2,
  'return_3' => 3,
  'return_4' => 4,
  'return_5' => 5,
  _ => null,
};

const returnSignatureStage = 'return_signature';
