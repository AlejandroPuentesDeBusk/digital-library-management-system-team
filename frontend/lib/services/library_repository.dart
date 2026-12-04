import '../core/api_client.dart';
import '../models/app_user.dart';
import '../models/book.dart';
import '../models/book_suggestion.dart';
import '../models/dashboard_stats.dart';
import '../models/loan.dart';

/// Typed access to every endpoint the app uses.
class LibraryRepository {
  LibraryRepository(this._api);

  final ApiClient _api;

  // ---- Authentication -------------------------------------------------

  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final data = await _api.post('/auth/login', {
      'email': email,
      'password': password,
    }) as Map<String, dynamic>;
    _api.token = data['token'] as String;
    return AppUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    await _api.post('/auth/register', {
      'fullName': fullName,
      'email': email,
      'password': password,
    });
  }

  Future<void> signOut() async {
    try {
      await _api.post('/auth/logout');
    } finally {
      _api.token = null;
    }
  }

  // ---- Books ----------------------------------------------------------

  Future<List<Book>> fetchBooks() async =>
      _toList(await _api.get('/books'), Book.fromJson);

  Future<Book> createBook({
    required String title,
    required String author,
    required int copies,
  }) async => Book.fromJson(
    await _api.post('/books', {
      'title': title,
      'author': author,
      'copies': copies,
    }) as Map<String, dynamic>,
  );

  Future<Book> updateBook(
    int id, {
    required String title,
    required String author,
    required int copies,
  }) async => Book.fromJson(
    await _api.patch('/books/$id', {
      'title': title,
      'author': author,
      'copies': copies,
    }) as Map<String, dynamic>,
  );

  /// Fails with 409 when the book has pending or active loans.
  Future<void> deleteBook(int id) => _api.delete('/books/$id');

  Future<List<ExternalBook>> searchOpenLibrary(String query) async {
    final encoded = Uri.encodeQueryComponent(query);
    return _toList(
      await _api.get('/external-books/search?q=$encoded'),
      ExternalBook.fromJson,
    );
  }

  Future<Book> importBook(String key, {required int copies}) async =>
      Book.fromJson(
        await _api.post('/books/import', {'key': key, 'copies': copies})
            as Map<String, dynamic>,
      );

  // ---- Loans ----------------------------------------------------------

  Future<Loan> requestLoan(int bookId) async => Loan.fromJson(
    await _api.post('/loans', {'bookId': bookId}) as Map<String, dynamic>,
  );

  Future<List<Loan>> fetchMyLoans() async =>
      _toList(await _api.get('/loans/me'), Loan.fromJson);

  Future<List<Loan>> fetchAllLoans() async =>
      _toList(await _api.get('/loans'), Loan.fromJson);

  Future<void> approveLoan(int id) => _api.patch('/loans/$id/approve');

  Future<void> rejectLoan(int id) => _api.patch('/loans/$id/reject');

  Future<void> registerReturn(int id) => _api.post('/loans/$id/return');

  // ---- Book suggestions -----------------------------------------------

  /// A student asks the library to add an Open Library work.
  Future<void> suggestBook(String key) =>
      _api.post('/book-suggestions', {'key': key});

  Future<List<BookSuggestion>> fetchSuggestions() async =>
      _toList(await _api.get('/book-suggestions'), BookSuggestion.fromJson);

  Future<void> dismissSuggestion(BookSuggestion suggestion) =>
      _api.patch('/book-suggestions/${suggestion.workId}/dismiss');

  // ---- Administration -------------------------------------------------

  Future<List<AppUser>> fetchUsers() async =>
      _toList(await _api.get('/users'), AppUser.fromJson);

  Future<DashboardStats> fetchDashboard() async => DashboardStats.fromJson(
    await _api.get('/dashboard') as Map<String, dynamic>,
  );

  static List<T> _toList<T>(
    dynamic data,
    T Function(Map<String, dynamic>) fromJson,
  ) => (data as List)
      .map((item) => fromJson(item as Map<String, dynamic>))
      .toList();
}
