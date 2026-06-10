class NutrisiDetailModel {
  final String id;
  final String idPasien;
  final String idNutrisi;
  final String namaNutrisi;
  final String porsi;
  final String energiTotal;
  final String kaloriTotal;

  NutrisiDetailModel({
    required this.id,
    required this.idPasien,
    required this.idNutrisi,
    required this.namaNutrisi,
    required this.porsi,
    required this.energiTotal,
    required this.kaloriTotal,
  });

  factory NutrisiDetailModel.fromJson(Map<String, dynamic> json) {
    return NutrisiDetailModel(
      id: json['nutrisi_detail_id'],
      idPasien: json['id_pasien'],
      idNutrisi: json['id_nutrisi'],
      namaNutrisi: json['nama_nutrisi'],
      porsi: json['porsi'],
      energiTotal: json['energi'],
      kaloriTotal: json['kalori'],
    );
  }
}
