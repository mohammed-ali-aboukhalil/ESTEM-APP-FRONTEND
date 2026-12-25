import 'dart:convert';

import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/core/network/api_exceptions.dart';
import 'package:estem_admin_app/features/notes/data/note_repository.dart';
import 'package:estem_admin_app/features/notes/models/note_requests.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const noteJson = {
    'idNote': 22,
    'valeur': 15.5,
    'dateExamen': '2026-04-30',
    'idStudent': 17,
    'nomCompletStudent': 'Sara Ali',
    'idModule': 8,
    'nomModule': 'Algorithms',
  };

  test('loads exact NoteResponse properties from GET /notes', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/notes');
        return http.Response(jsonEncode([noteJson]), 200);
      }),
    );
    addTearDown(apiClient.close);
    final repository = NoteRepository(apiClient: apiClient);

    final notes = await repository.getNotes();

    expect(notes, hasLength(1));
    expect(notes.single.idNote, 22);
    expect(notes.single.valeur, 15.5);
    expect(
      notes.single.dateExamen.toIso8601String(),
      '2026-04-30T00:00:00.000',
    );
    expect(notes.single.idStudent, 17);
    expect(notes.single.nomCompletStudent, 'Sara Ali');
    expect(notes.single.idModule, 8);
    expect(notes.single.nomModule, 'Algorithms');
  });

  test('accepts an empty notes response', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((_) async => http.Response('[]', 200)),
    );
    addTearDown(apiClient.close);
    final repository = NoteRepository(apiClient: apiClient);

    expect(await repository.getNotes(), isEmpty);
  });

  test('sends only NoteCreateRequest fields as scalar IDs', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/notes');
        expect(jsonDecode(request.body), {
          'valeur': 15.5,
          'dateExamen': '2026-04-30',
          'idStudent': 17,
          'idModule': 8,
        });
        return http.Response(jsonEncode(noteJson), 201);
      }),
    );
    addTearDown(apiClient.close);
    final repository = NoteRepository(apiClient: apiClient);

    final note = await repository.createNote(
      const NoteCreateRequest(
        valeur: 15.5,
        dateExamen: '2026-04-30',
        idStudent: 17,
        idModule: 8,
      ),
    );

    expect(note.idNote, 22);
  });

  test('sends only NoteUpdateRequest fields as scalar IDs', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'PUT');
        expect(request.url.path, '/notes/22');
        expect(jsonDecode(request.body), {
          'valeur': 18,
          'dateExamen': '2026-05-01',
          'idStudent': 17,
          'idModule': 9,
        });
        return http.Response(
          '{"idNote":22,"valeur":18,"dateExamen":"2026-05-01",'
          '"idStudent":17,"nomCompletStudent":"Sara Ali",'
          '"idModule":9,"nomModule":"Databases"}',
          200,
        );
      }),
    );
    addTearDown(apiClient.close);
    final repository = NoteRepository(apiClient: apiClient);

    final note = await repository.updateNote(
      22,
      const NoteUpdateRequest(
        valeur: 18,
        dateExamen: '2026-05-01',
        idStudent: 17,
        idModule: 9,
      ),
    );

    expect(note.valeur, 18);
    expect(note.idModule, 9);
    expect(note.nomModule, 'Databases');
  });

  test('deletes a note and surfaces HTTP 404 and 409 errors', () async {
    var statusCode = 204;
    final apiClient = ApiClient(
      httpClient: MockClient((_) async {
        if (statusCode == 204) return http.Response('', 204);
        final message = statusCode == 409
            ? 'Note cannot be deleted.'
            : 'Note not found.';
        return http.Response(jsonEncode({'message': message}), statusCode);
      }),
    );
    addTearDown(apiClient.close);
    final repository = NoteRepository(apiClient: apiClient);

    await repository.deleteNote(22);
    statusCode = 409;
    await expectLater(
      repository.deleteNote(22),
      throwsA(isA<ApiConflictException>()),
    );
    statusCode = 404;
    await expectLater(
      repository.deleteNote(22),
      throwsA(isA<ApiNotFoundException>()),
    );
  });

  test('preserves server validation errors from note creation', () async {
    final apiClient = ApiClient(
      httpClient: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'message': 'Invalid note.',
            'validationErrors': {'valeur': 'must be <= 20'},
          }),
          400,
        ),
      ),
    );
    addTearDown(apiClient.close);
    final repository = NoteRepository(apiClient: apiClient);

    await expectLater(
      repository.createNote(
        const NoteCreateRequest(
          valeur: 21,
          dateExamen: '2026-04-30',
          idStudent: 17,
          idModule: 8,
        ),
      ),
      throwsA(
        isA<ApiBadRequestException>().having(
          (error) => error.message,
          'message',
          'Invalid note.\nvaleur: must be <= 20',
        ),
      ),
    );
  });

  test('surfaces network errors without returning fabricated notes', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((_) async {
        throw http.ClientException('offline');
      }),
    );
    addTearDown(apiClient.close);
    final repository = NoteRepository(apiClient: apiClient);

    await expectLater(
      repository.getNotes(),
      throwsA(isA<ApiNetworkException>()),
    );
  });
}
