import '../../../core/business_service.dart';

class OwnerSession {
  const OwnerSession({
    required this.token,
    this.refreshToken = '',
    required this.ownerId,
    required this.restaurantId,
    required this.restaurantName,
    required this.approvalStatus,
    required this.services,
  });

  final String token;
  final String refreshToken;
  final String ownerId;
  final String restaurantId;
  final String restaurantName;
  final ApprovalStatus approvalStatus;
  final Set<BusinessService> services;

  bool get isApproved => approvalStatus == ApprovalStatus.approved;
  bool get hasRestaurant => true;
  bool get hasTakeaway => true;
  bool get hasDiniTicket => true;

  factory OwnerSession.fromLoginResponse(Map<String, dynamic> response) {
    final ownerValue = response['owner'];
    final owner = ownerValue is Map
        ? Map<String, dynamic>.from(ownerValue)
        : <String, dynamic>{};
    final rawServices = owner['services'];

    return OwnerSession(
      token: response['token']?.toString() ?? '',
      refreshToken: response['refreshToken']?.toString() ?? '',
      ownerId: owner['id']?.toString() ?? '',
      restaurantId: owner['restaurantId']?.toString() ?? '',
      restaurantName: owner['restaurantName']?.toString() ?? '',
      approvalStatus: ApprovalStatus.fromBackend(owner['approvalStatus']),
      services: BusinessService.setFromBackend(
        rawServices is Iterable ? rawServices : const <Object>[],
      ),
    );
  }

  factory OwnerSession.fromStorageJson(Map<String, dynamic> json) {
    final rawServices = json['services'];
    return OwnerSession(
      token: json['token']?.toString() ?? '',
      refreshToken: json['refreshToken']?.toString() ?? '',
      ownerId: json['ownerId']?.toString() ?? '',
      restaurantId: json['restaurantId']?.toString() ?? '',
      restaurantName: json['restaurantName']?.toString() ?? '',
      approvalStatus: ApprovalStatus.fromBackend(json['approvalStatus']),
      services: BusinessService.setFromBackend(
        rawServices is Iterable ? rawServices : const <Object>[],
      ),
    );
  }

  Map<String, dynamic> toStorageJson() => <String, dynamic>{
        'token': token,
        'refreshToken': refreshToken,
        'ownerId': ownerId,
        'restaurantId': restaurantId,
        'restaurantName': restaurantName,
        'approvalStatus': approvalStatus.backendValue,
        'services': services.map((service) => service.backendValue).toList(),
      };
}
