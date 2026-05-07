enum JobStatus { pending, accepted, completed, cancelled }

class Job {
  final String id;
  final String customerId;
  final String? proId;
  final String serviceType;
  final JobStatus status;
  final double? price;
  final String? location;
  final String? description;
  final DateTime createdAt;

  Job({
    required this.id,
    required this.customerId,
    this.proId,
    required this.serviceType,
    required this.status,
    this.price,
    this.location,
    this.description,
    required this.createdAt,
  });

  factory Job.fromJson(Map<String, dynamic> json) {
    return Job(
      id: json['id'],
      customerId: json['customer_id'],
      proId: json['pro_id'],
      serviceType: json['service_type'],
      status: _parseStatus(json['status']),
      price: json['price']?.toDouble(),
      location: json['location'],
      description: json['description'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  static JobStatus _parseStatus(String status) {
    switch (status) {
      case 'accepted': return JobStatus.accepted;
      case 'completed': return JobStatus.completed;
      case 'cancelled': return JobStatus.cancelled;
      default: return JobStatus.pending;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'customer_id': customerId,
      'pro_id': proId,
      'service_type': serviceType,
      'status': status.name,
      'price': price,
      'location': location,
      'description': description,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
