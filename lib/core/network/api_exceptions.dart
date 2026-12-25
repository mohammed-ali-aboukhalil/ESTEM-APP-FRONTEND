class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiBadRequestException extends ApiException {
  const ApiBadRequestException(super.message) : super(statusCode: 400);
}

class ApiUnauthorizedException extends ApiException {
  const ApiUnauthorizedException(super.message) : super(statusCode: 401);
}

class ApiForbiddenException extends ApiException {
  const ApiForbiddenException(super.message) : super(statusCode: 403);
}

class ApiNotFoundException extends ApiException {
  const ApiNotFoundException(super.message) : super(statusCode: 404);
}

class ApiConflictException extends ApiException {
  const ApiConflictException(super.message) : super(statusCode: 409);
}

class ApiUnprocessableEntityException extends ApiException {
  const ApiUnprocessableEntityException(super.message) : super(statusCode: 422);
}

class ApiServerException extends ApiException {
  const ApiServerException(super.message, {super.statusCode = 500});
}

class ApiUnexpectedResponseException extends ApiException {
  const ApiUnexpectedResponseException(super.message, {super.statusCode});
}

class ApiTimeoutException extends ApiException {
  const ApiTimeoutException([
    super.message = 'Le serveur met trop de temps à répondre. Réessayez.',
  ]);
}

class ApiNetworkException extends ApiException {
  const ApiNetworkException([
    super.message =
        'Impossible de joindre le serveur. Vérifiez votre connexion.',
  ]);
}

class ApiFormatException extends ApiException {
  const ApiFormatException([
    super.message = 'Le serveur a renvoyé une réponse invalide.',
  ]);
}

class ApiSessionException extends ApiException {
  const ApiSessionException([
    super.message = 'Impossible de restaurer la session sécurisée.',
  ]);
}

ApiException apiExceptionForStatus(int statusCode, String? serverMessage) {
  final message = serverMessage?.trim();
  final resolvedMessage = message == null || message.isEmpty
      ? _defaultMessage(statusCode)
      : message;

  return switch (statusCode) {
    400 => ApiBadRequestException(resolvedMessage),
    401 => ApiUnauthorizedException(resolvedMessage),
    403 => ApiForbiddenException(resolvedMessage),
    404 => ApiNotFoundException(resolvedMessage),
    409 => ApiConflictException(resolvedMessage),
    422 => ApiUnprocessableEntityException(resolvedMessage),
    >= 500 => ApiServerException(resolvedMessage, statusCode: statusCode),
    _ => ApiUnexpectedResponseException(
      resolvedMessage,
      statusCode: statusCode,
    ),
  };
}

String _defaultMessage(int statusCode) {
  return switch (statusCode) {
    400 => 'Les données envoyées sont invalides.',
    401 => 'Authentification requise ou session expirée.',
    403 => 'Vous n’avez pas l’autorisation d’effectuer cette action.',
    404 => 'La ressource demandée est introuvable.',
    409 => 'Conflit : cette ressource est déjà utilisée ou existe déjà.',
    422 => 'La validation des données a été refusée.',
    >= 500 => 'Une erreur est survenue sur le serveur.',
    _ => 'Réponse inattendue du serveur (HTTP $statusCode).',
  };
}
