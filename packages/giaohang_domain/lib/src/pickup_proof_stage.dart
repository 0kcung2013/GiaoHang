/// The original pickup stage remains the primary proof for the handoff.
int? pickupProofPhotoNumber(String? stage) => switch (stage) {
  'pickup' => 1,
  'pickup_2' => 2,
  'pickup_3' => 3,
  'pickup_4' => 4,
  'pickup_5' => 5,
  _ => null,
};
